import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/providers.dart';

/// 我是成员的公司（get_my_context.companies）。小店老板 = 空的
final myCompaniesProvider = Provider<List<MyCompany>>(
  (ref) => ref.watch(sessionProvider.select((s) => s.context?.companies ?? const <MyCompany>[])),
);

/// 轮到我批的申请单（我全部的公司）
final companyApprovalsProvider = FutureProvider.autoDispose<List<RequisitionSummary>>(
  (ref) => ref.watch(apiProvider).listMyApprovals(),
);

/// 我开的申请单（一家公司）
final companyMyRequisitionsProvider = FutureProvider.autoDispose.family<List<RequisitionSummary>, String>(
  (ref, companyId) => ref.watch(apiProvider).listRequisitions(companyId, mine: true),
);

final companyRequisitionProvider = FutureProvider.autoDispose.family<Requisition, String>(
  (ref, id) => ref.watch(apiProvider).getRequisition(id),
);

/// 审批助手的 AI 说明（申请单里已经有就不用叫）
final companyBriefProvider = FutureProvider.autoDispose.family<AiBriefResult, String>(
  (ref, id) => ref.watch(apiProvider).requestApproverBrief(id),
);

typedef SiteOfferQuery = ({String siteId, String search});

/// 一个分店能买的商品（get_offers，分店的 id 当 shop_id；价钱看公司的方案）
final companyOffersProvider = FutureProvider.autoDispose.family<List<Offer>, SiteOfferQuery>(
  (ref, q) => ref.watch(apiProvider).getOffers(q.siteId, search: q.search.trim().isEmpty ? null : q.search.trim()),
);

// ---------------- 第 3 期：收货 ----------------

/// 可以收货的采购单（我看得到的分店；批发商确认了、还没收完）
final companyReceivablePosProvider = FutureProvider.autoDispose.family<List<PurchaseOrderSummary>, String>(
  (ref, companyId) => ref
      .watch(apiProvider)
      .listPurchaseOrders(companyId, statuses: {PoStatus.acknowledged, PoStatus.partiallyReceived}),
);

final companyPurchaseOrderProvider = FutureProvider.autoDispose.family<PurchaseOrder, String>(
  (ref, id) => ref.watch(apiProvider).getPurchaseOrder(id),
);

/// 申请单变了：列表、待我审批、那一张都重读
void refreshCompany(WidgetRef ref, {String? requisitionId}) {
  ref.invalidate(companyReceivablePosProvider);
  ref.invalidate(companyPurchaseOrderProvider);
  ref.invalidate(companyApprovalsProvider);
  ref.invalidate(companyMyRequisitionsProvider);
  if (requisitionId != null) {
    ref.invalidate(companyRequisitionProvider(requisitionId));
  } else {
    ref.invalidate(companyRequisitionProvider);
  }
}
