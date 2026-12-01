// 第八步第 2 期：申请单、审批、审批助手、采购单（本机数据库真实返回的 JSON：apps/procure_web/tool/export_fixtures.sh）、
// 送出去的请求、示范模式共用的那一份规则（DemoRequisitionStore）
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';
import 'package:test/test.dart';
import 'package:wholesale_core/demo.dart';
import 'package:wholesale_core/wholesale_core.dart';

Object? fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

SupabaseClient mockClient(List<(String, Object?)> sent, Object? Function(String path) reply, {int status = 200}) =>
    SupabaseClient(
      'http://sb.test',
      'test-key',
      httpClient: MockClient((req) async {
        sent.add((req.url.path, req.body.isEmpty ? null : jsonDecode(req.body)));
        return http.Response(
          jsonEncode(reply(req.url.path)),
          status,
          headers: {'content-type': 'application/json'},
          request: req,
        );
      }),
    );

List<Requisition> details() => asJsonList(fixture('procure_requisition_details')).map(Requisition.fromJson).toList();

Requisition byTitle(String title) => details().firstWhere((r) => r.summary.title == title);

DemoRequisitionStore store({Set<String> roles = const {'admin', 'approver', 'finance', 'requester'}, String? userId}) {
  final me = asJson(asJson(fixture('procure_my_context'))['profile']);
  final ctx = asJson(fixture('procure_context'));
  return DemoRequisitionStore(
    details: asJsonList(fixture('procure_requisition_details')),
    purchaseOrders: asJsonList(fixture('procure_purchase_order_details')),
    offers: asJsonList(fixture('procure_offers')),
    rules: asJsonList(asJson(fixture('procure_rules'))['rules']),
    now: () => DateTime.utc(2026, 12, 2, 3),
    userId: userId ?? me['id'] as String,
    userName: me['full_name'] as String,
    roles: () => roles,
    companyId: asJson(ctx['company'])['id'] as String,
    companyName: 'Grand Hotel Johor Bahru',
  );
}

void main() {
  test('申请单列表、待我审批', () {
    final list = asJsonList(fixture('procure_requisitions')).map(RequisitionSummary.fromJson).toList();
    // 第 4 期的样本多了一张询价的中标申请单（source = rfq_award）
    expect(list, hasLength(11));
    expect(list.where((r) => r.source == 'rfq_award'), hasLength(1));
    // 第 3 期的样本多了两张已经发采购单的；草稿不再是最新的那一张
    final draft = list.firstWhere((r) => r.status == RequisitionStatus.draft);
    expect(draft.totalSen, greaterThan(0), reason: '草稿的总额是现在的报价');
    expect(list.map((r) => r.status).toSet(), {
      RequisitionStatus.draft,
      RequisitionStatus.pendingApproval,
      RequisitionStatus.returned,
      RequisitionStatus.ordered,
      RequisitionStatus.closed,
    });
    expect(list.every((r) => RegExp(r'^PR\d{4}-\d{5}$').hasMatch(r.prNo) && r.cursor != null), isTrue);
    final split = list.firstWhere((r) => r.title == '22 安士杯补货');
    expect(
      (split.highFlagCount, split.totalSen, split.requesterName, split.shopName),
      (1, 196000, 'Aisyah', 'Grand Hotel 宴会厅'),
    );
    final mine = asJsonList(fixture('procure_approvals')).map(RequisitionSummary.fromJson).toList();
    expect(mine.map((r) => r.title), ['圣诞晚宴用的杯和饭盒', '22 安士杯补货'], reason: '先送出的在前面');
    expect(mine.first.companyName, 'Grand Hotel Johor Bahru');
  });

  test('一张等审批的单：行、两层审批、警告（超预算、更便宜）、AI 说明、能按的按钮', () {
    final r = byTitle('圣诞晚宴用的杯和饭盒');
    expect(r.status, RequisitionStatus.pendingApproval);
    expect(r.totalSen, 411000);
    expect(r.ruleName, '超预算：财务也要批');
    expect(r.lines.map((l) => (l.kind, l.qty, l.unitPriceSen, l.costCenter)), [
      (RequisitionLineKind.catalog, 30, 8500, 'CC-200'),
      (RequisitionLineKind.catalog, 20, 7800, 'CC-200'),
    ]);
    expect(r.approvals.map((a) => (a.stepNo, a.approverRole, a.decision, a.isCurrent)), [
      (1, CompanyRole.approver, ApprovalDecision.pending, true),
      (2, CompanyRole.finance, ApprovalDecision.pending, false),
    ]);
    expect(r.currentStep?.stepNo, 1);
    final i = r.insights!;
    expect(i.flags.map((f) => (f.code, f.severity, f.lineNo)), [
      (InsightCode.overBudget, FlagSeverity.medium, null),
      (InsightCode.cheaperOfferAvailable, FlagSeverity.low, 2),
    ]);
    expect((i.budget!.amountSen, i.budget!.afterSen, i.ruleSteps, i.hasHigh), (400000, -17600, 2, false));
    final cheaper = i.flags.last;
    expect(cheaper.perPieceSen('best_millisen'), 24);
    expect(cheaper.perPieceSen('chosen_millisen'), 26);
    expect(cheaper.text('best_wholesaler_name'), contains('Skudai Plastik'));
    expect(r.aiBrief!.recommendation, AiRecommendation.review);
    expect(r.aiBrief!.points.map((p) => p.code), [InsightCode.overBudget, InsightCode.cheaperOfferAvailable]);
    expect(r.aiBrief!.summary.ms, contains('RM 4,110.00'));
    expect(
      (r.actions.canApprove, r.actions.canReturn, r.actions.canReject, r.actions.canEdit),
      (true, true, true, false),
    );
  });

  test('拆单的警告：另外那几张和加起来的总额', () {
    final r = byTitle('22 安士杯补货');
    final f = r.insights!.flags.single;
    expect((f.code, f.severity), (InsightCode.splitSuspected, FlagSeverity.high));
    expect(f.related.single.totalSen, 411000);
    expect((f.sen('combined_total_sen'), f.sen('limit_sen')), (607000, 500000));
    expect(r.insights!.hasHigh, isTrue);
  });

  test('草稿：现在的报价（有一家不到最低消费、一行没上架的货算估价）', () {
    final r = byTitle('中央厨房 12 月补货');
    expect(r.isEditable, isTrue);
    final q = r.quote!;
    expect((q.canSubmit, q.lineCount, q.freeTextCount, q.unpricedCount, q.estimateTotalSen), (false, 3, 1, 0, 36000));
    expect(q.catalog.groups.map((g) => g.problem), contains(CartProblem.belowMinOrder));
    expect(r.totalSen, q.totalSen);
    expect(r.lines.last.kind, RequisitionLineKind.freeText);
    expect(r.lines.last.toDraft().toJson(), {
      'kind': 'free_text',
      'description': '不锈钢保温汤桶 40L',
      'qty': 2,
      'unit': 'piece',
      'pack_qty': 1,
      'unit_price_sen': 18000,
    });
    expect(r.lines.first.toDraft(qty: 3).toJson(), {
      'kind': 'catalog',
      'product_id': r.lines.first.productId,
      'qty': 3,
    });
    expect((r.actions.canEdit, r.actions.canSubmit, r.actions.canApprove), (true, true, false));
  });

  test('退回的、自动批准的、已经批了第 1 层的', () {
    final returned = byTitle('打包饭盒');
    expect(returned.status, RequisitionStatus.returned);
    expect(returned.lastDecisionNote, contains('Skudai Plastik'));
    expect(returned.approvals, isEmpty);
    final auto = byTitle('纸巾');
    expect(
      (auto.status, auto.approvals.single.isAuto, auto.approvals.single.comment),
      (RequisitionStatus.ordered, true, 'AUTO_APPROVED'),
    );
    // 第 3 期的样本：这张采购单已经收完货了（发票等 finance 批）
    expect(auto.purchaseOrders.single.status, PoStatus.received);
    expect(auto.lines.single.poNo, auto.purchaseOrders.single.poNo);
    final big = byTitle('圣诞旺季备货');
    expect(big.approvals.map((a) => a.decision), [ApprovalDecision.approved, ApprovalDecision.pending]);
    expect(big.approvals.first.decidedByName, '林美玲');
    expect(big.actions.canApprove, isFalse, reason: '同一个人只能批一层');
    expect(big.events.map((e) => e.action), containsAll(['create', 'submit', 'approve']));
  });

  test('采购单：列表、详情、批发商那边订单上的采购单号', () {
    final list = asJsonList(fixture('procure_purchase_orders')).map(PurchaseOrderSummary.fromJson).toList();
    expect(list.map((p) => (p.status, p.orderStatus)), [
      // 第 4 期：询价中标（一次性手套）发出来的采购单排在最前面
      (PoStatus.issued, OrderStatus.pending),
      (PoStatus.issued, OrderStatus.pending),
      (PoStatus.acknowledged, OrderStatus.delivering),
      (PoStatus.partiallyReceived, OrderStatus.delivering),
      (PoStatus.received, OrderStatus.delivered),
      (PoStatus.closed, OrderStatus.delivered),
    ]);
    // 最新的一张是询价中标的那张（价钱照报价）；下一张才是平常申请单的
    final all = asJsonList(fixture('procure_purchase_order_details')).map(PurchaseOrder.fromJson).toList();
    expect((all.first.lines.single.qty, all.first.lines.single.unitPriceSen, all.first.summary.totalSen), (30, 560, 16800));
    final po = all[1];
    expect(po.summary.poNo, startsWith('PO'));
    expect(po.companyName, 'Grand Hotel Johor Bahru');
    expect(po.issuedByName, isNull, reason: '自动批准后系统发的');
    // 最新的一张：中央厨房的纸巾（刚发出，批发商还没确认：可以取消，还不能收货）
    expect(po.lines.single.qty, 30);
    expect((po.lines.single.acceptedQty, po.lines.single.remainingQty), (0, 30));
    expect((po.summary.totalSen, po.summary.creditDays, po.canCancel, po.canReceive), (7400, 0, true, false));
    expect(po.site?.name, 'Grand Hotel 中央厨房');

    final order = OrderDetail.fromJson(asJson(fixture('procure_po_order')));
    expect(order.purchaseOrder?.poNo, po.summary.poNo);
    expect(order.purchaseOrder?.companyName, 'Grand Hotel Johor Bahru');
    expect(order.source, 'procurement');
    final rows = asJsonList(fixture('procure_po_seller_orders')).map(SellerOrderSummary.fromJson).toList();
    expect(rows.first.purchaseOrder?.poNo, po.summary.poNo);
    // 小店的订单没有采购单
    expect(OrderDetail.fromJson(asJson(fixture('order_detail'))).purchaseOrder, isNull);
    expect(
      asJsonList(fixture('seller_orders')).map(SellerOrderSummary.fromJson).every((o) => o.purchaseOrder == null),
      isTrue,
    );
    expect(orderSourceFrom('procurement'), OrderSource.procurement);
  });

  test('审批规则、预算', () {
    final d = ApprovalRulesData.fromJson(asJson(fixture('procure_rules')));
    expect((d.multiTier, d.budgets), (true, true));
    expect(d.rules.map((r) => (r.name, r.autoApprove, r.overBudgetOnly, r.maxTotalSen, r.steps.length)), [
      ('小额自动批准（RM200 以下）', true, false, 20000, 0),
      ('超预算：财务也要批', false, true, null, 2),
      ('RM5,000 以下', false, false, 500000, 1),
      ('大额（RM5,000 以上）', false, false, null, 2),
    ]);
    expect(d.categories.map((c) => c.name.zh), contains('杯子'));
    expect(d.rules[1].toJson()['steps'], [
      {'approver_role': 'approver'},
      {'approver_role': 'finance'},
    ]);
    expect(d.rules.first.toJson()['steps'], isEmpty);
    final b = BudgetStatus.fromJson(asJson(fixture('procure_budgets')));
    expect(b.budgets, hasLength(3));
    final bq = b.budgets.firstWhere((x) => x.shopName == 'Grand Hotel 宴会厅');
    expect((bq.amountSen, bq.committedSen, bq.receivedSen, bq.remainingSen), (400000, 17800, 36600, 345600));
    expect(b.budgets.first.categoryName?.zh, '杯子');
    expect(BudgetLine(shopId: 's1', amountSen: 500).toJson(), {'shop_id': 's1', 'amount_sen': 500});
    final ctx = CompanyContext.fromJson(asJson(fixture('procure_context')));
    expect((ctx.pendingApprovals, ctx.myOpenRequisitions, ctx.openPurchaseOrders), (2, 1, 3), reason: '第 4 期多一张询价中标的采购单');
    expect(ctx.canRequest && ctx.canApprove && ctx.hasFeature(CompanyFeature.budgets), isTrue);
  });

  test('送出去的参数', () async {
    final sent = <(String, Object?)>[];
    final one = asJsonList(fixture('procure_requisition_details')).first;
    final api = WholesaleApi(
      mockClient(sent, (path) {
        if (path.endsWith('create_requisition') || path.endsWith('add_to_requisition')) return 'req-1';
        if (path.endsWith('list_requisitions')) return fixture('procure_requisitions');
        if (path.endsWith('list_my_approvals')) return fixture('procure_approvals');
        if (path.endsWith('submit_requisition')) return {'id': 'req-1', 'status': 'pending_approval', 'steps': 2};
        if (path.endsWith('issue_purchase_orders')) {
          return {
            'status': 'pending_approval',
            'blocked': 'REAPPROVAL_REQUIRED',
            'purchase_orders': <Object>[],
            'skipped': [
              {'wholesaler_name': 'W3', 'reason': 'OUT_OF_STOCK'},
            ],
          };
        }
        if (path.endsWith('list_purchase_orders')) return fixture('procure_purchase_orders');
        if (path.contains('purchase_order')) return asJsonList(fixture('procure_purchase_order_details')).first;
        if (path.endsWith('get_budget_status')) return fixture('procure_budgets');
        return one;
      }),
    );
    expect(await api.createRequisition('s1', title: ' 补货 ', neededBy: DateTime(2026, 12, 5)), 'req-1');
    expect(sent.last.$1, '/rest/v1/rpc/create_requisition');
    expect(sent.last.$2, {'p_shop_id': 's1', 'p_title': '补货', 'p_needed_by': '2026-12-05', 'p_note': null});
    await api.saveRequisitionLines('req-1', [
      const NewRequisitionLine.catalog('p1', 2),
      const NewRequisitionLine(kind: RequisitionLineKind.freeText, description: ' 汤桶 ', qty: 1),
    ], header: RequisitionApi.requisitionHeader(title: '补货', neededBy: DateTime(2026, 12, 5)));
    expect(sent.last.$2, {
      'p_requisition_id': 'req-1',
      'p_lines': [
        {'kind': 'catalog', 'product_id': 'p1', 'qty': 2},
        {'kind': 'free_text', 'description': '汤桶', 'qty': 1},
      ],
      'p_header': {'title': '补货', 'needed_by': '2026-12-05', 'note': ''},
    });
    expect(await api.addToRequisition('s1', 'p1', 3), 'req-1');
    expect(sent.last.$2, {'p_shop_id': 's1', 'p_product_id': 'p1', 'p_qty': 3});
    await api.listRequisitions(
      'co-1',
      statuses: {RequisitionStatus.pendingApproval, RequisitionStatus.partiallyOrdered},
      mine: true,
      after: 'c1',
    );
    expect(sent.last.$2, {
      'p_company_id': 'co-1',
      'p_statuses': ['pending_approval', 'partially_ordered'],
      'p_shop_id': null,
      'p_mine': true,
      'p_limit': 50,
      'p_after': 'c1',
    });
    expect(await api.listMyApprovals(), hasLength(2));
    expect(sent.last.$2, {'p_company_id': null, 'p_limit': 50});
    final s = await api.submitRequisition('req-1', expectedTotalSen: 411000);
    expect((s.status, s.steps), (RequisitionStatus.pendingApproval, 2));
    expect(sent.last.$2, {'p_requisition_id': 'req-1', 'p_expected_total_sen': 411000});
    await api.approveRequisition('req-1', 1, comment: ' ');
    expect(sent.last.$1, '/rest/v1/rpc/approve_requisition');
    expect(sent.last.$2, {'p_requisition_id': 'req-1', 'p_step_no': 1, 'p_comment': null});
    await api.returnRequisition('req-1', 2, '太多');
    expect(sent.last.$1, '/rest/v1/rpc/return_requisition');
    expect(sent.last.$2, {'p_requisition_id': 'req-1', 'p_step_no': 2, 'p_reason': '太多'});
    await api.rejectRequisition('req-1', 1, '不买');
    expect(sent.last.$1, '/rest/v1/rpc/reject_requisition');
    await api.cancelRequisition('req-1');
    expect(sent.last.$2, {'p_requisition_id': 'req-1', 'p_reason': null});
    final issued = await api.issuePurchaseOrders('req-1');
    expect((issued.blocked, issued.skipped.single.reason), ('REAPPROVAL_REQUIRED', 'OUT_OF_STOCK'));
    await api.listPurchaseOrders('co-1', statuses: {PoStatus.partiallyReceived});
    expect((sent.last.$2! as Map)['p_statuses'], ['partially_received']);
    await api.cancelPurchaseOrder('po-1', reason: '改跟别家买');
    expect(sent.last.$2, {'p_po_id': 'po-1', 'p_reason': '改跟别家买'});
    await api.getBudgetStatus('co-1', month: DateTime(2026, 12, 1));
    expect(sent.last.$2, {'p_company_id': 'co-1', 'p_period_month': '2026-12-01', 'p_shop_id': null});

    final procure = ProcureApi(
      mockClient(sent, (path) => fixture(path.contains('rules') ? 'procure_rules' : 'procure_budgets')),
    );
    await procure.setApprovalRules('co-1', [
      const ApprovalRule(
        name: ' 小额 ',
        priority: 1,
        maxTotalSen: 20000,
        autoApprove: true,
        steps: [ApprovalRuleStep(approverRole: CompanyRole.approver)],
      ),
      const ApprovalRule(
        name: '指定',
        priority: 2,
        shopIds: ['s1'],
        steps: [ApprovalRuleStep(approverUserId: 'u9')],
      ),
    ]);
    expect((sent.last.$2! as Map)['p_rules'], [
      {
        'name': '小额',
        'priority': 1,
        'is_active': true,
        'max_total_sen': 20000,
        'category_ids': <String>[],
        'shop_ids': <String>[],
        'over_budget_only': false,
        'auto_approve': true,
        'steps': <Object>[],
      },
      {
        'name': '指定',
        'priority': 2,
        'is_active': true,
        'category_ids': <String>[],
        'shop_ids': ['s1'],
        'over_budget_only': false,
        'auto_approve': false,
        'steps': [
          {'approver_user_id': 'u9'},
        ],
      },
    ]);
    await procure.setCompanyBudgets('co-1', DateTime(2026, 12, 1), [const BudgetLine(categoryId: 'c1', amountSen: 9)]);
    expect(sent.last.$2, {
      'p_company_id': 'co-1',
      'p_period_month': '2026-12-01',
      'p_budgets': [
        {'category_id': 'c1', 'amount_sen': 9},
      ],
    });
  });

  test('AI 说明（procurement-insights）：有说明 / 没有警告 / 还在写；用量满了、没设定', () async {
    final sent = <(String, Object?)>[];
    final ai = asJson(
      asJsonList(fixture('procure_requisition_details')).firstWhere((d) => d['ai_summary'] != null),
    )['ai_summary'];
    Object? reply = {'status': 'ready', 'summary': ai, 'cached': true};
    final api = WholesaleApi(mockClient(sent, (_) => reply));
    final ready = await api.requestApproverBrief('req-1', force: true);
    expect((ready.state, ready.cached, sent.last.$1), (AiBriefState.ready, true, '/functions/v1/procurement-insights'));
    expect(ready.brief!.points, isNotEmpty);
    expect(sent.last.$2, {'task': 'requisition', 'requisition_id': 'req-1', 'force': true});
    reply = {'status': 'none', 'summary': null};
    expect((await api.requestApproverBrief('req-1')).state, AiBriefState.none);
    expect(sent.last.$2, {'task': 'requisition', 'requisition_id': 'req-1'});
    reply = {'status': 'pending'};
    expect((await api.requestApproverBrief('req-1')).state, AiBriefState.pending);

    final busy = WholesaleApi(mockClient(sent, (_) => {'error': 'TOO_MANY_AI_RUNS', 'retry_after': 1200}, status: 429));
    await expectLater(
      busy.requestApproverBrief('req-1'),
      throwsA(isA<AppError>().having((e) => (e.code, e.detail), 'error', ('TOO_MANY_AI_RUNS', '1200'))),
    );
    final off = WholesaleApi(mockClient(sent, (_) => {'error': 'AI_NOT_CONFIGURED'}, status: 503));
    await expectLater(
      off.requestApproverBrief('req-1'),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'AI_NOT_CONFIGURED')),
    );
  });

  test('REQUISITION_HAS_PROBLEMS / PRICE_CHANGED 的 detail 是申请单的报价', () {
    final q = asJson(
      asJsonList(fixture('procure_requisition_details')).firstWhere((d) => d['status'] == 'draft'),
    )['quote'];
    final e = AppError('REQUISITION_HAS_PROBLEMS', detail: jsonEncode(q));
    expect(e.requisitionQuote!.canSubmit, isFalse);
    expect(const AppError('PRICE_CHANGED', detail: '{"groups": []}').requisitionQuote, isNull);
    expect(const AppError('NOT_ALLOWED').requisitionQuote, isNull);
  });

  group('示范模式的申请单（DemoRequisitionStore：规则照数据库函数简单做一份）', () {
    test('admin：批准 → 下一层；最后一层批准 → 每家一张采购单', () {
      final s = store();
      expect(s.pendingApprovals, 2);
      final split = Requisition.fromJson(s.getRequisition(byTitle('22 安士杯补货').id));
      expect(split.actions.canApprove, isTrue);
      expect(
        () => s.approve(split.id, 2, null),
        throwsA(isA<AppError>().having((e) => e.code, 'c', 'STEP_ALREADY_DECIDED')),
      );
      final done = Requisition.fromJson(s.approve(split.id, 1, '可以'));
      expect(
        (done.status, done.purchaseOrders.single.status, done.lines.single.status),
        (RequisitionStatus.ordered, PoStatus.issued, 'ordered'),
      );
      expect(done.events.map((e) => e.action).toList().sublist(done.events.length - 2), ['approve', 'issue_po']);
      expect(s.pendingApprovals, 1);
      // 两层的：批了第 1 层，第 2 层同一个人不能批
      final two = byTitle('圣诞晚宴用的杯和饭盒');
      final after = Requisition.fromJson(s.approve(two.id, 1, null));
      expect(
        (after.status, after.summary.currentStep, after.actions.canApprove),
        (RequisitionStatus.pendingApproval, 2, false),
      );
      expect(s.pendingApprovals, 0);
      // 采购单：取消 → 行回到 open，可以再发
      final po = PurchaseOrder.fromJson(s.cancelPurchaseOrder(done.purchaseOrders.single.id, '改跟别家买'));
      expect((po.summary.status, po.canCancel), (PoStatus.cancelled, false));
      final reopened = Requisition.fromJson(s.getRequisition(split.id));
      expect((reopened.status, reopened.actions.canIssue), (RequisitionStatus.approved, true));
      expect(IssueResult.fromJson(s.issue(split.id)).purchaseOrders, hasLength(1));
    });

    test('退回 / 不批要写原因；finance 批第 2 层；requester 只看到自己的', () {
      final s = store();
      final id = byTitle('22 安士杯补货').id;
      expect(() => s.returnForChanges(id, 1, ' '), throwsA(isA<AppError>().having((e) => e.code, 'c', 'INVALID_NOTE')));
      final back = Requisition.fromJson(s.returnForChanges(id, 1, '请合成一张'));
      expect((back.status, back.lastDecisionNote), (RequisitionStatus.returned, '请合成一张'));
      expect(back.approvals, isEmpty);
      final rejected = Requisition.fromJson(s.reject(byTitle('圣诞晚宴用的杯和饭盒').id, 1, '超预算'));
      expect(rejected.approvals.map((a) => a.decision), [ApprovalDecision.rejected, ApprovalDecision.skipped]);

      final fin = store(roles: {'finance'}, userId: 'finance-user');
      expect(fin.listMyApprovals().map((r) => r['title']), ['圣诞旺季备货'], reason: '第 2 层轮到 finance');
      final big = byTitle('圣诞旺季备货');
      expect(Requisition.fromJson(fin.approve(big.id, 2, null)).status, RequisitionStatus.ordered);

      final aisyah = details().firstWhere((r) => r.summary.requesterName == 'Aisyah').summary.requestedBy!;
      final req = store(roles: {'requester'}, userId: aisyah);
      expect(req.listRequisitions().every((r) => r['requested_by'] == aisyah), isTrue);
      expect(req.pendingApprovals, 0);
      final mine = Requisition.fromJson(req.getRequisition(byTitle('打包饭盒').id));
      expect((mine.actions.canEdit, mine.actions.canSubmit, mine.actions.canApprove), (true, true, false));
      expect(
        () => req.getRequisition(byTitle('中央厨房 12 月补货').id),
        throwsA(isA<AppError>().having((e) => e.code, 'c', 'NOT_ALLOWED')),
      );
    });

    test('加入申请单 → 改数量 → 送出（有问题送不出；小额自动批准）', () {
      final s = store();
      final offers = asJsonList(fixture('procure_offers')).map(Offer.fromJson).toList();
      final napkin = offers.firstWhere((o) => o.productName == 'Tisu Napkin 1 lapis');
      final id = s.addTo('site-x', '新分店', napkin.productId, 5);
      expect(s.addTo('site-x', '新分店', napkin.productId, 5), id, reason: '同一张草稿');
      var r = Requisition.fromJson(s.getRequisition(id));
      expect(
        (r.lines.single.qty, r.quote!.canSubmit, r.quote!.catalog.groups.single.problem),
        (10, false, CartProblem.belowMinOrder),
      );
      expect(
        () => s.submit(id, r.totalSen),
        throwsA(isA<AppError>().having((e) => e.requisitionQuote?.canSubmit, 'quote', false)),
      );
      r = Requisition.fromJson(s.saveLines(id, [r.lines.single.toDraft(qty: 20).toJson()], header: {'title': '纸巾补货'}));
      expect((r.summary.title, r.quote!.canSubmit, r.totalSen), ('纸巾补货', true, 20 * 220 + 800));
      expect(() => s.submit(id, 1), throwsA(isA<AppError>().having((e) => e.code, 'c', 'PRICE_CHANGED')));
      final out = SubmitResult.fromJson(s.submit(id, r.totalSen));
      expect(out.status, RequisitionStatus.ordered, reason: 'RM52 ≤ RM200：自动批准，系统马上发采购单');
      final po = Requisition.fromJson(s.getRequisition(id)).purchaseOrders.single;
      expect(PurchaseOrder.fromJson(s.getPurchaseOrder(po.id)).issuedByName, isNull);

      // 大过 RM200：等审批；自己不能批自己的
      final cup = offers.firstWhere((o) => o.productName == '16安士 PP杯 95口径');
      final id2 = s.addTo('site-x', '新分店', cup.productId, 3);
      final r2 = Requisition.fromJson(s.getRequisition(id2));
      expect(SubmitResult.fromJson(s.submit(id2, r2.totalSen)).status, RequisitionStatus.pendingApproval);
      expect(() => s.approve(id2, 1, null), throwsA(isA<AppError>().having((e) => e.code, 'c', 'CANNOT_APPROVE_OWN')));
      expect(Requisition.fromJson(s.cancel(id2, null)).status, RequisitionStatus.cancelled);
    });

    test('AI 说明：样本里有的直接回；新送出的没有警告；其他：示范没有接 AI', () {
      final s = store();
      expect(AiBriefResult.fromJson(s.brief(byTitle('22 安士杯补货').id)).state, AiBriefState.ready);
      expect(
        () => s.brief(byTitle('圣诞旺季备货').id),
        throwsA(isA<AppError>().having((e) => e.code, 'c', 'AI_NOT_CONFIGURED')),
      );
      expect(AiBriefResult.fromJson(s.brief(byTitle('中央厨房 12 月补货').id)).state, AiBriefState.none);
    });
  });
}
