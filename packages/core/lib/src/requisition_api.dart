part of 'api.dart';

/// 申请单、审批、采购单的服务器调用（第八步第 2 期）。手机 App（公司员工）和公司采购网页都用，所以放在 [WholesaleApi] 上。
/// 函数在 supabase/migrations/20261203000100_requisitions.sql，里面再检查角色和分店权限。
/// 审批规则、改预算只有网页用，在 [ProcureApi]。
mixin RequisitionApi {
  SupabaseClient get client;
  Future<T> _call<T>(Future<T> Function() run);
  Future<Json> _rpcJson(String fn, [Map<String, dynamic>? params]);
  Future<List<Json>> _rpcList(String fn, [Map<String, dynamic>? params]);

  static String? _d(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String? _s(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  // ---------------- 申请单 ----------------

  /// 开一张草稿。回传申请单 id
  Future<String> createRequisition(String shopId, {String? title, DateTime? neededBy, String? note}) => _call(
    () async => (await client.rpc<dynamic>(
      'create_requisition',
      params: {'p_shop_id': shopId, 'p_title': _s(title), 'p_needed_by': _d(neededBy), 'p_note': _s(note)},
    )) as String,
  );

  /// 行整份取代；[header] 有给就一起改标题、哪天要、备注（{'title', 'needed_by': 'YYYY-MM-DD', 'note'}）。
  /// 看不到价钱的批发商 → WHOLESALER_LOCKED
  Future<Requisition> saveRequisitionLines(
    String requisitionId,
    List<NewRequisitionLine> lines, {
    Json? header,
  }) async => Requisition.fromJson(
    await _rpcJson('save_requisition_lines', {
      'p_requisition_id': requisitionId,
      'p_lines': [for (final l in lines) l.toJson()],
      'p_header': header,
    }),
  );

  /// 表头的样子（给 [saveRequisitionLines] 的 header）
  static Json requisitionHeader({String? title, DateTime? neededBy, String? note}) => {
    'title': title?.trim() ?? '',
    'needed_by': _d(neededBy),
    'note': note?.trim() ?? '',
  };

  /// 浏览商品时「加入申请单」：加进这个分店我最近的草稿，没有就新建。回传申请单 id
  Future<String> addToRequisition(String shopId, String productId, int qty) => _call(
    () async => (await client.rpc<dynamic>(
      'add_to_requisition',
      params: {'p_shop_id': shopId, 'p_product_id': productId, 'p_qty': qty},
    )) as String,
  );

  Future<Requisition> getRequisition(String requisitionId) async =>
      Requisition.fromJson(await _rpcJson('get_requisition', {'p_requisition_id': requisitionId}));

  /// 新到旧。after = 上一页最后一张的 cursor
  Future<List<RequisitionSummary>> listRequisitions(
    String companyId, {
    Set<RequisitionStatus> statuses = const {},
    String? shopId,
    bool mine = false,
    int limit = 50,
    String? after,
  }) async => (await _rpcList('list_requisitions', {
    'p_company_id': companyId,
    'p_statuses': statuses.isEmpty ? null : statuses.map(requisitionStatusCode).toList(),
    'p_shop_id': shopId,
    'p_mine': mine,
    'p_limit': limit,
    'p_after': after,
  })).map(RequisitionSummary.fromJson).toList();

  /// 轮到我批的（companyId 空 = 我全部的公司）。先送出的在前面
  Future<List<RequisitionSummary>> listMyApprovals({String? companyId, int limit = 50}) async => (await _rpcList(
    'list_my_approvals',
    {'p_company_id': companyId, 'p_limit': limit},
  )).map(RequisitionSummary.fromJson).toList();

  /// 送出。expectedTotalSen = 画面上看到的总额；对不上 → PRICE_CHANGED，有问题 → REQUISITION_HAS_PROBLEMS
  /// （[AppError.requisitionQuote] 是最新的报价）；找不到能批的人 → NO_ELIGIBLE_APPROVER（detail = 第几层）
  Future<SubmitResult> submitRequisition(String requisitionId, {required int expectedTotalSen}) async =>
      SubmitResult.fromJson(
        await _rpcJson('submit_requisition', {
          'p_requisition_id': requisitionId,
          'p_expected_total_sen': expectedTotalSen,
        }),
      );

  /// 批准这一层。stepNo 一定要是画面上看到的那一层（别人先按了 → STEP_ALREADY_DECIDED）
  Future<Requisition> approveRequisition(String requisitionId, int stepNo, {String? comment}) async =>
      Requisition.fromJson(
        await _rpcJson('approve_requisition', {
          'p_requisition_id': requisitionId,
          'p_step_no': stepNo,
          'p_comment': _s(comment),
        }),
      );

  /// 退回修改（要写原因 → INVALID_NOTE）
  Future<Requisition> returnRequisition(String requisitionId, int stepNo, String reason) async => Requisition.fromJson(
    await _rpcJson('return_requisition', {'p_requisition_id': requisitionId, 'p_step_no': stepNo, 'p_reason': reason}),
  );

  /// 不批（要写原因）
  Future<Requisition> rejectRequisition(String requisitionId, int stepNo, String reason) async => Requisition.fromJson(
    await _rpcJson('reject_requisition', {'p_requisition_id': requisitionId, 'p_step_no': stepNo, 'p_reason': reason}),
  );

  Future<Requisition> cancelRequisition(String requisitionId, {String? reason}) async => Requisition.fromJson(
    await _rpcJson('cancel_requisition', {'p_requisition_id': requisitionId, 'p_reason': _s(reason)}),
  );

  /// 审批助手的 AI 说明（Edge Function procurement-insights）。同一份警告写过就回快取；force = 重新写。
  /// 用量满了 → TOO_MANY_AI_RUNS（[AppError.detail] = 要等几秒）；没设定 → AI_NOT_CONFIGURED；方案没有 → PLAN_FEATURE_REQUIRED
  Future<AiBriefResult> requestApproverBrief(String requisitionId, {bool force = false}) => _call(() async {
    final res = await client.functions.invoke(
      'procurement-insights',
      body: {'task': 'requisition', 'requisition_id': requisitionId, if (force) 'force': true},
    );
    return AiBriefResult.fromJson(asJson(res.data));
  });

  // ---------------- 采购单 ----------------

  /// admin 发采购单（公司关掉「批准后自动发」时，或上次有几家没发成）
  Future<IssueResult> issuePurchaseOrders(String requisitionId) async =>
      IssueResult.fromJson(await _rpcJson('issue_purchase_orders', {'p_requisition_id': requisitionId}));

  Future<PurchaseOrder> getPurchaseOrder(String poId) async =>
      PurchaseOrder.fromJson(await _rpcJson('get_purchase_order', {'p_po_id': poId}));

  Future<List<PurchaseOrderSummary>> listPurchaseOrders(
    String companyId, {
    Set<PoStatus> statuses = const {},
    String? shopId,
    String? wholesalerId,
    int limit = 50,
    String? after,
  }) async => (await _rpcList('list_purchase_orders', {
    'p_company_id': companyId,
    'p_statuses': statuses.isEmpty ? null : statuses.map(poStatusCode).toList(),
    'p_shop_id': shopId,
    'p_wholesaler_id': wholesalerId,
    'p_limit': limit,
    'p_after': after,
  })).map(PurchaseOrderSummary.fromJson).toList();

  /// admin 取消采购单（批发商还没送货）→ INVALID_PO_STATE
  Future<PurchaseOrder> cancelPurchaseOrder(String poId, {String? reason}) async =>
      PurchaseOrder.fromJson(await _rpcJson('cancel_purchase_order', {'p_po_id': poId, 'p_reason': _s(reason)}));

  // ---------------- 预算（只读；改在 ProcureApi） ----------------

  /// month 空 = 这个月。方案没有预算 → PLAN_FEATURE_REQUIRED
  Future<BudgetStatus> getBudgetStatus(String companyId, {DateTime? month, String? shopId}) async =>
      BudgetStatus.fromJson(
        await _rpcJson('get_budget_status', {
          'p_company_id': companyId,
          'p_period_month': _d(month),
          'p_shop_id': shopId,
        }),
      );
}
