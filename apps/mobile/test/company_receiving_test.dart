// 第八步第 3 期：公司员工在 App 里收货（每行 ＋／－、拒收原因、拍送货单让 AI 先填好）；批发商端「要开发票（N）」、
// 用收货数量一键开发票、月结单、确认收到付款、记账申请「同意」「不同意」。
// 示范模式（本机数据库导出的真实样本）。手机宽度 400、三种语言、系统大字都不能 overflow。小店老板的画面不变。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_wholesale/app/providers.dart';
import 'package:jb_wholesale/demo/demo_api.dart';
import 'package:jb_wholesale/demo/demo_session.dart';
import 'package:jb_wholesale/features/company/receiving_text.dart';
import 'package:jb_wholesale/features/seller/seller_device.dart';
import 'package:jb_wholesale/l10n/app_localizations.dart';
import 'package:jb_wholesale/main.dart';
import 'package:jb_wholesale/push/push_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wholesale_core/wholesale_core.dart';

import 'seller_harness.dart';

List<Map<String, dynamic>> fixture(String name) =>
    (jsonDecode(File('../../packages/core/test/fixtures/$name.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

final _pos = fixture('procure_purchase_orders');

/// 样本里某个状态的采购单（编号带导出的年月，所以照状态找）
Map<String, dynamic> po(String status) => _pos.firstWhere((p) => p['status'] == status);

/// 一张（假的）送货单照片：JPEG 的开头
final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 16, 74, 70, 73, 70, 0, 1, 1, 0, 0, 1]);

Future<DemoApi> startCompany(
  WidgetTester tester, {
  String locale = 'zh',
  FakeDevice? device,
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(const Size(400, 860));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'locale': locale});
  final prefs = await SharedPreferences.getInstance();
  final api = DemoApi(companyStaff: true);
  final session = DemoSession(api: api, prefs: prefs);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiProvider.overrideWithValue(api),
        sessionProvider.overrideWith((ref) => session),
        sellerDeviceProvider.overrideWithValue(device ?? FakeDevice()),
      ],
      child: WholesaleApp(session: session),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Future<void> tapKey(WidgetTester tester, String key) => tapAndSettle(tester, find.byKey(Key(key)));

/// ＋ / － 数量里的那个按钮
Finder stepper(String key, IconData icon) => find.descendant(of: find.byKey(Key(key)), matching: find.byIcon(icon));

void main() {
  for (final locale in ['zh', 'en', 'ms']) {
    testWidgets('公司员工：公司采购 → 收货（N）→ 采购单 → 全部到齐 → 确认收货（$locale）', (tester) async {
      final api = await startCompany(tester, locale: locale);
      final l = lookupL10n(Locale(locale));
      await tapKey(tester, 'company-entry');
      expect(find.text(l.companyReceiving(2)), findsOneWidget);
      await tester.tap(find.text(l.companyReceiving(2)));
      await tester.pumpAndSettle();
      expect(find.text(l.companyReceivingTitle), findsOneWidget);
      final ack = po('acknowledged');
      final part = po('partially_received');
      expect(find.byKey(Key('recv-${ack['po_no']}')), findsOneWidget);
      expect(find.byKey(Key('recv-${part['po_no']}')), findsOneWidget);
      expect(find.byKey(Key('recv-${po('issued')['po_no']}')), findsNothing, reason: '批发商还没确认的不能收');
      expect(find.text(l.companyPoPartly), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'recv-${ack['po_no']}');
      expect(find.text('${ack['po_no']}'), findsOneWidget);
      expect(find.text(l.companyScanDo), findsOneWidget);
      // 一样都没点：不能确认
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(of: find.byKey(const Key('recv-submit')), matching: find.byType(FilledButton)),
            )
            .onPressed,
        isNull,
      );
      await tapKey(tester, 'recv-all');
      expect(find.text('40'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'recv-submit');
      expect(api.calls, contains('postGoodsReceipt'));
      expect(find.text(l.companyReceivedAll), findsOneWidget);
      // 回到列表：少了一张
      await tester.pumpAndSettle();
      expect(find.byKey(Key('recv-${ack['po_no']}')), findsNothing);
      expect(find.byKey(Key('recv-${part['po_no']}')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('收货：＋／－ 数量、拒收要选原因；只到一部分 → 还在等收货', (tester) async {
    final api = await startCompany(tester);
    await tapKey(tester, 'company-entry');
    await tester.tap(find.text('收货（2）'));
    await tester.pumpAndSettle();
    final part = po('partially_received');
    await tapKey(tester, 'recv-${part['po_no']}');
    // 杯已经收完了（在「已经收完的」里），盖还差 2
    expect(find.text('已经收完的'), findsOneWidget);
    expect(find.text('收 3，拒收 1'), findsOneWidget);
    expect(find.text('订 3 箱 · 还差 2'), findsOneWidget);
    await tester.tap(stepper('recv-qty-95 平盖', Icons.add));
    await tester.pumpAndSettle();
    // 到了才出现「其中拒收」
    await tester.tap(stepper('recv-rej-95 平盖', Icons.add));
    await tester.pumpAndSettle();
    await tapKey(tester, 'recv-submit');
    expect(find.text('拒收的请选原因'), findsOneWidget);
    expect(api.calls, isNot(contains('postGoodsReceipt')));
    await tapKey(tester, 'recv-reason-95 平盖-damaged');
    // 不能按超过还差的数量
    await tester.tap(stepper('recv-qty-95 平盖', Icons.add));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.descendant(of: find.byKey(const Key('recv-qty-95 平盖')), matching: find.byType(IconButton)).last,
          )
          .onPressed,
      isNull,
    );
    await tester.tap(stepper('recv-qty-95 平盖', Icons.remove));
    await tester.pumpAndSettle();
    await tapKey(tester, 'recv-submit');
    expect(api.calls, contains('postGoodsReceipt'));
    expect(find.text('收货单开好了，剩下的到了再收'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('recv-${part['po_no']}')), findsOneWidget, reason: '还差 1 箱：还在等收货');
  });

  testWidgets('拍送货单：AI 先填好数量和送货单号，人看过才按确认；读不到就自己点', (tester) async {
    final device = FakeDevice()..nextImage = PickedFile.memory(jpeg, name: 'do.jpg');
    final api = await startCompany(tester, device: device);
    await tapKey(tester, 'company-entry');
    await tester.tap(find.text('收货（2）'));
    await tester.pumpAndSettle();
    final ack = po('acknowledged');
    await tapKey(tester, 'recv-${ack['po_no']}');
    await tapKey(tester, 'recv-scan');
    expect(device.calls, hasLength(1), reason: '${api.calls}');
    expect(device.calls.single, startsWith('pickImage camera document'));
    expect(api.calls, contains('readProcurementDocument delivery_order'));
    expect(find.byKey(const Key('recv-ai-note')), findsOneWidget);
    expect(find.textContaining('AI 填好了 1 行'), findsOneWidget);
    expect(find.text('40'), findsOneWidget, reason: '预填了数量');
    expect(find.textContaining('送货单号码：DO-'), findsOneWidget);
    expect(api.calls, isNot(contains('postGoodsReceipt')), reason: 'AI 只预填，没有收货');
    await tapKey(tester, 'recv-submit');
    expect(api.calls, contains('postGoodsReceipt'));
  });

  testWidgets('拍送货单：按了取消（没拍）什么都不做', (tester) async {
    final none = FakeDevice();
    final api2 = await startCompany(tester, device: none);
    await tapKey(tester, 'company-entry');
    await tester.tap(find.text('收货（2）'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'recv-${po('partially_received')['po_no']}');
    await tapKey(tester, 'recv-scan');
    expect(api2.calls, isNot(contains('readProcurementDocument delivery_order')));
    expect(find.byKey(const Key('recv-ai-note')), findsNothing);
  });

  testWidgets('小店老板：没有收货；批发商没有公司客户的资料时首页不变', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'zh'});
    final prefs = await SharedPreferences.getInstance();
    final api = DemoApi();
    final session = DemoSession(api: api, prefs: prefs);
    await tester.binding.setSurfaceSize(const Size(400, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [apiProvider.overrideWithValue(api), sessionProvider.overrideWith((ref) => session)],
        child: WholesaleApp(session: session),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('收货（'), findsNothing);
    expect(find.byKey(const Key('company-entry')), findsNothing);
    expect(api.receivingStore, isNull, reason: '小店老板没有公司采购的资料');
  });

  for (final locale in ['zh', 'en', 'ms']) {
    testWidgets('批发商：首页「要开发票（1）」→ 用收货数量开发票 → 改号码 → 送出（$locale）', (tester) async {
      final api = await startSeller(tester, locale: locale);
      final l = lookupL10n(Locale(locale));
      expect(find.text(l.companySellerToInvoice(1)), findsOneWidget);
      await tapKey(tester, 'seller-procurement');
      expect(find.text(l.companySellerProcurement), findsOneWidget);
      final part = po('partially_received');
      expect(find.byKey(Key('to-invoice-${part['po_no']}')), findsOneWidget);
      expect(find.text('RM45.00'), findsOneWidget, reason: '公司收了、还没开发票的 1 箱盖');
      expect(find.textContaining(l.companyTermsCredit(30)), findsWidgets);
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'invoice-${part['po_no']}');
      expect(api.calls, contains('createInvoiceFromPo'));
      expect(find.text(l.companyInvTitle), findsOneWidget);
      expect(find.text(l.companyInvDraft), findsOneWidget);
      expect(find.text('95 平盖'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'invoice-edit-no');
      await tester.enterText(find.byKey(const Key('invoice-no-field')), 'KP-10703');
      await tester.tap(find.byKey(const Key('invoice-no-ok')));
      await tester.pumpAndSettle();
      expect(find.text('KP-10703'), findsOneWidget);
      await tapKey(tester, 'invoice-submit');
      expect(api.calls, contains('submitSupplierInvoice'));
      expect(find.text(l.companyInvMatched), findsOneWidget);
      expect(find.byKey(const Key('invoice-submit')), findsNothing);
      expect(tester.takeException(), isNull);
      await back(tester);
      // 回到「公司采购」：那一页重新读（发票送出了）
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      // 画面刚才往下滚过：滚回最上面
      await tester.drag(pageScrollable, const Offset(0, 600));
      await settle(tester);
      expect(find.text(l.companySellerToInvoice(0)), findsOneWidget);
      expect(find.text(l.companySellerToInvoiceEmpty), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('批发商：记账申请「同意」「不同意」、确认收到付款、月结单（$locale，大字 1.3 倍也不撑爆）', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = await startSeller(tester, locale: locale);
      final l = lookupL10n(Locale(locale));
      await tapKey(tester, 'seller-procurement');
      expect(tester.takeException(), isNull);
      const co = 'Grand Hotel Johor Bahru';
      // 记账申请
      await tester.ensureVisible(find.byKey(const Key('credit-$co')));
      expect(find.text(l.companyCreditAsk(45, 'RM30,000.00')), findsOneWidget);
      await tapKey(tester, 'credit-agree-$co');
      expect(find.text(l.companyCreditAgreeTitle(co)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(FilledButton, l.companyCreditAgree).last);
      await tester.pumpAndSettle();
      expect(api.calls, contains('respondCreditTerms true'));
      expect(find.byKey(const Key('credit-$co')), findsNothing);
      // 付款：确认收到
      await tapKey(tester, 'payment-confirm-IBG 2612-0188');
      expect(find.text(l.companyPayConfirmTitle('RM200.00')), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l.companyPayConfirm).last);
      await tester.pumpAndSettle();
      expect(api.calls, contains('confirmSupplierPayment'));
      expect(find.byKey(const Key('payment-confirm-IBG 2612-0188')), findsNothing);
      // 月结单：付了 200，还欠 60
      final st = fixture('procure_statement_details').single;
      await tapKey(tester, 'statement-${st['statement_no']}');
      expect(find.text('${st['statement_no']}'), findsOneWidget);
      expect(find.text('RM60.00'), findsWidgets);
      expect(find.text(l.companyPaymentStatus(PaymentRecordStatus.confirmed)), findsWidgets);
      expect(tester.takeException(), isNull);
      // 那张发票
      await tester.tap(find.text('KP-10611'));
      await tester.pumpAndSettle();
      expect(find.text(l.companyInvApproved), findsOneWidget);
      expect(find.byKey(const Key('invoice-void')), findsNothing, reason: '批准了的不能作废');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('批发商：不同意记账、说没收到付款要写原因、对不上的发票、拍发票上传', (tester) async {
    final device = FakeDevice()..nextImage = PickedFile.memory(jpeg, name: 'inv.jpg');
    final api = await startSeller(tester, device: device);
    await tapKey(tester, 'seller-procurement');
    const co = 'Grand Hotel Johor Bahru';
    await tapKey(tester, 'credit-decline-$co');
    await tester.tap(find.widgetWithText(FilledButton, '不同意').last);
    await tester.pumpAndSettle();
    expect(api.calls, contains('respondCreditTerms false'));
    await tapKey(tester, 'payment-dispute-IBG 2612-0188');
    await tester.tap(find.byKey(const Key('reason-ok')));
    await tester.pumpAndSettle();
    expect(api.calls, isNot(contains('disputeSupplierPayment')), reason: '没写原因');
    await tester.enterText(find.byKey(const Key('reason-field')), '户口还没看到');
    await tester.tap(find.byKey(const Key('reason-ok')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('disputeSupplierPayment'));
    // 对不上的发票：看得到哪一行、可以作废
    await tapKey(tester, 'invoice-row-KP-10702');
    expect(find.byKey(const Key('invoice-exception')), findsOneWidget);
    expect(find.text('数量多过公司收的'), findsOneWidget);
    await tapKey(tester, 'invoice-void');
    await tester.enterText(find.byKey(const Key('reason-field')), '数量开错了');
    await tester.tap(find.byKey(const Key('reason-ok')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('voidSupplierInvoice'));
    expect(find.text('作废'), findsWidgets);
    await back(tester);
    // 作废以后那 3 箱杯又可以开发票了：拍照上传 → AI 草稿 → 去发票页核对
    final part = po('partially_received');
    await tapKey(tester, 'invoice-photo-${part['po_no']}');
    expect(device.calls.single, startsWith('pickImage camera document'));
    expect(api.calls, contains('readProcurementDocument invoice'));
    expect(find.text('草稿'), findsOneWidget);
    expect(find.byKey(const Key('invoice-submit')), findsOneWidget, reason: 'AI 只出草稿，要人按送出');
  });

  test('通知按下去去哪一页；代码的文字三种语言都有', () {
    const id = '11111111-2222-4333-8444-555555555555';
    expect(pushRoute({'type': 'grn_posted', 'purchase_order_id': id}, isSeller: true), '/seller/procurement');
    expect(
      pushRoute({'type': 'invoice_disputed', 'invoice_id': id}, isSeller: true),
      '/seller/procurement/invoices/$id',
    );
    expect(
      pushRoute({'type': 'statement_issued', 'statement_id': id}, isSeller: true),
      '/seller/procurement/statements/$id',
    );
    expect(pushRoute({'type': 'statement_issued', 'statement_id': id}, isSeller: false), '/company');
    expect(pushRoute({'type': 'po_auto_received', 'purchase_order_id': id}, isSeller: false), '/company/receive/$id');
    expect(pushRoute({'type': 'po_auto_received', 'purchase_order_id': '../x'}, isSeller: false), '/company');
    expect(pushRoute({'type': 'invoice_exception'}, isSeller: true), isNull);
    expect(pushRoute({'type': 'credit_terms_requested'}, isSeller: false), isNull);
    for (final locale in ['zh', 'en', 'ms']) {
      final l = lookupL10n(Locale(locale));
      expect(RejectReason.values.map(l.companyRejectReason).toSet(), hasLength(RejectReason.values.length));
      expect(SupplierInvoiceStatus.values.map(l.companyInvoiceStatus).toSet(), hasLength(8));
      expect(MatchResult.values.map(l.companyMatchResult).toSet(), hasLength(5));
      expect(l.companyTerms(0), l.companyTermsCod);
      expect(l.companyTerms(30), contains('30'));
    }
    expect(companyDay(DateTime(2026, 12, 3)), '2026-12-03');
    expect(companyMonth(DateTime(2026, 11)), '2026-11');
  });
}
