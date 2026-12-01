import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../rfq/company_rfqs_page.dart';
import 'company_providers.dart';
import 'company_receiving_page.dart';
import 'company_text.dart';

/// 首页的「公司采购」入口（公司员工才有；小店老板看不到）：待我审批几张，按进去
class CompanyHomeEntry extends ConsumerWidget {
  const CompanyHomeEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companies = ref.watch(myCompaniesProvider);
    if (companies.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final pending = ref.watch(companyApprovalsProvider).value?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ActionTile(
        key: const Key('company-entry'),
        icon: Icons.apartment,
        title: l.companyProcurement,
        subtitle: pending > 0 ? l.companyPendingCount(pending) : companies.map((c) => c.name).join(' · '),
        onTap: () => context.push('/company'),
      ),
    );
  }
}

/// 公司采购：审批（轮到我批的）、我的申请单、开新申请（选分店 → 选商品 → 加入申请单）
class CompanyHomePage extends ConsumerWidget {
  const CompanyHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final companies = ref.watch(myCompaniesProvider);
    final approvals = ref.watch(companyApprovalsProvider);
    final canApprove = companies.any(
      (c) => c.has(CompanyRole.admin) || c.has(CompanyRole.approver) || c.has(CompanyRole.finance),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.companyProcurement)),
      body: RefreshIndicator(
        onRefresh: () async {
          refreshCompany(ref);
          await ref.read(companyApprovalsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (canApprove) ...[
              SectionHeader(title: l.companyApprovals),
              AsyncView(
                value: approvals,
                onRetry: () => ref.invalidate(companyApprovalsProvider),
                builder: (list) => list.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(l.companyApprovalsEmpty, textAlign: TextAlign.center, style: t.bodyMedium),
                        ),
                      )
                    : GroupedCard(children: [for (final r in list) RequisitionTile(summary: r, approving: true)]),
              ),
            ],
            for (final c in companies) ...[
              SectionHeader(title: companies.length > 1 ? l.companyMyRequisitionsOf(c.name) : l.companyMyRequisitions),
              // 收货：admin / approver / requester（finance 不收货）
              if (c.has(CompanyRole.requester) || c.has(CompanyRole.admin) || c.has(CompanyRole.approver))
                CompanyReceivingEntry(company: c),
              // 询价的进度和结果（有询价才出现）
              CompanyRfqEntry(company: c),
              if (c.has(CompanyRole.requester) || c.has(CompanyRole.admin))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ActionTile(
                    key: Key('company-new-${c.id}'),
                    icon: Icons.add_shopping_cart,
                    title: l.companyNewRequisition,
                    subtitle: l.companyNewRequisitionHint,
                    onTap: c.sites.isEmpty
                        ? null
                        : () async {
                            final site = c.sites.length == 1 ? c.sites.first.id : await _pickSite(context, c);
                            if (site != null && context.mounted) context.push('/company/browse/$site');
                          },
                  ),
                ),
              _MyRequisitions(companyId: c.id),
            ],
          ],
        ),
      ),
    );
  }

  Future<String?> _pickSite(BuildContext context, MyCompany c) => showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(context.l10n.companyPickSite, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final s in c.sites)
            ListTile(
              key: Key('site-${s.id}'),
              leading: const Icon(Icons.store_outlined),
              title: Text(s.name),
              onTap: () => Navigator.pop(context, s.id),
            ),
        ],
      ),
    ),
  );
}

class _MyRequisitions extends ConsumerWidget {
  const _MyRequisitions({required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AsyncView(
      value: ref.watch(companyMyRequisitionsProvider(companyId)),
      onRetry: () => ref.invalidate(companyMyRequisitionsProvider(companyId)),
      builder: (list) => list.isEmpty
          ? Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  l.companyMyRequisitionsEmpty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          : GroupedCard(children: [for (final r in list.take(20)) RequisitionTile(summary: r)]),
    );
  }
}

/// 申请单的一行：标题、分店 · 申请人、金额、状态（有要留意的警告就标出来）
class RequisitionTile extends StatelessWidget {
  const RequisitionTile({super.key, required this.summary, this.approving = false});

  final RequisitionSummary summary;
  final bool approving;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final r = summary;
    return InkWell(
      key: Key('req-${r.prNo}'),
      onTap: () => context.push('/company/requisitions/${r.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title ?? r.prNo, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    approving ? '${r.requesterName} · ${r.shopName}' : '${r.prNo} · ${r.shopName}',
                    style: t.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      TagChip(label: l.companyReqStatus(r.status), color: companyReqColor(r.status)),
                      if (r.highFlagCount > 0)
                        TagChip(
                          label: l.companyFlagsHigh(r.highFlagCount),
                          color: AppTheme.problem,
                          icon: Icons.error_outline,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatRm(r.totalSen), style: t.titleMedium),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
