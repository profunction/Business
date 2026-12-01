import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'company_providers.dart';

/// 帮公司的一个分店选商品：搜一下，按「加入申请单」（加进这个分店我最近的草稿），下面的按钮去看申请单、送出
class CompanyBrowsePage extends ConsumerStatefulWidget {
  const CompanyBrowsePage({super.key, required this.siteId});

  final String siteId;

  @override
  ConsumerState<CompanyBrowsePage> createState() => _CompanyBrowsePageState();
}

class _CompanyBrowsePageState extends ConsumerState<CompanyBrowsePage> {
  String _search = '';
  String? _draftId;
  int _added = 0;
  String? _busy;

  Future<void> _add(Offer o) async {
    final l = context.l10n;
    setState(() => _busy = o.productId);
    try {
      final id = await ref.read(apiProvider).addToRequisition(widget.siteId, o.productId, o.minOrderQty);
      if (!mounted) return;
      refreshCompany(ref, requisitionId: id);
      setState(() {
        _draftId = id;
        _added++;
      });
      showMessage(context, l.companyAdded);
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final siteName = ref
        .watch(myCompaniesProvider)
        .expand((c) => c.sites)
        .where((s) => s.id == widget.siteId)
        .map((s) => s.name)
        .firstOrNull;
    final query = (siteId: widget.siteId, search: _search);
    final offers = ref.watch(companyOffersProvider(query));
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.companyNewRequisition, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (siteName != null) Text(siteName, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              key: const Key('company-search'),
              textInputAction: TextInputAction.search,
              onSubmitted: (v) => setState(() => _search = v),
              decoration: InputDecoration(hintText: l.searchHint, prefixIcon: const Icon(Icons.search)),
            ),
          ),
        ),
      ),
      body: AsyncView(
        value: offers,
        onRetry: () => ref.invalidate(companyOffersProvider(query)),
        builder: (list) {
          if (list.isEmpty) return Center(child: Text(l.companyBrowseEmpty));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final o = list[i];
              final unit = l.unit(o.unit);
              final canAdd = o.priceVisible && o.stockStatus != StockStatus.outOfStock;
              return Card(
                key: Key('offer-${o.productId}'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.productName, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Text(o.wholesalerName, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(
                              o.priceVisible && o.priceSen != null
                                  ? l.pricePerSellUnit(formatRm(o.priceSen!), unit)
                                  : l.companyPriceHidden,
                              style: t.titleMedium,
                            ),
                            if (o.minOrderQty > 1) Text(l.companyMinQty(o.minOrderQty, unit), style: t.bodySmall),
                            if (o.stockStatus == StockStatus.outOfStock)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: TagChip(label: l.companyProbOutOfStock, color: AppTheme.problem),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        key: Key('company-add-${o.productId}'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(72, 44)),
                        onPressed: canAdd && _busy == null ? () => _add(o) : null,
                        icon: const Icon(Icons.playlist_add, size: 20),
                        label: Text(l.companyAdd),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: _draftId == null
          ? null
          : BottomAction(
              child: FilledButton(
                key: const Key('company-open-draft'),
                onPressed: () => context.pushReplacement('/company/requisitions/$_draftId'),
                child: Text(l.companyOpenDraft(_added)),
              ),
            ),
    );
  }
}
