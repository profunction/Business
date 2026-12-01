import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../voice/mic_button.dart';
import 'cart_widgets.dart';

/// 购物车（底部导航的分页）：改数量、拿掉。按批发商分组，每组显示运费和问题；合计和「下一步」固定在下面。
class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final quote = ref.watch(cartQuoteProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.cartTitle)),
      body: AsyncView(
        value: quote,
        onRetry: () => ref.invalidate(cartQuoteProvider),
        builder: (q) {
          if (q.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 56, color: AppTheme.textSecondary),
                    const SizedBox(height: 12),
                    Text(l.cartEmpty, style: t.titleMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('cart-go-shop'),
                      onPressed: () => context.go('/browse'),
                      icon: const Icon(Icons.grid_view_outlined, size: 20),
                      label: Text(l.homeShop),
                    ),
                    const SizedBox(height: 10),
                    const MicButton(compact: true),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            // 最上面：语音下单（第六步；做成另一张草稿，不会动到这个购物车）
            itemCount: q.groups.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => i == 0 ? const MicButton(compact: true) : _GroupCard(group: q.groups[i - 1]),
          );
        },
      ),
      bottomNavigationBar: switch (quote.value) {
        final q? when !q.isEmpty => BottomAction(
          above: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                AmountRow(label: l.total, value: formatRm(q.totalSen), bold: true),
                if (!q.canPlace) InfoLine(icon: Icons.error_outline, text: l.fixProblemsFirst, color: AppTheme.problem),
              ],
            ),
          ),
          child: FilledButton(
            key: const Key('go-checkout'),
            onPressed: q.canPlace ? () => context.push('/checkout') : null,
            child: Text(l.goToConfirm),
          ),
        ),
        _ => null,
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final CartGroup group;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholesalerHeading(name: group.wholesalerName),
          const Divider(height: 1),
          for (final (i, line) in group.lines.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 14, endIndent: 14),
            _CartLineTile(line: line),
          ],
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: GroupSummary(group: group),
          ),
        ],
      ),
    );
  }
}

class _CartLineTile extends ConsumerStatefulWidget {
  const _CartLineTile({required this.line});

  final CartLine line;

  @override
  ConsumerState<_CartLineTile> createState() => _CartLineTileState();
}

class _CartLineTileState extends ConsumerState<_CartLineTile> {
  int? _pending;

  Future<void> _set(int qty) async {
    setState(() => _pending = qty);
    try {
      await ref.read(buyerActionsProvider).setCartQty(widget.line.productId, qty);
    } catch (e) {
      if (mounted) showMessage(context, context.l10n.error(e), error: true);
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final line = widget.line;
    final unitName = l.unit(line.unit);
    final problem = l.cartProblem(line.problem, minQty: line.minOrderQty);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 2, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.productName, style: t.titleSmall),
                      const SizedBox(height: 2),
                      if (line.unitPriceSen != null)
                        Text(
                          '${l.pricePerSellUnit(formatRm(line.unitPriceSen!), unitName)} · ${l.packQty(unitName, line.packQty)}',
                          style: t.bodySmall,
                        )
                      else
                        const LockedPrice(),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l.removeFromCart,
                color: AppTheme.textSecondary,
                onPressed: _pending != null ? null : () => _set(0),
                icon: const Icon(Icons.delete_outline, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                QtyStepper(
                  value: _pending ?? line.qty,
                  min: 1,
                  unitLabel: unitName,
                  onChanged: _pending != null ? null : _set,
                ),
                const SizedBox(width: 8),
                // 这一样的小计靠右
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: line.lineTotalSen != null
                          ? Text(formatRm(line.lineTotalSen!), style: moneyStyle(t.titleMedium))
                          : const SizedBox(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 12),
              child: InfoLine(icon: Icons.error_outline, text: problem, color: AppTheme.problem),
            ),
        ],
      ),
    );
  }
}
