// 第八步第 2 期：申请单、审批（含审批助手）、采购单、审批规则、预算。示范模式（本机数据库导出的真实样本），
// 电脑（1280）和手机（400）宽度都不能 overflow。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_procure/app/router.dart';

import 'harness.dart';

final _details = (jsonDecode(
  File('../../packages/core/test/fixtures/procure_requisition_details.json').readAsStringSync(),
) as List).cast<Map<String, dynamic>>();

/// 样本里某一张申请单的编号（编号带导出的年月，所以照标题找）
String pr(String title) => _details.firstWhere((d) => d['title'] == title)['pr_no'] as String;

/// 平常的申请单（不是询价中标）发出、批发商还没确认的那张采购单的编号
String _manualIssuedPo() {
  for (final d in _details.where((d) => d['source'] == 'manual')) {
    for (final p in (d['purchase_orders'] as List).cast<Map<String, dynamic>>()) {
      if (p['status'] == 'issued') return p['po_no'] as String;
    }
  }
  throw StateError('no issued PO in the sample');
}

void main() {
  test('详情页的网址也可以直接开（重新整理、别人给的连结）', () {
    expect(safeReturnTarget('/requisitions/6e1c6a29-5909-4e53-9b2d-aae260c7c3b1'), startsWith('/requisitions/'));
    expect(safeReturnTarget('/purchase-orders/abc-1'), '/purchase-orders/abc-1');
    expect(safeReturnTarget('/approvals'), '/approvals');
    expect(safeReturnTarget('/requisitions/a/b'), '/home');
    expect(safeReturnTarget('/requisitions/..%2Fx'), '/home');
  });

  for (final size in [desktop, phone]) {
    final w = size.width.toInt();
    testWidgets('新的页面都打得开、不 overflow（$w 宽）', (tester) async {
      await pumpProcure(tester, size: size);
      for (final page in ['approvals', 'requisitions', 'purchase-orders', 'budgets', 'rules']) {
        await goTo(tester, page);
        expect(tester.takeException(), isNull, reason: page);
      }
      expect(find.text('小额自动批准（RM200 以下）'), findsOneWidget);
      // 每一张申请单的详情（草稿、等审批、退回、已下单……）
      for (final d in _details) {
        await goTo(tester, 'requisitions');
        await tapKey(tester, 'open-${d['pr_no']}');
        expect(find.textContaining('${d['pr_no']}'), findsWidgets);
        expect(tester.takeException(), isNull, reason: '${d['title']}');
      }
      await goTo(tester, 'purchase-orders');
      await tester.tap(find.textContaining('PO').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('po-total')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('审批：待我审批 → 一张单 + 审批助手 → 批准 → 采购单发出（$w 宽）', (tester) async {
      final r = await pumpProcure(tester, size: size);
      await goTo(tester, 'approvals');
      expect(find.text('22 安士杯补货'), findsOneWidget);
      expect(find.text('圣诞晚宴用的杯和饭盒'), findsOneWidget);
      expect(find.textContaining('1 个要留意'), findsOneWidget);
      await tapKey(tester, 'open-${pr('22 安士杯补货')}');
      expect(find.byKey(const Key('insights-panel')), findsOneWidget);
      expect(find.text('可能拆单'), findsWidgets);
      expect(find.textContaining('超过审批限额 RM5,000.00'), findsOneWidget);
      expect(find.text('AI 建议：再看一下'), findsOneWidget);
      expect(find.text('只是建议，最后由你决定'), findsOneWidget);
      // 退回要写原因
      await tapKey(tester, 'req-return');
      await tester.tap(find.byKey(const Key('dialog-ok')));
      await tester.pumpAndSettle();
      expect(find.text('请写原因'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      // 批准（有 high 警告先提醒）
      await tapKey(tester, 'req-approve');
      expect(find.textContaining('请先看过审批助手'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dialog-ok')));
      await tester.pumpAndSettle();
      expect(r.api.calls, contains('approveRequisition 1'));
      expect(find.text('已下单'), findsWidgets);
      expect(find.byKey(const Key('req-approve')), findsNothing);
      expect(find.textContaining('PO'), findsWidgets, reason: '自动发了采购单');
      await goTo(tester, 'approvals');
      expect(find.text('22 安士杯补货'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('两层审批：批了第 1 层 → 等财务；不批要写原因', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'approvals');
    await tapKey(tester, 'open-${pr('圣诞晚宴用的杯和饭盒')}');
    expect(find.text('超预算'), findsWidgets);
    expect(find.text('别家更便宜'), findsWidgets);
    expect(find.byKey(const Key('insights-budget')), findsOneWidget);
    await tapKey(tester, 'req-approve');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 2 / 2 层'), findsOneWidget);
    expect(find.byKey(const Key('req-approve')), findsNothing, reason: '同一个人只能批一层');
    // 另一张：不批
    await goTo(tester, 'approvals');
    await tapKey(tester, 'open-${pr('22 安士杯补货')}');
    await tapKey(tester, 'req-reject');
    await tester.enterText(find.byKey(const Key('dialog-field')), '请合成一张');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('rejectRequisition 请合成一张'));
    expect(find.text('不批：请合成一张'), findsOneWidget);
  });

  testWidgets('财务：第 2 层轮到他；看得到预算，不能改审批规则', (tester) async {
    await pumpProcure(tester, role: 'finance');
    await goTo(tester, 'approvals');
    expect(find.text('圣诞旺季备货'), findsOneWidget);
    expect(find.text('22 安士杯补货'), findsNothing);
    expect(find.byKey(const Key('nav-rules')), findsNothing);
    await goTo(tester, 'budgets');
    expect(find.byKey(const Key('budget-add')), findsOneWidget);
  });

  testWidgets('申请人：比价页「加入申请单」→ 草稿改数量 → 送出；退回的可以再送', (tester) async {
    final r = await pumpProcure(tester, role: 'requester');
    expect(find.byKey(const Key('nav-approvals')), findsNothing, reason: '申请人不批单');
    await goTo(tester, 'requisitions');
    expect(find.text('中央厨房 12 月补货'), findsNothing, reason: '别人的草稿看不到');
    expect(find.text('打包饭盒'), findsOneWidget);
    await goTo(tester, 'browse');
    final add = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('add-'),
    );
    expect(add, findsWidgets);
    await tester.ensureVisible(add.first);
    await tester.tap(add.first);
    await tester.pumpAndSettle();
    expect(r.api.calls.any((c) => c.startsWith('addToRequisition')), isTrue);
    expect(find.textContaining('已加入申请单'), findsOneWidget);
    await tester.tap(find.text('看申请单'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('req-submit')), findsOneWidget);
    await tapKey(tester, 'line-plus-1');
    expect(r.api.calls, contains('saveRequisitionLines 1'));
    await tapKey(tester, 'req-add-free');
    await tester.enterText(find.byKey(const Key('free-desc')), '不锈钢汤桶 40L');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('不锈钢汤桶 40L'), findsOneWidget);
    expect(find.textContaining('1 行没有价钱'), findsOneWidget);
    await scrollTop(tester);
    if (tester.widget<FilledButton>(find.byKey(const Key('req-submit'))).onPressed != null) {
      await tapKey(tester, 'req-submit');
      expect(r.api.calls.any((c) => c.startsWith('submitRequisition')), isTrue);
      expect(find.byKey(const Key('req-submit')), findsNothing);
    }
    // 退回的那张：看得到原因，可以改
    await goTo(tester, 'requisitions');
    await tapKey(tester, 'open-${pr('打包饭盒')}');
    expect(find.byKey(const Key('return-note')), findsOneWidget);
    expect(find.byKey(const Key('req-submit')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('新申请单：选分店 → 空的草稿；取消', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'requisitions');
    await tapKey(tester, 'req-new');
    await tester.enterText(find.byKey(const Key('new-req-title')), '清洁用品');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('createRequisition'));
    expect(find.textContaining('清洁用品'), findsWidgets);
    expect(find.text('还没有东西'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('req-submit'))).onPressed, isNull);
    await tapKey(tester, 'req-cancel');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('已取消'), findsWidgets);
  });

  testWidgets('采购单：取消 → 申请单可以再发', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'purchase-orders');
    await tapKey(tester, 'po-filter-issued');
    // 第 4 期的样本多了一张询价中标的采购单（排在最前面；取消后不能照原价重发）：这里要开平常申请单的那一张
    await tapKey(tester, 'open-${_manualIssuedPo()}');
    await tapKey(tester, 'po-cancel');
    await tester.enterText(find.byKey(const Key('dialog-field')), '改跟别家买');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('cancelPurchaseOrder'));
    expect(find.text('已取消'), findsWidgets);
    await tapKey(tester, 'po-open-req');
    expect(find.byKey(const Key('req-issue')), findsOneWidget);
    await tapKey(tester, 'req-issue');
    expect(r.api.calls, contains('issuePurchaseOrders'));
    expect(find.textContaining('发出 1 张采购单'), findsOneWidget);
  });

  testWidgets('审批规则：加一条；预算：加一个、改、删', (tester) async {
    final r = await pumpProcure(tester);
    await goTo(tester, 'rules');
    await tapKey(tester, 'rule-add');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('请填规则名字'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('rule-name')), '清洁用品');
    await tester.enterText(find.byKey(const Key('rule-max')), '300');
    await tapKey(tester, 'rule-add-step');
    await tapKey(tester, 'dialog-ok');
    expect(r.api.calls, contains('setApprovalRules 5'));
    expect(find.text('清洁用品'), findsOneWidget);
    expect(find.text('RM300.00 以下'), findsOneWidget);
    await tapKey(tester, 'rule-delete-0');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('小额自动批准（RM200 以下）'), findsNothing);

    await goTo(tester, 'budgets');
    expect(find.text('Grand Hotel 宴会厅 · 全部分类'), findsOneWidget);
    await tapKey(tester, 'budget-add');
    await tester.enterText(find.byKey(const Key('budget-amount')), '12000');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('setCompanyBudgets 4'));
    expect(find.text('全部分店 · 全部分类'), findsOneWidget);
    expect(find.text('RM12,000.00'), findsWidgets);
    await tapKey(tester, 'budget-delete-0');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(r.api.calls, contains('setCompanyBudgets 3'));
  });

  testWidgets('收件箱：申请单的通知 → 打开那张单；英文、马来文也排得下', (tester) async {
    await pumpProcure(tester, locale: 'ms', size: phone);
    await goTo(tester, 'inbox');
    // 第 3 期的样本：最新的几条是发票、月结单的通知，申请单的在下面一点
    await tester.scrollUntilVisible(
      find.textContaining('menunggu kelulusan anda').first,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('menunggu kelulusan anda'), findsWidgets);
    // 第 4 期的样本多了询价的通知，这一条在更下面：先滚到整条都看得到再按
    await tester.ensureVisible(find.textContaining('menunggu kelulusan anda').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('menunggu kelulusan anda').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('insights-panel')), findsOneWidget);
    expect(find.text('Pembantu kelulusan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
