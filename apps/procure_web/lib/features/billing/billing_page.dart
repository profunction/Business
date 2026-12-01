import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 方案和付款（admin、finance）：现在的方案、换方案（admin，下一期生效、价钱照今天锁定）、账单（付款 → HitPay 新分页）、付款记录。
/// 公司方案只在这里（网页）付；手机 App 不卖（docs/08-procurement-spec.md 第 11 节）
class BillingPage extends ConsumerStatefulWidget {
  const BillingPage({super.key});

  @override
  ConsumerState<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends ConsumerState<BillingPage> {
  BillingCycle? _cycle;

  Future<void> _choose(CompanyContext c, CompanyPlan p, BillingCycle cycle) async {
    final l = context.l10n;
    final price = p.priceFor(cycle);
    if (price == null) return;
    final ok = await showConfirmDialog(
      context,
      title: l.billingChooseTitle(l.planName(p.code)),
      body: l.billingChooseBody(formatRm(price), l.perCycle(cycle)),
    );
    if (!ok || !mounted) return;
    final done = await runAction(
      context,
      () => ref.read(apiProvider).changePlan(c.company.id, p.code, cycle),
      success: l.billingPlanChanged,
    );
    if (done) refreshCompany(ref, c.company.id);
  }

  Future<void> _pay(CompanyContext c, CompanyInvoice i) async {
    final l = context.l10n;
    PaymentCheckout? checkout;
    final ok = await runAction(context, () async => checkout = await ref.read(apiProvider).payCompanyInvoice(i.id));
    if (!ok || checkout == null || !mounted) return;
    final url = checkout!.checkoutUrl;
    final opened = await ref.read(urlOpenerProvider).open(url);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.billingPayTitle(i.invoiceNo)),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.billingPayAmount(formatRm(checkout!.amountSen))),
              const SizedBox(height: 8),
              Text(opened ? l.billingPayOpened : l.billingPayOpenThis),
              const SizedBox(height: 8),
              SelectableText(url, key: const Key('pay-url')),
            ],
          ),
        ),
        actions: [
          FilledButton(
            key: const Key('pay-done'),
            onPressed: () {
              Navigator.pop(context);
              refreshCompany(ref, c.company.id);
            },
            child: Text(l.billingPaidRefresh),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        if (!c.canSeeBilling) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(l.errNotAllowed)),
          );
        }
        return AsyncBody(
          value: ref.watch(billingProvider(c.company.id)),
          onRetry: () => ref.invalidate(billingProvider(c.company.id)),
          builder: (b) {
            final sub = b.subscription;
            final cycle = _cycle ?? sub?.pendingCycle ?? sub?.cycle ?? BillingCycle.monthly;
            return ListView(
              children: [
                PageHeader(title: l.navBilling, subtitle: l.billingHint),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sub != null) _CurrentPlan(sub: sub),
                      const SizedBox(height: 16),
                      Section(
                        title: l.billingPlans,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SegmentedButton<BillingCycle>(
                              key: const Key('cycle-toggle'),
                              showSelectedIcon: false,
                              segments: [
                                for (final x in BillingCycle.values) ButtonSegment(value: x, label: Text(l.cycle(x))),
                              ],
                              selected: {cycle},
                              onSelectionChanged: (s) => setState(() => _cycle = s.first),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final p in b.plans)
                                  _PlanCard(
                                    plan: p,
                                    cycle: cycle,
                                    current:
                                        sub != null && sub.planCode == p.code && sub.cycle == cycle && !sub.isTrial,
                                    pending: sub?.pendingPlanCode == p.code && sub?.pendingCycle == cycle,
                                    onChoose: c.isAdmin && p.selfServe ? () => _choose(c, p, cycle) : null,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      DataPanel(
                        title: l.billingInvoices,
                        empty: l.billingNoInvoices,
                        footer: l.billingBankNote,
                        actionsWidth: 120,
                        columns: [
                          DataCol(l.colInvoice, flex: 3),
                          DataCol(l.colStatus),
                          DataCol(l.billingPlans, flex: 3),
                          DataCol(l.colDue, flex: 4),
                          DataCol(l.colAmount, end: true),
                        ],
                        rows: [
                          for (final i in b.invoices)
                            DataLine(
                              key: Key('invoice-${i.invoiceNo}'),
                              dim: i.status == 'void',
                              cells: [
                                Text(i.invoiceNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Tag(
                                  l.invoiceStatus(i.status),
                                  color: switch (i.status) {
                                    'paid' => ProcureTheme.good,
                                    'overdue' => ProcureTheme.problem,
                                    'issued' => ProcureTheme.caution,
                                    _ => ProcureTheme.neutral,
                                  },
                                ),
                                Text('${l.planName(i.planCode)} · ${l.cycle(i.cycle)}'),
                                i.paidAt != null
                                    ? Text(l.billingPaidAt(fmtDateTime(i.paidAt)))
                                    : i.dueDate != null && i.canPay
                                    ? Text(l.billingDue(fmtDay(i.dueDate)))
                                    : emptyCell,
                                Text(formatRm(i.totalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                              ],
                              actions: [
                                if (i.canPay)
                                  FilledButton.icon(
                                    key: Key('pay-${i.invoiceNo}'),
                                    onPressed: () => _pay(c, i),
                                    icon: const Icon(Icons.payments_outlined, size: 18),
                                    label: Text(l.billingPay),
                                  ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      DataPanel(
                        title: l.billingPayments,
                        empty: l.billingNoPayments,
                        columns: [
                          DataCol(l.colTime, flex: 3),
                          DataCol(l.colStatus),
                          DataCol(l.colAmount, end: true),
                          const DataCol('', flex: 5),
                        ],
                        rows: [
                          for (final p in b.payments)
                            DataLine(
                              cells: [
                                Text(fmtDateTime(p.paidAt ?? p.createdAt)),
                                Tag(
                                  l.paymentStatus(p.status),
                                  color: switch (p.status) {
                                    PaymentStatus.paid => ProcureTheme.good,
                                    PaymentStatus.pending => ProcureTheme.caution,
                                    PaymentStatus.failed => ProcureTheme.problem,
                                    _ => ProcureTheme.neutral,
                                  },
                                ),
                                Text(formatRm(p.amountSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                                p.description == null ? emptyCell : Muted(p.description!),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _CurrentPlan extends StatelessWidget {
  const _CurrentPlan({required this.sub});

  final CompanySubscription sub;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Section(
      title: l.billingCurrent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l.planName(sub.planCode), style: Theme.of(context).textTheme.titleLarge),
              Tag(l.subscription(sub.state), color: ProcureTheme.subscriptionColor(sub.state)),
              if (sub.customPrice) Tag(l.billingCustomPrice, color: ProcureTheme.caution),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 24,
            children: [
              if (sub.accessUntil != null) InfoLine(l.billingUntil, fmtDateTime(sub.accessUntil)),
              if (sub.lockedPriceSen > 0)
                InfoLine(l.billingLocked, '${formatRm(sub.lockedPriceSen)} ${l.perCycle(sub.cycle)}'),
              InfoLine(l.billingLimits, l.billingLimitsValue('${sub.maxSites ?? '∞'}', '${sub.maxUsers ?? '∞'}')),
              if (sub.pendingPlanCode != null)
                InfoLine(
                  l.billingNext,
                  '${l.planName(sub.pendingPlanCode!)} · ${formatRm(sub.pendingPriceSen ?? 0)} '
                  '${l.perCycle(sub.pendingCycle ?? BillingCycle.monthly)}',
                ),
            ],
          ),
          if (!sub.hasAccess)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l.billingNoAccess, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in CompanyFeature.all.where(sub.features.contains))
                Chip(label: Text(l.feature(f)), visualDensity: VisualDensity.compact),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.cycle,
    required this.current,
    required this.pending,
    this.onChoose,
  });

  final CompanyPlan plan;
  final BillingCycle cycle;
  final bool current;
  final bool pending;
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final price = plan.priceFor(cycle);
    final t = Theme.of(context).textTheme;
    final mark = current || pending;
    return Container(
      key: Key('plan-${plan.code}'),
      width: 264,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: mark ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35) : Colors.white,
        borderRadius: BorderRadius.circular(ProcureTheme.cardRadius),
        border: Border.all(color: mark ? ProcureTheme.seed : ProcureTheme.border, width: mark ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l.planName(plan.code), style: t.titleMedium)),
              if (current)
                Tag(l.billingCurrentTag, color: ProcureTheme.good)
              else if (pending)
                Tag(l.billingNextTag, color: ProcureTheme.info),
            ],
          ),
          const SizedBox(height: 8),
          if (price == null)
            Text(l.billingQuote, style: t.titleLarge)
          else
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: formatRm(price), style: t.headlineSmall),
                  TextSpan(text: ' ${l.perCycle(cycle)}', style: t.bodySmall),
                ],
              ),
            ),
          const SizedBox(height: 2),
          Text(l.billingLimitsValue('${plan.maxSites ?? '∞'}', '${plan.maxUsers ?? '∞'}'), style: t.bodySmall),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          for (final f in CompanyFeature.all.where(plan.features.contains))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 16, color: ProcureTheme.good),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.feature(f), style: t.bodyMedium)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (!plan.selfServe)
            Text(l.billingContactUs, style: t.bodySmall)
          else if (onChoose != null && !current && !pending)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(key: Key('choose-${plan.code}'), onPressed: onChoose, child: Text(l.billingChoose)),
            ),
        ],
      ),
    );
  }
}
