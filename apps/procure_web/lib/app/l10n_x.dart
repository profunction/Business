import 'package:flutter/widgets.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  L10n get l10n => L10n.of(this);
}

/// 服务器的代码（角色、方案、状态、错误……）→ 三语文字
extension L10nText on L10n {
  String get lang => localeName.split('_').first;

  String error(Object e) {
    final code = e is AppError ? e.code : 'UNKNOWN';
    return switch (code) {
      'NETWORK' => errNetwork,
      'AUTH' => errAuth,
      'NOT_ALLOWED' || 'NOT_LOGGED_IN' => errNotAllowed,
      'ROLE_MISMATCH' => errRoleMismatch,
      'COMPANY_NOT_FOUND' => errCompanyNotFound,
      'COMPANY_SUSPENDED' => errCompanySuspended,
      'COMPANY_PLAN_INACTIVE' => errPlanInactive,
      'PLAN_FEATURE_REQUIRED' => errPlanFeature,
      'PLAN_LIMIT_SITES' => errPlanLimitSites(e is AppError ? e.detail ?? '' : ''),
      'PLAN_LIMIT_USERS' => errPlanLimitUsers(e is AppError ? e.detail ?? '' : ''),
      'LAST_COMPANY_ADMIN' => errLastAdmin,
      'SITE_HAS_OPEN_DOCUMENTS' => errSiteOpenDocuments,
      'INVITE_NOT_FOUND' || 'MEMBER_NOT_FOUND' => errNotFound,
      'ALREADY_MEMBER' => errAlreadyMember,
      'INVALID_PHONE' => phoneInvalid,
      'SSM_ALREADY_REGISTERED' => errSsmRegistered,
      'INVALID_ZONE' => errInvalidZone,
      'INVALID_VALUE' when e is AppError && e.detail == 'auction_window' => errAuctionWindow,
      'INVALID_VALUE' when e is AppError && e.detail == 'quote_deadline' => errQuoteDeadline,
      'INVALID_VALUE' when e is AppError && e.detail == 'invites' => errRfqInvites,
      'INVALID_VALUE' when e is AppError && e.detail == 'lines' => errRfqLines,
      'INVALID_FIELD' || 'INVALID_VALUE' => errInvalidValue,
      'SHOP_NOT_FOUND' => errNotFound,
      'NOTHING_DUE' => errNothingDue,
      'PAYMENT_NOT_CONFIGURED' => errPaymentNotConfigured,
      'GATEWAY_UNAVAILABLE' || 'GATEWAY_AUTH_FAILED' || 'GATEWAY_REJECTED' || 'GATEWAY_BAD_RESPONSE' => errGateway,
      'TOO_MANY_PAYMENTS' => errTooManyPayments,
      'USE_REQUISITION' => errUseRequisition,
      'REQUISITION_NOT_FOUND' || 'PO_NOT_FOUND' || 'PRODUCT_NOT_FOUND' => errNotFound,
      'INVALID_REQUISITION_STATE' when e is AppError && e.detail == 'no_sourcing_lines' => errNoSourcingLines,
      'INVALID_REQUISITION_STATE' || 'INVALID_PO_STATE' => errStateChanged,
      'REQUISITION_EMPTY' => errReqEmpty,
      'REQUISITION_HAS_PROBLEMS' => errReqProblems,
      'PRICE_CHANGED' => errPriceChanged,
      'NO_ELIGIBLE_APPROVER' => errNoApprover(e is AppError ? e.detail ?? '1' : '1'),
      'STEP_ALREADY_DECIDED' => errStepDecided,
      'CANNOT_APPROVE_OWN' => errApproveOwn,
      'ALREADY_APPROVED_STEP' => errApprovedStep,
      'INVALID_NOTE' => errNeedReason,
      'OVER_RECEIPT' => errOverReceipt,
      'NOTHING_TO_INVOICE' => errNothingToInvoice,
      'DUPLICATE_INVOICE_NO' => errDuplicateInvoiceNo,
      'INVALID_SUPPLIER_INVOICE_STATE' => errInvoiceState,
      'INVALID_DAYS' => errInvalidDays,
      'INVALID_AMOUNT' => errInvalidAmount,
      'GRN_NOT_FOUND' || 'INVOICE_NOT_FOUND' || 'STATEMENT_NOT_FOUND' || 'TERMS_NOT_FOUND' => errNotFound,
      'INVALID_RULES' => errInvalidRules,
      'RFQ_NOT_FOUND' || 'BID_NOT_FOUND' || 'COUNTER_NOT_FOUND' => errNotFound,
      'RFQ_NOT_OPEN' => errRfqNotOpen,
      'INVALID_RFQ_STATE' => e is AppError && e.detail == 'sealed' ? errRfqSealed : errRfqState,
      'INVALID_BID_STATE' => errRfqState,
      'AUCTION_NEEDS_TWO' => errAuctionNeedsTwo,
      'COUNTER_LIMIT_REACHED' => errCounterLimit,
      'COUNTER_NOT_ALLOWED' => errCounterNotAllowed,
      'INVALID_AWARD' => errInvalidAward,
      'WHOLESALER_LOCKED' => errLocked,
      'USE_PURCHASE_ORDER' || 'USE_GOODS_RECEIPT' => errUsePo,
      'AI_NOT_CONFIGURED' => aiNotConfigured,
      'TOO_MANY_AI_RUNS' => aiTooMany,
      'AI_REFUSED' ||
      'AI_TRUNCATED' ||
      'AI_INVALID_OUTPUT' ||
      'AI_BUSY' ||
      'AI_UNAVAILABLE' ||
      'AI_TIMEOUT' => aiFailed,
      _ => errUnknown(code),
    };
  }

  String role(CompanyRole r) => switch (r) {
    CompanyRole.admin => roleAdmin,
    CompanyRole.approver => roleApprover,
    CompanyRole.finance => roleFinance,
    CompanyRole.requester => roleRequester,
  };

  String roleHelp(CompanyRole r) => switch (r) {
    CompanyRole.admin => roleAdminHelp,
    CompanyRole.approver => roleApproverHelp,
    CompanyRole.finance => roleFinanceHelp,
    CompanyRole.requester => roleRequesterHelp,
  };

  /// 角色按固定顺序、用顿号接起来
  String roles(Iterable<CompanyRole> rs) =>
      CompanyRole.values.where(rs.contains).map(role).join(lang == 'zh' ? '、' : ', ');

  String companyType(CompanyType t) => switch (t) {
    CompanyType.corporate => typeCorporate,
    CompanyType.factory => typeFactory,
    CompanyType.hotel => typeHotel,
    CompanyType.restaurantChain => typeRestaurantChain,
    CompanyType.glc => typeGlc,
    CompanyType.other => typeOther,
  };

  String subscription(SubscriptionState s) => switch (s) {
    SubscriptionState.trialing => subTrialing,
    SubscriptionState.active => subActive,
    SubscriptionState.pastDue => subPastDue,
    SubscriptionState.lapsed => subLapsed,
    SubscriptionState.none => subNone,
  };

  String cycle(BillingCycle c) => switch (c) {
    BillingCycle.monthly => cycleMonthly,
    BillingCycle.annual => cycleAnnual,
  };

  /// 一期：「/ 月」「/ 年」
  String perCycle(BillingCycle c) => switch (c) {
    BillingCycle.monthly => perMonth,
    BillingCycle.annual => perYear,
  };

  String planName(String code) => switch (code) {
    'co_trial' => planTrial,
    'co_starter' => planStarter,
    'co_pro' => planPro,
    'co_enterprise' => planEnterprise,
    _ => code,
  };

  String feature(String code) => switch (code) {
    CompanyFeature.requisitions => featRequisitions,
    CompanyFeature.multiTier => featMultiTier,
    CompanyFeature.budgets => featBudgets,
    CompanyFeature.rfq => featRfq,
    CompanyFeature.reverseAuction => featReverseAuction,
    CompanyFeature.aiInsights => featAiInsights,
    CompanyFeature.aiSpend => featAiSpend,
    CompanyFeature.statements => featStatements,
    _ => code,
  };

  String invoiceStatus(String s) => switch (s) {
    'issued' => invIssued,
    'overdue' => invOverdue,
    'paid' => invPaid,
    'void' => invVoid,
    _ => s,
  };

  String paymentStatus(PaymentStatus s) => switch (s) {
    PaymentStatus.pending => payPending,
    PaymentStatus.paid => payPaid,
    PaymentStatus.failed => payFailed,
    PaymentStatus.refunded => payRefunded,
  };

  String unit(SellUnit u) => switch (u) {
    SellUnit.carton => unitCarton,
    SellUnit.pack => unitPack,
    SellUnit.bag => unitBag,
    SellUnit.roll => unitRoll,
    SellUnit.bundle => unitBundle,
    SellUnit.box => unitBox,
    SellUnit.piece || SellUnit.unknown => unitPiece,
    SellUnit.dozen => unitDozen,
    SellUnit.kg => unitKg,
  };

  /// 收件箱一条的标题和内容（payload 是服务器排通知时放的）
  ({String title, String body}) inboxText(InboxItem i) {
    final p = i.payload;
    String s(String k) => asStringOrNull(p[k]) ?? '';
    String money(String k) => formatRm(asInt(p[k]));
    return switch (i.eventType) {
      'company_invoice_issued' => (
        title: inboxInvoiceIssued(s('invoice_no')),
        body: inboxInvoiceIssuedBody(money('amount_sen'), fmtDay(asDateOrNull(p['due_date']))),
      ),
      'company_invoice_overdue' => (
        title: inboxInvoiceOverdue(s('invoice_no')),
        body: inboxInvoiceOverdueBody(money('amount_sen'), fmtDateTime(asDateTimeOrNull(p['grace_until']))),
      ),
      'company_trial_ending' => (
        title: inboxTrialEnding,
        body: asBool(p['plan_chosen'])
            ? inboxTrialEndingChosen(fmtDateTime(asDateTimeOrNull(p['trial_ends_at'])))
            : inboxTrialEndingBody(fmtDateTime(asDateTimeOrNull(p['trial_ends_at']))),
      ),
      'payment_received' => (title: inboxPaid(money('amount_sen')), body: inboxPaidBody(s('invoice_no'))),
      'pr_submitted' => (
        title: inboxPrSubmitted(s('pr_no')),
        body: inboxPrSubmittedBody(s('requester_name'), s('shop_name'), money('total_sen')),
      ),
      'pr_approved' => (title: inboxPrApproved(s('pr_no')), body: money('total_sen')),
      'pr_returned' => (title: inboxPrReturned(s('pr_no')), body: inboxPrReason(s('by_name'), s('reason'))),
      'pr_rejected' => (title: inboxPrRejected(s('pr_no')), body: inboxPrReason(s('by_name'), s('reason'))),
      'po_issued' => (title: inboxPoIssued(s('pr_no')), body: asStringList(p['po_nos']).join(', ')),
      'po_issue_blocked' => (
        title: inboxPoBlocked(s('pr_no')),
        body: switch (s('reason')) {
          'REAPPROVAL_REQUIRED' => inboxPoBlockedReapproval,
          'OUT_OF_STOCK' when p['po_no'] != null => inboxPoBlockedSupplier(s('wholesaler_name'), s('po_no')),
          _ => inboxPoBlockedSkipped,
        },
      ),
      'invoice_submitted' => (
        title: inboxInvoiceSubmitted(s('invoice_no')),
        body: inboxInvoiceBody(s('wholesaler_name'), money('total_sen'), s('po_no')),
      ),
      'invoice_exception' => (
        title: inboxInvoiceException(s('invoice_no')),
        body: inboxInvoiceBody(s('wholesaler_name'), money('total_sen'), s('po_no')),
      ),
      'supplier_invoice_due' => (
        title: inboxInvoiceDue(s('invoice_no')),
        body: inboxInvoiceDueBody(s('wholesaler_name'), money('due_sen'), fmtDay(asDateOrNull(p['due_date']))),
      ),
      'statement_issued' => (
        title: inboxStatement(s('statement_no')),
        body: inboxStatementBody(s('wholesaler_name'), money('due_sen')),
      ),
      'credit_terms_decided' => (
        title: inboxCreditDecided(s('wholesaler_name')),
        body: p['status'] == 'revoked'
            ? inboxCreditRevoked
            : p['approved'] == true
            ? inboxCreditApproved(asInt(p['credit_days']))
            : inboxCreditDeclined,
      ),
      'supplier_payment_confirmed' => (
        title: inboxPaymentConfirmed(s('wholesaler_name'), money('amount_sen')),
        body: fmtDay(asDateOrNull(p['paid_on'])),
      ),
      'supplier_payment_disputed' => (
        title: inboxPaymentDisputed(s('wholesaler_name'), money('amount_sen')),
        body: s('reason'),
      ),
      'po_auto_received' => (title: inboxAutoReceived(s('po_no')), body: inboxAutoReceivedBody(s('shop_name'))),
      // 第 4 期：询价。sealed 的通知没有 total_sen（数据库不给）
      'rfq_bid_received' => (
        title: inboxRfqBid(s('rfq_no')),
        body: p['counter'] == 'accepted'
            ? inboxRfqCounterAccepted(s('wholesaler_name'), money('total_sen'))
            : p['counter'] == 'rejected'
            ? inboxRfqCounterRejected(s('wholesaler_name'))
            : p['total_sen'] == null
            ? inboxRfqBidSealed(s('wholesaler_name'))
            : inboxRfqBidBody(s('wholesaler_name'), money('total_sen')),
      ),
      'rfq_closed' => (
        title: inboxRfqClosed(s('rfq_no')),
        body: p['award_rejected'] == true
            ? inboxRfqAwardRejected(s('pr_no'))
            : inboxRfqClosedBody(asInt(p['bid_count'])),
      ),
      _ => (title: inboxGeneric, body: s('message')),
    };
  }
}

/// 服务器的时间是 UTC；画面一律显示马来西亚时间（UTC+8，没有夏令时）
DateTime myt(DateTime t) => t.toUtc().add(const Duration(hours: 8));

String _two(int n) => n.toString().padLeft(2, '0');

/// '2026-11-26'
String fmtDate(DateTime? d) => d == null ? '' : '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// '2026-11-26 14:05'（马来西亚时间）
String fmtDateTime(DateTime? t) {
  if (t == null) return '';
  final m = myt(t);
  return '${fmtDate(m)} ${_two(m.hour)}:${_two(m.minute)}';
}

/// '2026-11'（月结单的月份）
String fmtMonth(DateTime d) => '${d.year}-${_two(d.month)}';

/// 日期（服务器传的是马来西亚日期，不用转时区）
String fmtDay(DateTime? d) => fmtDate(d);
