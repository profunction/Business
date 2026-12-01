import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 商品浏览和比价：选一个分店（送货区、运费照那个分店），同一样标准商品的几家放在一起，按「每个多少钱」排，
/// 最便宜的标出来。价钱看公司的订阅（get_offers，跟小店同一套规则）。下单要开申请单（第 2 期）
class BrowsePage extends ConsumerStatefulWidget {
  const BrowsePage({super.key, this.initialSiteId});

  /// 从申请单按「加商品」过来：先选好那张单的分店
  final String? initialSiteId;

  @override
  ConsumerState<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends ConsumerState<BrowsePage> {
  late String? _siteId = widget.initialSiteId;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final sites = c.activeSites;
        final siteId = sites.any((s) => s.id == _siteId) ? _siteId : sites.firstOrNull?.id;
        return ListView(
          children: [
            PageHeader(title: l.navBrowse, subtitle: l.browseHint),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (sites.isNotEmpty)
                    SizedBox(
                      width: 300,
                      child: DropdownButtonFormField<String>(
                        key: const Key('browse-site'),
                        isExpanded: true,
                        initialValue: siteId,
                        decoration: InputDecoration(labelText: l.browseSite),
                        items: [
                          for (final s in sites)
                            DropdownMenuItem(
                              value: s.id,
                              child: Text('${s.name} · ${s.zoneName.of(l.lang)}', overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) => setState(() => _siteId = v),
                      ),
                    ),
                  SizedBox(
                    width: 300,
                    child: TextField(
                      key: const Key('browse-search'),
                      decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: l.browseSearch),
                      onSubmitted: (v) => setState(() => _search = v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (siteId == null)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(l.browseNoSite)),
              )
            else
              _Offers(query: (shopId: siteId, search: _search), canRequest: c.canRequest),
          ],
        );
      },
    );
  }
}

class _Offers extends ConsumerWidget {
  const _Offers({required this.query, required this.canRequest});

  final OfferQuery query;
  final bool canRequest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AsyncBody(
      value: ref.watch(offersProvider(query)),
      onRetry: () => ref.invalidate(offersProvider(query)),
      builder: (offers) {
        if (offers.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l.browseEmpty)),
          );
        }
        // 同一个标准商品放一组；没对上标准商品的各自一组
        final groups = <String, List<Offer>>{};
        for (final o in offers) {
          groups.putIfAbsent(o.catalogItemId ?? 'p:${o.productId}', () => []).add(o);
        }
        double per(Offer o) => o.pricePerBaseUnitSen ?? double.infinity;
        final list = groups.values.toList()
          ..sort((a, b) => a.first.productName.toLowerCase().compareTo(b.first.productName.toLowerCase()));
        for (final g in list) {
          g.sort((a, b) => per(a).compareTo(per(b)));
        }
        final hidden = offers.any((o) => !o.priceVisible);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hidden)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l.browsePricesHidden, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              for (final g in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _Group(offers: g, siteId: canRequest ? query.shopId : null),
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

class _Group extends ConsumerWidget {
  const _Group({required this.offers, this.siteId});

  final List<Offer> offers;

  /// 可以「加入申请单」的分店（不能开申请单的人 = null）
  final String? siteId;

  /// 加进这个分店我最近的草稿（没有就新建）；照起订量加
  Future<void> _add(BuildContext context, WidgetRef ref, Offer o) async {
    final l = context.l10n;
    final router = GoRouter.of(context);
    String? id;
    final ok = await runAction(
      context,
      () async => id = await ref.read(apiProvider).addToRequisition(siteId!, o.productId, o.minOrderQty),
    );
    if (!ok || id == null || !context.mounted) return;
    refreshProcurement(ref, requisitionId: id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.browseAdded(o.productName)),
          action: SnackBarAction(label: l.browseOpenDraft, onPressed: () => router.go('/requisitions/$id')),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cheapest = offers.first.priceVisible && offers.length > 1 ? offers.first.productId : null;
    return DataPanel(
      actionsWidth: 150,
      title: offers.length > 1
          ? l.browseCompareCount(offers.first.productName, offers.length)
          : offers.first.productName,
      columns: [
        DataCol(l.colSupplier, flex: 6),
        DataCol(l.colPack, flex: 3),
        DataCol(l.colPrice, flex: 2, end: true),
        DataCol(l.colPerPiece, flex: 3, end: true),
        DataCol(l.colMinQty, flex: 2),
        DataCol(l.colShipping, flex: 5),
        const DataCol('', flex: 3),
      ],
      rows: [
        for (final o in offers)
          DataLine(
            key: Key('offer-${o.productId}'),
            cells: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(o.wholesalerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Muted(o.productName),
                ],
              ),
              Text(l.browsePack(l.unit(o.unit), o.packQty)),
              Text(
                o.priceVisible && o.priceSen != null ? formatRm(o.priceSen!) : l.browsePriceHidden,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              o.priceVisible && o.pricePerBaseUnitSen != null
                  ? Text(
                      l.browsePerPiece(formatSen(o.pricePerBaseUnitSen!)),
                      style: o.productId == cheapest
                          ? const TextStyle(fontWeight: FontWeight.w700, color: ProcureTheme.good)
                          : null,
                    )
                  : emptyCell,
              o.minOrderQty > 1 ? Text(l.browseMinQty(o.minOrderQty)) : emptyCell,
              Text(l.browseShipping(formatRm(o.shippingFeeSen), o.leadTimeDays)),
              o.stockStatus == StockStatus.outOfStock || o.productId == cheapest
                  ? Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        if (o.productId == cheapest)
                          Tag(l.browseCheapest, color: ProcureTheme.good, icon: Icons.thumb_up_alt_outlined),
                        if (o.stockStatus == StockStatus.outOfStock)
                          Tag(l.browseOutOfStock, color: ProcureTheme.problem),
                      ],
                    )
                  : emptyCell,
            ],
            actions: [
              if (siteId != null && o.priceVisible && o.stockStatus != StockStatus.outOfStock)
                OutlinedButton.icon(
                  key: Key('add-${o.productId}'),
                  onPressed: () => _add(context, ref, o),
                  icon: const Icon(Icons.playlist_add, size: 18),
                  label: Text(l.browseAdd),
                ),
            ],
          ),
      ],
    );
  }
}
