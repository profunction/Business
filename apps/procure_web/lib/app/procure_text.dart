import 'package:flutter/material.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../l10n/app_localizations.dart';
import 'l10n_x.dart';
import 'theme.dart';

/// 申请单、审批、采购单的代码（状态、警告、问题……）→ 三语文字和颜色
extension ProcureText on L10n {
  String reqStatus(RequisitionStatus s) => switch (s) {
    RequisitionStatus.draft => reqDraft,
    RequisitionStatus.pendingApproval => reqPending,
    RequisitionStatus.returned => reqReturned,
    RequisitionStatus.rejected => reqRejected,
    RequisitionStatus.approved => reqApproved,
    RequisitionStatus.partiallyOrdered => reqPartiallyOrdered,
    RequisitionStatus.ordered => reqOrdered,
    RequisitionStatus.closed => reqClosed,
    RequisitionStatus.cancelled => reqCancelled,
  };

  String poStatus(PoStatus s) => switch (s) {
    PoStatus.issued => poIssued,
    PoStatus.acknowledged => poAcknowledged,
    PoStatus.partiallyReceived => poPartiallyReceived,
    PoStatus.received => poReceived,
    PoStatus.closed => poClosed,
    PoStatus.cancelled => poCancelled,
  };

  String supplierInvoiceStatus(SupplierInvoiceStatus s) => switch (s) {
    SupplierInvoiceStatus.draft => invStDraft,
    SupplierInvoiceStatus.submitted => invStSubmitted,
    SupplierInvoiceStatus.matched => invStMatched,
    SupplierInvoiceStatus.exception => invStException,
    SupplierInvoiceStatus.approved => invStApproved,
    SupplierInvoiceStatus.disputed => invStDisputed,
    SupplierInvoiceStatus.paid => invStPaid,
    SupplierInvoiceStatus.voided => invStVoid,
  };

  String matchResult(MatchResult r) => switch (r) {
    MatchResult.matched => matchMatched,
    MatchResult.priceVariance => matchPrice,
    MatchResult.qtyVariance => matchQty,
    MatchResult.notReceived => matchNotReceived,
    MatchResult.notOrdered => matchNotOrdered,
  };

  String rejectReason(RejectReason? r) => switch (r) {
    RejectReason.damaged => rejectDamaged,
    RejectReason.wrongItem => rejectWrongItem,
    RejectReason.expired => rejectExpired,
    RejectReason.quality => rejectQuality,
    RejectReason.other || null => rejectOther,
  };

  String supplierPaymentStatus(PaymentRecordStatus s) => switch (s) {
    PaymentRecordStatus.recorded => payStRecorded,
    PaymentRecordStatus.confirmed => payStConfirmed,
    PaymentRecordStatus.disputed => payStDisputed,
  };

  /// 批发商那边的订单状态
  String orderStatus(OrderStatus s) => switch (s) {
    OrderStatus.pending => orderPending,
    OrderStatus.confirmed => orderConfirmed,
    OrderStatus.outOfStock => orderOutOfStock,
    OrderStatus.delivering => orderDelivering,
    OrderStatus.delivered => orderDelivered,
    OrderStatus.cancelled => orderCancelled,
  };

  String lineStatus(String s) => switch (s) {
    'sourcing' => lineSourcing,
    'ordered' => lineOrdered,
    'cancelled' => lineCancelled,
    _ => lineOpen,
  };

  String severity(FlagSeverity s) => switch (s) {
    FlagSeverity.high => sevHigh,
    FlagSeverity.medium => sevMedium,
    FlagSeverity.low => sevLow,
  };

  String decision(ApprovalDecision d) => switch (d) {
    ApprovalDecision.pending => decPending,
    ApprovalDecision.approved => decApproved,
    ApprovalDecision.rejected => decRejected,
    ApprovalDecision.returned => decReturned,
    ApprovalDecision.skipped => decSkipped,
  };

  String recommendation(AiRecommendation r) => switch (r) {
    AiRecommendation.approve => aiApprove,
    AiRecommendation.review => aiReview,
    AiRecommendation.reject => aiReject,
  };

  /// 报价的问题（跟购物车一样的代码）
  String problem(CartProblem p) => switch (p) {
    CartProblem.productUnavailable => probUnavailable,
    CartProblem.notDelivering => probNotDelivering,
    CartProblem.wholesalerLocked => probLocked,
    CartProblem.outOfStock => probOutOfStock,
    CartProblem.belowMinQty => probBelowMinQty,
    CartProblem.belowMinOrder => probBelowMinOrder,
    CartProblem.unknown => probUnknown,
  };

  String problemCode(String code) => problem(cartProblemFrom(code) ?? CartProblem.unknown);

  /// 这一层谁批：指定的人，或角色
  String approver(ApprovalStep a) =>
      a.isAuto ? stepAuto : a.approverName ?? role(a.approverRole ?? CompanyRole.approver);

  String flagTitle(String code) => switch (code) {
    InsightCode.splitSuspected => flagSplit,
    InsightCode.overBudget => flagOverBudget,
    InsightCode.priceAboveBenchmark => flagAboveBenchmark,
    InsightCode.priceAboveLastPaid => flagAboveLastPaid,
    InsightCode.cheaperOfferAvailable => flagCheaper,
    InsightCode.unusualQty => flagUnusualQty,
    InsightCode.newSupplier => flagNewSupplier,
    InsightCode.freeTextLines => flagFreeText,
    _ => code,
  };

  /// 警告的说明：数字都是数据库算好的（不是 AI）
  String flagBody(InsightFlag f) {
    String per(String k) => formatSen(f.perPieceSen(k) ?? 0);
    String pct(String k) => f.text(k) ?? '';
    return switch (f.code) {
      InsightCode.splitSuspected => flagSplitBody(
        f.related.length,
        f.related.map((r) => '${r.prNo}（${formatRm(r.totalSen)}）').join(lang == 'zh' ? '、' : ', '),
        formatRm(f.sen('combined_total_sen') ?? 0),
        formatRm(f.sen('limit_sen') ?? 0),
      ),
      InsightCode.overBudget => flagOverBudgetBody(
        formatRm(f.sen('amount_sen') ?? 0),
        formatRm(f.sen('used_sen') ?? 0),
        formatRm(-(f.sen('after_sen') ?? 0)),
      ),
      InsightCode.priceAboveBenchmark => flagAboveBenchmarkBody(
        per('line_millisen'),
        per('median_millisen'),
        pct('pct_above'),
      ),
      InsightCode.priceAboveLastPaid => flagAboveLastPaidBody(
        per('line_millisen'),
        f.text('last_date') ?? '',
        per('last_millisen'),
        pct('pct_above'),
      ),
      InsightCode.cheaperOfferAvailable => flagCheaperBody(
        f.text('best_wholesaler_name') ?? '',
        per('best_millisen'),
        per('chosen_millisen'),
        pct('pct_cheaper'),
      ),
      InsightCode.unusualQty => flagUnusualQtyBody(
        f.sen('base_qty') ?? 0,
        f.sen('history_count') ?? 0,
        f.sen('median_base_qty') ?? 0,
      ),
      InsightCode.newSupplier => flagNewSupplierBody(f.text('wholesaler_name') ?? ''),
      InsightCode.freeTextLines => flagFreeTextBody(f.sen('count') ?? 0),
      _ => '',
    };
  }

  /// 时间线的一条
  String eventText(RequisitionEvent e) => switch (e.action) {
    'create' => evCreate,
    'submit' => e.toStatus == RequisitionStatus.approved ? evSubmitAuto : evSubmit,
    'approve' => e.toStatus == RequisitionStatus.approved ? evApproveFinal : evApprove,
    'return' => evReturn,
    'reject' => evReject,
    'cancel' => evCancel,
    'issue_po' => evIssue,
    'reapproval' => evReapproval,
    _ => e.toStatus == null ? e.action : reqStatus(e.toStatus!),
  };

  /// 时间线的备注：服务器写的代码不显示（上面那一行已经说了）
  String? eventNote(RequisitionEvent e) {
    final n = e.note;
    if (n == null || RegExp(r'^[A-Z_]+( \d+)?$').hasMatch(n)) return null;
    return n;
  }
}

extension ProcureColors on ProcureTheme {
  static Color requisition(RequisitionStatus s) => switch (s) {
    RequisitionStatus.draft => ProcureTheme.neutral,
    RequisitionStatus.pendingApproval => ProcureTheme.caution,
    RequisitionStatus.returned => ProcureTheme.caution,
    RequisitionStatus.rejected => ProcureTheme.problem,
    RequisitionStatus.approved => ProcureTheme.info,
    RequisitionStatus.partiallyOrdered => ProcureTheme.info,
    RequisitionStatus.ordered => ProcureTheme.good,
    RequisitionStatus.closed => ProcureTheme.neutral,
    RequisitionStatus.cancelled => ProcureTheme.neutral,
  };

  static Color purchaseOrder(PoStatus s) => switch (s) {
    PoStatus.issued => ProcureTheme.caution,
    PoStatus.acknowledged => ProcureTheme.info,
    PoStatus.partiallyReceived => ProcureTheme.info,
    PoStatus.received => ProcureTheme.good,
    PoStatus.closed => ProcureTheme.neutral,
    PoStatus.cancelled => ProcureTheme.neutral,
  };

  static Color invoice(SupplierInvoiceStatus s) => switch (s) {
    SupplierInvoiceStatus.draft || SupplierInvoiceStatus.submitted => ProcureTheme.neutral,
    SupplierInvoiceStatus.matched => ProcureTheme.info,
    SupplierInvoiceStatus.exception || SupplierInvoiceStatus.disputed => ProcureTheme.problem,
    SupplierInvoiceStatus.approved || SupplierInvoiceStatus.paid => ProcureTheme.good,
    SupplierInvoiceStatus.voided => ProcureTheme.neutral,
  };

  static Color order(OrderStatus s) => switch (s) {
    OrderStatus.pending => ProcureTheme.caution,
    OrderStatus.confirmed || OrderStatus.delivering => ProcureTheme.info,
    OrderStatus.delivered => ProcureTheme.good,
    OrderStatus.outOfStock => ProcureTheme.problem,
    OrderStatus.cancelled => ProcureTheme.neutral,
  };

  static Color severity(FlagSeverity s) => switch (s) {
    FlagSeverity.high => ProcureTheme.problem,
    FlagSeverity.medium => ProcureTheme.caution,
    FlagSeverity.low => ProcureTheme.neutral,
  };

  static IconData severityIcon(FlagSeverity s) => switch (s) {
    FlagSeverity.high => Icons.error_outline,
    FlagSeverity.medium => Icons.warning_amber_outlined,
    FlagSeverity.low => Icons.info_outline,
  };
}
