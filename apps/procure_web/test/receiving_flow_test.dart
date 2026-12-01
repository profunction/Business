// 第八步第 3 期：收货、发票和对账、月结单和付款、供应商和记账。示范模式（本机数据库导出的真实样本），
// 电脑（1280）和手机（400）宽度、三种语言都不能 overflow。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_procure/app/router.dart';

import 'harness.dart';

List<Map<String, dynamic>> _fixture(String name) =>
    (jsonDecode(File('../../packages/core/test/fixtures/$name.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

final _pos = _fixture('procure_purchase_orders');

/// 样本里某个状态的采购单号（编号带导出的年月，所以照状态找）
String po(String status) => _pos.firstWhere((p) => p['status'] == status)['po_no'] as String;

final _statementNo = _fixture('procure_statement_details').single['statement_no'] as String;

void main() {
  test('新的详情页的网址也可以直接开', () {
    expect(safeReturnTarget('/receiving'), '/receiving');
    expect(safeReturnTarget('/receiving/abc-1'), '/receiving/abc-1');
    expect(safeReturnTarget('/invoices/abc-1'), '/invoices/abc-1');
    expect(safeReturnTarget('/statements/abc-1'), '/statements/abc-1');
    expect(safeReturnTarget('/suppliers'), '/suppliers');
    expect(safeReturnTarget('/invoices/a/b'), '/home');
  });

  for (final size in [desktop, phone]) {
    for (final locale in ['zh', 'en', 'ms']) {
      final w = size.width.toInt();
      testWidgets('收货、发票、月结单、记账的页面都打得开、不 overflow（$w 宽，$locale）', (tester) async {
        await pumpProcure(tester, size: size, locale: locale);
        for (final page in ['home', 'receiving', 'invoices', 'statements', 'suppliers', 'purchase-orders']) {
          await goTo(tester, page);
          expect(tester.takeException(), isNull, reason: page);
        }
        // 收货的表格
        await goTo(tester, 'receiving');
        await tapKey(tester, 'receive-${po('partially_received')}');
        expect(find.byKey(const Key('recv-submit')), findsOneWidget);
        expect(find.byKey(const Key('receipts-panel')), findsOneWidget);
        await tapKey(tester, 'recv-all');
        expect(tester.takeException(), isNull, reason: 'receive form');
        // 每一张发票的详情（对不上、对得上、已批准）
        for (final v in _fixture('procure_invoices')) {
          await goTo(tester, 'invoices');
          await tapKey(tester, 'open-inv-${v['invoice_no']}');
          expect(find.byKey(const Key('inv-match')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'invoice ${v['invoice_no']}');
        }
        // 月结单
        await goTo(tester, 'statements');
        await tapKey(tester, 'open-$_statementNo');
        expect(find.byKey(const Key('payments-panel')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'statement');
        // 每一张采购单的详情（收货单、发票都在里面）
        for (final p in _pos) {
          await goTo(tester, 'purchase-orders');
          await tapKey(tester, 'open-${p['po_no']}');
          expect(find.byKey(const Key('po-total')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'po ${p['po_no']}');
        }
      });
    }
  }

  testWidgets('首页的数字；收货：全部到齐 → 确认收货 → 采购单收完', (tester) async {
    final r = await pumpProcure(tester);
    expect(find.descendant(of: find.byKey(const Key('tile-receiving')), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('tile-invoices')), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('tile-statements')), matching: find.text('1')), findsOneWidget);
    await tapKey(tester, 'tile-receiving');
    final no = po('acknowledged');
    expect(find.byKey(Key('recv-$no')), findsOneWidget);
    expect(find.byKey(Key('recv-${po('issued')}')), findsNothing, reason: '批发商还没确认的不能收货');
    await tapKey(tester, 'receive-$no');
    expect(find.text('收货 $no'), findsOneWidget);
    // 一样都没收：不能送出
    expect(tester.widget<FilledButton>(find.byKey(const Key('recv-submit'))).onPressed, isNull);
    await tapKey(tester, 'recv-all');
    expect(find.text('40'), findsWidgets);
    await tester.enterText(find.byKey(const Key('recv-do-no')), 'DO-5521');
    await tapKey(tester, 'recv-submit');
    expect(r.api.calls, contains('postGoodsReceipt'));
    expect(find.text('收货单开好了'), findsOneWidget);
    // 回到采购单：已收货、有一张收货单
    expect(find.byKey(const Key('receipts-panel')), findsOneWidget);
    expect(find.text('DO-5521'), findsOneWidget);
    expect(find.text('已收货'), findsWidgets);
    expect(find.byKey(const Key('po-receive')), findsNothing);
    await goTo(tester, 'home');
    expect(find.descendant(of: find.byKey(const Key('tile-receiving')), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('收货：拒收要选原因；只到一部分 → 还在等收货', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'receiving');
    final no = po('partially_received');
    await tapKey(tester, 'receive-$no');
    await tapKey(tester, 'recv-qty-95 平盖-plus');
    await tapKey(tester, 'recv-rej-95 平盖-plus');
    await tapKey(tester, 'recv-submit');
    expect(find.text('拒收的要选原因'), findsOneWidget);
    expect(r.api.calls, isNot(contains('postGoodsReceipt')));
    await tapKey(tester, 'recv-reason-95 平盖');
    await tester.tap(find.text('品质不对').last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'recv-submit');
    expect(r.api.calls, contains('postGoodsReceipt'));
    expect(find.textContaining('拒收 1（品质不对）'), findsOneWidget);
    expect(find.byKey(const Key('po-receive')), findsOneWidget, reason: '还差 1 箱');
  });

  testWidgets('采购单：「剩下的不要了」要写原因；作废收货单', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'purchase-orders');
    await tapKey(tester, 'open-${po('partially_received')}');
    await tapKey(tester, 'po-close-short');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('请写原因'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('dialog-field')), '批发商说没货了');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('closePoShort'));
    expect(find.text('采购单当作收完了'), findsOneWidget);
    expect(find.textContaining('批发商说没货了', findRichText: true), findsWidgets);
    expect(find.byKey(const Key('po-close-short')), findsNothing);
  });

  testWidgets('发票：对不上的要写原因才能批；对得上的直接批', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'invoices');
    expect(find.text('对不上'), findsWidgets);
    await tapKey(tester, 'open-inv-KP-10702');
    expect(find.text('数量多过收的'), findsOneWidget);
    expect(find.text('RM88.00'), findsOneWidget, reason: '发票单价');
    expect(find.text('RM85.00'), findsOneWidget, reason: '采购单价');
    await tapKey(tester, 'inv-approve');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('请写原因'), findsOneWidget);
    expect(r.api.calls, isNot(contains('approveSupplierInvoice')));
    await tester.enterText(find.byKey(const Key('dialog-field')), '批发商会开折让单');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('approveSupplierInvoice'));
    expect(find.textContaining('批发商会开折让单', findRichText: true), findsWidgets);
    expect(find.byKey(const Key('inv-approve')), findsNothing);
    // 对得上的
    await goTo(tester, 'invoices');
    await tapKey(tester, 'inv-filter-matched');
    await tapKey(tester, 'open-inv-SP/2612/0457');
    await tapKey(tester, 'inv-approve');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls.where((c) => c == 'approveSupplierInvoice'), hasLength(2));
    expect(find.text('已批准'), findsWidgets);
  });

  testWidgets('发票：有疑问 → 通知批发商', (tester) async {
    final r = await pumpProcure(tester, role: 'finance');
    await goTo(tester, 'invoices');
    await tapKey(tester, 'open-inv-KP-10702');
    await tapKey(tester, 'inv-dispute');
    await tester.enterText(find.byKey(const Key('dialog-field')), '只收到 3 箱');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('disputeSupplierInvoice'));
    expect(find.text('有疑问'), findsWidgets);
    expect(find.textContaining('只收到 3 箱', findRichText: true), findsWidgets);
  });

  testWidgets('月结单：finance 记录付款 → 等批发商确认', (tester) async {
    final r = await pumpProcure(tester, role: 'finance');
    await goTo(tester, 'statements');
    expect(find.text('IBG 2612-0188'), findsOneWidget);
    expect(find.text('等批发商确认'), findsOneWidget);
    await tapKey(tester, 'open-$_statementNo');
    expect(find.text('KP-10611'), findsOneWidget);
    await tapKey(tester, 'stmt-record-payment');
    await tester.enterText(find.byKey(const Key('pay-amount')), 'abc');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, isNot(contains('recordSupplierPayment')));
    await tester.enterText(find.byKey(const Key('pay-amount')), '60.00');
    await tester.enterText(find.byKey(const Key('pay-reference')), 'IBG 2612-0200');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('recordSupplierPayment'));
    expect(find.text('IBG 2612-0200'), findsOneWidget);
    expect(find.text('RM260.00'), findsWidgets, reason: '批发商还没确认：还欠的不变');
  });

  testWidgets('供应商和记账：现在的条件、等回复的申请；申请记账、取消记账', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'suppliers');
    expect(find.text('赊账 30 天'), findsOneWidget);
    expect(find.text('RM20,000.00'), findsOneWidget);
    expect(find.textContaining('等回复：45 天'), findsOneWidget);
    await tapKey(tester, 'credit-request-Demo Pemborong C: Skudai Plastik');
    await tapKey(tester, 'credit-days-30');
    await tester.enterText(find.byKey(const Key('credit-limit')), '5000');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('requestCreditTerms'));
    expect(find.textContaining('等回复：30 天，额度 RM5,000.00'), findsOneWidget);
    await tapKey(tester, 'credit-revoke-示范批发 A：新山包装行');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('revokeCreditTerms'));
    expect(find.text('已取消记账'), findsOneWidget);
  });

  testWidgets('requester：可以收货，看不到发票、月结单、记账', (tester) async {
    await pumpProcure(tester, role: 'requester');
    expect(find.byKey(const Key('nav-receiving')), findsOneWidget);
    expect(find.byKey(const Key('nav-invoices')), findsNothing);
    expect(find.byKey(const Key('nav-statements')), findsNothing);
    expect(find.byKey(const Key('nav-suppliers')), findsNothing);
    expect(find.byKey(const Key('tile-invoices')), findsNothing);
    await goTo(tester, 'receiving');
    expect(find.byKey(Key('receive-${po('acknowledged')}')), findsOneWidget);
    // 申请人不能「剩下的不要了」、不能作废收货单
    await goTo(tester, 'purchase-orders');
    await tapKey(tester, 'open-${po('partially_received')}');
    expect(find.byKey(const Key('po-receive')), findsOneWidget);
    expect(find.byKey(const Key('po-close-short')), findsNothing);
    expect(find.textContaining('作废'), findsNothing);
  });
}
