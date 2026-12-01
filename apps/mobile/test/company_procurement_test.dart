// 第八步第 2 期：公司员工在 App 里审批、开申请单（示范模式：本机数据库导出的真实样本）。手机宽度 400 不能 overflow。
// 小店老板的首页完全不变（没有「公司采购」）。批发商的订单多一行采购单号。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_wholesale/app/providers.dart';
import 'package:jb_wholesale/demo/demo_api.dart';
import 'package:jb_wholesale/demo/demo_session.dart';
import 'package:jb_wholesale/features/company/company_text.dart';
import 'package:jb_wholesale/l10n/app_localizations.dart';
import 'package:jb_wholesale/main.dart';
import 'package:jb_wholesale/push/push_routes.dart';
import 'package:jb_wholesale/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wholesale_core/wholesale_core.dart';

Object? fixture(String name) => jsonDecode(File('../../packages/core/test/fixtures/$name.json').readAsStringSync());

Future<DemoApi> start(WidgetTester tester, {bool company = true, bool newUser = false, String locale = 'zh'}) async {
  await tester.binding.setSurfaceSize(const Size(400, 860));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({'locale': locale});
  final prefs = await SharedPreferences.getInstance();
  final api = DemoApi(newUser: newUser, companyStaff: company);
  final session = DemoSession(api: api, prefs: prefs);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [apiProvider.overrideWithValue(api), sessionProvider.overrideWith((ref) => session)],
      child: WholesaleApp(session: session),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('小店老板：首页没有「公司采购」', (tester) async {
    await start(tester, company: false);
    expect(find.byKey(const Key('company-entry')), findsNothing);
    expect(find.text('公司采购'), findsNothing);
  });

  for (final locale in ['zh', 'en', 'ms']) {
    testWidgets('公司员工：首页「公司采购」→ 审批 → 一张单 + 审批助手 → 批准（$locale）', (tester) async {
      final api = await start(tester, locale: locale);
      final l = lookupL10n(Locale(locale));
      expect(find.text(l.companyProcurement), findsOneWidget);
      expect(find.text(l.companyPendingCount(2)), findsOneWidget);
      await tapKey(tester, 'company-entry');
      expect(find.text(l.companyApprovals), findsOneWidget);
      expect(find.text('22 安士杯补货'), findsOneWidget);
      expect(find.text(l.companyFlagsHigh(1)), findsOneWidget);
      await tester.tap(find.text('22 安士杯补货'));
      await tester.pumpAndSettle();
      // 系统查到的地方 + AI 说明 + 三个大按钮
      expect(find.byKey(const Key('company-assistant')), findsOneWidget);
      expect(find.text(l.companyFlagSplit), findsOneWidget);
      expect(find.byKey(const Key('company-ai-brief')), findsOneWidget);
      expect(find.text(l.companyAiYouDecide), findsOneWidget);
      for (final k in ['company-approve', 'company-return', 'company-reject']) {
        expect(tester.getSize(find.byKey(Key(k))).height, greaterThanOrEqualTo(48), reason: '大按钮 $k');
      }
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'company-approve');
      expect(find.text(l.companyApproveHighWarning), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l.companyApprove).last);
      await tester.pumpAndSettle();
      expect(api.calls, contains('approveRequisition 1'));
      expect(find.byKey(const Key('company-approve')), findsNothing);
      expect(find.text(l.companyReqOrdered), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(l.companyPurchaseOrders),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l.companyPurchaseOrders), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('退回 / 不批一定要写原因', (tester) async {
    final api = await start(tester);
    await tapKey(tester, 'company-entry');
    await tester.tap(find.text('圣诞晚宴用的杯和饭盒'));
    await tester.pumpAndSettle();
    expect(find.text('超预算'), findsOneWidget);
    expect(find.text('别家更便宜'), findsOneWidget);
    await tapKey(tester, 'company-return');
    await tester.tap(find.byKey(const Key('company-reason-ok')));
    await tester.pumpAndSettle();
    expect(find.text('请写原因'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('company-reason')), '饭盒改跟 C 买');
    await tester.tap(find.byKey(const Key('company-reason-ok')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('returnRequisition 饭盒改跟 C 买'));
    expect(find.text('退回修改：饭盒改跟 C 买'), findsOneWidget);
    expect(find.byKey(const Key('company-approve')), findsNothing);
    // 另一张：不批
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('22 安士杯补货'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'company-reject');
    await tester.enterText(find.byKey(const Key('company-reason')), '拆单');
    await tester.tap(find.byKey(const Key('company-reason-ok')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('rejectRequisition 拆单'));
    expect(find.text('不批：拆单'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('开新申请：选分店 → 加入申请单 → 改数量 → 送出', (tester) async {
    final api = await start(tester);
    await tapKey(tester, 'company-entry');
    final companyId = (asJsonList(asJson(fixture('procure_my_context'))['companies']).first)['id'];
    await tapKey(tester, 'company-new-$companyId');
    expect(find.text('送到哪个分店？'), findsOneWidget);
    await tester.tap(find.text('Grand Hotel 宴会厅'));
    await tester.pumpAndSettle();
    final offers = asJsonList(fixture('procure_offers')).map(Offer.fromJson).toList();
    final cup = offers.firstWhere((o) => o.productName == '16安士 PP杯 95口径');
    await tester.scrollUntilVisible(
      find.byKey(Key('company-add-${cup.productId}')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapKey(tester, 'company-add-${cup.productId}');
    expect(api.calls, contains('addToRequisition 1'));
    expect(find.byKey(const Key('company-open-draft')), findsOneWidget);
    await tapKey(tester, 'company-open-draft');
    expect(find.text('草稿'), findsOneWidget);
    expect(find.byKey(const Key('company-total')), findsOneWidget);
    // ＋ 一箱：两箱 RM170，过了免运费
    await tester.tap(find.descendant(of: find.byType(QtyStepper), matching: find.byIcon(Icons.add)));
    await tester.pumpAndSettle();
    expect(api.calls, contains('saveRequisitionLines 1'));
    expect(find.text('RM170.00'), findsWidgets);
    await tapKey(tester, 'company-submit');
    expect(api.calls, contains('submitRequisition 17000'));
    expect(find.byKey(const Key('company-submit')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('还没开小店的公司员工：开店页有「打开公司采购」', (tester) async {
    await start(tester, newUser: true);
    expect(find.text('你的店叫什么名字？'), findsOneWidget);
    await tapKey(tester, 'open-company');
    expect(find.text('等我审批'), findsOneWidget);
    expect(find.text('22 安士杯补货'), findsOneWidget);
    // 公司方案不在 App 卖：这几页没有付款的字
    final all = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' ');
    expect(all, isNot(matches(RegExp(r'付款|网页|http'))));
    expect(tester.takeException(), isNull);
  });

  test('每一种警告、每一种状态三种语言都有字；推送打开那张申请单', () {
    for (final lang in ['zh', 'en', 'ms']) {
      final l = lookupL10n(Locale(lang));
      for (final code in InsightCode.all) {
        expect(l.companyFlagTitle(code), isNot(code), reason: '$code $lang');
        expect(l.companyFlagBody(InsightFlag(code: code, severity: FlagSeverity.low, data: const {})), isNotEmpty);
      }
      for (final s in RequisitionStatus.values) {
        expect(l.companyReqStatus(s), isNotEmpty);
      }
    }
    const id = '6e1c6a29-5909-4e53-9b2d-aae260c7c3b1';
    expect(pushRoute({'type': 'pr_submitted', 'requisition_id': id}, isSeller: false), '/company/requisitions/$id');
    expect(pushRoute({'type': 'po_issued', 'requisition_id': 'x'}, isSeller: false), '/company');
    expect(pushRoute({'type': 'pr_approved', 'requisition_id': id}, isSeller: true), isNull);
  });

  testWidgets('批发商：订单详情的模型有采购单号（小店的订单没有）', (tester) async {
    final d = OrderDetail.fromJson(asJson(fixture('procure_po_order')));
    await tester.binding.setSurfaceSize(const Size(400, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final lang in ['zh', 'en', 'ms']) {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) {
              final l = L10n.of(context);
              return Scaffold(
                body: Column(
                  children: [
                    InfoLine(
                      icon: Icons.apartment,
                      text: l.companySellerPo(d.purchaseOrder!.poNo, d.purchaseOrder!.companyName),
                    ),
                    InfoLine(icon: Icons.payments_outlined, text: l.companySellerPoCod),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(d.purchaseOrder!.poNo), findsOneWidget);
      expect(find.textContaining('Grand Hotel Johor Bahru'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
