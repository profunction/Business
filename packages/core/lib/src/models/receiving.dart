import '../json.dart';
import 'requisitions.dart';

// 第八步第 3 期：收货单、批发商发票和三方对账、赊账条件、月结单、付款记录、给 AI 读的文件。
// 服务器的函数在 supabase/migrations/20261204000100_receiving_matching.sql。

// ---------------- 收货单 ----------------

/// 拒收原因（goods_receipt_lines.reject_reason）
enum RejectReason { damaged, wrongItem, expired, quality, other }

RejectReason? rejectReasonFrom(Object? v) => switch (v?.toString()) {
  'damaged' => RejectReason.damaged,
  'wrong_item' => RejectReason.wrongItem,
  'expired' => RejectReason.expired,
  'quality' => RejectReason.quality,
  'other' => RejectReason.other,
  _ => null,
};

String rejectReasonCode(RejectReason r) => r == RejectReason.wrongItem ? 'wrong_item' : r.name;

class GoodsReceiptLine {
  const GoodsReceiptLine({
    required this.orderItemId,
    required this.name,
    required this.receivedQty,
    required this.acceptedQty,
    required this.rejectedQty,
    this.rejectReason,
    this.note,
  });

  factory GoodsReceiptLine.fromJson(Json j) => GoodsReceiptLine(
    orderItemId: asStringOrNull(j['order_item_id']) ?? '',
    name: asStringOrNull(j['name']) ?? '',
    receivedQty: asInt(j['received_qty']),
    acceptedQty: asInt(j['accepted_qty']),
    rejectedQty: asInt(j['rejected_qty']),
    rejectReason: rejectReasonFrom(j['reject_reason']),
    note: asStringOrNull(j['note']),
  );

  final String orderItemId;
  final String name;
  final int receivedQty;
  final int acceptedQty;
  final int rejectedQty;
  final RejectReason? rejectReason;
  final String? note;
}

class GoodsReceipt {
  const GoodsReceipt({
    required this.id,
    required this.grnNo,
    required this.isVoid,
    required this.receivedAt,
    this.receivedByName,
    required this.isAuto,
    this.deliveryOrderNo,
    this.note,
    this.voidReason,
    required this.lines,
  });

  factory GoodsReceipt.fromJson(Json j) => GoodsReceipt(
    id: asStringOrNull(j['id']) ?? '',
    grnNo: asStringOrNull(j['grn_no']) ?? '',
    isVoid: j['status'] == 'void',
    receivedAt: asDateTimeOrNull(j['received_at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    receivedByName: asStringOrNull(j['received_by_name']),
    isAuto: asBool(j['is_auto']),
    deliveryOrderNo: asStringOrNull(j['delivery_order_no']),
    note: asStringOrNull(j['note']),
    voidReason: asStringOrNull(j['void_reason']),
    lines: asJsonList(j['lines']).map(GoodsReceiptLine.fromJson).toList(),
  );

  final String id;
  final String grnNo;
  final bool isVoid;
  final DateTime receivedAt;

  /// 没有 = 系统自动收的
  final String? receivedByName;
  final bool isAuto;
  final String? deliveryOrderNo;
  final String? note;
  final String? voidReason;
  final List<GoodsReceiptLine> lines;

  int get acceptedQty => lines.fold(0, (a, l) => a + l.acceptedQty);
  int get rejectedQty => lines.fold(0, (a, l) => a + l.rejectedQty);
}

/// 收货画面的一行（送给 post_goods_receipt）
class NewReceiptLine {
  const NewReceiptLine({
    required this.orderItemId,
    required this.receivedQty,
    this.rejectedQty = 0,
    this.rejectReason,
    this.note,
  });

  final String orderItemId;
  final int receivedQty;
  final int rejectedQty;
  final RejectReason? rejectReason;
  final String? note;

  Json toJson() => {
    'order_item_id': orderItemId,
    'received_qty': receivedQty,
    'rejected_qty': rejectedQty,
    if (rejectedQty > 0 && rejectReason != null) 'reject_reason': rejectReasonCode(rejectReason!),
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
  };
}

// ---------------- 发票、对账 ----------------

enum SupplierInvoiceStatus { draft, submitted, matched, exception, approved, disputed, paid, voided }

SupplierInvoiceStatus supplierInvoiceStatusFrom(Object? v) => switch (v?.toString()) {
  'submitted' => SupplierInvoiceStatus.submitted,
  'matched' => SupplierInvoiceStatus.matched,
  'exception' => SupplierInvoiceStatus.exception,
  'approved' => SupplierInvoiceStatus.approved,
  'disputed' => SupplierInvoiceStatus.disputed,
  'paid' => SupplierInvoiceStatus.paid,
  'void' => SupplierInvoiceStatus.voided,
  _ => SupplierInvoiceStatus.draft,
};

String supplierInvoiceStatusCode(SupplierInvoiceStatus s) => s == SupplierInvoiceStatus.voided ? 'void' : s.name;

/// 一行的对账结果（match_result）
enum MatchResult { matched, priceVariance, qtyVariance, notReceived, notOrdered }

MatchResult? matchResultFrom(Object? v) => switch (v?.toString()) {
  'matched' => MatchResult.matched,
  'price_variance' => MatchResult.priceVariance,
  'qty_variance' => MatchResult.qtyVariance,
  'not_received' => MatchResult.notReceived,
  'not_ordered' => MatchResult.notOrdered,
  _ => null,
};

/// 发票列表的一行 / 采购单里的发票
class SupplierInvoiceSummary {
  const SupplierInvoiceSummary({
    required this.id,
    this.invoiceNo,
    required this.status,
    required this.source,
    required this.companyId,
    required this.companyName,
    required this.wholesalerId,
    required this.wholesalerName,
    required this.purchaseOrderId,
    required this.poNo,
    required this.shopName,
    this.invoiceDate,
    this.dueDate,
    required this.creditDays,
    required this.goodsSen,
    required this.shippingSen,
    required this.taxSen,
    required this.totalSen,
    required this.paidSen,
    required this.lineCount,
    required this.exceptionCount,
    this.cursor,
  });

  factory SupplierInvoiceSummary.fromJson(Json j) => SupplierInvoiceSummary(
    id: asStringOrNull(j['id']) ?? '',
    invoiceNo: asStringOrNull(j['invoice_no']),
    status: supplierInvoiceStatusFrom(j['status']),
    source: asStringOrNull(j['source']) ?? '',
    companyId: asStringOrNull(j['company_id']) ?? '',
    companyName: asStringOrNull(j['company_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    purchaseOrderId: asStringOrNull(j['purchase_order_id']) ?? '',
    poNo: asStringOrNull(j['po_no']) ?? '',
    shopName: asStringOrNull(j['shop_name']) ?? '',
    invoiceDate: asDateOrNull(j['invoice_date']),
    dueDate: asDateOrNull(j['due_date']),
    creditDays: asInt(j['credit_days']),
    goodsSen: asInt(j['goods_sen']),
    shippingSen: asInt(j['shipping_sen']),
    taxSen: asInt(j['tax_sen']),
    totalSen: asInt(j['total_sen']),
    paidSen: asInt(j['paid_sen']),
    lineCount: asInt(j['line_count']),
    exceptionCount: asInt(j['exception_count']),
    cursor: asStringOrNull(j['cursor']),
  );

  final String id;

  /// 批发商自己的发票号码（草稿可以还没有）
  final String? invoiceNo;
  final SupplierInvoiceStatus status;

  /// seller_app / from_grn（批发商开的）、company_upload（公司代传）、admin
  final String source;
  final String companyId;
  final String companyName;
  final String wholesalerId;
  final String wholesalerName;
  final String purchaseOrderId;
  final String poNo;
  final String shopName;
  final DateTime? invoiceDate;
  final DateTime? dueDate;
  final int creditDays;
  final int goodsSen;
  final int shippingSen;
  final int taxSen;
  final int totalSen;
  final int paidSen;
  final int lineCount;

  /// 对不上的行有几行
  final int exceptionCount;
  final String? cursor;

  int get dueSen => totalSen - paidSen < 0 ? 0 : totalSen - paidSen;
}

/// 发票的一行，连同对账的数字（match.lines 里同一个 line_no 的那一行）
class SupplierInvoiceLine {
  const SupplierInvoiceLine({
    required this.lineNo,
    this.orderItemId,
    required this.description,
    required this.qty,
    required this.unitPriceSen,
    required this.lineTotalSen,
    this.result,
    this.orderedQty,
    this.acceptedQty,
    this.otherInvoicedQty,
    this.poUnitPriceSen,
  });

  factory SupplierInvoiceLine.fromJson(Json j, [Json? match]) => SupplierInvoiceLine(
    lineNo: asInt(j['line_no']),
    orderItemId: asStringOrNull(j['order_item_id']),
    description: asStringOrNull(j['description']) ?? '',
    qty: asInt(j['qty']),
    unitPriceSen: asInt(j['unit_price_sen']),
    lineTotalSen: asInt(j['line_total_sen']),
    result: matchResultFrom(j['result']),
    orderedQty: asIntOrNull(match?['ordered_qty']),
    acceptedQty: asIntOrNull(match?['accepted_qty']),
    otherInvoicedQty: asIntOrNull(match?['other_invoiced_qty']),
    poUnitPriceSen: asIntOrNull(match?['po_unit_price_sen']),
  );

  final int lineNo;
  final String? orderItemId;
  final String description;
  final int qty;
  final int unitPriceSen;
  final int lineTotalSen;

  /// 还没对账（草稿）= null
  final MatchResult? result;

  /// 采购单订的、收货单接受的、别张发票已经开的数量；采购单的单价（对不到采购单的行都是 null）
  final int? orderedQty;
  final int? acceptedQty;
  final int? otherInvoicedQty;
  final int? poUnitPriceSen;

  Json toJson() => {
    if (orderItemId != null) 'order_item_id': orderItemId,
    'description': description,
    'qty': qty,
    'unit_price_sen': unitPriceSen,
  };
}

/// get_supplier_invoice()
class SupplierInvoice {
  const SupplierInvoice({
    required this.summary,
    required this.lines,
    this.matchResult,
    this.shippingAllowedSen,
    this.shippingOverSen = 0,
    this.exceptionNote,
    this.disputeReason,
    this.voidReason,
    this.approvedByName,
    this.approvedAt,
    this.filePath,
    this.canEdit = false,
    this.canSubmit = false,
    this.canApprove = false,
    this.canDispute = false,
    this.canVoid = false,
  });

  factory SupplierInvoice.fromJson(Json j) {
    final match = asJsonOrNull(j['match']);
    final byNo = {for (final m in asJsonList(match?['lines'])) asInt(m['line_no']): m};
    final shipping = asJson(match?['shipping']);
    final a = asJson(j['actions']);
    return SupplierInvoice(
      summary: SupplierInvoiceSummary.fromJson(j),
      lines: [for (final l in asJsonList(j['lines'])) SupplierInvoiceLine.fromJson(l, byNo[asInt(l['line_no'])])],
      matchResult: asStringOrNull(match?['result']),
      shippingAllowedSen: asIntOrNull(shipping['allowed_sen']),
      shippingOverSen: asInt(shipping['over_sen']),
      exceptionNote: asStringOrNull(j['exception_note']),
      disputeReason: asStringOrNull(j['dispute_reason']),
      voidReason: asStringOrNull(j['void_reason']),
      approvedByName: asStringOrNull(j['approved_by_name']),
      approvedAt: asDateTimeOrNull(j['approved_at']),
      filePath: asStringOrNull(j['file_path']),
      canEdit: asBool(a['can_edit']),
      canSubmit: asBool(a['can_submit']),
      canApprove: asBool(a['can_approve']),
      canDispute: asBool(a['can_dispute']),
      canVoid: asBool(a['can_void']),
    );
  }

  final SupplierInvoiceSummary summary;
  final List<SupplierInvoiceLine> lines;

  /// 'matched' / 'exception'；还没对账 = null
  final String? matchResult;

  /// 采购单的运费里这张发票还可以开多少；[shippingOverSen] = 多开了多少（运费只算一次）
  final int? shippingAllowedSen;
  final int shippingOverSen;
  final String? exceptionNote;
  final String? disputeReason;
  final String? voidReason;
  final String? approvedByName;
  final DateTime? approvedAt;
  final String? filePath;
  final bool canEdit;
  final bool canSubmit;
  final bool canApprove;
  final bool canDispute;
  final bool canVoid;
}

// ---------------- 赊账条件 ----------------

enum TermsStatus { none, requested, approved, declined, revoked }

TermsStatus termsStatusFrom(Object? v) => switch (v?.toString()) {
  'requested' => TermsStatus.requested,
  'approved' => TermsStatus.approved,
  'declined' => TermsStatus.declined,
  'revoked' => TermsStatus.revoked,
  _ => TermsStatus.none,
};

/// list_credit_terms() 的一行：一对（公司、批发商）
class CreditTerms {
  const CreditTerms({
    required this.companyId,
    required this.companyName,
    required this.wholesalerId,
    required this.wholesalerName,
    required this.status,
    required this.creditDays,
    this.creditLimitSen,
    this.pendingCreditDays,
    this.pendingCreditLimitSen,
    this.requestedByName,
    this.requestedAt,
    required this.exposureSen,
    this.poCount = 0,
  });

  factory CreditTerms.fromJson(Json j) => CreditTerms(
    companyId: asStringOrNull(j['company_id']) ?? '',
    companyName: asStringOrNull(j['company_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    status: termsStatusFrom(j['status']),
    creditDays: asInt(j['credit_days']),
    creditLimitSen: asIntOrNull(j['credit_limit_sen']),
    pendingCreditDays: asIntOrNull(j['pending_credit_days']),
    pendingCreditLimitSen: asIntOrNull(j['pending_credit_limit_sen']),
    requestedByName: asStringOrNull(j['requested_by_name']),
    requestedAt: asDateTimeOrNull(j['requested_at']),
    exposureSen: asInt(j['exposure_sen']),
    poCount: asInt(j['po_count']),
  );

  final String companyId;
  final String companyName;
  final String wholesalerId;
  final String wholesalerName;

  /// 现在生效的状态（[TermsStatus.none] = 没谈过：货到付款）
  final TermsStatus status;

  /// 现在生效的天数（0 = 货到付款）、额度（null = 不限）
  final int creditDays;
  final int? creditLimitSen;

  /// 公司提出、等批发商回的新条件
  final int? pendingCreditDays;
  final int? pendingCreditLimitSen;
  final String? requestedByName;
  final DateTime? requestedAt;

  /// 额度已经用了多少：已批没付的发票 + 发出了还没开发票的采购单
  final int exposureSen;
  final int poCount;

  bool get hasPending => pendingCreditDays != null;
}

/// 可以选的赊账天数
const creditDayOptions = [7, 14, 30, 45, 60];

// ---------------- 月结单、付款 ----------------

class SupplierStatementSummary {
  const SupplierStatementSummary({
    required this.id,
    required this.statementNo,
    required this.companyId,
    required this.companyName,
    required this.wholesalerId,
    required this.wholesalerName,
    required this.periodMonth,
    required this.invoiceCount,
    required this.totalSen,
    required this.paidSen,
    required this.dueSen,
    required this.isSettled,
    this.nextDueDate,
  });

  factory SupplierStatementSummary.fromJson(Json j) => SupplierStatementSummary(
    id: asStringOrNull(j['id']) ?? '',
    statementNo: asStringOrNull(j['statement_no']) ?? '',
    companyId: asStringOrNull(j['company_id']) ?? '',
    companyName: asStringOrNull(j['company_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    periodMonth: asDateOrNull(j['period_month']) ?? DateTime(2000),
    invoiceCount: asInt(j['invoice_count']),
    totalSen: asInt(j['total_sen']),
    paidSen: asInt(j['paid_sen']),
    dueSen: asInt(j['due_sen']),
    isSettled: j['status'] == 'settled',
    nextDueDate: asDateOrNull(j['next_due_date']),
  );

  final String id;
  final String statementNo;
  final String companyId;
  final String companyName;
  final String wholesalerId;
  final String wholesalerName;
  final DateTime periodMonth;
  final int invoiceCount;
  final int totalSen;
  final int paidSen;
  final int dueSen;
  final bool isSettled;

  /// 还没付清的发票里最早的到期日
  final DateTime? nextDueDate;
}

class StatementLine {
  const StatementLine({
    required this.invoiceId,
    this.invoiceNo,
    required this.poNo,
    this.invoiceDate,
    this.dueDate,
    required this.totalSen,
    required this.paidSen,
    required this.dueSen,
    required this.status,
  });

  factory StatementLine.fromJson(Json j) => StatementLine(
    invoiceId: asStringOrNull(j['invoice_id']) ?? '',
    invoiceNo: asStringOrNull(j['invoice_no']),
    poNo: asStringOrNull(j['po_no']) ?? '',
    invoiceDate: asDateOrNull(j['invoice_date']),
    dueDate: asDateOrNull(j['due_date']),
    totalSen: asInt(j['total_sen']),
    paidSen: asInt(j['paid_sen']),
    dueSen: asInt(j['due_sen']),
    status: supplierInvoiceStatusFrom(j['status']),
  );

  final String invoiceId;
  final String? invoiceNo;
  final String poNo;
  final DateTime? invoiceDate;
  final DateTime? dueDate;
  final int totalSen;
  final int paidSen;
  final int dueSen;
  final SupplierInvoiceStatus status;
}

enum PaymentRecordStatus { recorded, confirmed, disputed }

class SupplierPayment {
  const SupplierPayment({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.wholesalerId,
    required this.wholesalerName,
    this.statementId,
    this.statementNo,
    required this.amountSen,
    this.paidOn,
    this.reference,
    this.recordedByName,
    required this.status,
    this.disputeReason,
    this.unallocatedSen = 0,
    this.createdAt,
  });

  factory SupplierPayment.fromJson(Json j) => SupplierPayment(
    id: asStringOrNull(j['id']) ?? '',
    companyId: asStringOrNull(j['company_id']) ?? '',
    companyName: asStringOrNull(j['company_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    statementId: asStringOrNull(j['statement_id']),
    statementNo: asStringOrNull(j['statement_no']),
    amountSen: asInt(j['amount_sen']),
    paidOn: asDateOrNull(j['paid_on']),
    reference: asStringOrNull(j['reference']),
    recordedByName: asStringOrNull(j['recorded_by_name']),
    status: switch (j['status']?.toString()) {
      'confirmed' => PaymentRecordStatus.confirmed,
      'disputed' => PaymentRecordStatus.disputed,
      _ => PaymentRecordStatus.recorded,
    },
    disputeReason: asStringOrNull(j['dispute_reason']),
    unallocatedSen: asInt(j['unallocated_sen']),
    createdAt: asDateTimeOrNull(j['created_at']),
  );

  final String id;
  final String companyId;
  final String companyName;
  final String wholesalerId;
  final String wholesalerName;
  final String? statementId;
  final String? statementNo;
  final int amountSen;
  final DateTime? paidOn;
  final String? reference;
  final String? recordedByName;

  /// recorded = 公司说付了，等批发商确认；confirmed = 批发商确认收到；disputed = 批发商说没收到
  final PaymentRecordStatus status;
  final String? disputeReason;
  final int unallocatedSen;
  final DateTime? createdAt;
}

/// get_supplier_statement()
class SupplierStatement {
  const SupplierStatement({
    required this.summary,
    required this.lines,
    required this.payments,
    required this.canRecordPayment,
  });

  factory SupplierStatement.fromJson(Json j) => SupplierStatement(
    summary: SupplierStatementSummary.fromJson(j),
    lines: asJsonList(j['lines']).map(StatementLine.fromJson).toList(),
    payments: asJsonList(j['payments']).map(SupplierPayment.fromJson).toList(),
    canRecordPayment: asBool(asJson(j['actions'])['can_record_payment']),
  );

  final SupplierStatementSummary summary;
  final List<StatementLine> lines;
  final List<SupplierPayment> payments;
  final bool canRecordPayment;
}

// ---------------- 批发商的「公司采购」首页 ----------------

/// 要开发票的采购单（get_seller_procurement_home().to_invoice 的一行）
class PoToInvoice {
  const PoToInvoice({required this.po, required this.companyName, required this.uninvoicedSen});

  factory PoToInvoice.fromJson(Json j) => PoToInvoice(
    po: PurchaseOrderSummary.fromJson(j),
    companyName: asStringOrNull(j['company_name']) ?? '',
    uninvoicedSen: asInt(j['uninvoiced_sen']),
  );

  final PurchaseOrderSummary po;
  final String companyName;

  /// 已经收货、还没开发票的货价
  final int uninvoicedSen;
}

class SellerProcurementHome {
  const SellerProcurementHome({
    required this.toInvoice,
    required this.statements,
    required this.paymentsToConfirm,
    required this.creditRequests,
    this.invoiceDrafts = 0,
    this.invoiceIssues = 0,
    this.rfqs = 0,
    this.rfqCounters = 0,
    this.rfqInvites = 0,
  });

  factory SellerProcurementHome.fromJson(Json j) {
    final c = asJson(j['counts']);
    return SellerProcurementHome(
      toInvoice: asJsonList(j['to_invoice']).map(PoToInvoice.fromJson).toList(),
      statements: asJsonList(j['statements']).map(SupplierStatementSummary.fromJson).toList(),
      paymentsToConfirm: asJsonList(j['payments_to_confirm']).map(SupplierPayment.fromJson).toList(),
      creditRequests: asJsonList(j['credit_requests']).map(CreditTerms.fromJson).toList(),
      invoiceDrafts: asInt(c['invoice_drafts']),
      invoiceIssues: asInt(c['invoice_issues']),
      rfqs: asInt(c['rfqs']),
      rfqCounters: asInt(c['rfq_counters']),
      rfqInvites: asInt(c['rfq_invites']),
    );
  }

  static const empty = SellerProcurementHome(toInvoice: [], statements: [], paymentsToConfirm: [], creditRequests: []);

  /// 换掉询价的数字（示范资料用）
  SellerProcurementHome withRfqs({required int rfqs, required int rfqCounters, int? rfqInvites}) => SellerProcurementHome(
    toInvoice: toInvoice,
    statements: statements,
    paymentsToConfirm: paymentsToConfirm,
    creditRequests: creditRequests,
    invoiceDrafts: invoiceDrafts,
    invoiceIssues: invoiceIssues,
    rfqs: rfqs,
    rfqCounters: rfqCounters,
    rfqInvites: rfqInvites ?? this.rfqInvites,
  );

  final List<PoToInvoice> toInvoice;

  /// 还没付清的月结单
  final List<SupplierStatementSummary> statements;

  /// 公司说付了、等我确认的
  final List<SupplierPayment> paymentsToConfirm;

  /// 等我回的赊账申请
  final List<CreditTerms> creditRequests;
  final int invoiceDrafts;

  /// 对不上 / 公司有疑问的发票
  final int invoiceIssues;

  /// 等我报价的询价（含进行中的竞价、等我回的还价）
  final int rfqs;

  /// 其中等我回的还价
  final int rfqCounters;

  /// 被邀请过的询价一共几张（有 = 首页显示「询价」，报过的、有结果的也看得到）
  final int rfqInvites;

  /// 没有采购单 / 发票 / 月结单这些事（只有询价的批发商不用看到「公司采购」那一块）
  bool get hasNoOrders =>
      toInvoice.isEmpty &&
      statements.isEmpty &&
      paymentsToConfirm.isEmpty &&
      creditRequests.isEmpty &&
      invoiceDrafts == 0 &&
      invoiceIssues == 0;

  /// 有没有任何公司采购的事（没有公司客户的批发商不用看到这一块）
  bool get isEmpty =>
      toInvoice.isEmpty &&
      statements.isEmpty &&
      paymentsToConfirm.isEmpty &&
      creditRequests.isEmpty &&
      invoiceDrafts == 0 &&
      invoiceIssues == 0 &&
      rfqs == 0 &&
      rfqInvites == 0;

  /// 要我做的事有几件
  int get todoCount => toInvoice.length + paymentsToConfirm.length + creditRequests.length + invoiceIssues + rfqs;
}

// ---------------- 给 AI 读的文件 ----------------

enum ProcDocKind { invoice, deliveryOrder, quote }

String procDocKindCode(ProcDocKind k) => switch (k) {
  ProcDocKind.deliveryOrder => 'delivery_order',
  ProcDocKind.quote => 'quote',
  ProcDocKind.invoice => 'invoice',
};

enum ProcDocStatus { processing, review, applied, failed }

/// 送货单预填的一行：AI 对到采购单的哪一行、读到几个（[qty] 已经夹在还没收的范围里）
class DeliveryOrderDraftLine {
  const DeliveryOrderDraftLine({required this.orderItemId, required this.qty, this.docQty});

  factory DeliveryOrderDraftLine.fromJson(Json j) => DeliveryOrderDraftLine(
    orderItemId: asStringOrNull(j['order_item_id']) ?? '',
    qty: asInt(j['qty']),
    docQty: asIntOrNull(j['doc_qty']),
  );

  final String orderItemId;
  final int qty;

  /// 文件上写的数量（可能比订的多）
  final int? docQty;
}

/// get_procurement_document()
class ProcurementDocument {
  const ProcurementDocument({
    required this.id,
    required this.kind,
    required this.status,
    this.errorCode,
    this.resultRef,
    this.deliveryOrderNo,
    this.lines = const [],
    this.unmatchedCount = 0,
    this.totalMismatch = false,
  });

  factory ProcurementDocument.fromJson(Json j) {
    final d = asJson(j['draft']);
    return ProcurementDocument(
      id: asStringOrNull(j['id']) ?? '',
      kind: switch (j['kind']?.toString()) {
        'delivery_order' => ProcDocKind.deliveryOrder,
        'quote' => ProcDocKind.quote,
        _ => ProcDocKind.invoice,
      },
      status: switch (j['status']?.toString()) {
        'review' => ProcDocStatus.review,
        'applied' => ProcDocStatus.applied,
        'failed' => ProcDocStatus.failed,
        _ => ProcDocStatus.processing,
      },
      errorCode: asStringOrNull(j['error_message']),
      resultRef: asStringOrNull(j['result_ref']),
      deliveryOrderNo: asStringOrNull(d['do_no']),
      lines: asJsonList(d['lines']).map(DeliveryOrderDraftLine.fromJson).toList(),
      unmatchedCount: asJsonList(d['unmatched']).length,
      totalMismatch: asBool(d['total_mismatch']),
    );
  }

  final String id;
  final ProcDocKind kind;
  final ProcDocStatus status;
  final String? errorCode;

  /// 发票：AI 建的发票草稿的 id；报价单：AI 建的报价草稿的 id
  final String? resultRef;

  /// 送货单：号码和每一行的预填
  final String? deliveryOrderNo;
  final List<DeliveryOrderDraftLine> lines;

  /// 送货单上有、采购单对不到的行有几行
  final int unmatchedCount;

  /// 发票：文件上写的总额跟算出来的不一样
  final bool totalMismatch;

  bool get isDone => status != ProcDocStatus.processing;
}
