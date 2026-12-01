import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../app/l10n_x.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import '../l10n/app_localizations.dart';

typedef _Dest = ({String path, IconData icon, String Function(L10n) label, Set<CompanyRole>? roles});

const _billingRoles = {CompanyRole.admin, CompanyRole.finance};

const _approverRoles = {CompanyRole.admin, CompanyRole.approver, CompanyRole.finance};

final List<_Dest> _all = [
  (path: '/home', icon: Icons.dashboard_outlined, label: (l) => l.navHome, roles: null),
  (path: '/approvals', icon: Icons.fact_check_outlined, label: (l) => l.navApprovals, roles: _approverRoles),
  (path: '/requisitions', icon: Icons.assignment_outlined, label: (l) => l.navRequisitions, roles: null),
  (path: '/purchase-orders', icon: Icons.receipt_long_outlined, label: (l) => l.navPurchaseOrders, roles: null),
  (path: '/rfqs', icon: Icons.gavel_outlined, label: (l) => l.navRfqs, roles: null),
  (path: '/receiving', icon: Icons.inventory_2_outlined, label: (l) => l.navReceiving, roles: null),
  (path: '/invoices', icon: Icons.request_quote_outlined, label: (l) => l.navInvoices, roles: _billingRoles),
  (path: '/statements', icon: Icons.account_balance_outlined, label: (l) => l.navStatements, roles: _billingRoles),
  (path: '/suppliers', icon: Icons.handshake_outlined, label: (l) => l.navSuppliers, roles: _billingRoles),
  (path: '/browse', icon: Icons.compare_arrows, label: (l) => l.navBrowse, roles: null),
  (path: '/budgets', icon: Icons.savings_outlined, label: (l) => l.navBudgets, roles: _billingRoles),
  (path: '/rules', icon: Icons.rule_outlined, label: (l) => l.navRules, roles: {CompanyRole.admin}),
  (path: '/sites', icon: Icons.store_mall_directory_outlined, label: (l) => l.navSites, roles: null),
  (path: '/members', icon: Icons.group_outlined, label: (l) => l.navMembers, roles: _billingRoles),
  (path: '/billing', icon: Icons.workspace_premium_outlined, label: (l) => l.navBilling, roles: _billingRoles),
  (path: '/inbox', icon: Icons.inbox_outlined, label: (l) => l.navInbox, roles: null),
  (path: '/company', icon: Icons.apartment_outlined, label: (l) => l.navCompany, roles: null),
];

/// 我这个角色看得到的页面
List<_Dest> _destinationsFor(MyCompany? c) =>
    _all.where((d) => d.roles == null || (c != null && c.roles.any(d.roles!.contains))).toList();

/// 电脑：左边导航（宽的有字）；手机宽度：左上角的选单。上面：现在的公司（可以换）、收件箱、语言、登出
class ProcureShell extends ConsumerWidget {
  const ProcureShell({super.key, required this.location, required this.child, this.demo = false});

  final String location;
  final Widget child;
  final bool demo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final session = ref.watch(sessionProvider);
    final company = session.company;
    final dests = _destinationsFor(company);
    final selected = dests.indexWhere((d) => location == d.path || location.startsWith('${d.path}/'));
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 720;
    final wide = width >= 1100;
    final unread = ref.watch(inboxProvider).value?.unreadCount ?? 0;
    final pending = company == null ? 0 : ref.watch(companyContextProvider(company.id)).value?.pendingApprovals ?? 0;

    final side = Container(
      width: wide ? 228 : 84,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: ProcureTheme.border)),
      ),
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 6, vertical: 12),
        children: [
          for (final (i, d) in dests.indexed)
            _NavItem(
              icon: d.icon,
              iconKey: Key('nav-${d.path.substring(1)}'),
              label: d.label(l),
              selected: i == selected,
              wide: wide,
              badge: d.path == '/inbox'
                  ? unread
                  : d.path == '/approvals'
                  ? pending
                  : 0,
              onTap: () => context.go(d.path),
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: narrow ? 0 : 16,
        title: Row(
          children: [
            if (!narrow) ...[
              const _Brand(),
              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: ProcureTheme.border),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: _CompanySwitcher(company: company, companies: session.companies),
            ),
            if (demo && !narrow) ...[const SizedBox(width: 12), Flexible(child: _DemoChip(text: l.demoBanner))],
          ],
        ),
        actions: [
          IconButton(
            key: const Key('top-inbox'),
            tooltip: l.navInbox,
            onPressed: () => context.go('/inbox'),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none),
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('language-menu'),
            tooltip: l.language,
            icon: const Icon(Icons.translate),
            onSelected: (code) => ref.read(sessionProvider).setLocale(code),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'zh', child: Text('华文')),
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'ms', child: Text('Bahasa Melayu')),
            ],
          ),
          IconButton(
            key: const Key('sign-out'),
            tooltip: l.signOut,
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionProvider).signOut(),
          ),
          SizedBox(width: narrow ? 0 : 8),
        ],
        bottom: demo && narrow
            ? PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Container(
                  width: double.infinity,
                  color: ProcureTheme.warningBg,
                  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 16),
                  child: Text(
                    l.demoBanner,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: ProcureTheme.caution),
                  ),
                ),
              )
            : null,
      ),
      drawer: narrow
          ? NavigationDrawer(
              selectedIndex: selected < 0 ? null : selected,
              onDestinationSelected: (i) {
                Navigator.pop(context);
                context.go(dests[i].path);
              },
              children: [
                const Padding(padding: EdgeInsets.fromLTRB(28, 18, 16, 14), child: _Brand()),
                for (final d in dests)
                  NavigationDrawerDestination(
                    icon: Icon(d.icon, key: Key('nav-${d.path.substring(1)}')),
                    // 马来文的名字比较长：排不下就省略，不要跑版
                    label: Flexible(child: Text(d.label(l), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ),
              ],
            )
          : null,
      body: narrow
          ? child
          : Row(
              children: [
                side,
                Expanded(child: child),
              ],
            ),
    );
  }
}

/// 网页的名字（左上角）
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: ProcureTheme.seed, borderRadius: BorderRadius.circular(7)),
          child: const Icon(Icons.inventory_2_outlined, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            context.l10n.appTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ProcureTheme.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _DemoChip extends StatelessWidget {
  const _DemoChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ProcureTheme.warningBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: ProcureTheme.warningBorder),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: ProcureTheme.caution),
      ),
    );
  }
}

/// 左边导航的一项：宽的图标 + 字一排，窄的图标在上、字在下
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.iconKey,
    required this.label,
    required this.selected,
    required this.wide,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final Key iconKey;
  final String label;
  final bool selected;
  final bool wide;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? ProcureTheme.seed : ProcureTheme.textSecondary;
    final style = TextStyle(
      fontSize: wide ? 14 : 11,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? ProcureTheme.seed : ProcureTheme.textPrimary,
    );
    final ic = Icon(icon, key: iconKey, size: 20, color: color);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(ProcureTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(ProcureTheme.radius),
          onTap: onTap,
          child: wide
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      ic,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (badge > 0) Badge(label: Text('$badge')),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                  child: Column(
                    children: [
                      Badge(isLabelVisible: badge > 0, label: Text('$badge'), child: ic),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: style,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// 上面的公司名字：按了可以换另一家公司，或注册新的公司
class _CompanySwitcher extends ConsumerWidget {
  const _CompanySwitcher({required this.company, required this.companies});

  final MyCompany? company;
  final List<MyCompany> companies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return PopupMenuButton<String>(
      key: const Key('company-switcher'),
      tooltip: l.switchCompany,
      onSelected: (v) {
        if (v == '+') {
          context.go('/register');
        } else {
          ref.read(sessionProvider).selectCompany(v);
          context.go('/home');
        }
      },
      itemBuilder: (_) => [
        for (final c in companies)
          CheckedPopupMenuItem(
            key: Key('switch-${c.name}'),
            value: c.id,
            checked: c.id == company?.id,
            child: Text(c.name, overflow: TextOverflow.ellipsis),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          key: const Key('switch-register'),
          value: '+',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.add_business_outlined),
            title: Text(l.registerAnother),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.apartment, size: 20, color: ProcureTheme.textSecondary),
            const SizedBox(width: 8),
            Flexible(child: Text(company?.name ?? l.appTitle, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down, color: ProcureTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
