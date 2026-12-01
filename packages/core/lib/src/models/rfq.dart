import '../json.dart';
import 'common.dart';
import 'requisitions.dart';

// 第八步第 4 期：询价（RFQ）、报价、还价、反向竞价、中标。
// 服务器的函数在 supabase/migrations/20261205000100_rfq.sql。
// 公司这边读 get_rfq / get_rfq_comparison（sealed 截止前没有任何金额）；批发商只能读 get_seller_rfq
// （没有 target 价钱、没有别家的名字和价钱）。

/// quotation = 报价随时看得到；sealed = 截止才一起打开；reverseAuction = 限时竞价
enum RfqKind { quotation, sealed, reverseAuction }

RfqKind rfqKindFrom(Object? v) => switch (v?.toString()) {
  'sealed' => RfqKind.sealed,
  'reverse_auction' => RfqKind.reverseAuction,
  _ => RfqKind.quotation,
};

String rfqKindCode(RfqKind k) => k == RfqKind.reverseAuction ? 'reverse_auction' : k.name;

enum RfqStatus { draft, scheduled, open, closed, awarded, cancelled }

RfqStatus rfqStatusFrom(Object? v) =>
    RfqStatus.values.firstWhere((s) => s.name == v?.toString(), orElse: () => RfqStatus.draft);

enum RfqInviteStatus { invited, viewed, declined, quoted }

RfqInviteStatus rfqInviteStatusFrom(Object? v) =>
    RfqInviteStatus.values.firstWhere((s) => s.name == v?.toString(), orElse: () => RfqInviteStatus.invited);

enum BidStatus { draft, submitted, superseded, withdrawn, awarded, notAwarded, expired }

BidStatus bidStatusFrom(Object? v) => switch (v?.toString()) {
  'submitted' => BidStatus.submitted,
  'superseded' => BidStatus.superseded,
  'withdrawn' => BidStatus.withdrawn,
  'awarded' => BidStatus.awarded,
  'not_awarded' => BidStatus.notAwarded,
  'expired' => BidStatus.expired,
  _ => BidStatus.draft,
};

BidStatus? bidStatusOrNull(Object? v) => v == null ? null : bidStatusFrom(v);

enum CounterStatus { open, accepted, rejected, superseded, expired }

CounterStatus counterStatusFrom(Object? v) =>
    CounterStatus.values.firstWhere((s) => s.name == v?.toString(), orElse: () => CounterStatus.expired);

/// 报价是怎么来的（rfq_bids.source）。buyerUpload = 公司代传（比较表上标「买方录入」）
enum BidSource { app, uploadAi, whatsappAi, buyerUpload, admin, counter }

BidSource bidSourceFrom(Object? v) => switch (v?.toString()) {
  'upload_ai' => BidSource.uploadAi,
  'whatsapp_ai' => BidSource.whatsappAi,
  'buyer_upload' => BidSource.buyerUpload,
  'admin' => BidSource.admin,
  'counter' => BidSource.counter,
  _ => BidSource.app,
};

/// 送货区的名字（数据库给 {zh, en, ms}）
LocalizedName? _area(Object? v) => v is Map ? LocalizedName.fromJson(asJson(v)) : null;

/// 询价列表的一行（list_rfqs；客服的 admin_list_rfqs 多 companyName、bestTotalSen）
class RfqSummary {
  const RfqSummary({
    required this.id,
    required this.rfqNo,
    required this.title,
    required this.kind,
    required this.status,
    this.round = 1,
    this.companyId = '',
    required this.shopId,
    required this.shopName,
    this.requisitionId,
    this.prNo,
    this.neededBy,
    this.quoteDeadline,
    this.auctionStartsAt,
    this.auctionEndsAt,
    this.endsAt,
    this.lineCount = 0,
    this.inviteCount = 0,
    this.bidCount = 0,
    this.pendingAward = false,
    this.publishedAt,
    this.closedAt,
    this.awardedAt,
    this.createdAt,
    this.cursor,
    this.companyName,
    this.bestTotalSen,
  });

  factory RfqSummary.fromJson(Json j) => RfqSummary(
    id: asStringOrNull(j['id']) ?? '',
    rfqNo: asStringOrNull(j['rfq_no']) ?? '',
    title: asStringOrNull(j['title']) ?? '',
    kind: rfqKindFrom(j['kind']),
    status: rfqStatusFrom(j['status']),
    round: asInt(j['round'], 1),
    companyId: asStringOrNull(j['company_id']) ?? '',
    shopId: asStringOrNull(j['shop_id']) ?? '',
    shopName: asStringOrNull(j['shop_name']) ?? '',
    requisitionId: asStringOrNull(j['requisition_id']),
    prNo: asStringOrNull(j['pr_no']),
    neededBy: asDateOrNull(j['needed_by']),
    quoteDeadline: asDateTimeOrNull(j['quote_deadline']),
    auctionStartsAt: asDateTimeOrNull(j['auction_starts_at']),
    auctionEndsAt: asDateTimeOrNull(j['auction_ends_at']),
    endsAt: asDateTimeOrNull(j['ends_at']),
    lineCount: asInt(j['line_count']),
    inviteCount: asInt(j['invite_count']),
    bidCount: asInt(j['bid_count']),
    pendingAward: asBool(j['pending_award']),
    publishedAt: asDateTimeOrNull(j['published_at']),
    closedAt: asDateTimeOrNull(j['closed_at']),
    awardedAt: asDateTimeOrNull(j['awarded_at']),
    createdAt: asDateTimeOrNull(j['created_at']),
    cursor: asStringOrNull(j['cursor']),
    companyName: asStringOrNull(j['company_name']),
    bestTotalSen: asIntOrNull(j['best_total_sen']),
  );

  final String id;
  final String rfqNo;
  final String title;
  final RfqKind kind;
  final RfqStatus status;

  /// 第几轮（重开一次加 1）
  final int round;
  final String companyId;
  final String shopId;
  final String shopName;

  /// 从哪张申请单来的（没有 = 自己开的）
  final String? requisitionId;
  final String? prNo;
  final DateTime? neededBy;
  final DateTime? quoteDeadline;
  final DateTime? auctionStartsAt;
  final DateTime? auctionEndsAt;

  /// 报价截止，或竞价结束
  final DateTime? endsAt;
  final int lineCount;
  final int inviteCount;
  final int bidCount;

  /// 选了中标、中标申请单还在等审批
  final bool pendingAward;
  final DateTime? publishedAt;
  final DateTime? closedAt;
  final DateTime? awardedAt;
  final DateTime? createdAt;
  final String? cursor;

  /// 客服的列表才有
  final String? companyName;
  final int? bestTotalSen;

  bool get isAuction => kind == RfqKind.reverseAuction;

  /// 竞价进行中
  bool get isLive => isAuction && status == RfqStatus.open;
}

class RfqLine {
  const RfqLine({
    required this.id,
    required this.lineNo,
    required this.description,
    this.spec,
    required this.unit,
    this.packQty,
    required this.qty,
    this.targetUnitPriceSen,
    this.catalogItemId,
    this.requisitionLineId,
    this.awardedWholesalerName,
  });

  factory RfqLine.fromJson(Json j) => RfqLine(
    id: asStringOrNull(j['id']) ?? asStringOrNull(j['rfq_line_id']) ?? '',
    lineNo: asInt(j['line_no']),
    description: asStringOrNull(j['description']) ?? '',
    spec: asStringOrNull(j['spec']),
    unit: sellUnitFrom(j['unit']),
    packQty: asIntOrNull(j['pack_qty']),
    qty: asInt(j['qty']),
    targetUnitPriceSen: asIntOrNull(j['target_unit_price_sen']),
    catalogItemId: asStringOrNull(j['catalog_item_id']),
    requisitionLineId: asStringOrNull(j['requisition_line_id']),
    awardedWholesalerName: asStringOrNull(j['awarded_wholesaler_name']),
  );

  final String id;
  final int lineNo;
  final String description;
  final String? spec;
  final SellUnit unit;
  final int? packQty;
  final int qty;

  /// 公司心里的价钱。批发商永远拿不到（get_seller_rfq 没有这一栏）
  final int? targetUnitPriceSen;
  final String? catalogItemId;
  final String? requisitionLineId;
  final String? awardedWholesalerName;
}

class RfqBidLine {
  const RfqBidLine({
    this.id = '',
    required this.rfqLineId,
    this.lineNo = 0,
    required this.canSupply,
    this.unit,
    this.packQty,
    this.unitPriceSen,
    this.offeredQty,
    this.altDescription,
    this.lineTotalSen,
    this.pricePerBaseMillisen,
  });

  factory RfqBidLine.fromJson(Json j) => RfqBidLine(
    id: asStringOrNull(j['id']) ?? asStringOrNull(j['bid_line_id']) ?? '',
    rfqLineId: asStringOrNull(j['rfq_line_id']) ?? '',
    lineNo: asInt(j['line_no']),
    canSupply: asBool(j['can_supply']),
    unit: j['unit'] == null ? null : sellUnitFrom(j['unit']),
    packQty: asIntOrNull(j['pack_qty']),
    unitPriceSen: asIntOrNull(j['unit_price_sen']),
    offeredQty: asIntOrNull(j['offered_qty']),
    altDescription: asStringOrNull(j['alt_description']),
    lineTotalSen: asIntOrNull(j['line_total_sen']),
    pricePerBaseMillisen: asIntOrNull(j['price_per_base_millisen']),
  );

  final String id;
  final String rfqLineId;
  final int lineNo;
  final bool canSupply;
  final SellUnit? unit;
  final int? packQty;
  final int? unitPriceSen;
  final int? offeredQty;

  /// 替代品（跟要的不完全一样）
  final String? altDescription;
  final int? lineTotalSen;
  final int? pricePerBaseMillisen;
}

/// 一版报价
class RfqBid {
  const RfqBid({
    required this.id,
    required this.rfqId,
    required this.wholesalerId,
    required this.revision,
    required this.status,
    required this.goodsTotalSen,
    required this.shippingFeeSen,
    required this.totalSen,
    this.leadTimeDays,
    this.validUntil,
    this.creditDays,
    this.note,
    this.source = BidSource.app,
    this.submittedAt,
    this.lines = const [],
    this.rank,
  });

  factory RfqBid.fromJson(Json j) => RfqBid(
    id: asStringOrNull(j['id']) ?? '',
    rfqId: asStringOrNull(j['rfq_id']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    revision: asInt(j['revision'], 1),
    status: bidStatusFrom(j['status']),
    goodsTotalSen: asInt(j['goods_total_sen']),
    shippingFeeSen: asInt(j['shipping_fee_sen']),
    totalSen: asInt(j['total_sen']),
    leadTimeDays: asIntOrNull(j['lead_time_days']),
    validUntil: asDateOrNull(j['valid_until']),
    creditDays: asIntOrNull(j['credit_days']),
    note: asStringOrNull(j['note']),
    source: bidSourceFrom(j['source']),
    submittedAt: asDateTimeOrNull(j['submitted_at']),
    lines: asJsonList(j['lines']).map(RfqBidLine.fromJson).toList(),
    rank: asIntOrNull(j['rank']),
  );

  final String id;
  final String rfqId;
  final String wholesalerId;
  final int revision;
  final BidStatus status;
  final int goodsTotalSen;
  final int shippingFeeSen;
  final int totalSen;
  final int? leadTimeDays;
  final DateTime? validUntil;
  final int? creditDays;
  final String? note;
  final BidSource source;
  final DateTime? submittedAt;
  final List<RfqBidLine> lines;

  /// 现在第几名（总价由低到高；同价先到的在前）
  final int? rank;

  RfqBidLine? lineFor(String rfqLineId) {
    for (final l in lines) {
      if (l.rfqLineId == rfqLineId) return l;
    }
    return null;
  }
}

class RfqCounterLine {
  const RfqCounterLine({
    required this.rfqLineId,
    required this.lineNo,
    required this.description,
    required this.unitPriceSen,
    this.bidUnitPriceSen,
    this.offeredQty,
  });

  factory RfqCounterLine.fromJson(Json j) => RfqCounterLine(
    rfqLineId: asStringOrNull(j['rfq_line_id']) ?? '',
    lineNo: asInt(j['line_no']),
    description: asStringOrNull(j['description']) ?? '',
    unitPriceSen: asInt(j['unit_price_sen']),
    bidUnitPriceSen: asIntOrNull(j['bid_unit_price_sen']),
    offeredQty: asIntOrNull(j['offered_qty']),
  );

  final String rfqLineId;
  final int lineNo;
  final String description;

  /// 公司提的价钱
  final int unitPriceSen;

  /// 批发商原来报的
  final int? bidUnitPriceSen;
  final int? offeredQty;
}

/// 还价：公司对某一家某一版报价提出每行的价钱；批发商接受（变成新的一版）或不接受
class RfqCounter {
  const RfqCounter({
    required this.id,
    required this.rfqId,
    required this.wholesalerId,
    required this.bidId,
    required this.round,
    this.message,
    required this.status,
    this.expiresAt,
    this.respondedAt,
    this.responseNote,
    this.createdAt,
    this.lines = const [],
    this.newTotalSen,
  });

  factory RfqCounter.fromJson(Json j) => RfqCounter(
    id: asStringOrNull(j['id']) ?? '',
    rfqId: asStringOrNull(j['rfq_id']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    bidId: asStringOrNull(j['bid_id']) ?? '',
    round: asInt(j['counter_round'], 1),
    message: asStringOrNull(j['message']),
    status: counterStatusFrom(j['status']),
    expiresAt: asDateTimeOrNull(j['expires_at']),
    respondedAt: asDateTimeOrNull(j['responded_at']),
    responseNote: asStringOrNull(j['response_note']),
    createdAt: asDateTimeOrNull(j['created_at']),
    lines: asJsonList(j['lines']).map(RfqCounterLine.fromJson).toList(),
    newTotalSen: asIntOrNull(j['new_total_sen']),
  );

  final String id;
  final String rfqId;
  final String wholesalerId;
  final String bidId;
  final int round;
  final String? message;
  final CounterStatus status;
  final DateTime? expiresAt;
  final DateTime? respondedAt;
  final String? responseNote;
  final DateTime? createdAt;
  final List<RfqCounterLine> lines;

  /// 接受的话新的总额
  final int? newTotalSen;

  bool get isOpen => status == CounterStatus.open;
}

/// 被邀请的一家（公司这边看的）。[bid] 只有看得到价钱时才有（sealed 截止前只有 [hasBid]）
class RfqInvite {
  const RfqInvite({
    required this.wholesalerId,
    required this.wholesalerName,
    required this.status,
    this.invitedAt,
    this.viewedAt,
    this.declinedReason,
    this.ratingAvg,
    this.ratingCount = 0,
    this.hasBid = false,
    this.bid,
    this.counters = const [],
  });

  factory RfqInvite.fromJson(Json j) => RfqInvite(
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    status: rfqInviteStatusFrom(j['status']),
    invitedAt: asDateTimeOrNull(j['invited_at']),
    viewedAt: asDateTimeOrNull(j['viewed_at']),
    declinedReason: asStringOrNull(j['declined_reason']),
    ratingAvg: asDoubleOrNull(j['rating_avg']),
    ratingCount: asInt(j['rating_count']),
    hasBid: asBool(j['has_bid']),
    bid: asJsonOrNull(j['bid']) == null ? null : RfqBid.fromJson(asJson(j['bid'])),
    counters: asJsonList(j['counters']).map(RfqCounter.fromJson).toList(),
  );

  final String wholesalerId;
  final String wholesalerName;
  final RfqInviteStatus status;
  final DateTime? invitedAt;
  final DateTime? viewedAt;
  final String? declinedReason;
  final double? ratingAvg;
  final int ratingCount;
  final bool hasBid;
  final RfqBid? bid;
  final List<RfqCounter> counters;
}

class RfqAwardSupplier {
  const RfqAwardSupplier({
    required this.wholesalerId,
    required this.wholesalerName,
    required this.status,
    this.purchaseOrderId,
    this.poNo,
    this.lineCount = 0,
  });

  factory RfqAwardSupplier.fromJson(Json j) => RfqAwardSupplier(
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    status: asStringOrNull(j['status']) ?? '',
    purchaseOrderId: asStringOrNull(j['purchase_order_id']),
    poNo: asStringOrNull(j['po_no']),
    lineCount: asInt(j['line_count']),
  );

  final String wholesalerId;
  final String wholesalerName;

  /// pending_approval / approved / rejected
  final String status;
  final String? purchaseOrderId;
  final String? poNo;
  final int lineCount;
}

/// 中标（最近的一次）：中标申请单走公司的审批，批准了才有采购单
class RfqAward {
  const RfqAward({
    required this.requisitionId,
    required this.prNo,
    required this.requisitionStatus,
    required this.status,
    required this.totalSen,
    this.suppliers = const [],
  });

  factory RfqAward.fromJson(Json j) => RfqAward(
    requisitionId: asStringOrNull(j['requisition_id']) ?? '',
    prNo: asStringOrNull(j['pr_no']) ?? '',
    requisitionStatus: requisitionStatusFrom(j['requisition_status']),
    status: asStringOrNull(j['status']) ?? '',
    totalSen: asInt(j['total_sen']),
    suppliers: asJsonList(j['suppliers']).map(RfqAwardSupplier.fromJson).toList(),
  );

  final String requisitionId;
  final String prNo;
  final RequisitionStatus requisitionStatus;

  /// pending_approval / approved / rejected
  final String status;
  final int totalSen;
  final List<RfqAwardSupplier> suppliers;

  bool get isPending => status == 'pending_approval';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}

class RfqEvent {
  const RfqEvent({required this.action, this.actorName, this.wholesalerName, this.data = const {}, this.createdAt});

  factory RfqEvent.fromJson(Json j) => RfqEvent(
    action: asStringOrNull(j['action']) ?? '',
    actorName: asStringOrNull(j['actor_name']),
    wholesalerName: asStringOrNull(j['wholesaler_name']),
    data: asJson(j['data']),
    createdAt: asDateTimeOrNull(j['created_at']),
  );

  final String action;
  final String? actorName;
  final String? wholesalerName;
  final Json data;
  final DateTime? createdAt;
}

/// 竞价看板上的一次出价
class AuctionBidEntry {
  const AuctionBidEntry({
    required this.wholesalerId,
    required this.wholesalerName,
    required this.totalSen,
    this.submittedAt,
    this.current = false,
  });

  factory AuctionBidEntry.fromJson(Json j) => AuctionBidEntry(
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    totalSen: asInt(j['total_sen']),
    submittedAt: asDateTimeOrNull(j['submitted_at']),
    current: j['status'] == 'submitted' || j['status'] == 'awarded',
  );

  final String wholesalerId;
  final String wholesalerName;
  final int totalSen;
  final DateTime? submittedAt;

  /// 这一家现在有效的那一次
  final bool current;
}

class RfqActions {
  const RfqActions({
    this.canEdit = false,
    this.canPublish = false,
    this.canInvite = false,
    this.canClose = false,
    this.canReopen = false,
    this.canCancel = false,
    this.canCounter = false,
    this.canAward = false,
    this.canCompare = false,
  });

  factory RfqActions.fromJson(Json j) => RfqActions(
    canEdit: asBool(j['can_edit']),
    canPublish: asBool(j['can_publish']),
    canInvite: asBool(j['can_invite']),
    canClose: asBool(j['can_close']),
    canReopen: asBool(j['can_reopen']),
    canCancel: asBool(j['can_cancel']),
    canCounter: asBool(j['can_counter']),
    canAward: asBool(j['can_award']),
    canCompare: asBool(j['can_compare']),
  );

  final bool canEdit;
  final bool canPublish;
  final bool canInvite;
  final bool canClose;
  final bool canReopen;
  final bool canCancel;
  final bool canCounter;
  final bool canAward;
  final bool canCompare;
}

/// get_rfq()：一张询价的全部（公司这边）
class Rfq {
  const Rfq({
    required this.summary,
    this.fullAccess = false,
    this.pricesVisible = false,
    this.serverNow,
    this.notes,
    this.siteArea,
    this.createdByName,
    this.auctionRule = 'beat_own',
    this.minDecrementBp = 50,
    this.extendMinutes = 2,
    this.maxExtensions = 10,
    this.extensionsUsed = 0,
    this.showRank = true,
    this.showBestPrice = false,
    this.maxCounterRounds = 2,
    this.creditDaysWanted,
    this.cancelReason,
    this.lines = const [],
    this.invites = const [],
    this.bidHistory = const [],
    this.award,
    this.events = const [],
    this.bestTotalSen,
    this.actions = const RfqActions(),
  });

  factory Rfq.fromJson(Json j) => Rfq(
    summary: RfqSummary.fromJson(j),
    fullAccess: j['access'] == 'full',
    pricesVisible: asBool(j['prices_visible']),
    serverNow: asDateTimeOrNull(j['server_now']),
    notes: asStringOrNull(j['notes']),
    siteArea: _area(j['site_area']),
    createdByName: asStringOrNull(j['created_by_name']),
    auctionRule: asStringOrNull(j['auction_rule']) ?? 'beat_own',
    minDecrementBp: asInt(j['min_decrement_bp'], 50),
    extendMinutes: asInt(j['extend_minutes'], 2),
    maxExtensions: asInt(j['max_extensions'], 10),
    extensionsUsed: asInt(j['extensions_used']),
    showRank: asBool(j['show_rank'], true),
    showBestPrice: asBool(j['show_best_price']),
    maxCounterRounds: asInt(j['max_counter_rounds'], 2),
    creditDaysWanted: asIntOrNull(j['credit_days_wanted']),
    cancelReason: asStringOrNull(j['cancel_reason']),
    lines: asJsonList(j['lines']).map(RfqLine.fromJson).toList(),
    invites: asJsonList(j['invites']).map(RfqInvite.fromJson).toList(),
    bidHistory: asJsonList(j['bid_history']).map(AuctionBidEntry.fromJson).toList(),
    award: asJsonOrNull(j['award']) == null ? null : RfqAward.fromJson(asJson(j['award'])),
    events: asJsonList(j['events']).map(RfqEvent.fromJson).toList(),
    bestTotalSen: asIntOrNull(asJson(j['live'])['best_total_sen']),
    actions: RfqActions.fromJson(asJson(j['actions'])),
  );

  final RfqSummary summary;

  /// admin / finance / 客服：看得到报价（sealed 要等截止）。其他成员只看进度和结果
  final bool fullAccess;

  /// 现在看不看得到价钱（sealed 截止前 = false）
  final bool pricesVisible;
  final DateTime? serverNow;
  final String? notes;
  final LocalizedName? siteArea;
  final String? createdByName;

  /// beat_own = 比自己上一次低；beat_best = 还要比现在最低的低
  final String auctionRule;

  /// 每次至少降多少（基点：50 = 0.5%）
  final int minDecrementBp;
  final int extendMinutes;
  final int maxExtensions;
  final int extensionsUsed;
  final bool showRank;
  final bool showBestPrice;
  final int maxCounterRounds;
  final int? creditDaysWanted;
  final String? cancelReason;
  final List<RfqLine> lines;
  final List<RfqInvite> invites;

  /// 竞价的每一次出价，新到旧
  final List<AuctionBidEntry> bidHistory;
  final RfqAward? award;
  final List<RfqEvent> events;

  /// 现在最低的总价（看得到价钱时）
  final int? bestTotalSen;
  final RfqActions actions;

  String get id => summary.id;
  RfqKind get kind => summary.kind;
  RfqStatus get status => summary.status;
}

/// 比较表上的一家（现在有效的那一版报价）
class RfqComparisonSupplier {
  const RfqComparisonSupplier({
    required this.bid,
    required this.wholesalerName,
    this.ratingAvg,
    this.ratingCount = 0,
    this.coversAll = false,
    this.countersUsed = 0,
    this.openCounter,
  });

  factory RfqComparisonSupplier.fromJson(Json j) => RfqComparisonSupplier(
    bid: RfqBid.fromJson(j),
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    ratingAvg: asDoubleOrNull(j['rating_avg']),
    ratingCount: asInt(j['rating_count']),
    coversAll: asBool(j['covers_all']),
    countersUsed: asInt(j['counters_used']),
    openCounter: asJsonOrNull(j['open_counter']) == null ? null : RfqCounter.fromJson(asJson(j['open_counter'])),
  );

  final RfqBid bid;
  final String wholesalerName;
  final double? ratingAvg;
  final int ratingCount;

  /// 每一行都能供
  final bool coversAll;

  /// 已经还过几轮价
  final int countersUsed;
  final RfqCounter? openCounter;

  String get wholesalerId => bid.wholesalerId;
}

/// 比较表的一格：这一家这一行
class RfqComparisonCell {
  const RfqComparisonCell({required this.wholesalerId, required this.bidId, required this.line, this.isLowest = false});

  factory RfqComparisonCell.fromJson(Json j) => RfqComparisonCell(
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    bidId: asStringOrNull(j['bid_id']) ?? '',
    line: RfqBidLine.fromJson(j),
    isLowest: asBool(j['is_lowest']),
  );

  final String wholesalerId;
  final String bidId;
  final RfqBidLine line;
  final bool isLowest;
}

class RfqComparisonLine {
  const RfqComparisonLine({required this.line, this.cells = const [], this.benchmarkMedianMillisen});

  factory RfqComparisonLine.fromJson(Json j) => RfqComparisonLine(
    line: RfqLine.fromJson(j),
    cells: asJsonList(j['cells']).map(RfqComparisonCell.fromJson).toList(),
    benchmarkMedianMillisen: asIntOrNull(asJson(j['benchmark'])['median_millisen']),
  );

  final RfqLine line;
  final List<RfqComparisonCell> cells;

  /// 市价（每个基本单位，millisen）；没有基准 = null
  final int? benchmarkMedianMillisen;

  RfqComparisonCell? cellFor(String wholesalerId) {
    for (final c in cells) {
      if (c.wholesalerId == wholesalerId) return c;
    }
    return null;
  }
}

/// 中标的一行给哪一版报价
class AwardLine {
  const AwardLine({required this.rfqLineId, required this.bidId, this.wholesalerId = ''});

  factory AwardLine.fromJson(Json j) => AwardLine(
    rfqLineId: asStringOrNull(j['rfq_line_id']) ?? '',
    bidId: asStringOrNull(j['bid_id']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
  );

  final String rfqLineId;
  final String bidId;
  final String wholesalerId;

  Json toJson() => {'rfq_line_id': rfqLineId, 'bid_id': bidId};
}

/// get_rfq_comparison()
class RfqComparison {
  const RfqComparison({
    required this.rfq,
    this.suppliers = const [],
    this.lines = const [],
    this.bestSingleWholesalerId,
    this.bestSingleTotalSen,
    this.bestSplitTotalSen,
    this.bestSplitCoversAll = false,
    this.bestSplit = const [],
  });

  factory RfqComparison.fromJson(Json j) {
    final single = asJsonOrNull(j['best_single']);
    final split = asJson(j['best_split']);
    return RfqComparison(
      rfq: RfqSummary.fromJson(asJson(j['rfq'])),
      suppliers: asJsonList(j['suppliers']).map(RfqComparisonSupplier.fromJson).toList(),
      lines: asJsonList(j['lines']).map(RfqComparisonLine.fromJson).toList(),
      bestSingleWholesalerId: asStringOrNull(single?['wholesaler_id']),
      bestSingleTotalSen: asIntOrNull(single?['total_sen']),
      bestSplitTotalSen: asJsonList(split['lines']).isEmpty ? null : asIntOrNull(split['total_sen']),
      bestSplitCoversAll: asBool(split['covers_all']),
      bestSplit: asJsonList(split['lines']).map(AwardLine.fromJson).toList(),
    );
  }

  final RfqSummary rfq;

  /// 总价由低到高
  final List<RfqComparisonSupplier> suppliers;
  final List<RfqComparisonLine> lines;

  /// 一家全包最便宜的（没有一家每行都能供 = null）
  final String? bestSingleWholesalerId;
  final int? bestSingleTotalSen;

  /// 每行选最便宜的那一家（货价 + 用到的每一家的运费）
  final int? bestSplitTotalSen;
  final bool bestSplitCoversAll;
  final List<AwardLine> bestSplit;

  RfqComparisonSupplier? supplier(String wholesalerId) {
    for (final s in suppliers) {
      if (s.wholesalerId == wholesalerId) return s;
    }
    return null;
  }
}

/// suggest_rfq_suppliers()
class RfqSupplierSuggestion {
  const RfqSupplierSuggestion({
    required this.wholesalerId,
    required this.name,
    this.ratingAvg,
    this.ratingCount = 0,
    this.delivers = false,
    this.matchedLines = 0,
    this.invited = false,
    this.boughtBefore = false,
  });

  factory RfqSupplierSuggestion.fromJson(Json j) => RfqSupplierSuggestion(
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    name: asStringOrNull(j['name']) ?? '',
    ratingAvg: asDoubleOrNull(j['rating_avg']),
    ratingCount: asInt(j['rating_count']),
    delivers: asBool(j['delivers']),
    matchedLines: asInt(j['matched_lines']),
    invited: asBool(j['invited']),
    boughtBefore: asBool(j['bought_before']),
  );

  final String wholesalerId;
  final String name;
  final double? ratingAvg;
  final int ratingCount;

  /// 送这个分店那一区
  final bool delivers;

  /// 有卖几行（同一样标准商品，或同分类）
  final int matchedLines;
  final bool invited;
  final bool boughtBefore;
}

/// award_rfq() 的结果
class AwardResult {
  const AwardResult({
    required this.requisitionId,
    required this.prNo,
    required this.status,
    this.preApproved = false,
    this.totalSen = 0,
  });

  factory AwardResult.fromJson(Json j) => AwardResult(
    requisitionId: asStringOrNull(j['requisition_id']) ?? '',
    prNo: asStringOrNull(j['pr_no']) ?? '',
    status: requisitionStatusFrom(j['status']),
    preApproved: asBool(j['pre_approved']),
    totalSen: asInt(j['total_sen']),
  );

  final String requisitionId;
  final String prNo;

  /// 中标申请单的状态：pendingApproval = 等审批；ordered = 已经发采购单
  final RequisitionStatus status;

  /// 从已批申请单来、又在容许范围内：自动批准
  final bool preApproved;
  final int totalSen;
}

// ---------------- 建询价时送出去的 ----------------

class NewRfqLine {
  const NewRfqLine({
    required this.description,
    this.spec,
    this.unit = SellUnit.piece,
    this.packQty,
    required this.qty,
    this.targetUnitPriceSen,
    this.catalogItemId,
  });

  final String description;
  final String? spec;
  final SellUnit unit;
  final int? packQty;
  final int qty;
  final int? targetUnitPriceSen;
  final String? catalogItemId;

  Json toJson() => {
    'description': description.trim(),
    if (spec != null && spec!.trim().isNotEmpty) 'spec': spec!.trim(),
    'unit': unit == SellUnit.unknown ? 'piece' : unit.name,
    'pack_qty': ?packQty,
    'qty': qty,
    'target_unit_price_sen': ?targetUnitPriceSen,
    'catalog_item_id': ?catalogItemId,
  };
}

/// 询价的设定（create_rfq 的 p_settings / update_rfq 的 p_fields）。没给的不改
class RfqSettings {
  const RfqSettings({
    this.neededBy,
    this.quoteDeadline,
    this.auctionStartsAt,
    this.auctionEndsAt,
    this.auctionRule,
    this.minDecrementBp,
    this.extendMinutes,
    this.maxExtensions,
    this.showRank,
    this.showBestPrice,
    this.maxCounterRounds,
    this.creditDaysWanted,
    this.notes,
  });

  final DateTime? neededBy;
  final DateTime? quoteDeadline;
  final DateTime? auctionStartsAt;
  final DateTime? auctionEndsAt;
  final String? auctionRule;
  final int? minDecrementBp;
  final int? extendMinutes;
  final int? maxExtensions;
  final bool? showRank;
  final bool? showBestPrice;
  final int? maxCounterRounds;
  final int? creditDaysWanted;
  final String? notes;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Json toJson() => {
    if (neededBy != null) 'needed_by': _day(neededBy!),
    if (quoteDeadline != null) 'quote_deadline': quoteDeadline!.toUtc().toIso8601String(),
    if (auctionStartsAt != null) 'auction_starts_at': auctionStartsAt!.toUtc().toIso8601String(),
    if (auctionEndsAt != null) 'auction_ends_at': auctionEndsAt!.toUtc().toIso8601String(),
    'auction_rule': ?auctionRule,
    'min_decrement_bp': ?minDecrementBp,
    'extend_minutes': ?extendMinutes,
    'max_extensions': ?maxExtensions,
    'show_rank': ?showRank,
    'show_best_price': ?showBestPrice,
    'max_counter_rounds': ?maxCounterRounds,
    'credit_days_wanted': ?creditDaysWanted,
    'notes': ?notes,
  };
}

// ---------------- 批发商这边 ----------------

/// 批发商的询价列表的一行（list_seller_rfqs）
class SellerRfqSummary {
  const SellerRfqSummary({
    required this.rfqId,
    required this.rfqNo,
    required this.title,
    required this.kind,
    required this.status,
    required this.companyName,
    this.siteArea,
    this.endsAt,
    this.auctionStartsAt,
    this.lineCount = 0,
    this.inviteStatus = RfqInviteStatus.invited,
    this.myBidStatus,
    this.myTotalSen,
    this.hasDraft = false,
    this.myRank,
    this.openCounter = false,
  });

  factory SellerRfqSummary.fromJson(Json j) => SellerRfqSummary(
    rfqId: asStringOrNull(j['rfq_id']) ?? '',
    rfqNo: asStringOrNull(j['rfq_no']) ?? '',
    title: asStringOrNull(j['title']) ?? '',
    kind: rfqKindFrom(j['kind']),
    status: rfqStatusFrom(j['status']),
    companyName: asStringOrNull(j['company_name']) ?? '',
    siteArea: _area(j['site_area']),
    endsAt: asDateTimeOrNull(j['ends_at']),
    auctionStartsAt: asDateTimeOrNull(j['auction_starts_at']),
    lineCount: asInt(j['line_count']),
    inviteStatus: rfqInviteStatusFrom(j['invite_status']),
    myBidStatus: bidStatusOrNull(j['my_bid_status']),
    myTotalSen: asIntOrNull(j['my_total_sen']),
    hasDraft: asBool(j['has_draft']),
    myRank: asIntOrNull(j['my_rank']),
    openCounter: asBool(j['open_counter']),
  );

  final String rfqId;
  final String rfqNo;
  final String title;
  final RfqKind kind;
  final RfqStatus status;
  final String companyName;
  final LocalizedName? siteArea;
  final DateTime? endsAt;
  final DateTime? auctionStartsAt;
  final int lineCount;
  final RfqInviteStatus inviteStatus;
  final BidStatus? myBidStatus;
  final int? myTotalSen;
  final bool hasDraft;
  final int? myRank;

  /// 有还价等我回
  final bool openCounter;

  bool get isAuction => kind == RfqKind.reverseAuction;
}

/// 竞价页要的（get_seller_rfq().auction）：只有自己的名次和（开了才有的）匿名最低总价
class SellerAuction {
  const SellerAuction({
    this.rule = 'beat_own',
    this.minDecrementBp = 50,
    this.extendMinutes = 2,
    this.maxExtensions = 10,
    this.extensionsUsed = 0,
    this.showRank = true,
    this.showBestPrice = false,
    this.myRank,
    this.bestTotalSen,
    this.myTotalSen,
    this.maxNextTotalSen,
  });

  factory SellerAuction.fromJson(Json j) => SellerAuction(
    rule: asStringOrNull(j['rule']) ?? 'beat_own',
    minDecrementBp: asInt(j['min_decrement_bp'], 50),
    extendMinutes: asInt(j['extend_minutes'], 2),
    maxExtensions: asInt(j['max_extensions'], 10),
    extensionsUsed: asInt(j['extensions_used']),
    showRank: asBool(j['show_rank'], true),
    showBestPrice: asBool(j['show_best_price']),
    myRank: asIntOrNull(j['my_rank']),
    bestTotalSen: asIntOrNull(j['best_total_sen']),
    myTotalSen: asIntOrNull(j['my_total_sen']),
    maxNextTotalSen: asIntOrNull(j['max_next_total_sen']),
  );

  final String rule;
  final int minDecrementBp;
  final int extendMinutes;
  final int maxExtensions;
  final int extensionsUsed;
  final bool showRank;
  final bool showBestPrice;
  final int? myRank;
  final int? bestTotalSen;
  final int? myTotalSen;

  /// 下一次最多可以出多少（自己上一次 ×（1 − 最少降幅））
  final int? maxNextTotalSen;

  bool get beatBest => rule == 'beat_best';
}

/// 询价的结果（批发商看的）
class SellerRfqResult {
  const SellerRfqResult({required this.status, this.lineNos = const [], this.poNo, this.orderId});

  factory SellerRfqResult.fromJson(Json j) => SellerRfqResult(
    status: asStringOrNull(j['status']) ?? '',
    lineNos: [for (final v in (j['line_nos'] is List ? j['line_nos'] as List : const [])) asInt(v)],
    poNo: asStringOrNull(j['po_no']),
    orderId: asStringOrNull(j['order_id']),
  );

  /// won / lost / cancelled
  final String status;

  /// 中了哪几行
  final List<int> lineNos;
  final String? poNo;
  final String? orderId;

  bool get won => status == 'won';
}

class SellerBidRevision {
  const SellerBidRevision({
    required this.revision,
    required this.status,
    required this.totalSen,
    this.submittedAt,
    this.source = BidSource.app,
  });

  factory SellerBidRevision.fromJson(Json j) => SellerBidRevision(
    revision: asInt(j['revision']),
    status: bidStatusFrom(j['status']),
    totalSen: asInt(j['total_sen']),
    submittedAt: asDateTimeOrNull(j['submitted_at']),
    source: bidSourceFrom(j['source']),
  );

  final int revision;
  final BidStatus status;
  final int totalSen;
  final DateTime? submittedAt;
  final BidSource source;
}

/// get_seller_rfq()：批发商看到的一张询价。没有 target 价钱、没有别家的任何资料
class SellerRfq {
  const SellerRfq({
    required this.rfqId,
    required this.rfqNo,
    required this.title,
    required this.kind,
    required this.status,
    this.round = 1,
    required this.companyName,
    this.siteArea,
    this.neededBy,
    this.quoteDeadline,
    this.auctionStartsAt,
    this.auctionEndsAt,
    this.endsAt,
    this.notes,
    this.creditDaysWanted,
    this.serverNow,
    this.lines = const [],
    this.inviteStatus = RfqInviteStatus.invited,
    this.myBid,
    this.draft,
    this.history = const [],
    this.counters = const [],
    this.auction,
    this.result,
    this.canQuote = false,
    this.canUpload = false,
    this.canWithdraw = false,
    this.canDecline = false,
    this.canBid = false,
    this.canRespondCounter = false,
  });

  factory SellerRfq.fromJson(Json j) {
    final a = asJson(j['actions']);
    return SellerRfq(
      rfqId: asStringOrNull(j['rfq_id']) ?? '',
      rfqNo: asStringOrNull(j['rfq_no']) ?? '',
      title: asStringOrNull(j['title']) ?? '',
      kind: rfqKindFrom(j['kind']),
      status: rfqStatusFrom(j['status']),
      round: asInt(j['round'], 1),
      companyName: asStringOrNull(j['company_name']) ?? '',
      siteArea: _area(j['site_area']),
      neededBy: asDateOrNull(j['needed_by']),
      quoteDeadline: asDateTimeOrNull(j['quote_deadline']),
      auctionStartsAt: asDateTimeOrNull(j['auction_starts_at']),
      auctionEndsAt: asDateTimeOrNull(j['auction_ends_at']),
      endsAt: asDateTimeOrNull(j['ends_at']),
      notes: asStringOrNull(j['notes']),
      creditDaysWanted: asIntOrNull(j['credit_days_wanted']),
      serverNow: asDateTimeOrNull(j['server_now']),
      lines: asJsonList(j['lines']).map(RfqLine.fromJson).toList(),
      inviteStatus: rfqInviteStatusFrom(asJson(j['invite'])['status']),
      myBid: asJsonOrNull(j['my_bid']) == null ? null : RfqBid.fromJson(asJson(j['my_bid'])),
      draft: asJsonOrNull(j['draft']) == null ? null : RfqBid.fromJson(asJson(j['draft'])),
      history: asJsonList(j['history']).map(SellerBidRevision.fromJson).toList(),
      counters: asJsonList(j['counters']).map(RfqCounter.fromJson).toList(),
      auction: asJsonOrNull(j['auction']) == null ? null : SellerAuction.fromJson(asJson(j['auction'])),
      result: asJsonOrNull(j['result']) == null ? null : SellerRfqResult.fromJson(asJson(j['result'])),
      canQuote: asBool(a['can_quote']),
      canUpload: asBool(a['can_upload']),
      canWithdraw: asBool(a['can_withdraw']),
      canDecline: asBool(a['can_decline']),
      canBid: asBool(a['can_bid']),
      canRespondCounter: asBool(a['can_respond_counter']),
    );
  }

  final String rfqId;
  final String rfqNo;
  final String title;
  final RfqKind kind;
  final RfqStatus status;
  final int round;
  final String companyName;
  final LocalizedName? siteArea;
  final DateTime? neededBy;
  final DateTime? quoteDeadline;
  final DateTime? auctionStartsAt;
  final DateTime? auctionEndsAt;
  final DateTime? endsAt;
  final String? notes;
  final int? creditDaysWanted;
  final DateTime? serverNow;
  final List<RfqLine> lines;
  final RfqInviteStatus inviteStatus;

  /// 现在算数的那一版（没报过 = null）
  final RfqBid? myBid;

  /// 还没送出的草稿（自己存的，或 AI 读出来的）
  final RfqBid? draft;
  final List<SellerBidRevision> history;
  final List<RfqCounter> counters;
  final SellerAuction? auction;
  final SellerRfqResult? result;
  final bool canQuote;
  final bool canUpload;
  final bool canWithdraw;
  final bool canDecline;
  final bool canBid;
  final bool canRespondCounter;

  bool get isAuction => kind == RfqKind.reverseAuction;

  /// 等我回的那一份还价
  RfqCounter? get openCounter {
    for (final c in counters) {
      if (c.isOpen) return c;
    }
    return null;
  }
}

/// 报价草稿的一行（save_bid_draft）
class BidDraftLine {
  const BidDraftLine({
    required this.rfqLineId,
    this.canSupply = true,
    this.unitPriceSen,
    this.offeredQty,
    this.altDescription,
  });

  final String rfqLineId;
  final bool canSupply;
  final int? unitPriceSen;
  final int? offeredQty;
  final String? altDescription;

  Json toJson() => {
    'rfq_line_id': rfqLineId,
    'can_supply': canSupply,
    if (canSupply) 'unit_price_sen': ?unitPriceSen,
    if (canSupply) 'offered_qty': ?offeredQty,
    if (altDescription != null && altDescription!.trim().isNotEmpty) 'alt_description': altDescription!.trim(),
  };
}

class BidDraft {
  const BidDraft({
    required this.lines,
    this.shippingFeeSen = 0,
    this.leadTimeDays,
    this.validUntil,
    this.creditDays,
    this.note,
  });

  final List<BidDraftLine> lines;
  final int shippingFeeSen;
  final int? leadTimeDays;
  final DateTime? validUntil;
  final int? creditDays;
  final String? note;

  Json toJson() => {
    'shipping_fee_sen': shippingFeeSen,
    'lead_time_days': ?leadTimeDays,
    if (validUntil != null) 'valid_until': RfqSettings._day(validUntil!),
    'credit_days': ?creditDays,
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
    'lines': [for (final l in lines) l.toJson()],
  };
}

/// place_auction_bid() 的结果
class AuctionBidResult {
  const AuctionBidResult({
    required this.totalSen,
    this.endsAt,
    this.extended = false,
    this.rank,
    this.bestTotalSen,
    this.maxNextTotalSen,
  });

  factory AuctionBidResult.fromJson(Json j) => AuctionBidResult(
    totalSen: asInt(j['total_sen']),
    endsAt: asDateTimeOrNull(j['ends_at']),
    extended: asBool(j['extended']),
    rank: asIntOrNull(j['rank']),
    bestTotalSen: asIntOrNull(j['best_total_sen']),
    maxNextTotalSen: asIntOrNull(j['max_next_total_sen']),
  );

  final int totalSen;
  final DateTime? endsAt;

  /// 这次出价让结束时间往后延了
  final bool extended;
  final int? rank;
  final int? bestTotalSen;
  final int? maxNextTotalSen;
}

// ---------------- 客服 ----------------

class QuoteUnmatchedLine {
  const QuoteUnmatchedLine({required this.description, this.qty, this.unitPriceSen});

  factory QuoteUnmatchedLine.fromJson(Json j) => QuoteUnmatchedLine(
    description: asStringOrNull(j['description']) ?? '',
    qty: asIntOrNull(j['qty']),
    unitPriceSen: asIntOrNull(j['unit_price_sen']),
  );

  final String description;
  final int? qty;
  final int? unitPriceSen;
}

class RfqRef {
  const RfqRef({required this.rfqId, required this.rfqNo, required this.title});

  factory RfqRef.fromJson(Json j) => RfqRef(
    rfqId: asStringOrNull(j['rfq_id']) ?? '',
    rfqNo: asStringOrNull(j['rfq_no']) ?? '',
    title: asStringOrNull(j['title']) ?? '',
  );

  final String rfqId;
  final String rfqNo;
  final String title;
}

/// 客服：WhatsApp 发来的报价（admin_list_whatsapp_quotes）。AI 只出草稿，客服确认后代送
class WhatsappQuote {
  const WhatsappQuote({
    required this.id,
    required this.status,
    this.errorCode,
    this.createdAt,
    required this.rfqId,
    required this.rfqNo,
    required this.rfqTitle,
    required this.rfqStatus,
    this.rfqEndsAt,
    required this.companyName,
    required this.wholesalerId,
    required this.wholesalerName,
    this.wholesalerPhone,
    this.messageType,
    this.messageBody,
    this.bid,
    this.rfqLines = const [],
    this.unmatched = const [],
    this.otherRfqs = const [],
  });

  factory WhatsappQuote.fromJson(Json j) => WhatsappQuote(
    id: asStringOrNull(j['id']) ?? '',
    status: asStringOrNull(j['status']) ?? 'processing',
    errorCode: asStringOrNull(j['error_message']),
    createdAt: asDateTimeOrNull(j['created_at']),
    rfqId: asStringOrNull(j['rfq_id']) ?? '',
    rfqNo: asStringOrNull(j['rfq_no']) ?? '',
    rfqTitle: asStringOrNull(j['rfq_title']) ?? '',
    rfqStatus: rfqStatusFrom(j['rfq_status']),
    rfqEndsAt: asDateTimeOrNull(j['rfq_ends_at']),
    companyName: asStringOrNull(j['company_name']) ?? '',
    wholesalerId: asStringOrNull(j['wholesaler_id']) ?? '',
    wholesalerName: asStringOrNull(j['wholesaler_name']) ?? '',
    wholesalerPhone: asStringOrNull(j['wholesaler_phone']),
    messageType: asStringOrNull(j['message_type']),
    messageBody: asStringOrNull(j['message_body']),
    bid: asJsonOrNull(j['bid']) == null ? null : RfqBid.fromJson(asJson(j['bid'])),
    rfqLines: asJsonList(j['rfq_lines']).map(RfqLine.fromJson).toList(),
    unmatched: asJsonList(j['unmatched']).map(QuoteUnmatchedLine.fromJson).toList(),
    otherRfqs: asJsonList(j['other_rfqs']).map(RfqRef.fromJson).toList(),
  );

  final String id;

  /// processing / review / applied / failed
  final String status;
  final String? errorCode;
  final DateTime? createdAt;
  final String rfqId;
  final String rfqNo;
  final String rfqTitle;
  final RfqStatus rfqStatus;
  final DateTime? rfqEndsAt;
  final String companyName;
  final String wholesalerId;
  final String wholesalerName;
  final String? wholesalerPhone;
  final String? messageType;
  final String? messageBody;

  /// AI 读出来的报价草稿（review 才有）
  final RfqBid? bid;
  final List<RfqLine> rfqLines;

  /// 消息里有、询价对不到的行
  final List<QuoteUnmatchedLine> unmatched;

  /// 这家别张开着的询价（可以改派）
  final List<RfqRef> otherRfqs;

  bool get canSubmit => status == 'review' && bid?.status == BidStatus.draft && rfqStatus == RfqStatus.open;
}
