import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../push/push_service.dart';
import 'session.dart';

/// main.dart 里用真正的值覆盖
final apiProvider = Provider<WholesaleApi>((ref) => throw UnimplementedError('apiProvider'));
final sessionProvider = ChangeNotifierProvider<SessionController>((ref) => throw UnimplementedError('sessionProvider'));

/// 现在几点：真正的 App = 这台手机的时间；示范资料 / 测试 = 样本导出的那一刻（见 [WholesaleApi.now]）。
/// 画面上跟「现在」比的东西（试用还剩几天、等了多久……）都用这个，不要直接 DateTime.now()
final clockProvider = Provider<Clock>((ref) => ref.watch(apiProvider).now);

/// 推送通知（main.dart 换成 FirebasePushService；示范模式、测试是不做事的版本）
final pushServiceProvider = Provider<PushService>((ref) => const NoopPushService());

/// 现在用的批发商。只有批发商页面会用到，那时一定有
final wholesalerIdProvider = Provider<String>((ref) {
  final id = ref.watch(sessionProvider.select((s) => s.wholesalerId));
  if (id == null) throw StateError('no wholesaler');
  return id;
});

/// 现在用的店。只有买家页面会用到，那时一定有店
final shopIdProvider = Provider<String>((ref) {
  final id = ref.watch(sessionProvider.select((s) => s.shopId));
  if (id == null) throw StateError('no shop selected');
  return id;
});

final zonesProvider = FutureProvider.autoDispose<List<Zone>>((ref) => ref.watch(apiProvider).listZones());

final buyerHomeProvider = FutureProvider.autoDispose<BuyerHome>(
  (ref) => ref.watch(apiProvider).getBuyerHome(ref.watch(shopIdProvider)),
);

final subscriptionProvider = FutureProvider.autoDispose<SubscriptionInfo>(
  (ref) => ref.watch(apiProvider).getSubscriptionStatus(ref.watch(shopIdProvider)),
);

/// 「我的订阅」页（get_buyer_billing）
final buyerBillingProvider = FutureProvider.autoDispose<BuyerBilling>(
  (ref) => ref.watch(apiProvider).getBuyerBilling(ref.watch(shopIdProvider)),
);

final categoriesProvider = FutureProvider.autoDispose<List<CategorySummary>>(
  (ref) => ref.watch(apiProvider).getCategories(ref.watch(shopIdProvider)),
);

typedef CatalogQuery = ({String? categoryId, String? search});

final catalogItemsProvider = FutureProvider.autoDispose.family<List<CatalogItemSummary>, CatalogQuery>(
  (ref, q) =>
      ref.watch(apiProvider).getCatalogOverview(ref.watch(shopIdProvider), categoryId: q.categoryId, search: q.search),
);

typedef OfferQuery = ({String? catalogItemId, String? wholesalerId});

final offersProvider = FutureProvider.autoDispose.family<List<Offer>, OfferQuery>(
  (ref, q) => ref
      .watch(apiProvider)
      .getOffers(ref.watch(shopIdProvider), catalogItemId: q.catalogItemId, wholesalerId: q.wholesalerId),
);

final wholesalersProvider = FutureProvider.autoDispose<List<WholesalerSummary>>(
  (ref) => ref.watch(apiProvider).listWholesalers(ref.watch(shopIdProvider)),
);

/// 购物车报价（货价 + 运费，按批发商分组）。改了购物车就 invalidate
final cartQuoteProvider = FutureProvider<CartQuote>(
  (ref) => ref.watch(apiProvider).quoteCart(ref.watch(shopIdProvider)),
);

final ordersProvider = FutureProvider.autoDispose<List<OrderSummary>>(
  (ref) => ref.watch(apiProvider).listOrders(ref.watch(shopIdProvider)),
);

final orderDetailProvider = FutureProvider.autoDispose.family<OrderDetail, String>(
  (ref, orderId) => ref.watch(apiProvider).getOrder(orderId),
);

/// 改购物车、改订单之后要刷新的东西，集中在这里
class BuyerActions {
  BuyerActions(this.ref);

  final Ref ref;

  WholesaleApi get _api => ref.read(apiProvider);
  String get _shopId => ref.read(shopIdProvider);

  Future<void> setCartQty(String productId, int qty) async {
    await _api.setCartQty(_shopId, productId, qty);
    _cartChanged();
  }

  Future<ReorderResult> reorderLast() async {
    final r = await _api.reorderLast(_shopId);
    _cartChanged();
    return r;
  }

  Future<String> placeOrder({required int expectedTotalSen, String? note, bool isReorder = false}) async {
    try {
      return await _api.placeOrder(_shopId, expectedTotalSen: expectedTotalSen, note: note, isReorder: isReorder);
    } finally {
      _cartChanged();
      ref.invalidate(ordersProvider);
    }
  }

  Future<void> cancelOrder(String orderId, {String? reason}) async {
    await _api.cancelOrder(orderId, reason: reason);
    _orderChanged(orderId);
  }

  Future<void> markReceived(String orderId) async {
    await _api.markReceived(orderId);
    _orderChanged(orderId);
  }

  Future<void> submitReview(
    String orderId, {
    required int rating,
    List<ReviewTag> tags = const [],
    String? comment,
  }) async {
    await _api.submitReview(orderId, rating: rating, tags: tags, comment: comment);
    _orderChanged(orderId);
  }

  Future<void> setUnlockedWholesalers(List<String> ids) async {
    await _api.setUnlockedWholesalers(_shopId, ids);
    ref.invalidate(subscriptionProvider);
    ref.invalidate(buyerHomeProvider);
    ref.invalidate(offersProvider);
    ref.invalidate(catalogItemsProvider);
    ref.invalidate(wholesalersProvider);
    ref.invalidate(cartQuoteProvider);
  }

  void _cartChanged() {
    ref.invalidate(cartQuoteProvider);
    ref.invalidate(buyerHomeProvider);
  }

  void _orderChanged(String orderId) {
    ref.invalidate(orderDetailProvider(orderId));
    ref.invalidate(ordersProvider);
    ref.invalidate(buyerHomeProvider);
  }
}

final buyerActionsProvider = Provider<BuyerActions>(BuyerActions.new);

/// 首页「常买的商品」的一行
class FrequentItem {
  const FrequentItem({
    required this.item,
    required this.wholesalerId,
    required this.wholesalerName,
    required this.times,
  });

  /// 最近一次买的那一行（名字、单位、价钱、数量）
  final OrderItem item;
  final String wholesalerId;
  final String wholesalerName;

  /// 最近几张单里出现几次
  final int times;
}

/// 首页「常买的商品」：最近几张订单（不算取消的）里的商品，出现越多次排越前面。
/// 只用已经有的订单列表和订单明细（listOrders / getOrder），没有另外的接口
final frequentItemsProvider = FutureProvider.autoDispose<List<FrequentItem>>((ref) async {
  final orders = await ref.watch(ordersProvider.future);
  final recent = orders.where((o) => o.status != OrderStatus.cancelled).take(3).toList();
  final details = await Future.wait([for (final o in recent) ref.watch(orderDetailProvider(o.id).future)]);
  final byProduct = <String, FrequentItem>{};
  for (final d in details) {
    for (final i in d.items) {
      final id = i.productId;
      if (id == null) continue;
      final seen = byProduct[id];
      // 订单是新的在前面：第一次看到的就是最近一次买的
      byProduct[id] = seen == null
          ? FrequentItem(item: i, wholesalerId: d.wholesalerId, wholesalerName: d.wholesalerName, times: 1)
          : FrequentItem(
              item: seen.item,
              wholesalerId: seen.wholesalerId,
              wholesalerName: seen.wholesalerName,
              times: seen.times + 1,
            );
    }
  }
  final list = byProduct.values.toList();
  // sort 不稳定：同样次数的照原来（最近）的顺序
  final order = {for (final (i, f) in list.indexed) f: i};
  list.sort((a, b) => b.times != a.times ? b.times - a.times : order[a]! - order[b]!);
  return list.take(6).toList();
});
