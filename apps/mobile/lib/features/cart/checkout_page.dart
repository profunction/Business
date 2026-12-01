import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'cart_widgets.dart';

/// 确认订单：每家批发商的货价 + 运费，总额写在大按钮上。
/// 「跟上次一样」也来这一页，先告诉老板哪样改了价、哪样买不到。
class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key, this.reorder});

  final ReorderResult? reorder;

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _place(CartQuote q) async {
    final l = context.l10n;
    setState(() => _busy = true);
    Object? error;
    try {
      await ref
          .read(buyerActionsProvider)
          .placeOrder(
            expectedTotalSen: q.totalSen,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            isReorder: widget.reorder != null,
          );
    } catch (e) {
      error = e;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      context.go('/checkout/done?n=${q.groups.length}');
    } else if (error is AppError && error.code == 'PRICE_CHANGED') {
      // 报价已经刷新了（placeOrder 会 invalidate），老板看一眼新的总额再按
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.priceChangedTitle),
          content: Text(l.errPriceChanged),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
              onPressed: () => Navigator.pop(context),
              child: Text(l.ok),
            ),
          ],
        ),
      );
    } else {
      showMessage(context, l.error(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final quote = ref.watch(cartQuoteProvider);
    final reorder = widget.reorder;

    return Scaffold(
      appBar: AppBar(title: Text(l.confirmTitle)),
      body: AsyncView(
        value: quote,
        onRetry: () => ref.invalidate(cartQuoteProvider),
        builder: (q) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (reorder != null && reorder.priceChanges.isNotEmpty)
              _Notice(
                title: l.reorderPriceChanges,
                lines: [
                  for (final c in reorder.priceChanges)
                    l.priceChangeLine(c.productName, formatRm(c.oldPriceSen), formatRm(c.newPriceSen)),
                ],
              ),
            if (reorder != null && reorder.skipped.isNotEmpty)
              _Notice(title: l.reorderSkipped, lines: [for (final s in reorder.skipped) s.productName]),
            if (q.groups.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NoticeBanner(
                  color: AppTheme.infoBg,
                  icon: Icons.call_split,
                  text: l.ordersWillSplit(q.groups.length),
                ),
              ),
            for (final g in q.groups) ...[
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WholesalerHeading(name: g.wholesalerName),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final line in g.lines)
                            ItemAmountLine(
                              name: line.productName,
                              qtyText: '×${line.qty} ${l.unit(line.unit)}',
                              amount: line.lineTotalSen == null ? null : formatRm(line.lineTotalSen!),
                              note: l.cartProblem(line.problem, minQty: line.minOrderQty),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                      child: GroupSummary(group: g),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  children: [
                    AmountRow(label: l.goodsSubtotal, value: formatRm(q.goodsTotalSen)),
                    AmountRow(
                      label: l.shipping,
                      value: q.shippingTotalSen == 0 ? l.freeShipping : formatRm(q.shippingTotalSen),
                    ),
                    const Divider(height: 16),
                    AmountRow(label: l.total, value: formatRm(q.totalSen), bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLength: 200,
              decoration: InputDecoration(labelText: '${l.noteLabel}（${l.optional}）'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: switch (quote.value) {
        final q? when !q.isEmpty => BottomAction(
          above: q.canPlace
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    children: [
                      InfoLine(icon: Icons.error_outline, text: l.fixProblemsFirst, color: AppTheme.problem),
                      const SizedBox(height: 6),
                      // 购物车是底部导航的分页：用 go（不是 push）
                      OutlinedButton(
                        key: const Key('checkout-back-to-cart'),
                        onPressed: () => context.go('/cart'),
                        child: Text(l.cartTitle),
                      ),
                    ],
                  ),
                ),
          child: BusyButton(
            key: const Key('place-order'),
            label: l.placeOrder(formatRm(q.totalSen)),
            busy: _busy || quote.isLoading,
            onPressed: q.canPlace ? () => _place(q) : null,
          ),
        ),
        _ => null,
      },
    );
  }
}

/// 「跟上次一样」的提醒：哪样改了价、哪样买不到
class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppTheme.warningBg,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.warningBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline, size: 20, color: AppTheme.caution),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall),
                const SizedBox(height: 4),
                for (final line in lines) Text('• $line', style: t.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
