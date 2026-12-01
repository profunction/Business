import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../l10n/app_localizations.dart';
import '../../app/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/company_card.dart';
import 'settings_widgets.dart';

/// 设定：语言、我的店、订阅状态、登出
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final session = ref.watch(sessionProvider);
    final shops = session.context?.shops ?? const <MyShop>[];
    final sub = ref.watch(subscriptionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SectionHeader(title: l.myShop),
          Card(
            child: shops.length <= 1
                ? ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    leading: const IconBadge(icon: Icons.storefront_outlined),
                    title: Text(session.shop?.name ?? ''),
                  )
                : RadioGroup<String>(
                    groupValue: session.shopId,
                    onChanged: (id) {
                      if (id != null) ref.read(sessionProvider).selectShop(id);
                    },
                    child: Column(
                      children: [
                        for (final (i, s) in shops.indexed) ...[
                          if (i > 0) const Divider(height: 1, indent: 14),
                          RadioListTile<String>(value: s.id, title: Text(s.name)),
                        ],
                      ],
                    ),
                  ),
          ),
          SectionHeader(title: l.subscription),
          AsyncView<SubscriptionInfo>(
            value: sub,
            onRetry: () => ref.invalidate(subscriptionProvider),
            builder: (s) => GroupedCard(
              dividerIndent: 14,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const IconBadge(icon: Icons.workspace_premium_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_subscriptionLine(l, s), style: t.titleSmall),
                            if (s.lockedPriceSen != null && s.state != SubscriptionState.lapsed) ...[
                              const SizedBox(height: 2),
                              Text(l.lockedPrice(formatRm(s.lockedPriceSen!)), style: t.bodySmall),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!s.hasFullAccess)
                  _LinkRow(
                    key: const Key('open-free-wholesalers'),
                    label: l.chooseWholesalers,
                    onTap: () => context.push('/free-wholesalers'),
                  ),
                _LinkRow(
                  key: const Key('open-subscription'),
                  label: l.subDetails,
                  onTap: () => context.push('/subscription'),
                ),
              ],
            ),
          ),
          if (session.context?.companies.isNotEmpty ?? false) ...[
            SectionHeader(title: l.companySectionTitle),
            CompanyMembershipCard(companies: session.context!.companies),
          ],
          SectionHeader(title: l.language),
          const LanguageCard(),
          const SizedBox(height: 24),
          const LogoutButton(),
        ],
      ),
    );
  }

  String _subscriptionLine(L10n l, SubscriptionInfo s) => switch (s.state) {
    SubscriptionState.trialing when s.hasFullAccess && s.trialEndsAt != null => l.subTrial(l.dateOnly(s.trialEndsAt!)),
    SubscriptionState.active when s.currentPeriodEnd != null => l.subActive(l.dateOnly(s.currentPeriodEnd!)),
    SubscriptionState.pastDue when s.graceUntil != null => l.subPastDue(l.dateOnly(s.graceUntil!)),
    _ => l.subFree,
  };
}

/// 卡片里可以点的一行：字 + 右边的小箭头
class _LinkRow extends StatelessWidget {
  const _LinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}
