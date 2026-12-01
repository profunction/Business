import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 首页：方案状态（试用还剩几天、宽限期、停了）、待我审批、分店、成员、收件箱，和常用的几个按钮
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final sub = c.subscription;
        return ListView(
          children: [
            PageHeader(title: c.company.name, subtitle: l.homeRoles(l.roles(c.myRoles))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (c.company.status == CompanyStatus.suspended) ...[
                    _Banner(icon: Icons.block, color: ProcureTheme.problem, text: l.homeSuspended),
                    const SizedBox(height: 12),
                  ],
                  if (sub != null) _PlanBanner(sub: sub, canManage: c.canSeeBilling),
                  const SizedBox(height: 16),
                  _TileGrid(
                    children: [
                      _Tile(
                        key: const Key('tile-approvals'),
                        icon: Icons.fact_check_outlined,
                        label: l.homePendingApprovals,
                        value: '${c.pendingApprovals}',
                        hint: c.canApprove ? null : l.homeNotApprover,
                        onTap: c.canApprove ? () => context.go('/approvals') : null,
                      ),
                      _Tile(
                        key: const Key('tile-requisitions'),
                        icon: Icons.assignment_outlined,
                        label: l.homeMyRequisitions,
                        value: '${c.myOpenRequisitions}',
                        onTap: () => context.go('/requisitions'),
                      ),
                      _Tile(
                        key: const Key('tile-purchase-orders'),
                        icon: Icons.receipt_long_outlined,
                        label: l.homeOpenPos,
                        value: '${c.openPurchaseOrders}',
                        onTap: () => context.go('/purchase-orders'),
                      ),
                      _Tile(
                        key: const Key('tile-receiving'),
                        icon: Icons.inventory_2_outlined,
                        label: l.homeToReceive,
                        value: '${c.toReceive}',
                        onTap: () => context.go('/receiving'),
                      ),
                      if (c.canSeeBilling) ...[
                        _Tile(
                          key: const Key('tile-invoices'),
                          icon: Icons.request_quote_outlined,
                          label: l.homeInvoicesToReview,
                          value: '${c.invoicesToReview}',
                          onTap: () => context.go('/invoices'),
                        ),
                        _Tile(
                          key: const Key('tile-statements'),
                          icon: Icons.account_balance_outlined,
                          label: l.homeStatementsDue,
                          value: '${c.statementsDue}',
                          onTap: () => context.go('/statements'),
                        ),
                      ],
                      _Tile(
                        key: const Key('tile-sites'),
                        icon: Icons.store_mall_directory_outlined,
                        label: l.navSites,
                        value: '${c.siteCount}${sub?.maxSites == null ? '' : ' / ${sub!.maxSites}'}',
                        onTap: () => context.go('/sites'),
                      ),
                      if (c.canSeeBilling)
                        _Tile(
                          key: const Key('tile-members'),
                          icon: Icons.group_outlined,
                          label: l.navMembers,
                          value: '${c.memberCount}${sub?.maxUsers == null ? '' : ' / ${sub!.maxUsers}'}',
                          hint: c.openInvites > 0 ? l.homeOpenInvites(c.openInvites) : null,
                          onTap: () => context.go('/members'),
                        ),
                      _Tile(
                        key: const Key('tile-inbox'),
                        icon: Icons.inbox_outlined,
                        label: l.homeUnread,
                        value: '${c.unreadInbox}',
                        onTap: () => context.go('/inbox'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Section(
                    title: l.homeQuickActions,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (c.canRequest)
                          FilledButton.icon(
                            key: const Key('quick-requisition'),
                            onPressed: () => context.go('/requisitions'),
                            icon: const Icon(Icons.assignment_outlined),
                            label: Text(l.navRequisitions),
                          ),
                        OutlinedButton.icon(
                          key: const Key('quick-browse'),
                          onPressed: () => context.go('/browse'),
                          icon: const Icon(Icons.compare_arrows),
                          label: Text(l.navBrowse),
                        ),
                        if (c.isAdmin)
                          OutlinedButton.icon(
                            key: const Key('quick-invite'),
                            onPressed: () => context.go('/members'),
                            icon: const Icon(Icons.person_add_alt),
                            label: Text(l.membersInvite),
                          ),
                        if (c.isAdmin)
                          OutlinedButton.icon(
                            key: const Key('quick-site'),
                            onPressed: () => context.go('/sites'),
                            icon: const Icon(Icons.add_location_alt_outlined),
                            label: Text(l.sitesAdd),
                          ),
                        if (c.canSeeBilling)
                          OutlinedButton.icon(
                            key: const Key('quick-billing'),
                            onPressed: () => context.go('/billing'),
                            icon: const Icon(Icons.workspace_premium_outlined),
                            label: Text(l.navBilling),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DataPanel(
                    title: l.homeMySites,
                    empty: c.isAdmin ? l.sitesEmptyAdmin : l.sitesEmpty,
                    columns: [
                      DataCol(l.navSites, flex: 4),
                      DataCol(l.siteZone, flex: 3),
                      DataCol(l.siteAddress, flex: 5),
                    ],
                    rows: [
                      for (final s in c.activeSites)
                        DataLine(
                          cells: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.store_outlined, size: 18, color: ProcureTheme.textSecondary),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                            Text(s.zoneName.of(l.lang)),
                            s.address == null ? emptyCell : Text(s.address!),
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
  }
}

class _PlanBanner extends StatelessWidget {
  const _PlanBanner({required this.sub, required this.canManage});

  final CompanySubscription sub;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final until = sub.accessUntil;
    final text = switch (sub.state) {
      SubscriptionState.trialing => l.homeTrial(fmtDateTime(until)),
      SubscriptionState.active => l.homeActive(l.planName(sub.planCode), fmtDateTime(until)),
      SubscriptionState.pastDue => l.homePastDue(fmtDateTime(until)),
      _ => l.homeLapsed,
    };
    return _Banner(
      key: const Key('plan-banner'),
      icon: sub.hasAccess ? Icons.verified_outlined : Icons.warning_amber_outlined,
      color: ProcureTheme.subscriptionColor(sub.state),
      text: text,
      action: canManage
          ? TextButton(onPressed: () => context.go('/billing'), child: Text(l.homeManagePlan))
          : Text(l.homePlanManaged, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.icon, required this.color, required this.text, this.action});

  final IconData icon;
  final Color color;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(ProcureTheme.cardRadius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(icon, color: color),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// 数字卡片排成一排：电脑 4 个平分，窄的 2 个一排
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // 电脑：最多 3 个一排（6 个数字 = 两排）；窄的 2 个一排
        final per = box.maxWidth >= 760 ? (children.length > 4 ? 3 : children.length) : 2;
        final w = (box.maxWidth - 12 * (per - 1)) / per;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final c in children) SizedBox(width: w.floorToDouble(), child: c)],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.label, required this.value, this.hint, this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: ProcureTheme.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(label, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right, size: 18, color: ProcureTheme.textSecondary),
                ],
              ),
              const SizedBox(height: 10),
              Text(value, style: t.headlineSmall),
              const SizedBox(height: 2),
              Text(hint ?? '', style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
