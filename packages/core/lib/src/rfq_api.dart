part of 'api.dart';

/// 询价、报价、还价、反向竞价、中标的服务器调用（第八步第 4 期）。公司（公司采购网页开询价、选中标；手机 App 看进度）、
/// 批发商（手机 App 的批发商端报价、出价）和客服（WhatsApp 报价、询价监看）都用，所以放在 [WholesaleApi] 上。
/// 函数在 supabase/migrations/20261205000100_rfq.sql，里面再检查角色、是不是被邀请的那家批发商。
/// sealed 截止前公司读不到任何价钱；批发商永远读不到 target 价钱和别家的资料——都是数据库挡的，这里只是照着叫。
mixin RfqApi implements _ProcDocRunner {
  SupabaseClient get client;
  Future<T> _call<T>(Future<T> Function() run);
  Future<Json> _rpcJson(String fn, [Map<String, dynamic>? params]);
  Future<List<Json>> _rpcList(String fn, [Map<String, dynamic>? params]);

  static String? _s(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  // ---------------- 公司这边 ----------------

  /// 新到旧。after = 上一页最后一张的 cursor
  Future<List<RfqSummary>> listRfqs(
    String companyId, {
    Set<RfqStatus> statuses = const {},
    int limit = 50,
    String? after,
  }) async => (await _rpcList('list_rfqs', {
    'p_company_id': companyId,
    'p_statuses': statuses.isEmpty ? null : statuses.map((s) => s.name).toList(),
    'p_limit': limit,
    'p_after': after,
  })).map(RfqSummary.fromJson).toList();

  Future<Rfq> getRfq(String rfqId) async => Rfq.fromJson(await _rpcJson('get_rfq', {'p_rfq_id': rfqId}));

  /// 比较表（admin / finance）。sealed 还没截止 → INVALID_RFQ_STATE（detail = sealed）
  Future<RfqComparison> getRfqComparison(String rfqId) async =>
      RfqComparison.fromJson(await _rpcJson('get_rfq_comparison', {'p_rfq_id': rfqId}));

  /// 开一张询价草稿（admin）。竞价要方案有 reverse_auction → PLAN_FEATURE_REQUIRED。回传询价 id
  Future<String> createRfq({
    required String companyId,
    required String shopId,
    required RfqKind kind,
    required String title,
    List<NewRfqLine> lines = const [],
    RfqSettings settings = const RfqSettings(),
  }) => _call(
    () async => (await client.rpc<dynamic>(
      'create_rfq',
      params: {
        'p_company_id': companyId,
        'p_shop_id': shopId,
        'p_kind': rfqKindCode(kind),
        'p_title': title.trim(),
        'p_lines': [for (final l in lines) l.toJson()],
        'p_settings': settings.toJson(),
      },
    )) as String,
  );

  /// 改草稿（发出后不能改 → INVALID_RFQ_STATE）。[lines] 有给 = 行整份取代
  Future<Rfq> updateRfq(
    String rfqId, {
    String? title,
    RfqKind? kind,
    String? shopId,
    RfqSettings settings = const RfqSettings(),
    List<NewRfqLine>? lines,
  }) async => Rfq.fromJson(
    await _rpcJson('update_rfq', {
      'p_rfq_id': rfqId,
      'p_fields': {
        if (title != null) 'title': title.trim(),
        if (kind != null) 'kind': rfqKindCode(kind),
        'shop_id': ?shopId,
        ...settings.toJson(),
      },
      'p_lines': lines == null ? null : [for (final l in lines) l.toJson()],
    }),
  );

  /// 把申请单里还在找货的行变成一张询价草稿。没有这样的行 → INVALID_REQUISITION_STATE。回传询价 id
  Future<String> createRfqFromRequisition(String requisitionId, {RfqKind kind = RfqKind.quotation}) => _call(
    () async => (await client.rpc<dynamic>(
      'create_rfq_from_requisition',
      params: {'p_requisition_id': requisitionId, 'p_kind': rfqKindCode(kind)},
    )) as String,
  );

  /// 建议邀请谁：送这一区的、有卖这些货的、评分高的排前面
  Future<List<RfqSupplierSuggestion>> suggestRfqSuppliers(String rfqId, {int limit = 20}) async => (await _rpcList(
    'suggest_rfq_suppliers',
    {'p_rfq_id': rfqId, 'p_limit': limit},
  )).map(RfqSupplierSuggestion.fromJson).toList();

  /// 草稿时整份取代；发出后只能加（新加的马上通知）
  Future<Rfq> setRfqInvites(String rfqId, List<String> wholesalerIds) async =>
      Rfq.fromJson(await _rpcJson('set_rfq_invites', {'p_rfq_id': rfqId, 'p_wholesaler_ids': wholesalerIds}));

  /// 发出。竞价不到两家 → AUCTION_NEEDS_TWO；时间不对 → INVALID_VALUE（detail = quote_deadline / auction_window）
  Future<Rfq> publishRfq(String rfqId) async => Rfq.fromJson(await _rpcJson('publish_rfq', {'p_rfq_id': rfqId}));

  Future<Rfq> closeRfq(String rfqId) async => Rfq.fromJson(await _rpcJson('close_rfq', {'p_rfq_id': rfqId}));

  /// 重开一轮（最多 3 轮）
  Future<Rfq> reopenRfq(String rfqId, DateTime deadline) async =>
      Rfq.fromJson(await _rpcJson('reopen_rfq', {'p_rfq_id': rfqId, 'p_deadline': deadline.toUtc().toIso8601String()}));

  /// 取消（要写原因）
  Future<Rfq> cancelRfq(String rfqId, String reason) async =>
      Rfq.fromJson(await _rpcJson('cancel_rfq', {'p_rfq_id': rfqId, 'p_reason': reason}));

  /// 还价：对这家现在有效的那一版，每行提一个价钱。超过轮数 → COUNTER_LIMIT_REACHED；竞价 / sealed 还没截止 → COUNTER_NOT_ALLOWED
  Future<Rfq> sendCounterOffer({
    required String rfqId,
    required String wholesalerId,
    required String bidId,
    required Map<String, int> unitPriceSenByLine,
    String? message,
  }) async => Rfq.fromJson(
    await _rpcJson('send_counter_offer', {
      'p_rfq_id': rfqId,
      'p_wholesaler_id': wholesalerId,
      'p_bid_id': bidId,
      'p_lines': [
        for (final e in unitPriceSenByLine.entries) {'rfq_line_id': e.key, 'unit_price_sen': e.value},
      ],
      'p_message': _s(message),
    }),
  );

  /// 选中标：每行给一版报价。建一张中标申请单走公司的审批（已批申请单来的、在容许范围内 → 自动批准）。
  /// 不合规则 → INVALID_AWARD；没有别人能批 → NO_ELIGIBLE_APPROVER
  Future<AwardResult> awardRfq(String rfqId, List<AwardLine> lines, {String? note}) async => AwardResult.fromJson(
    await _rpcJson('award_rfq', {
      'p_rfq_id': rfqId,
      'p_lines': [for (final l in lines) l.toJson()],
      'p_note': _s(note),
    }),
  );

  // ---------------- 批发商这边 ----------------

  /// tab：open（等我报价 / 出价 / 回还价）、submitted（报了、等结果）、closed（有结果了）
  Future<List<SellerRfqSummary>> listSellerRfqs(String wholesalerId, {String tab = 'open'}) async => (await _rpcList(
    'list_seller_rfqs',
    {'p_wholesaler_id': wholesalerId, 'p_tab': tab},
  )).map(SellerRfqSummary.fromJson).toList();

  /// 没被邀请 → NOT_INVITED
  Future<SellerRfq> getSellerRfq(String rfqId, String wholesalerId) async =>
      SellerRfq.fromJson(await _rpcJson('get_seller_rfq', {'p_rfq_id': rfqId, 'p_wholesaler_id': wholesalerId}));

  /// 存报价草稿（一家一张询价只有一份）。回传草稿的 id。截止了 → RFQ_NOT_OPEN
  Future<String> saveBidDraft(String rfqId, String wholesalerId, BidDraft draft) => _call(
    () async => (await client.rpc<dynamic>(
      'save_bid_draft',
      params: {'p_rfq_id': rfqId, 'p_wholesaler_id': wholesalerId, 'p_bid': draft.toJson()},
    )) as String,
  );

  /// 送出报价。能供的行没价钱 → BID_INCOMPLETE（detail = rfq_line_id）
  Future<SellerRfq> submitBid(String bidId) async =>
      SellerRfq.fromJson(await _rpcJson('submit_bid', {'p_bid_id': bidId}));

  Future<SellerRfq> withdrawBid(String bidId) async =>
      SellerRfq.fromJson(await _rpcJson('withdraw_bid', {'p_bid_id': bidId}));

  Future<SellerRfq> declineRfq(String rfqId, String wholesalerId, {String? reason}) async => SellerRfq.fromJson(
    await _rpcJson('decline_rfq', {'p_rfq_id': rfqId, 'p_wholesaler_id': wholesalerId, 'p_reason': _s(reason)}),
  );

  /// 竞价出价（每一行都要有价钱）。不在时间内 → AUCTION_NOT_LIVE；降得不够 → BID_TOO_HIGH（detail = 最多可以出多少）；
  /// beat_best 没比最低的低 → BID_NOT_LOWEST
  Future<AuctionBidResult> placeAuctionBid(
    String rfqId,
    String wholesalerId,
    Map<String, int> unitPriceSenByLine, {
    int shippingFeeSen = 0,
  }) async => AuctionBidResult.fromJson(
    await _rpcJson('place_auction_bid', {
      'p_rfq_id': rfqId,
      'p_wholesaler_id': wholesalerId,
      'p_lines': [
        for (final e in unitPriceSenByLine.entries) {'rfq_line_id': e.key, 'unit_price_sen': e.value},
      ],
      'p_shipping_fee_sen': shippingFeeSen,
    }),
  );

  /// 接受还价：自动变成新的一版报价
  Future<SellerRfq> acceptCounter(String counterId) async =>
      SellerRfq.fromJson(await _rpcJson('accept_counter', {'p_counter_id': counterId}));

  Future<SellerRfq> rejectCounter(String counterId, {String? reason}) async =>
      SellerRfq.fromJson(await _rpcJson('reject_counter', {'p_counter_id': counterId, 'p_reason': _s(reason)}));

  /// 「上传报价单」：照片 / PDF / Excel / CSV 交给 AI 读成报价草稿（批发商看过才送出）。
  /// 判断格式 → 上传到 Storage `procurement-docs` → 登记 → parse-procurement-doc → 等结果。
  /// 做完之后再读一次 [getSellerRfq]，草稿在 draft 里。没设定 AI → AI_NOT_CONFIGURED；格式不收 → UNSUPPORTED_FILE
  Future<ProcurementDocument> readQuoteDocument({
    required String rfqId,
    required String wholesalerId,
    required Uint8List bytes,
    String? fileName,
  }) async {
    final file = sniffFileType(bytes, fileName: fileName);
    final type = file.importType;
    if (type == null) throw const AppError('UNSUPPORTED_FILE');
    if (bytes.length > 10 * 1024 * 1024) throw const AppError('FILE_TOO_LARGE');
    final path = 'wholesaler/$wholesalerId/quote/${newUuidV4()}.${file.ext}';
    final id = await _call(() async {
      await client.storage
          .from('procurement-docs')
          .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: file.contentType));
      return (await client.rpc<dynamic>(
        'create_quote_document',
        params: {
          'p_rfq_id': rfqId,
          'p_wholesaler_id': wholesalerId,
          'p_file_path': path,
          'p_file_type': type.name,
          'p_as_buyer': false,
        },
      )) as String;
    });
    return _awaitProcurementDoc(id);
  }

  // ---------------- 客服 ----------------

  /// WhatsApp 发来的报价（AI 草稿）。status：review（等确认）/ failed / applied / processing；null = 全部
  Future<List<WhatsappQuote>> adminListWhatsappQuotes({String? status = 'review'}) async =>
      (await _rpcList('admin_list_whatsapp_quotes', {'p_status': status})).map(WhatsappQuote.fromJson).toList();

  /// 这份报价其实是报另一张询价的：改派过去，再叫 AI 读一次
  Future<ProcurementDocument> adminReassignQuoteDocument(String documentId, String rfqId) async {
    await _rpcJson('admin_reassign_quote_document', {'p_document_id': documentId, 'p_rfq_id': rfqId});
    return _awaitProcurementDoc(documentId);
  }

  /// 询价监看（全部公司）
  Future<List<RfqSummary>> adminListRfqs({RfqStatus? status, String? search}) async => (await _rpcList(
    'admin_list_rfqs',
    {'p_status': status?.name, 'p_search': _s(search)},
  )).map(RfqSummary.fromJson).toList();
}
