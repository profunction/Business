import 'package:flutter/material.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// 收货、发票、付款（公司员工和批发商两边都用）的代码 → 三语文字和颜色
extension ReceivingText on L10n {
  String companyRejectReason(RejectReason? r) => switch (r) {
    RejectReason.damaged => companyRejectDamaged,
    RejectReason.wrongItem => companyRejectWrongItem,
    RejectReason.expired => companyRejectExpired,
    RejectReason.quality => companyRejectQuality,
    RejectReason.other || null => companyRejectOther,
  };

  String companyInvoiceStatus(SupplierInvoiceStatus s) => switch (s) {
    SupplierInvoiceStatus.draft => companyInvDraft,
    SupplierInvoiceStatus.submitted => companyInvSubmitted,
    SupplierInvoiceStatus.matched => companyInvMatched,
    SupplierInvoiceStatus.exception => companyInvException,
    SupplierInvoiceStatus.approved => companyInvApproved,
    SupplierInvoiceStatus.disputed => companyInvDisputed,
    SupplierInvoiceStatus.paid => companyInvPaid,
    SupplierInvoiceStatus.voided => companyInvVoid,
  };

  String companyMatchResult(MatchResult r) => switch (r) {
    MatchResult.matched => companyMatchOk,
    MatchResult.priceVariance => companyMatchPrice,
    MatchResult.qtyVariance => companyMatchQty,
    MatchResult.notReceived => companyMatchNotReceived,
    MatchResult.notOrdered => companyMatchNotOrdered,
  };

  String companyPaymentStatus(PaymentRecordStatus s) => switch (s) {
    PaymentRecordStatus.recorded => companyPayRecorded,
    PaymentRecordStatus.confirmed => companyPayConfirmed,
    PaymentRecordStatus.disputed => companyPayDisputed,
  };

  /// 记账条件：货到付款 / 记账 N 天
  String companyTerms(int creditDays) => creditDays == 0 ? companyTermsCod : companyTermsCredit(creditDays);
}

Color companyInvoiceColor(SupplierInvoiceStatus s) => switch (s) {
  SupplierInvoiceStatus.exception || SupplierInvoiceStatus.disputed => AppTheme.problem,
  SupplierInvoiceStatus.approved || SupplierInvoiceStatus.paid => AppTheme.confirm,
  SupplierInvoiceStatus.matched => AppTheme.seed,
  _ => AppTheme.textSecondary,
};

/// 'YYYY-MM-DD'（发票日期、到期日：服务器传的是马来西亚日期）
String companyDay(DateTime? d) =>
    d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 'YYYY-MM'（月结单的月份）
String companyMonth(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
