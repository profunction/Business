import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/billing_config.dart';
import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import 'payment_flow.dart';

/// 买家「我的订阅」：现在的状态、试用 / 这期还剩几天、锁定的月费、付过的。
/// 付款按钮只在 [BillingPolicy.buyerCanPay] 时出现（商店版本默认没有，见 billing_config.dart）
class SubscriptionPage extends ConsumerStatefulWidget {
  const SubscriptionPage({super.key});

  @override
  ConsumerState<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends ConsumerState<SubscriptionPage> with PaymentFlow {
  int _months = 1;

  @override
  void onPaid() {
    ref.invalidate(buyerBillingProvider);
    ref.invalidate(subscriptionProvider);
    ref.invalidate(buyerHomeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final billing = ref.watch(buyerBillingProvider);
    final canPay = ref.watch(billingPolicyProvider).buyerCanPay;
    return Scaffold(
      appBar: AppBar(title: Text(l.subscription)),
      body: AsyncView<BuyerBilling>(
        value: billing,
        onRetry: () => ref.invalidate(buyerBillingProvider),
        builder: (b) => RefreshIndicator(
          onRefresh: () => ref.refresh(buyerBillingProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _StatusCard(b: b),
              if (!b.status.hasFullAccess) ...[
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => context.push('/free-wholesalers'), child: Text(l.chooseWholesalers)),
              ],
              if (canPay) ...[const SizedBox(height: 16), _payCard(l, b)],
              if (b.payments.isNotEmpty) ...[
                SectionHeader(title: l.payHistory),
                GroupedCard(
                  dividerIndent: 62,
                  children: [
                    for (final p in b.payments)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                        leading: const IconBadge(icon: Icons.receipt_long_outlined),
                        title: Text(formatRm(p.amountSen), style: moneyStyle(Theme.of(context).textTheme.titleSmall)),
                        subtitle: Text(
                          [
                            if (p.paidAt != null) l.dateOnly(p.paidAt!),
                            l.paymentMethod(p.method),
                            if (p.months != null) l.payMonths(p.months!),
                          ].join(' · '),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _payCard(L10n l, BuyerBilling b) {
    final t = Theme.of(context).textTheme;
    final total = b.renewPriceSen * _months;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.payChooseMonths, style: t.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in b.monthOptions)
                  ChoiceChip(
                    key: Key('months-$m'),
                    label: Text(l.payMonths(m)),
                    showCheckmark: false,
                    selected: _months == m,
                    onSelected: (_) => setState(() => _months = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            AmountRow(label: l.payTotal, value: formatRm(total), bold: true),
            const SizedBox(height: 4),
            Text(l.payMethodsNote, style: t.bodySmall),
            const SizedBox(height: 12),
            BusyButton(
              key: const Key('pay-subscription'),
              label: l.payButton(formatRm(total)),
              icon: Icons.lock_outline,
              busy: paying,
              onPressed: () => startPayment(PaymentPurpose.subscription, ref.read(shopIdProvider), months: _months),
            ),
            if (pendingPaymentId != null) ...[
              const SizedBox(height: 8),
              TextButton(key: const Key('pay-check'), onPressed: checkPendingPayment, child: Text(l.payCheck)),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.b});

  final BuyerBilling b;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final s = b.status;
    final (title, color, fg, icon) = switch (s.state) {
      SubscriptionState.trialing when s.hasFullAccess => (
        l.billTrial(b.daysLeft ?? 0),
        AppTheme.infoBg,
        AppTheme.seed,
        Icons.workspace_premium_outlined,
      ),
      SubscriptionState.active => (l.billActive, AppTheme.successBg, AppTheme.confirm, Icons.verified_outlined),
      SubscriptionState.pastDue => (l.billPastDue, AppTheme.warningBg, AppTheme.caution, Icons.schedule),
      _ => (l.subFree, AppTheme.warningBg, AppTheme.caution, Icons.lock_open),
    };
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 状态：浅色底 + 图标 + 一句话（颜色一定跟文字一起出现）
          Container(
            color: color,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Icon(icon, size: 24, color: fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, key: const Key('sub-title'), style: t.titleMedium),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (b.accessUntil != null)
                  InfoLine(
                    icon: Icons.event_outlined,
                    text: s.state == SubscriptionState.pastDue
                        ? l.billGraceUntil(l.dateOnly(b.accessUntil!))
                        : l.billUntil(l.dateOnly(b.accessUntil!), b.daysLeft ?? 0),
                  ),
                if (b.priceLocked)
                  InfoLine(icon: Icons.lock_outline, text: l.lockedPrice(formatRm(b.renewPriceSen)))
                else
                  InfoLine(icon: Icons.sell_outlined, text: l.billCurrentPrice(formatRm(b.renewPriceSen))),
                if (!s.hasFullAccess) InfoLine(icon: Icons.lock_open, text: l.freeBanner(s.freeUnlockedLimit)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
