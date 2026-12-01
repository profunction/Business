import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wholesale_core/demo.dart';
import 'package:wholesale_core/wholesale_core.dart';

import 'demo_data.dart';
import 'demo_seller.dart';

/// 示范模式 / 自动测试用：不连服务器，数据来自本机数据库导出的真实样本（demo_data.dart）。
/// 只有 main_demo.dart 和测试会用到，正式 App（main.dart）不会打包进去。
class DemoApi extends WholesaleApi with DemoReceivingApi, DemoRfqApi {
  DemoApi({
    this.freeUser = false,
    this.newUser = false,
    this.failNextPlaceOrderWithPriceChange = false,
    this.seller = false,
    this.companyStaff = false,
  }) : super(
         SupabaseClient(
           'http://127.0.0.1:1',
           'demo-key',
           authOptions: const AuthClientOptions(autoRefreshToken: false),
         ),
       );

  /// 试用已用完的老板（只看得到 1 家的价钱）
  final bool freeUser;

  /// 刚注册、还没开店
  bool newUser;

  /// 测试「价钱刚好改了」
  bool failNextPlaceOrderWithPriceChange;

  /// 用示范批发商 A 的账号登录（批发商端）
  final bool seller;

  /// 公司员工（get_my_context 多了 companies）：设定页、开店页显示「我的公司」
  final bool companyStaff;

  /// 批发商端的示范资料（订单、商品、价目表导入……），按了按钮会跟着变
  late final DemoSeller sellerData = DemoSeller(now: now);

  /// 样本导出的那一刻（买家的样本和批发商的样本是不同时间导出的）。示范的「现在」从这里开始走，
  /// 画面才会一直是：试用还有 14 天、新订单等了 10 分钟、今天要送 = 样本的今天。
  /// 买家：buyer_home 的试用到 2026-12-09 00:41 UTC，样本是整整 14 天前导出的
  static final buyerExportedAt = DateTime.utc(2026, 11, 25, 0, 41, 13);
  static final sellerExportedAt = DateTime.utc(2026, 11, 25, 2, 1, 4);

  /// 公司采购的样本（procure_*）是另外导出的：收货单、发票、月结单的日期都在这一刻附近，
  /// 所以收货 / 发票的示范用自己的钟（新开的收货单、发票的日期才不会比样本里的还早）
  static final procureExportedAt = DateTime.utc(2026, 12, 1, 22, 56, 18);

  late final Clock _clock = clockFrom(seller ? sellerExportedAt : buyerExportedAt);

  @override
  DateTime now() => _clock();

  bool loggedIn = true;

  /// 示范模式没有真的登录事件，登录成功时叫这个（DemoSession 会设定）
  void Function()? onLoggedIn;
  final calls = <String>[];
  final Set<String> _unlocked = {'00000000-0000-4000-a000-00000000000a'};

  Object? _j(String name) => jsonDecode(demoFixtures[name]!);

  Future<T> _later<T>(T Function() f) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return f();
  }

  @override
  Future<void> sendOtp(String phoneE164, {String? locale}) => _later(() => calls.add('sendOtp $phoneE164'));

  @override
  Future<void> verifyOtp(String phoneE164, String code) => _later(() {
    calls.add('verifyOtp $code');
    if (code != '123456') throw const AppError('AUTH');
    loggedIn = true;
    onLoggedIn?.call();
  });

  @override
  Future<void> signOut() => _later(() => loggedIn = false);

  @override
  Future<MyContext> getMyContext() => _later(() {
    if (seller) return MyContext.fromJson(sellerData.myContext());
    final c = asJson(_j('my_context'));
    if (newUser) c['shops'] = <Object>[];
    // 公司员工：多了「我的公司」（本机数据库导出的 get_my_context().companies）
    if (companyStaff) c['companies'] = asJson(_j('procure_my_context'))['companies'];
    return MyContext.fromJson(c);
  });

  @override
  Future<void> setMyLocale(String userId, String locale) async {}

  @override
  Future<void> setBusinessLocale(
    String locale, {
    Iterable<String> wholesalerIds = const [],
    Iterable<String> shopIds = const [],
  }) async {
    for (final id in wholesalerIds) {
      calls.add('wholesalerLocale $id $locale');
    }
    for (final id in shopIds) {
      calls.add('shopLocale $id $locale');
    }
  }

  @override
  Future<List<Zone>> listZones() => _later(() => asJsonList(_j('zones')).map(Zone.fromJson).toList());

  @override
  Future<String> registerShop({
    required String name,
    required String zoneId,
    required ShopType shopType,
    String? address,
  }) => _later(() {
    calls.add('registerShop $name');
    newUser = false;
    return 'demo-shop';
  });

  Json get _subscription => freeUser
      ? {...asJson(_j('subscription_free')), 'unlocked_wholesaler_ids': _unlocked.toList()}
      : asJson(asJson(_j('buyer_home'))['subscription']);

  @override
  Future<BuyerHome> getBuyerHome(String shopId) => _later(() {
    final h = asJson(_j('buyer_home'));
    h['subscription'] = _subscription;
    return BuyerHome.fromJson(h);
  });

  @override
  Future<SubscriptionInfo> getSubscriptionStatus(String shopId) =>
      _later(() => SubscriptionInfo.fromJson(_subscription));

  @override
  Future<void> setUnlockedWholesalers(String shopId, List<String> wholesalerIds) => _later(() {
    calls.add('setUnlocked ${wholesalerIds.length}');
    _unlocked
      ..clear()
      ..addAll(wholesalerIds);
  });

  @override
  Future<List<CategorySummary>> getCategories(String shopId) =>
      _later(() => asJsonList(_j('categories')).map(CategorySummary.fromJson).toList());

  @override
  Future<List<CatalogItemSummary>> getCatalogOverview(String shopId, {String? categoryId, String? search}) =>
      _later(() {
        var items = asJsonList(_j('catalog_overview')).map(CatalogItemSummary.fromJson);
        if (categoryId != null) items = items.where((i) => i.categoryId == categoryId);
        if (search != null) {
          final s = search.toLowerCase();
          items = items.where((i) => [i.name.zh, i.name.en, i.name.ms].any((n) => n.toLowerCase().contains(s)));
        }
        return items.toList();
      });

  @override
  Future<List<Offer>> getOffers(
    String shopId, {
    String? catalogItemId,
    String? wholesalerId,
    String? categoryId,
    String? search,
  }) => _later(() {
    // 公司的分店：公司采购网页的样本（价钱看公司的方案）
    if (_isCompanySite(shopId)) {
      final q = search?.trim().toLowerCase() ?? '';
      return [
        for (final o in asJsonList(_j('procure_offers')))
          if (q.isEmpty || '${o['product_name']} ${o['wholesaler_name']}'.toLowerCase().contains(q)) Offer.fromJson(o),
      ];
    }
    final rows = asJsonList(_j(freeUser ? 'offers_free_user' : 'offers'));
    if (freeUser) {
      // 未付费的样本里，锁住的批发商本来就没有价钱（服务器没发）。解锁后从试用老板的样本补上
      final full = {for (final r in asJsonList(_j('offers'))) r['product_id']: r};
      for (final r in rows) {
        final visible = _unlocked.contains(r['wholesaler_id']);
        r['price_visible'] = visible;
        final source = visible ? full[r['product_id']] : null;
        r['price_sen'] = source == null ? null : source['price_sen'];
        r['price_per_base_unit_sen'] = source == null ? null : source['price_per_base_unit_sen'];
      }
      // 服务器排序：看得到价钱的在前面
      rows.sort((a, b) => (b['price_visible'] == true ? 1 : 0) - (a['price_visible'] == true ? 1 : 0));
    }
    var offers = rows.map(Offer.fromJson);
    if (wholesalerId != null) offers = offers.where((o) => o.wholesalerId == wholesalerId);
    if (search != null) offers = offers.where((o) => o.productName.toLowerCase().contains(search.toLowerCase()));
    return offers.toList();
  });

  @override
  Future<List<WholesalerSummary>> listWholesalers(String shopId) => _later(() {
    final rows = asJsonList(_j('wholesalers'));
    for (final r in rows) {
      r['is_unlocked'] = _unlocked.contains(r['wholesaler_id']);
      r['price_visible'] = !freeUser || _unlocked.contains(r['wholesaler_id']);
    }
    return rows.map(WholesalerSummary.fromJson).toList();
  });

  CartQuote _quote = CartQuote.empty;
  bool _quoteLoaded = false;

  @override
  Future<CartQuote> quoteCart(String shopId) => _later(() {
    if (!_quoteLoaded) {
      _quote = CartQuote.fromJson(asJson(_j('quote_cart')));
      _quoteLoaded = true;
    }
    return _quote;
  });

  @override
  Future<void> setCartQty(String shopId, String productId, int qty) =>
      _later(() => calls.add('setCartQty $productId $qty'));

  @override
  Future<void> clearCart(String shopId) async {}

  @override
  Future<String> placeOrder(String shopId, {required int expectedTotalSen, String? note, bool isReorder = false}) =>
      _later(() {
        calls.add('placeOrder $expectedTotalSen${isReorder ? ' reorder' : ''}');
        if (failNextPlaceOrderWithPriceChange) {
          failNextPlaceOrderWithPriceChange = false;
          throw const AppError('PRICE_CHANGED');
        }
        if (!_quote.canPlace) throw const AppError('CART_HAS_PROBLEMS');
        _quote = CartQuote.empty;
        return 'demo-checkout';
      });

  @override
  Future<ReorderResult> reorderLast(String shopId) => _later(() {
    calls.add('reorderLast');
    final r = ReorderResult.fromJson(asJson(_j('reorder')));
    _quote = r.quote;
    _quoteLoaded = true;
    return r;
  });

  @override
  Future<List<OrderSummary>> listOrders(String shopId, {int limit = 30, DateTime? before}) =>
      _later(() => asJsonList(_j('orders')).map(OrderSummary.fromJson).toList());

  @override
  Future<OrderDetail> getOrder(String orderId) => _later(() {
    if (seller) return sellerData.order(orderId);
    final confirmed = asJson(_j('order_detail_confirmed'));
    return OrderDetail.fromJson(confirmed['id'] == orderId ? confirmed : asJson(_j('order_detail')));
  });

  @override
  Future<void> cancelOrder(String orderId, {String? reason}) => _later(() => calls.add('cancel $orderId'));

  @override
  Future<void> markReceived(String orderId) => _later(() => calls.add('received $orderId'));

  @override
  Future<void> submitReview(String orderId, {required int rating, List<ReviewTag> tags = const [], String? comment}) =>
      _later(() => calls.add('review $rating ${tags.length}'));

  @override
  RealtimeChannel watchShopOrders(String shopId, void Function() onChange) => client.channel('demo');

  @override
  Future<void> stopWatching(RealtimeChannel channel) async => _orderWatchers.remove(channel);

  // ---------------- 语音下单（第六步） ----------------

  /// 下一次语音下单丢这个错误（测试：NO_SPEECH 之类）
  String? failNextVoiceWith;

  /// 示范的草稿（本机数据库导出的 order_draft.json），按了按钮会跟着变
  OrderDraft? _draft;

  OrderDraft get _demoDraft => _draft ??= OrderDraft.fromJson(asJson(_j('order_draft')));

  @override
  Future<OrderDraft> submitVoiceOrder(String shopId, Uint8List wavBytes) => _later(() {
    calls.add('voice ${wavBytes.length}');
    final fail = failNextVoiceWith;
    if (fail != null) {
      failNextVoiceWith = null;
      throw AppError(fail);
    }
    _draft = OrderDraft.fromJson(asJson(_j('order_draft')));
    return _draft!;
  });

  @override
  Future<OrderDraft> getOrderDraft(String draftId) => _later(() => _demoDraft);

  @override
  // 不等 150 毫秒：首页的提醒读取中什么都不画（没有动画），测试的 pumpAndSettle 不会等它
  Future<List<DraftSummary>> listOrderDrafts(String shopId) async {
    if (_draft != null && !_draft!.isPending) return const <DraftSummary>[];
    return asJsonList(_j('order_drafts')).map(DraftSummary.fromJson).toList();
  }

  @override
  Future<OrderDraft> saveOrderDraft(String draftId, List<DraftItem> items, {List<UnmatchedPhrase>? unmatched}) =>
      _later(() {
        calls.add('saveDraft ${items.map((i) => '${i.productName}x${i.qty}').join(',')}');
        final d = _demoDraft;
        return _draft = _withItems(d, items, unmatched ?? d.unmatched, d.status);
      });

  @override
  Future<DraftSubmitResult> submitOrderDraft(String draftId, {required int expectedTotalSen, String? note}) =>
      _later(() {
        calls.add('submitDraft $expectedTotalSen${note == null ? '' : ' $note'}');
        final d = _demoDraft;
        if (d.quote == null || !d.quote!.canPlace) throw const AppError('CART_HAS_PROBLEMS');
        if (d.quote!.totalSen != expectedTotalSen) throw const AppError('PRICE_CHANGED');
        _draft = _withItems(d, d.items, d.unmatched, DraftStatus.confirmed);
        return DraftSubmitResult(checkoutId: 'demo-checkout', orderNos: 'JHB261129-00031', totalSen: expectedTotalSen);
      });

  @override
  Future<OrderDraft> rejectOrderDraft(String draftId, {String? reason}) => _later(() {
    calls.add('rejectDraft');
    final d = _demoDraft;
    return _draft = _withItems(d, d.items, d.unmatched, DraftStatus.rejected);
  });

  /// 照服务器的规则算报价：未到起订量、缺货的不算钱；每家满 RM150 免运费，否则 RM8
  OrderDraft _withItems(OrderDraft d, List<DraftItem> items, List<UnmatchedPhrase> unmatched, DraftStatus status) {
    final groups = <String, List<DraftItem>>{};
    for (final i in items) {
      groups.putIfAbsent(i.wholesalerId, () => []).add(i);
    }
    final quoteGroups = [
      for (final e in groups.entries)
        () {
          final lines = [
            for (final i in e.value)
              CartLine(
                productId: i.productId,
                productName: i.productName,
                unit: i.unit,
                packQty: i.packQty,
                qty: i.qty,
                minOrderQty: i.minOrderQty,
                unitPriceSen: i.unitPriceSen,
                lineTotalSen: (i.unitPriceSen ?? 0) * i.qty,
                problem: i.stockStatus == StockStatus.outOfStock
                    ? CartProblem.outOfStock
                    : i.qty < i.minOrderQty
                    ? CartProblem.belowMinQty
                    : null,
              ),
          ];
          final goods = lines.where((l) => l.problem == null).fold<int>(0, (a, l) => a + (l.lineTotalSen ?? 0));
          return CartGroup(
            wholesalerId: e.key,
            wholesalerName: e.value.first.wholesalerName,
            goodsSubtotalSen: goods,
            shippingFeeSen: goods >= 15000 ? 0 : 800,
            freeShippingMinSen: 15000,
            shortBySen: 0,
            expectedDeliveryDate: now().add(const Duration(days: 1)),
            lines: lines,
          );
        }(),
    ];
    final goods = quoteGroups.fold<int>(0, (a, g) => a + g.goodsSubtotalSen);
    final ship = quoteGroups.fold<int>(0, (a, g) => a + (g.shippingFeeSen ?? 0));
    return OrderDraft(
      id: d.id,
      shopId: d.shopId,
      shopName: d.shopName,
      source: d.source,
      status: status,
      transcript: d.transcript,
      language: d.language,
      unmatched: unmatched,
      createdAt: d.createdAt,
      items: items,
      quote: status != DraftStatus.pendingReview
          ? null
          : CartQuote(
              canPlace: items.isNotEmpty && !quoteGroups.any((g) => g.hasProblem),
              goodsTotalSen: goods,
              shippingTotalSen: ship,
              totalSen: goods + ship,
              groups: quoteGroups,
            ),
    );
  }

  // ---------------- 推送 ----------------

  @override
  Future<void> registerDeviceToken(String token, {required String platform, String kind = 'fid'}) =>
      _later(() => calls.add('registerDevice $platform $kind'));

  @override
  Future<void> unregisterDeviceToken(String token) => _later(() => calls.add('unregisterDevice'));

  // ---------------- 批发商端 ----------------

  /// 测试用：首页读不到（例如没网络），清掉就好了
  AppError? sellerHomeError;

  @override
  Future<SellerHome> getSellerHome(String wholesalerId) => _later(() {
    final e = sellerHomeError;
    if (e != null) throw e;
    return sellerData.home();
  });

  @override
  Future<List<SellerOrderSummary>> listSellerOrders(
    String wholesalerId, {
    List<OrderStatus>? statuses,
    DateTime? deliveryDate,
    int limit = 50,
    String? after,
  }) => _later(() => sellerData.orders(statuses: statuses, deliveryDate: deliveryDate, limit: limit, after: after));

  @override
  Future<DeliverySummary> getDeliverySummary(String wholesalerId, {DateTime? date}) =>
      _later(() => sellerData.delivery(date));

  @override
  Future<OrderStatus> confirmOrder(String orderId, {List<String> outOfStockItemIds = const []}) => _later(() {
    calls.add('confirm $orderId ${outOfStockItemIds.length}');
    return sellerData.confirm(orderId, outOfStockItemIds);
  });

  @override
  Future<void> markOutOfStock(String orderId, {String? note}) => _later(() {
    calls.add('outOfStock $orderId');
    sellerData.setStatus(orderId, OrderStatus.outOfStock);
  });

  @override
  Future<void> markDelivering(String orderId) => _later(() {
    calls.add('delivering $orderId');
    sellerData.setStatus(orderId, OrderStatus.delivering);
  });

  @override
  Future<void> markDelivered(String orderId) => _later(() {
    calls.add('delivered $orderId');
    sellerData.setStatus(orderId, OrderStatus.delivered);
  });

  /// 现在开着的「批发商订单」Realtime（示范模式不会真的连线）
  final _orderWatchers = <RealtimeChannel, void Function()>{};
  var _channelNo = 0;

  /// 有几个页面在听批发商的订单（应该最多一个 channel）
  int get orderWatcherCount => _orderWatchers.length;

  /// 测试用：假装 Realtime 说订单变了（例如批发商在 WhatsApp 按了确认、来了新订单）
  void simulateOrderChange() {
    for (final onChange in [..._orderWatchers.values]) {
      onChange();
    }
  }

  @override
  RealtimeChannel watchWholesalerOrders(String wholesalerId, void Function() onChange) {
    final channel = client.channel('demo-wholesaler-orders-${++_channelNo}');
    _orderWatchers[channel] = onChange;
    return channel;
  }

  /// 测试用：读商品失败（例如没网络），清掉就好了
  AppError? productsError;

  @override
  Future<List<SellerProduct>> listMyProducts(String wholesalerId) => _later(() {
    final e = productsError;
    if (e != null) throw e;
    return sellerData.products();
  });

  @override
  Future<SellerProduct> getProduct(String productId) => _later(() => sellerData.product(productId));

  @override
  Future<SellerProduct> saveProduct(SellerProduct product) => _later(() {
    calls.add('saveProduct ${product.name} ${product.priceSen}');
    return sellerData.saveProduct(product);
  });

  @override
  Future<SellerProduct> setStockStatus(String productId, StockStatus status) => _later(() {
    calls.add('stock $productId ${stockStatusCode(status)}');
    return sellerData.updateProduct(productId, {'stock_status': stockStatusCode(status)});
  });

  @override
  Future<SellerProduct> setProductStatus(String productId, ProductStatus status) => _later(() {
    calls.add('productStatus $productId ${status.name}');
    return sellerData.updateProduct(productId, {'status': status.name});
  });

  /// 示范模式上传的商品照片（不会真的上传）：路径 → 内容
  final demoPhotos = <String, Uint8List>{};

  @override
  Future<String> uploadProductPhoto(String wholesalerId, Uint8List bytes) => _later(() {
    final kind = checkProductPhoto(bytes);
    final path = '$wholesalerId/${newUuidV4()}.${kind.ext}';
    calls.add('uploadPhoto ${kind.ext}');
    demoPhotos[path] = bytes;
    return path;
  });

  /// 示范模式没有 Storage：照片网址指向不存在的地方，页面会显示占位图
  @override
  String productPhotoUrl(String path) => 'http://127.0.0.1:1/demo-photos/$path';

  /// 示范模式不用等 3 秒
  @override
  Duration get importPollInterval => const Duration(milliseconds: 200);

  /// 等 AI 最多等多久（测试「等太久」可以改短）
  Duration pollTimeout = const Duration(minutes: 5);

  @override
  Duration get importPollTimeout => pollTimeout;

  @override
  Future<String> uploadPriceList(String wholesalerId, Uint8List bytes, String ext, String contentType) => _later(() {
    calls.add('upload $ext $contentType');
    return '$wholesalerId/${newUuidV4()}.$ext';
  });

  @override
  Future<PriceListImport> createImport({
    required String wholesalerId,
    required String filePath,
    required ImportFileType fileType,
  }) => _later(() {
    calls.add('createImport ${fileType.name}');
    return sellerData.createImport(filePath, fileType);
  });

  @override
  Future<void> startParse(String importId) => _later(() {
    calls.add('startParse');
    sellerData.startParse(importId);
  });

  @override
  Future<bool> markImportFailed(String importId, String code) => _later(() => sellerData.markFailed(importId, code));

  @override
  Future<bool> discardImport(PriceListImport import) => _later(() {
    calls.add('discardImport ${import.fileType.name}');
    return sellerData.discard(import.id);
  });

  @override
  Future<PriceListImport> getImport(String importId) => _later(() => sellerData.getImport(importId));

  @override
  Future<List<PriceListImport>> listImports(String wholesalerId, {int limit = 10}) => _later(sellerData.imports);

  @override
  Future<List<PriceListImportRow>> listImportRows(String importId) => _later(() => sellerData.rows(importId));

  @override
  Future<PriceListImportRow> updateImportRow(String rowId, Map<String, Object?> fields) => _later(() {
    calls.add('updateRow $rowId ${fields['action']}');
    return sellerData.updateRow(rowId, fields);
  });

  /// 按了几次「确认上架」（包括服务器说不行的）
  int applyAttempts = 0;

  @override
  Future<ApplyImportResult> applyImport(String importId) => _later(() {
    applyAttempts++;
    final r = sellerData.apply(importId);
    calls.add('applyImport ${r.created} ${r.updated} ${r.skipped}');
    return r;
  });

  @override
  Future<WholesalerSettings> getWholesalerSettings(String wholesalerId) => _later(sellerData.settings);

  /// 测试用：下一次改通知方式，服务器改好了、但回应在路上断了（App 收到 NETWORK）
  bool loseNextSettingsReply = false;

  @override
  Future<WholesalerSettings> setNotifyChannel(String wholesalerId, NotifyChannel channel) => _later(() {
    calls.add('notifyChannel ${channel.name}');
    final s = sellerData.setNotifyChannel(channel);
    if (loseNextSettingsReply) {
      loseNextSettingsReply = false;
      throw const AppError('NETWORK');
    }
    return s;
  });

  @override
  Future<void> setWhatsappOptIn(String wholesalerId, bool optIn) => _later(() => sellerData.setWhatsappOptIn(optIn));

  // ---------------- 收费（第七步）：假的网关，按了「我付好了」就当作付了 ----------------

  /// 测试用：create-payment 回传这个错误（例如 PAYMENT_NOT_CONFIGURED）
  String? paymentError;

  /// 开了付款页、还没「付」的那张（purpose, targetId）
  (PaymentPurpose, String, int)? _pendingPayment;
  bool _subscriptionPaid = false;
  bool _listingFeePaid = false;
  bool _invoicePaid = false;

  @override
  Future<BuyerBilling> getBuyerBilling(String shopId) => _later(
    () => BuyerBilling.fromJson(
      asJson(_j(freeUser ? 'buyer_billing_lapsed' : (_subscriptionPaid ? 'buyer_billing_active' : 'buyer_billing'))),
    ),
  );

  @override
  Future<PaymentCheckout> createPayment(PaymentPurpose purpose, String targetId, {int months = 1}) => _later(() {
    calls.add('createPayment ${paymentPurposeCode(purpose)} $months');
    if (paymentError != null) throw AppError(paymentError!);
    _pendingPayment = (purpose, targetId, months);
    final amount = switch (purpose) {
      PaymentPurpose.subscription => 5000 * months,
      PaymentPurpose.listingFee => 10000,
      PaymentPurpose.commissionInvoice => asInt(asJson(_j('commission_invoice'))['commission_sen']),
      // 手机 App 不卖公司方案（只在 procure_web 付）
      PaymentPurpose.companyPlan => throw const AppError('NOT_ALLOWED'),
    };
    return PaymentCheckout(
      paymentId: 'demo-payment-1',
      checkoutUrl: 'https://securecheckout.sandbox.hit-pay.com/demo-payment-1',
      amountSen: amount,
    );
  });

  @override
  Future<PaymentInfo> getPayment(String paymentId) => _later(() {
    final p = _pendingPayment;
    final paid = asJson(_j('payment_paid'));
    if (p == null) return PaymentInfo.fromJson(paid);
    _pendingPayment = null;
    switch (p.$1) {
      case PaymentPurpose.subscription:
        _subscriptionPaid = true;
      case PaymentPurpose.listingFee:
        _listingFeePaid = true;
      case PaymentPurpose.commissionInvoice:
        _invoicePaid = true;
      case PaymentPurpose.companyPlan:
        break;
    }
    final amount = switch (p.$1) {
      PaymentPurpose.subscription => 5000 * p.$3,
      PaymentPurpose.listingFee => 10000,
      PaymentPurpose.commissionInvoice => asInt(asJson(_j('commission_invoice'))['commission_sen']),
      PaymentPurpose.companyPlan => 0,
    };
    return PaymentInfo.fromJson({...paid, 'purpose': paymentPurposeCode(p.$1), 'amount_sen': amount});
  });

  Json _invoiceJson(Json j) => _invoicePaid ? {...j, 'status': 'paid', 'paid_at': now().toUtc().toIso8601String()} : j;

  @override
  Future<SellerBilling> getSellerBilling(String wholesalerId) => _later(() {
    final b = asJson(_j('seller_billing'));
    if (_listingFeePaid) {
      b['listing_fee'] = {...asJson(b['listing_fee']), 'paid_at': now().toUtc().toIso8601String(), 'can_pay': false};
    }
    b['invoices'] = [for (final i in asJsonList(b['invoices'])) _invoiceJson(i)];
    if (_invoicePaid) b['outstanding_sen'] = 0;
    return SellerBilling.fromJson(b);
  });

  @override
  Future<InvoiceDetail> getCommissionInvoice(String invoiceId) =>
      _later(() => InvoiceDetail.fromJson(_invoiceJson(asJson(_j('commission_invoice')))));

  // ---------------- 公司采购（第八步第 2 期）：公司员工才有 ----------------

  /// 申请单 / 审批 / 采购单的示范（跟公司采购网页的示范共用同一份规则和样本）。示范里的公司员工 = 样本里的公司 admin
  late final DemoRequisitionStore _company = () {
    final me = asJson(_j('procure_my_context'));
    final profile = asJson(me['profile']);
    final co = asJsonList(me['companies']).first;
    return DemoRequisitionStore(
      details: asJsonList(_j('procure_requisition_details')),
      purchaseOrders: asJsonList(_j('procure_purchase_order_details')),
      offers: asJsonList(_j('procure_offers')),
      rules: asJsonList(asJson(_j('procure_rules'))['rules']),
      now: now,
      userId: '${profile['id']}',
      userName: '${profile['full_name'] ?? ''}',
      roles: () => asStringList(co['roles']).toSet(),
      companyId: '${co['id']}',
      companyName: '${co['name']}',
    );
  }();

  // ---------------- 公司采购第 3 期：收货、发票、月结单、赊账（公司员工和批发商两边） ----------------

  /// 跟公司采购网页的示范共用同一份规则和样本。公司员工 = 样本里的公司 admin；批发商 = 样本里的批发商 A（只看到自己那一家的）
  late final DemoReceivingStore _receiving = () {
    final profile = asJson(asJson(_j('procure_my_context'))['profile']);
    final co = asJsonList(asJson(_j('procure_my_context'))['companies']).first;
    return DemoReceivingStore(
      requisitions: _company,
      invoices: asJsonList(_j('procure_invoice_details')),
      statements: asJsonList(_j('procure_statement_details')),
      terms: asJsonList(_j('procure_credit_terms')),
      payments: asJsonList(_j('procure_payments')),
      now: clockFrom(procureExportedAt),
      userName: '${profile['full_name'] ?? ''}',
      roles: () => seller ? const <String>{} : asStringList(co['roles']).toSet(),
      sellerWholesalerId: seller ? sellerData.wholesalerId : null,
    );
  }();

  @override
  DemoReceivingStore? get receivingStore => seller || companyStaff ? _receiving : null;

  // ---------------- 公司采购第 4 期：询价、报价、还价、竞价（公司员工和批发商两边） ----------------

  /// 跟公司采购网页的示范共用同一份规则和样本。批发商 = 样本里的批发商 A（看不到 target 价钱和别家）。
  /// 钟从样本导出的那一刻开始走：竞价的倒数、截止时间都照这个钟（跟今天几号没有关系）
  late final DemoRfqStore _rfq = () {
    final profile = asJson(asJson(_j('procure_my_context'))['profile']);
    final co = asJsonList(asJson(_j('procure_my_context'))['companies']).first;
    return DemoRfqStore(
      data: asJsonList(_j('procure_rfq_store')),
      now: clockFrom(procureExportedAt),
      userName: '${profile['full_name'] ?? ''}',
      roles: () => seller ? const <String>{} : asStringList(co['roles']).toSet(),
      sellerWholesalerId: seller ? sellerData.wholesalerId : null,
      requisitions: seller ? null : _company,
    );
  }();

  @override
  DemoRfqStore? get rfqStore => seller || companyStaff ? _rfq : null;

  @override
  Future<T> demoRun<T>(String name, T Function() run) => _later(() {
    calls.add(name);
    return run();
  });

  @override
  Future<List<PurchaseOrderSummary>> listPurchaseOrders(
    String companyId, {
    Set<PoStatus> statuses = const {},
    String? shopId,
    String? wholesalerId,
    int limit = 50,
    String? after,
  }) => _later(
    () => [
      if (companyStaff)
        for (final p in _company.listPurchaseOrders(statuses: statuses.map(poStatusCode).toSet(), shopId: shopId))
          PurchaseOrderSummary.fromJson(p),
    ],
  );

  @override
  Future<PurchaseOrder> getPurchaseOrder(String poId) => _later(() {
    if (receivingStore == null) throw const AppError('NOT_ALLOWED');
    return PurchaseOrder.fromJson(_receiving.getPurchaseOrder(poId));
  });

  List<Json> get _companySites => companyStaff
      ? [for (final c in asJsonList(asJson(_j('procure_my_context'))['companies'])) ...asJsonList(c['sites'])]
      : const [];

  bool _isCompanySite(String shopId) => _companySites.any((s) => s['id'] == shopId);

  String _siteName(String shopId) =>
      '${_companySites.firstWhere((s) => s['id'] == shopId, orElse: () => throw const AppError('NOT_ALLOWED'))['name']}';

  @override
  Future<List<RequisitionSummary>> listMyApprovals({String? companyId, int limit = 50}) => _later(
    () => companyStaff ? _company.listMyApprovals().map(RequisitionSummary.fromJson).toList() : <RequisitionSummary>[],
  );

  @override
  Future<List<RequisitionSummary>> listRequisitions(
    String companyId, {
    Set<RequisitionStatus> statuses = const {},
    String? shopId,
    bool mine = false,
    int limit = 50,
    String? after,
  }) => _later(
    () => _company
        .listRequisitions(statuses: statuses.map(requisitionStatusCode).toSet(), shopId: shopId, mine: mine)
        .map(RequisitionSummary.fromJson)
        .toList(),
  );

  @override
  Future<Requisition> getRequisition(String requisitionId) =>
      _later(() => Requisition.fromJson(_company.getRequisition(requisitionId)));

  @override
  Future<String> addToRequisition(String shopId, String productId, int qty) => _later(() {
    calls.add('addToRequisition $qty');
    return _company.addTo(shopId, _siteName(shopId), productId, qty);
  });

  @override
  Future<Requisition> saveRequisitionLines(String requisitionId, List<NewRequisitionLine> lines, {Json? header}) =>
      _later(() {
        calls.add('saveRequisitionLines ${lines.length}');
        return Requisition.fromJson(
          _company.saveLines(requisitionId, [for (final l in lines) l.toJson()], header: header),
        );
      });

  @override
  Future<SubmitResult> submitRequisition(String requisitionId, {required int expectedTotalSen}) => _later(() {
    calls.add('submitRequisition $expectedTotalSen');
    return SubmitResult.fromJson(_company.submit(requisitionId, expectedTotalSen));
  });

  @override
  Future<Requisition> approveRequisition(String requisitionId, int stepNo, {String? comment}) => _later(() {
    calls.add('approveRequisition $stepNo');
    return Requisition.fromJson(_company.approve(requisitionId, stepNo, comment));
  });

  @override
  Future<Requisition> returnRequisition(String requisitionId, int stepNo, String reason) => _later(() {
    calls.add('returnRequisition $reason');
    return Requisition.fromJson(_company.returnForChanges(requisitionId, stepNo, reason));
  });

  @override
  Future<Requisition> rejectRequisition(String requisitionId, int stepNo, String reason) => _later(() {
    calls.add('rejectRequisition $reason');
    return Requisition.fromJson(_company.reject(requisitionId, stepNo, reason));
  });

  @override
  Future<Requisition> cancelRequisition(String requisitionId, {String? reason}) => _later(() {
    calls.add('cancelRequisition');
    return Requisition.fromJson(_company.cancel(requisitionId, reason));
  });

  @override
  Future<AiBriefResult> requestApproverBrief(String requisitionId, {bool force = false}) =>
      _later(() => AiBriefResult.fromJson(_company.brief(requisitionId)));
}
