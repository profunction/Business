// 第八步第 2 期：申请单、审批、审批助手（警告 + AI 说明）、采购单、审批规则、预算。
// 对应 supabase/migrations/20261203000100_requisitions.sql 的 get_requisition、list_requisitions、list_my_approvals、
// submit_requisition、issue_purchase_orders、get_purchase_order、list_purchase_orders、get_approval_rules、get_budget_status。
import '../json.dart';
import 'common.dart';
import 'company.dart';
import 'orders.dart';
import 'receiving.dart';

enum RequisitionStatus {
  draft,
  pendingApproval,
  returned,
  rejected,
  approved,
  partiallyOrdered,
  ordered,
  closed,
  cancelled,
}

RequisitionStatus requisitionStatusFrom(Object? v) => switch (v?.toString()) {
  'pending_approval' => RequisitionStatus.pendingApproval,
  'returned' => RequisitionStatus.returned,
  'rejected' => RequisitionStatus.rejected,
  'approved' => RequisitionStatus.approved,
  'partially_ordered' => RequisitionStatus.partiallyOrdered,
  'ordered' => RequisitionStatus.ordered,
  'closed' => RequisitionStatus.closed,
  'cancelled' => RequisitionStatus.cancelled,
  _ => RequisitionStatus.draft,
};

String requisitionStatusCode(RequisitionStatus s) => switch (s) {
  RequisitionStatus.pendingApproval => 'pending_approval',
  RequisitionStatus.partiallyOrdered => 'partially_ordered',
  _ => s.name,
};

enum PoStatus { issued, acknowledged, partiallyReceived, received, closed, cancelled }

PoStatus poStatusFrom(Object? v) => switch (v?.toString()) {
  'acknowledged' => PoStatus.acknowledged,
  'partially_received' => PoStatus.partiallyReceived,
  'received' => PoStatus.received,
  'closed' => PoStatus.closed,
  'cancelled' => PoStatus.cancelled,
  _ => PoStatus.issued,
};

String poStatusCode(PoStatus s) => s == PoStatus.partiallyReceived ? 'partially_received' : s.name;

enum RequisitionLineKind { catalog, freeText, quoted }

RequisitionLineKind requisitionLineKindFrom(Object? v) => switch (v?.toString()) {
  'free_text' => RequisitionLineKind.freeText,
  'quoted' => RequisitionLineKind.quoted,
  _ => RequisitionLineKind.catalog,
};

enum ApprovalDecision { pending, approved, rejected, returned, skipped }

ApprovalDecision approvalDecisionFrom(Object? v) =>
    ApprovalDecision.values.firstWhere((d) => d.name == v?.toString(), orElse: () => ApprovalDecision.pending);

enum FlagSeverity { high, medium, low }

FlagSeverity flagSeverityFrom(Object? v) => switch (v?.toString()) {
  'high' => FlagSeverity.high,
  'medium' => FlagSeverity.medium,
  _ => FlagSeverity.low,
};

/// 审批助手的警告代码（docs/08-procurement-spec.md 第 5 节）
abstract final class InsightCode {
  static const splitSuspected = 'split_suspected';
  static const overBudget = 'over_budget';
  static const priceAboveBenchmark = 'price_above_benchmark';
  static const priceAboveLastPaid = 'price_above_last_paid';
  static const cheaperOfferAvailable = 'cheaper_offer_available';
  static const unusualQty = 'unusual_qty';
  static const newSupplier = 'new_supplier';
  static const freeTextLines = 'free_text_lines';
  static const all = [
    splitSuspected,
    overBudget,
    priceAboveBenchmark,
    priceAboveLastPaid,
    cheaperOfferAvailable,
    unusualQty,
    newSupplier,
    freeTextLines,
  ];
}

/// 一个警告：数据库的固定规则查出来的（不是 AI）。data 里的数字照代码各有不同（见 InsightFlag 的 getter）
class InsightFlag {
  const InsightFlag({required this.code, required this.severity, this.lineNo, required this.data});

  factory InsightFlag.fromJson(Json j) => InsightFlag(
    code: asStringOrNull(j['code']) ?? '',
    severity: flagSeverityFrom(j['severity']),
    lineNo: asIntOrNull(j['line_no']),
    data: asJson(j['data']),
  );

  final String code;
  final FlagSeverity severity;
  final int? lineNo;
  final Json data;

  /// 拆单：另外那几张
  List<({String prNo, int totalSen})> get related =>
      asJsonList(data['related'])
          .map((r) => (prNo: asStringOrNull(r['pr_no']) ?? '', totalSen: asInt(r['total_sen'])))
          .toList();

  int? sen(String key) => asIntOrNull(data[key]);

  /// 每个基本单位的价钱（millisen → 仙，可以有小数）
  double? perPieceSen(String key) {
    final m = asDoubleOrNull(data[key]);
    return m == null ? null : m / 1000;
  }

  String? text(String key) => asStringOrNull(data[key]);
}

class InsightBudget {
  const InsightBudget({this.periodMonth, required this.amountSen, required this.usedSen, required this.afterSen});

  factory InsightBudget.fromJson(Json j) => InsightBudget(
    periodMonth: asDateOrNull(j['period_month']),
    amountSen: asInt(j['amount_sen']),
    usedSen: asInt(j['used_sen']),
    afterSen: asInt(j['after_sen']),
  );

  final DateTime? periodMonth;
  final int amountSen;

  /// 这张以外：已收货 + 已承诺
  final int usedSen;

  /// 批了这张之后剩多少（负的 = 超了）
  final int afterSen;
}

/// requisitions.insights：送出时算好的警告
class RequisitionInsights {
  const RequisitionInsights({
    required this.flags,
    this.budget,
    this.ruleName,
    required this.ruleSteps,
    required this.autoApproveBlocked,
    this.computedAt,
  });

  factory RequisitionInsights.fromJson(Json j) {
    final rule = asJson(j['rule']);
    final b = asJsonOrNull(j['budget']);
    return RequisitionInsights(
      flags: asJsonList(j['flags']).map(InsightFlag.fromJson).toList(),
      budget: b == null ? null : InsightBudget.fromJson(b),
      ruleName: asStringOrNull(rule['name']),
      ruleSteps: asInt(rule['steps'], 1),
      autoApproveBlocked: asBool(rule['auto_approve_blocked']),
      computedAt: asDateTimeOrNull(j['computed_at']),
    );
  }

  final List<InsightFlag> flags;
  final InsightBudget? budget;

  /// 选到的审批规则（null = 默认一层）
  final String? ruleName;
  final int ruleSteps;

  /// 本来可以自动批准，但有 high 警告所以要人批
  final bool autoApproveBlocked;
  final DateTime? computedAt;

  int count(FlagSeverity s) => flags.where((f) => f.severity == s).length;

  bool get hasHigh => flags.any((f) => f.severity == FlagSeverity.high);
}

enum AiRecommendation { approve, review, reject }

/// AI 把警告写成的说明（只是建议，最后由人决定）
class AiBrief {
  const AiBrief({required this.recommendation, required this.summary, required this.points, this.generatedAt});

  factory AiBrief.fromJson(Json j) => AiBrief(
    recommendation: AiRecommendation.values.firstWhere(
      (r) => r.name == j['recommendation']?.toString(),
      orElse: () => AiRecommendation.review,
    ),
    summary: LocalizedName.fromJson(j['summary']),
    points: asJsonList(j['points'])
        .map(
          (p) => (
            code: asStringOrNull(p['code']) ?? '',
            lineNo: asIntOrNull(p['line_no']),
            text: LocalizedName.fromJson(p['text']),
          ),
        )
        .toList(),
    generatedAt: asDateTimeOrNull(j['generated_at']),
  );

  final AiRecommendation recommendation;
  final LocalizedName summary;
  final List<({String code, int? lineNo, LocalizedName text})> points;
  final DateTime? generatedAt;
}

enum AiBriefState { ready, none, pending }

/// Edge Function procurement-insights 的回应
class AiBriefResult {
  const AiBriefResult({required this.state, this.brief, this.cached = false});

  factory AiBriefResult.fromJson(Json j) {
    final s = asJsonOrNull(j['summary']);
    return AiBriefResult(
      state: switch (j['status']?.toString()) {
        'pending' => AiBriefState.pending,
        'none' => AiBriefState.none,
        _ => s == null ? AiBriefState.none : AiBriefState.ready,
      },
      brief: s == null ? null : AiBrief.fromJson(s),
      cached: asBool(j['cached']),
    );
  }

  /// ready = 有说明；none = 没有警告，不用说明；pending = AI 还在写，等一下再读申请单
  final AiBriefState state;
  final AiBrief? brief;
  final bool cached;
}

/// 列表的一行（list_requisitions / list_my_approvals）
class RequisitionSummary {
  const RequisitionSummary({
    required this.id,
    required this.prNo,
    required this.companyId,
    this.companyName,
    this.title,
    required this.status,
    required this.shopId,
    required this.shopName,
    this.requestedBy,
    required this.requesterName,
    this.neededBy,
    required this.totalSen,
    required this.lineCount,
    this.currentStep,
    required this.stepCount,
    required this.flagCount,
    required this.highFlagCount,
    required this.poCount,
    this.submittedAt,
    required this.createdAt,
    this.cursor,
    this.source = 'manual',
  });

  factory RequisitionSummary.fromJson(Json j) => RequisitionSummary(
    id: asStringOrNull(j['id']) ?? '',
    prNo: asStringOrNull(j['pr_no']) ?? '',
    companyId: asStringOrNull(j['company_id']) ?? '',
    companyName: asStringOrNull(j['company_name']),
    title: asStringOrNull(j['title']),
    status: requisitionStatusFrom(j['status']),
    shopId: asStringOrNull(j['shop_id']) ?? '',
    shopName: asStringOrNull(j['shop_name']) ?? '',
    requestedBy: asStringOrNull(j['requested_by']),
    requesterName: asStringOrNull(j['requester_name']) ?? '',
    neededBy: asDateOrNull(j['needed_by']),
    totalSen: asInt(j['total_sen']),
    lineCount: asInt(j['line_count']),
    currentStep: asIntOrNull(j['current_step']),
    stepCount: asInt(j['step_count']),
    flagCount: asInt(j['flag_count']),
    highFlagCount: asInt(j['high_flag_count']),
    poCount: asInt(j['po_count']),
    submittedAt: asDateTimeOrNull(j['submitted_at']),
    createdAt: asDateTimeOrNull(j['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    cursor: asStringOrNull(j['cursor']),
    source: asStringOrNull(j['source']) ?? 'manual',
  );

  final String id;
  final String prNo;
  final String companyId;

  /// 只有 list_my_approvals 有（可能是几家公司的）
  final String? companyName;
  final String? title;
  final RequisitionStatus status;
  final String shopId;
  final String shopName;
  final String? requestedBy;
  final String requesterName;
  final DateTime? neededBy;
  final int totalSen;
  final int lineCount;
  final int? currentStep;
  final int stepCount;
  final int flagCount;
  final int highFlagCount;
  final int poCount;
  final DateTime? submittedAt;
  final DateTime createdAt;

  /// 下一页从这张之后开始（p_after）。服务器给的，不要自己拼
  final String? cursor;

  /// manual = 自己开的；rfq_award = 询价的中标申请单（价钱照报价，批准后直接发采购单）
  final String source;

  bool get isRfqAward => source == 'rfq_award';
}

class RequisitionLine {
  const RequisitionLine({
    required this.id,
    required this.lineNo,
    required this.kind,
    this.productId,
    this.wholesalerId,
    this.wholesalerName,
    this.catalogItemId,
    this.categoryId,
    required this.description,
    required this.unit,
    required this.packQty,
    required this.qty,
    this.unitPriceSen,
    this.lineTotalSen,
    this.minOrderQty,
    this.costCenter,
    this.note,
    required this.status,
    this.purchaseOrderId,
    this.poNo,
  });

  factory RequisitionLine.fromJson(Json j) => RequisitionLine(
    id: asStringOrNull(j['id']) ?? '',
    lineNo: asInt(j['line_no']),
    kind: requisitionLineKindFrom(j['kind']),
    productId: asStringOrNull(j['product_id']),
    wholesalerId: asStringOrNull(j['wholesaler_id']),
    wholesalerName: asStringOrNull(j['wholesaler_name']),
    catalogItemId: asStringOrNull(j['catalog_item_id']),
    categoryId: asStringOrNull(j['category_id']),
    description: asStringOrNull(j['description']) ?? '',
    unit: sellUnitFrom(j['unit']),
    packQty: asInt(j['pack_qty'], 1),
    qty: asInt(j['qty'], 1),
    unitPriceSen: asIntOrNull(j['unit_price_sen']),
    lineTotalSen: asIntOrNull(j['line_total_sen']),
    minOrderQty: asIntOrNull(j['min_order_qty']),
    costCenter: asStringOrNull(j['cost_center']),
    note: asStringOrNull(j['note']),
    status: asStringOrNull(j['status']) ?? 'open',
    purchaseOrderId: asStringOrNull(j['purchase_order_id']),
    poNo: asStringOrNull(j['po_no']),
  );

  final String id;
  final int lineNo;
  final RequisitionLineKind kind;
  final String? productId;
  final String? wholesalerId;
  final String? wholesalerName;
  final String? catalogItemId;
  final String? categoryId;
  final String description;
  final SellUnit unit;
  final int packQty;
  final int qty;

  /// catalog = 商品的价钱（草稿时跟着商品走，送出时定下来）；free_text = 估价（可以没有）
  final int? unitPriceSen;
  final int? lineTotalSen;
  final int? minOrderQty;
  final String? costCenter;
  final String? note;

  /// open / sourcing（等询价）/ ordered / cancelled
  final String status;
  final String? purchaseOrderId;
  final String? poNo;

  /// 改行时送回服务器的样子（save_requisition_lines）
  NewRequisitionLine toDraft({int? qty}) => NewRequisitionLine(
    kind: kind,
    productId: productId,
    description: description,
    unit: unit,
    packQty: packQty,
    qty: qty ?? this.qty,
    unitPriceSen: kind == RequisitionLineKind.freeText ? unitPriceSen : null,
    categoryId: kind == RequisitionLineKind.freeText ? categoryId : null,
    costCenter: costCenter,
    note: note,
  );
}

/// 送给 save_requisition_lines 的一行
class NewRequisitionLine {
  const NewRequisitionLine({
    required this.kind,
    this.productId,
    this.description,
    this.unit,
    this.packQty,
    required this.qty,
    this.unitPriceSen,
    this.categoryId,
    this.costCenter,
    this.note,
  });

  const NewRequisitionLine.catalog(String this.productId, this.qty, {this.costCenter, this.note})
    : kind = RequisitionLineKind.catalog,
      description = null,
      unit = null,
      packQty = null,
      unitPriceSen = null,
      categoryId = null;

  final RequisitionLineKind kind;
  final String? productId;
  final String? description;
  final SellUnit? unit;
  final int? packQty;
  final int qty;
  final int? unitPriceSen;
  final String? categoryId;
  final String? costCenter;
  final String? note;

  Json toJson() => kind == RequisitionLineKind.catalog
      ? {
          'kind': 'catalog',
          'product_id': productId,
          'qty': qty,
          if (costCenter != null && costCenter!.trim().isNotEmpty) 'cost_center': costCenter!.trim(),
          if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
        }
      : {
          'kind': 'free_text',
          'description': (description ?? '').trim(),
          'qty': qty,
          if (unit != null && unit != SellUnit.unknown) 'unit': unit!.name,
          if (packQty != null) 'pack_qty': packQty,
          if (unitPriceSen != null) 'unit_price_sen': unitPriceSen,
          if (categoryId != null) 'category_id': categoryId,
          if (costCenter != null && costCenter!.trim().isNotEmpty) 'cost_center': costCenter!.trim(),
          if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
        };
}

/// 申请单的报价：catalog 行照购物车的规则算（起订量、送不送、最低消费、运费），free_text 行用估价
class RequisitionQuote {
  const RequisitionQuote({
    required this.catalog,
    required this.estimateTotalSen,
    required this.quotedTotalSen,
    required this.goodsTotalSen,
    required this.shippingTotalSen,
    required this.totalSen,
    required this.lineCount,
    required this.freeTextCount,
    required this.unpricedCount,
    required this.canSubmit,
  });

  factory RequisitionQuote.fromJson(Json j) => RequisitionQuote(
    catalog: CartQuote.fromJson(asJson(j['catalog'])),
    estimateTotalSen: asInt(j['estimate_total_sen']),
    quotedTotalSen: asInt(j['quoted_total_sen']),
    goodsTotalSen: asInt(j['goods_total_sen']),
    shippingTotalSen: asInt(j['shipping_total_sen']),
    totalSen: asInt(j['total_sen']),
    lineCount: asInt(j['line_count']),
    freeTextCount: asInt(j['free_text_count']),
    unpricedCount: asInt(j['unpriced_count']),
    canSubmit: asBool(j['can_submit']),
  );

  final CartQuote catalog;
  final int estimateTotalSen;
  final int quotedTotalSen;
  final int goodsTotalSen;
  final int shippingTotalSen;
  final int totalSen;
  final int lineCount;
  final int freeTextCount;

  /// 没价钱的行（要先询价，不算进总额）
  final int unpricedCount;
  final bool canSubmit;

  /// 这样商品在报价里的问题（没有 = null）
  CartProblem? problemOf(String? productId) {
    if (productId == null) return null;
    for (final g in catalog.groups) {
      for (final l in g.lines) {
        if (l.productId == productId && l.problem != null) return l.problem;
      }
    }
    return null;
  }
}

/// 一层审批
class ApprovalStep {
  const ApprovalStep({
    required this.stepNo,
    this.approverUserId,
    this.approverName,
    this.approverRole,
    required this.decision,
    this.decidedByName,
    this.decidedAt,
    this.comment,
    required this.isAuto,
    required this.isCurrent,
  });

  factory ApprovalStep.fromJson(Json j) => ApprovalStep(
    stepNo: asInt(j['step_no'], 1),
    approverUserId: asStringOrNull(j['approver_user_id']),
    approverName: asStringOrNull(j['approver_name']),
    approverRole: companyRoleFrom(j['approver_role']),
    decision: approvalDecisionFrom(j['decision']),
    decidedByName: asStringOrNull(j['decided_by_name']),
    decidedAt: asDateTimeOrNull(j['decided_at']),
    comment: asStringOrNull(j['comment']),
    isAuto: asBool(j['is_auto']),
    isCurrent: asBool(j['is_current']),
  );

  final int stepNo;

  /// 指定的人（没有 = 看角色）
  final String? approverUserId;
  final String? approverName;
  final CompanyRole? approverRole;
  final ApprovalDecision decision;
  final String? decidedByName;
  final DateTime? decidedAt;
  final String? comment;

  /// 规则自动批准的（没有人按）
  final bool isAuto;

  /// 现在轮到这一层
  final bool isCurrent;
}

class RequisitionEvent {
  const RequisitionEvent({
    required this.action,
    this.actorName,
    this.fromStatus,
    this.toStatus,
    this.note,
    required this.createdAt,
  });

  factory RequisitionEvent.fromJson(Json j) => RequisitionEvent(
    action: asStringOrNull(j['action']) ?? '',
    actorName: asStringOrNull(j['actor_name']),
    fromStatus: j['from_status'] == null ? null : requisitionStatusFrom(j['from_status']),
    toStatus: j['to_status'] == null ? null : requisitionStatusFrom(j['to_status']),
    note: asStringOrNull(j['note']),
    createdAt: asDateTimeOrNull(j['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  /// create / submit / approve / return / reject / cancel / issue_po / reapproval / status
  final String action;

  /// 没有 = 系统
  final String? actorName;
  final RequisitionStatus? fromStatus;
  final RequisitionStatus? toStatus;
  final String? note;
  final DateTime createdAt;
}

/// 服务器算好的「我现在可以按哪些按钮」
class RequisitionActions {
  const RequisitionActions({
    this.canEdit = false,
    this.canSubmit = false,
    this.canApprove = false,
    this.canReturn = false,
    this.canReject = false,
    this.canCancel = false,
    this.canIssue = false,
  });

  factory RequisitionActions.fromJson(Json j) => RequisitionActions(
    canEdit: asBool(j['can_edit']),
    canSubmit: asBool(j['can_submit']),
    canApprove: asBool(j['can_approve']),
    canReturn: asBool(j['can_return']),
    canReject: asBool(j['can_reject']),
    canCancel: asBool(j['can_cancel']),
    canIssue: asBool(j['can_issue']),
  );

  final bool canEdit;
  final bool canSubmit;
  final bool canApprove;
  final bool canReturn;
  final bool canReject;
  final bool canCancel;
  final bool canIssue;
}

/// get_requisition()：一张申请单的全部
class Requisition {
  const Requisition({
    required this.summary,
    this.note,
    this.site,
    this.ruleName,
    required this.goodsTotalSen,
    required this.shippingTotalSen,
    this.approvedTotalSen,
    this.quote,
    required this.lines,
    required this.approvals,
    this.insights,
    this.aiBrief,
    required this.events,
    required this.purchaseOrders,
    required this.actions,
  });

  factory Requisition.fromJson(Json j) {
    final q = asJsonOrNull(j['quote']);
    final i = asJsonOrNull(j['insights']);
    final ai = asJsonOrNull(j['ai_summary']);
    final site = asJsonOrNull(j['shop']);
    return Requisition(
      summary: RequisitionSummary.fromJson(j),
      note: asStringOrNull(j['note']),
      site: site == null ? null : CompanySite.fromJson(site),
      ruleName: asStringOrNull(asJson(j['rule'])['name']),
      goodsTotalSen: asInt(j['goods_total_sen']),
      shippingTotalSen: asInt(j['shipping_total_sen']),
      approvedTotalSen: asIntOrNull(j['approved_total_sen']),
      quote: q == null ? null : RequisitionQuote.fromJson(q),
      lines: asJsonList(j['lines']).map(RequisitionLine.fromJson).toList(),
      approvals: asJsonList(j['approvals']).map(ApprovalStep.fromJson).toList(),
      insights: i == null ? null : RequisitionInsights.fromJson(i),
      aiBrief: ai == null ? null : AiBrief.fromJson(ai),
      events: asJsonList(j['events']).map(RequisitionEvent.fromJson).toList(),
      purchaseOrders: asJsonList(j['purchase_orders']).map(PurchaseOrderSummary.fromJson).toList(),
      actions: RequisitionActions.fromJson(asJson(j['actions'])),
    );
  }

  final RequisitionSummary summary;
  final String? note;
  final CompanySite? site;
  final String? ruleName;
  final int goodsTotalSen;
  final int shippingTotalSen;
  final int? approvedTotalSen;

  /// 草稿 / 退回：现在的报价；其他：送出时存的
  final RequisitionQuote? quote;
  final List<RequisitionLine> lines;
  final List<ApprovalStep> approvals;
  final RequisitionInsights? insights;
  final AiBrief? aiBrief;
  final List<RequisitionEvent> events;
  final List<PurchaseOrderSummary> purchaseOrders;
  final RequisitionActions actions;

  String get id => summary.id;
  String get prNo => summary.prNo;
  RequisitionStatus get status => summary.status;

  bool get isEditable => status == RequisitionStatus.draft || status == RequisitionStatus.returned;

  /// 画面上的总额：草稿看现在的报价，其他看存好的
  int get totalSen => isEditable ? (quote?.totalSen ?? 0) : summary.totalSen;

  /// 现在轮到的那一层
  ApprovalStep? get currentStep {
    for (final a in approvals) {
      if (a.isCurrent) return a;
    }
    return null;
  }

  /// 退回 / 不批的原因（时间线最后一条 return / reject）
  String? get lastDecisionNote {
    for (final e in events.reversed) {
      if (e.action == 'return' || e.action == 'reject') return e.note;
      if (e.action == 'submit') return null;
    }
    return null;
  }

  /// 这次要发的采购单总额（还没下单、没有问题的 catalog 行）：issue_purchase_orders 的 p_expected_total_sen 不用给，
  /// 这个只是给人看
  List<RequisitionLine> get openCatalogLines =>
      lines.where((l) => l.kind == RequisitionLineKind.catalog && l.status == 'open').toList();
}

/// submit_requisition() 的回传
class SubmitResult {
  const SubmitResult({required this.id, required this.prNo, required this.status, required this.steps, this.insights});

  factory SubmitResult.fromJson(Json j) {
    final i = asJsonOrNull(j['insights']);
    return SubmitResult(
      id: asStringOrNull(j['id']) ?? '',
      prNo: asStringOrNull(j['pr_no']) ?? '',
      status: requisitionStatusFrom(j['status']),
      steps: asInt(j['steps']),
      insights: i == null ? null : RequisitionInsights.fromJson(i),
    );
  }

  final String id;
  final String prNo;

  /// pending_approval；自动批准的 = approved / ordered
  final RequisitionStatus status;
  final int steps;
  final RequisitionInsights? insights;
}

/// 采购单列表的一行 / 申请单里的采购单
class PurchaseOrderSummary {
  const PurchaseOrderSummary({
    required this.id,
    required this.poNo,
    required this.status,
    this.companyId = '',
    required this.shopId,
    required this.shopName,
    required this.wholesalerId,
    required this.wholesalerName,
    required this.orderId,
    required this.orderNo,
    required this.orderStatus,
    this.requisitionId,
    this.prNo,
    required this.creditDays,
    required this.goodsTotalSen,
    required this.shippingFeeSen,
    required this.totalSen,
    required this.itemCount,
    this.expectedDeliveryDate,
    required this.issuedAt,
    this.acceptedValueSen = 0,
    this.invoicedTotalSen = 0,
    this.receivedAt,
    this.supplierDeliveredAt,
    this.receiptCount = 0,
    this.cursor,
  });

  factory PurchaseOrderSummary.fromJson(Json j) => PurchaseOrderSummary(
    id: asStringOrNull(j['id']) ?? '',
    poNo: asStringOrNull(j['po_no']) ?? '',
    status: poStatusFrom(j['status']),
    companyId: asStringOrNull(j['company_id']) ?? '',
    shopId: asStringOrNull(j['shop_id']) ?? '',
    shopName: asStringOrNull(j['shop_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    orderId: asStringOrNull(j['order_id']) ?? '',
    orderNo: asStringOrNull(j['order_no']) ?? '',
    orderStatus: orderStatusFrom(j['order_status']),
    requisitionId: asStringOrNull(j['requisition_id']),
    prNo: asStringOrNull(j['pr_no']),
    creditDays: asInt(j['credit_days']),
    goodsTotalSen: asInt(j['goods_total_sen']),
    shippingFeeSen: asInt(j['shipping_fee_sen']),
    totalSen: asInt(j['total_sen']),
    itemCount: asInt(j['item_count']),
    expectedDeliveryDate: asDateOrNull(j['expected_delivery_date']),
    issuedAt: asDateTimeOrNull(j['issued_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    acceptedValueSen: asInt(j['accepted_value_sen']),
    invoicedTotalSen: asInt(j['invoiced_total_sen']),
    receivedAt: asDateTimeOrNull(j['received_at']),
    supplierDeliveredAt: asDateTimeOrNull(j['supplier_delivered_at']),
    receiptCount: asInt(j['receipt_count']),
    cursor: asStringOrNull(j['cursor']),
  );

  final String id;
  final String poNo;
  final PoStatus status;
  final String companyId;
  final String shopId;
  final String shopName;
  final String wholesalerId;
  final String wholesalerName;
  final String orderId;
  final String orderNo;

  /// 批发商那边的订单状态（待确认 / 已确认 / 送货中 / 已送达……）
  final OrderStatus orderStatus;
  final String? requisitionId;
  final String? prNo;

  /// 0 = 货到付款
  final int creditDays;
  final int goodsTotalSen;
  final int shippingFeeSen;
  final int totalSen;
  final int itemCount;
  final DateTime? expectedDeliveryDate;
  final DateTime issuedAt;

  /// 实收的货价（接受的数量 × 采购单价，不含运费）、已送出的发票总额
  final int acceptedValueSen;
  final int invoicedTotalSen;

  /// 收完的时间（还没收完 = null）
  final DateTime? receivedAt;

  /// 批发商按「已送达」的时间
  final DateTime? supplierDeliveredAt;

  /// 没作废的收货单有几张
  final int receiptCount;
  final String? cursor;

  /// 可以开收货单：批发商确认了、还没收完
  bool get isReceivable =>
      (status == PoStatus.acknowledged || status == PoStatus.partiallyReceived) &&
      (orderStatus == OrderStatus.confirmed ||
          orderStatus == OrderStatus.delivering ||
          orderStatus == OrderStatus.delivered);
}

class PurchaseOrderLine {
  const PurchaseOrderLine({
    required this.id,
    required this.name,
    required this.unit,
    required this.packQty,
    required this.unitPriceSen,
    required this.qty,
    required this.lineTotalSen,
    required this.isOutOfStock,
    required this.acceptedQty,
    required this.rejectedQty,
    required this.invoicedQty,
    this.remainingQty = 0,
  });

  factory PurchaseOrderLine.fromJson(Json j) => PurchaseOrderLine(
    id: asStringOrNull(j['id']) ?? '',
    name: asStringOrNull(j['name']) ?? '',
    unit: sellUnitFrom(j['unit']),
    packQty: asInt(j['pack_qty'], 1),
    unitPriceSen: asInt(j['unit_price_sen']),
    qty: asInt(j['qty']),
    lineTotalSen: asInt(j['line_total_sen']),
    isOutOfStock: asBool(j['is_out_of_stock']),
    acceptedQty: asInt(j['accepted_qty']),
    rejectedQty: asInt(j['rejected_qty']),
    invoicedQty: asInt(j['invoiced_qty']),
    remainingQty: asInt(j['remaining_qty']),
  );

  final String id;
  final String name;
  final SellUnit unit;
  final int packQty;
  final int unitPriceSen;
  final int qty;
  final int lineTotalSen;
  final bool isOutOfStock;

  /// 接受 / 拒收（没作废的收货单）、已送出的发票数量
  final int acceptedQty;
  final int rejectedQty;
  final int invoicedQty;

  /// 还没到的数量（订的 − 接受 − 拒收；缺货的行 = 0）
  final int remainingQty;
}

/// get_purchase_order()
class PurchaseOrder {
  const PurchaseOrder({
    required this.summary,
    required this.companyName,
    this.site,
    this.note,
    this.issuedByName,
    this.supplierDeliveredAt,
    this.closedAt,
    this.closeReason,
    required this.lines,
    required this.events,
    required this.canCancel,
    this.receipts = const [],
    this.invoices = const [],
    this.shortCloseReason,
    this.canReceive = false,
    this.canCloseShort = false,
    this.canClose = false,
    this.canVoidReceipt = false,
    this.canInvoice = false,
  });

  factory PurchaseOrder.fromJson(Json j) {
    final site = asJsonOrNull(j['shop']);
    final a = asJson(j['actions']);
    return PurchaseOrder(
      summary: PurchaseOrderSummary.fromJson(j),
      companyName: asStringOrNull(j['company_name']) ?? '',
      site: site == null ? null : CompanySite.fromJson(site),
      note: asStringOrNull(j['note']),
      issuedByName: asStringOrNull(j['issued_by_name']),
      supplierDeliveredAt: asDateTimeOrNull(j['supplier_delivered_at']),
      closedAt: asDateTimeOrNull(j['closed_at']),
      closeReason: asStringOrNull(j['close_reason']),
      lines: asJsonList(j['lines']).map(PurchaseOrderLine.fromJson).toList(),
      events: asJsonList(j['events']).map(OrderEvent.fromJson).toList(),
      canCancel: asBool(a['can_cancel']),
      receipts: asJsonList(j['receipts']).map(GoodsReceipt.fromJson).toList(),
      invoices: asJsonList(j['invoices']).map(SupplierInvoiceSummary.fromJson).toList(),
      shortCloseReason: asStringOrNull(j['short_close_reason']),
      canReceive: asBool(a['can_receive']),
      canCloseShort: asBool(a['can_close_short']),
      canClose: asBool(a['can_close']),
      canVoidReceipt: asBool(a['can_void_receipt']),
      canInvoice: asBool(a['can_invoice']),
    );
  }

  final PurchaseOrderSummary summary;
  final String companyName;
  final CompanySite? site;
  final String? note;

  /// 没有 = 批准那一刻系统自己发的
  final String? issuedByName;
  final DateTime? supplierDeliveredAt;
  final DateTime? closedAt;
  final String? closeReason;
  final List<PurchaseOrderLine> lines;
  final List<OrderEvent> events;
  final bool canCancel;

  /// 收货单（包括作废的）、发票（看得到的）
  final List<GoodsReceipt> receipts;
  final List<SupplierInvoiceSummary> invoices;

  /// 「剩下的不要了」的原因
  final String? shortCloseReason;
  final bool canReceive;
  final bool canCloseShort;
  final bool canClose;
  final bool canVoidReceipt;

  /// 批发商：有已经收货、还没开发票的数量
  final bool canInvoice;
}

/// issue_purchase_orders() 的回传
class IssueResult {
  const IssueResult({required this.status, this.blocked, required this.purchaseOrders, required this.skipped});

  factory IssueResult.fromJson(Json j) => IssueResult(
    status: requisitionStatusFrom(j['status']),
    blocked: asStringOrNull(j['blocked']),
    purchaseOrders: asJsonList(j['purchase_orders']).map(PurchaseOrderSummary.fromJson).toList(),
    skipped: asJsonList(j['skipped'])
        .map(
          (s) =>
              (wholesalerName: asStringOrNull(s['wholesaler_name']) ?? '', reason: asStringOrNull(s['reason']) ?? ''),
        )
        .toList(),
  );

  final RequisitionStatus status;

  /// 'REAPPROVAL_REQUIRED' = 价钱涨了，回到审批（没有发）
  final String? blocked;
  final List<PurchaseOrderSummary> purchaseOrders;

  /// 这几家没发成（reason = 报价的问题代码：OUT_OF_STOCK、BELOW_MIN_ORDER、NOT_DELIVERING……）
  final List<({String wholesalerName, String reason})> skipped;
}

// ---------------- 审批规则 ----------------

class ApprovalRuleStep {
  const ApprovalRuleStep({this.approverUserId, this.approverName, this.approverRole});

  factory ApprovalRuleStep.fromJson(Json j) => ApprovalRuleStep(
    approverUserId: asStringOrNull(j['approver_user_id']),
    approverName: asStringOrNull(j['approver_name']),
    approverRole: companyRoleFrom(j['approver_role']),
  );

  /// 指定一个人，或一个角色（二选一）
  final String? approverUserId;
  final String? approverName;
  final CompanyRole? approverRole;

  Json toJson() => approverUserId != null
      ? {'approver_user_id': approverUserId}
      : {'approver_role': (approverRole ?? CompanyRole.approver).name};
}

class ApprovalRule {
  const ApprovalRule({
    this.id,
    required this.name,
    required this.priority,
    this.isActive = true,
    this.minTotalSen,
    this.maxTotalSen,
    this.categoryIds = const [],
    this.shopIds = const [],
    this.overBudgetOnly = false,
    this.autoApprove = false,
    this.steps = const [],
  });

  factory ApprovalRule.fromJson(Json j) => ApprovalRule(
    id: asStringOrNull(j['id']),
    name: asStringOrNull(j['name']) ?? '',
    priority: asInt(j['priority'], 100),
    isActive: asBool(j['is_active'], true),
    minTotalSen: asIntOrNull(j['min_total_sen']),
    maxTotalSen: asIntOrNull(j['max_total_sen']),
    categoryIds: asStringList(j['category_ids']),
    shopIds: asStringList(j['shop_ids']),
    overBudgetOnly: asBool(j['over_budget_only']),
    autoApprove: asBool(j['auto_approve']),
    steps: asJsonList(j['steps']).map(ApprovalRuleStep.fromJson).toList(),
  );

  final String? id;
  final String name;

  /// 小的先比
  final int priority;
  final bool isActive;
  final int? minTotalSen;
  final int? maxTotalSen;
  final List<String> categoryIds;
  final List<String> shopIds;
  final bool overBudgetOnly;
  final bool autoApprove;
  final List<ApprovalRuleStep> steps;

  Json toJson() => {
    'name': name.trim(),
    'priority': priority,
    'is_active': isActive,
    if (minTotalSen != null) 'min_total_sen': minTotalSen,
    if (maxTotalSen != null) 'max_total_sen': maxTotalSen,
    'category_ids': categoryIds,
    'shop_ids': shopIds,
    'over_budget_only': overBudgetOnly,
    'auto_approve': autoApprove,
    'steps': autoApprove ? const <Json>[] : [for (final s in steps) s.toJson()],
  };
}

/// get_approval_rules()
class ApprovalRulesData {
  const ApprovalRulesData({
    required this.rules,
    required this.multiTier,
    required this.budgets,
    required this.categories,
  });

  factory ApprovalRulesData.fromJson(Json j) => ApprovalRulesData(
    rules: asJsonList(j['rules']).map(ApprovalRule.fromJson).toList(),
    multiTier: asBool(j['multi_tier']),
    budgets: asBool(j['budgets']),
    categories: asJsonList(j['categories'])
        .map(
          (c) => (
            id: asStringOrNull(c['id']) ?? '',
            name: LocalizedName.fromJson(c['name']),
            parentId: asStringOrNull(c['parent_id']),
          ),
        )
        .toList(),
  );

  final List<ApprovalRule> rules;

  /// 方案有没有多层审批（没有 = 每条规则最多 1 层）
  final bool multiTier;

  /// 方案有没有预算（没有 = 「超预算才用」不能选）
  final bool budgets;

  /// 可以选的分类
  final List<({String id, LocalizedName name, String? parentId})> categories;
}

// ---------------- 预算 ----------------

class BudgetLine {
  const BudgetLine({
    this.id,
    this.shopId,
    this.shopName,
    this.categoryId,
    this.categoryName,
    required this.amountSen,
    this.receivedSen = 0,
    this.committedSen = 0,
    int? remainingSen,
  }) : remainingSen = remainingSen ?? amountSen - receivedSen - committedSen;

  factory BudgetLine.fromJson(Json j) => BudgetLine(
    id: asStringOrNull(j['id']),
    shopId: asStringOrNull(j['shop_id']),
    shopName: asStringOrNull(j['shop_name']),
    categoryId: asStringOrNull(j['category_id']),
    categoryName: j['category_name'] is Map ? LocalizedName.fromJson(j['category_name']) : null,
    amountSen: asInt(j['amount_sen']),
    receivedSen: asInt(j['received_sen']),
    committedSen: asInt(j['committed_sen']),
    remainingSen: asIntOrNull(j['remaining_sen']),
  );

  final String? id;

  /// 空 = 全部分店
  final String? shopId;
  final String? shopName;

  /// 空 = 全部分类
  final String? categoryId;
  final LocalizedName? categoryName;
  final int amountSen;

  /// 已送达的（货价，不含运费）
  final int receivedSen;

  /// 已批还没下单 + 发出还没送完的
  final int committedSen;
  final int remainingSen;

  int get usedSen => receivedSen + committedSen;

  Json toJson() => {
    if (shopId != null) 'shop_id': shopId,
    if (categoryId != null) 'category_id': categoryId,
    'amount_sen': amountSen,
  };
}

/// get_budget_status()
class BudgetStatus {
  const BudgetStatus({required this.periodMonth, required this.budgets});

  factory BudgetStatus.fromJson(Json j) => BudgetStatus(
    periodMonth: asDateOrNull(j['period_month']) ?? DateTime(2000),
    budgets: asJsonList(j['budgets']).map(BudgetLine.fromJson).toList(),
  );

  /// 每月 1 号
  final DateTime periodMonth;
  final List<BudgetLine> budgets;
}
