import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:wholesale_core/wholesale_core.dart';

import 'session.dart';
import 'url_opener.dart';

/// main.dart / main_demo.dart 里用真正的值覆盖
final apiProvider = Provider<ProcureApi>((ref) => throw UnimplementedError('apiProvider'));
final sessionProvider = ChangeNotifierProvider<ProcureSession>((ref) => throw UnimplementedError('sessionProvider'));

/// 开付款页（测试换成假的）
final urlOpenerProvider = Provider<UrlOpener>((ref) => platformUrlOpener());

/// 现在看的那一家公司的 id（换公司 → 下面的资料全部重读）
final currentCompanyIdProvider = Provider<String?>((ref) => ref.watch(sessionProvider.select((s) => s.company?.id)));

final companyContextProvider = FutureProvider.autoDispose.family<CompanyContext, String>(
  (ref, id) => ref.watch(apiProvider).getCompanyContext(id),
);

final membersProvider = FutureProvider.autoDispose.family<CompanyMembers, String>(
  (ref, id) => ref.watch(apiProvider).listMembers(id),
);

final billingProvider = FutureProvider.autoDispose.family<CompanyBilling, String>(
  (ref, id) => ref.watch(apiProvider).getCompanyBilling(id),
);

final inboxProvider = FutureProvider.autoDispose<InboxPage>((ref) => ref.watch(apiProvider).listInbox(limit: 50));

final zonesProvider = FutureProvider.autoDispose<List<Zone>>((ref) => ref.watch(apiProvider).listZones());

final regionsProvider = FutureProvider.autoDispose<List<Region>>((ref) => ref.watch(apiProvider).listRegions());

typedef OfferQuery = ({String shopId, String search});

/// 比价：分店的 id 当 shop_id 叫 get_offers（价钱看公司的订阅）
final offersProvider = FutureProvider.autoDispose.family<List<Offer>, OfferQuery>(
  (ref, q) => ref.watch(apiProvider).getOffers(q.shopId, search: q.search.trim().isEmpty ? null : q.search.trim()),
);

// ---------------- 第 2 期：申请单、审批、采购单、审批规则、预算 ----------------

/// status = null：全部
typedef RequisitionQuery = ({String companyId, RequisitionStatus? status, bool mine});

final requisitionsProvider = FutureProvider.autoDispose.family<List<RequisitionSummary>, RequisitionQuery>(
  (ref, q) => ref.watch(apiProvider).listRequisitions(q.companyId, statuses: {?q.status}, mine: q.mine),
);

/// 轮到我批的
final approvalsProvider = FutureProvider.autoDispose.family<List<RequisitionSummary>, String>(
  (ref, companyId) => ref.watch(apiProvider).listMyApprovals(companyId: companyId),
);

final requisitionProvider = FutureProvider.autoDispose.family<Requisition, String>(
  (ref, id) => ref.watch(apiProvider).getRequisition(id),
);

/// 审批助手的 AI 说明（Edge Function procurement-insights）。申请单里已经有说明就不用叫
final approverBriefProvider = FutureProvider.autoDispose.family<AiBriefResult, String>(
  (ref, id) => ref.watch(apiProvider).requestApproverBrief(id),
);

typedef PurchaseOrderQuery = ({String companyId, PoStatus? status});

final purchaseOrdersProvider = FutureProvider.autoDispose.family<List<PurchaseOrderSummary>, PurchaseOrderQuery>(
  (ref, q) => ref.watch(apiProvider).listPurchaseOrders(q.companyId, statuses: {?q.status}),
);

final purchaseOrderProvider = FutureProvider.autoDispose.family<PurchaseOrder, String>(
  (ref, id) => ref.watch(apiProvider).getPurchaseOrder(id),
);

final approvalRulesProvider = FutureProvider.autoDispose.family<ApprovalRulesData, String>(
  (ref, companyId) => ref.watch(apiProvider).getApprovalRules(companyId),
);

/// 这个月的预算
final budgetsProvider = FutureProvider.autoDispose.family<BudgetStatus, String>(
  (ref, companyId) => ref.watch(apiProvider).getBudgetStatus(companyId),
);

// ---------------- 第 3 期：收货、发票和对账、赊账、月结单、付款 ----------------

/// status = null：全部
typedef InvoiceQuery = ({String companyId, SupplierInvoiceStatus? status});

final supplierInvoicesProvider = FutureProvider.autoDispose.family<List<SupplierInvoiceSummary>, InvoiceQuery>(
  (ref, q) => ref.watch(apiProvider).listSupplierInvoices(companyId: q.companyId, statuses: {?q.status}),
);

final supplierInvoiceProvider = FutureProvider.autoDispose.family<SupplierInvoice, String>(
  (ref, id) => ref.watch(apiProvider).getSupplierInvoice(id),
);

final creditTermsProvider = FutureProvider.autoDispose.family<List<CreditTerms>, String>(
  (ref, companyId) => ref.watch(apiProvider).listCreditTerms(companyId: companyId),
);

final supplierStatementsProvider = FutureProvider.autoDispose.family<List<SupplierStatementSummary>, String>(
  (ref, companyId) => ref.watch(apiProvider).listSupplierStatements(companyId: companyId),
);

final supplierStatementProvider = FutureProvider.autoDispose.family<SupplierStatement, String>(
  (ref, id) => ref.watch(apiProvider).getSupplierStatement(id),
);

final supplierPaymentsProvider = FutureProvider.autoDispose.family<List<SupplierPayment>, String>(
  (ref, companyId) => ref.watch(apiProvider).listSupplierPayments(companyId: companyId),
);

// ---------------- 第 4 期：询价、报价、还价、竞价、中标 ----------------

/// status = null：全部
typedef RfqQuery = ({String companyId, RfqStatus? status});

final rfqsProvider = FutureProvider.autoDispose.family<List<RfqSummary>, RfqQuery>(
  (ref, q) => ref.watch(apiProvider).listRfqs(q.companyId, statuses: {?q.status}),
);

final rfqProvider = FutureProvider.autoDispose.family<Rfq, String>((ref, id) => ref.watch(apiProvider).getRfq(id));

final rfqComparisonProvider = FutureProvider.autoDispose.family<RfqComparison, String>(
  (ref, id) => ref.watch(apiProvider).getRfqComparison(id),
);

final rfqSuggestionsProvider = FutureProvider.autoDispose.family<List<RfqSupplierSuggestion>, String>(
  (ref, id) => ref.watch(apiProvider).suggestRfqSuppliers(id),
);

/// 询价变了：列表、这一张、比较表、建议名单都重读
void refreshRfqs(WidgetRef ref, {String? rfqId}) {
  ref.invalidate(rfqsProvider);
  ref.invalidate(rfqSuggestionsProvider);
  if (rfqId != null) {
    ref.invalidate(rfqProvider(rfqId));
    ref.invalidate(rfqComparisonProvider(rfqId));
  } else {
    ref.invalidate(rfqProvider);
    ref.invalidate(rfqComparisonProvider);
  }
}

/// 收货单 / 发票 / 付款 / 赊账变了：相关的列表和首页的数字都重读
void refreshReceiving(WidgetRef ref) {
  ref.invalidate(purchaseOrdersProvider);
  ref.invalidate(purchaseOrderProvider);
  ref.invalidate(supplierInvoicesProvider);
  ref.invalidate(supplierInvoiceProvider);
  ref.invalidate(creditTermsProvider);
  ref.invalidate(supplierStatementsProvider);
  ref.invalidate(supplierStatementProvider);
  ref.invalidate(supplierPaymentsProvider);
  ref.invalidate(budgetsProvider);
  ref.invalidate(companyContextProvider);
}

/// 申请单 / 采购单变了：列表、待我审批、首页的数字、预算都重读
void refreshProcurement(WidgetRef ref, {String? requisitionId}) {
  ref.invalidate(requisitionsProvider);
  ref.invalidate(approvalsProvider);
  ref.invalidate(purchaseOrdersProvider);
  ref.invalidate(purchaseOrderProvider);
  ref.invalidate(budgetsProvider);
  ref.invalidate(companyContextProvider);
  if (requisitionId != null) {
    ref.invalidate(requisitionProvider(requisitionId));
    ref.invalidate(approverBriefProvider(requisitionId));
  } else {
    ref.invalidate(requisitionProvider);
  }
}
