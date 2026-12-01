import 'package:flutter/material.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// 公司采购（申请单、审批）的代码 → 三语文字和颜色
extension CompanyText on L10n {
  String companyReqStatus(RequisitionStatus s) => switch (s) {
    RequisitionStatus.draft => companyReqDraft,
    RequisitionStatus.pendingApproval => companyReqPending,
    RequisitionStatus.returned => companyReqReturned,
    RequisitionStatus.rejected => companyReqRejected,
    RequisitionStatus.approved => companyReqApproved,
    RequisitionStatus.partiallyOrdered => companyReqPartiallyOrdered,
    RequisitionStatus.ordered => companyReqOrdered,
    RequisitionStatus.closed => companyReqClosed,
    RequisitionStatus.cancelled => companyReqCancelled,
  };

  String companySeverity(FlagSeverity s) => switch (s) {
    FlagSeverity.high => companySevHigh,
    FlagSeverity.medium => companySevMedium,
    FlagSeverity.low => companySevLow,
  };

  String companyFlagTitle(String code) => switch (code) {
    InsightCode.splitSuspected => companyFlagSplit,
    InsightCode.overBudget => companyFlagOverBudget,
    InsightCode.priceAboveBenchmark => companyFlagAboveBenchmark,
    InsightCode.priceAboveLastPaid => companyFlagAboveLastPaid,
    InsightCode.cheaperOfferAvailable => companyFlagCheaper,
    InsightCode.unusualQty => companyFlagUnusualQty,
    InsightCode.newSupplier => companyFlagNewSupplier,
    InsightCode.freeTextLines => companyFlagFreeText,
    _ => code,
  };

  /// 警告的说明：数字都是数据库算好的（不是 AI）
  String companyFlagBody(InsightFlag f) {
    String per(String k) => formatSen(f.perPieceSen(k) ?? 0);
    String pct(String k) => f.text(k) ?? '';
    return switch (f.code) {
      InsightCode.splitSuspected => companyFlagSplitBody(
        f.related.length,
        formatRm(f.sen('combined_total_sen') ?? 0),
        formatRm(f.sen('limit_sen') ?? 0),
      ),
      InsightCode.overBudget => companyFlagOverBudgetBody(
        formatRm(f.sen('amount_sen') ?? 0),
        formatRm(-(f.sen('after_sen') ?? 0)),
      ),
      InsightCode.priceAboveBenchmark => companyFlagAboveBenchmarkBody(
        per('line_millisen'),
        per('median_millisen'),
        pct('pct_above'),
      ),
      InsightCode.priceAboveLastPaid => companyFlagAboveLastPaidBody(
        per('line_millisen'),
        per('last_millisen'),
        pct('pct_above'),
      ),
      InsightCode.cheaperOfferAvailable => companyFlagCheaperBody(
        f.text('best_wholesaler_name') ?? '',
        per('best_millisen'),
        pct('pct_cheaper'),
      ),
      InsightCode.unusualQty => companyFlagUnusualQtyBody(f.sen('base_qty') ?? 0, f.sen('median_base_qty') ?? 0),
      InsightCode.newSupplier => companyFlagNewSupplierBody(f.text('wholesaler_name') ?? ''),
      InsightCode.freeTextLines => companyFlagFreeTextBody(f.sen('count') ?? 0),
      _ => '',
    };
  }

  String companyProblem(CartProblem p) => switch (p) {
    CartProblem.productUnavailable => companyProbUnavailable,
    CartProblem.notDelivering => companyProbNotDelivering,
    CartProblem.wholesalerLocked => companyProbLocked,
    CartProblem.outOfStock => companyProbOutOfStock,
    CartProblem.belowMinQty => companyProbMinQty,
    CartProblem.belowMinOrder => companyProbMinOrder,
    CartProblem.unknown => companyProbOther,
  };

  String companyRecommendation(AiRecommendation r) => switch (r) {
    AiRecommendation.approve => companyAiApprove,
    AiRecommendation.review => companyAiReview,
    AiRecommendation.reject => companyAiReject,
  };
}

Color companyReqColor(RequisitionStatus s) => switch (s) {
  RequisitionStatus.pendingApproval || RequisitionStatus.returned => AppTheme.caution,
  RequisitionStatus.rejected => AppTheme.problem,
  RequisitionStatus.approved || RequisitionStatus.partiallyOrdered => AppTheme.seed,
  RequisitionStatus.ordered => AppTheme.confirm,
  _ => AppTheme.textSecondary,
};

Color companySeverityColor(FlagSeverity s) => switch (s) {
  FlagSeverity.high => AppTheme.problem,
  FlagSeverity.medium => AppTheme.caution,
  FlagSeverity.low => AppTheme.textSecondary,
};
