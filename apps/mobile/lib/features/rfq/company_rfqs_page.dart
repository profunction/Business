import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'rfq_common.dart';

/// 公司采购首页的「询价（N）」：看询价的进度和结果。建立询价、比较、选中标在电脑的公司采购网页做
class CompanyRfqEntry extends ConsumerWidget {
  const CompanyRfqEntry({super.key, required this.company});

  final MyCompany company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final list = ref.watch(companyRfqsProvider(company.id)).value;
    if (list == null || list.isEmpty) return const SizedBox.shrink();
    final open = list.where((r) => r.status == RfqStatus.open || r.status == RfqStatus.scheduled).length;
    final toAward = list.where((r) => r.status == RfqStatus.closed && !r.pendingAward).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ActionTile(
        key: Key('company-rfqs-${company.id}'),
        icon: Icons.gavel_outlined,
        title: l.rfqCompanyTile(open),
        subtitle: toAward > 0 ? l.rfqCompanyTileToAward(toAward) : l.rfqCompanyTileHint,
        onTap: () => context.push('/company/rfqs/${company.id}'),
      ),
    );
  }
}

/// 询价列表（公司员工）：进行中的、截止了等选中标的、有结果的
class CompanyRfqsPage extends ConsumerWidget {
  const CompanyRfqsPage({super.key, required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final list = ref.watch(companyRfqsProvider(companyId));
    return Scaffold(
      appBar: AppBar(title: Text(l.rfqCompanyTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(companyRfqsProvider(companyId).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            NoticeBanner(color: AppTheme.infoBg, icon: Icons.computer_outlined, text: l.rfqCompanyWebHint),
            const SizedBox(height: 12),
            AsyncView(
              value: list,
              onRetry: () => ref.invalidate(companyRfqsProvider(companyId)),
              builder: (rows) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(l.rfqCompanyEmpty, textAlign: TextAlign.center, style: t.bodyMedium),
                    ),
                  for (final r in rows)
                    Card(
                      key: Key('company-rfq-${r.rfqNo}'),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => context.push('/company/rfq/${r.id}'),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.title, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${r.rfqNo} · ${r.shopName}',
                                      style: t.bodySmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      [
                                        l.rfqQuotesOf(r.bidCount, r.inviteCount),
                                        if (r.endsAt != null && r.status == RfqStatus.open)
                                          l.rfqClosesAt(l.dateTime(r.endsAt!)),
                                      ].join(' · '),
                                      style: t.bodySmall,
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 6),
                                    RfqChips(
                                      kind: r.kind,
                                      status: r.status,
                                      extra: [
                                        if (r.pendingAward) TagChip(label: l.rfqAwardPending, color: AppTheme.caution),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 一张询价的进度和结果（公司员工）。admin / finance 看得到每家的总价（sealed 要等截止）；其他人只看到几家报了
class CompanyRfqPage extends ConsumerWidget {
  const CompanyRfqPage({super.key, required this.rfqId});

  final String rfqId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final value = ref.watch(companyRfqProvider(rfqId));
    final lang = l.localeName.split('_').first;
    void reload() => ref.invalidate(companyRfqProvider(rfqId));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.summary.rfqNo ?? l.rfqCompanyTitle)),
      body: AsyncView(
        value: value,
        onRetry: reload,
        builder: (r) {
          final s = r.summary;
          final a = r.award;
          final live = s.status == RfqStatus.open;
          final ranked = r.invites.where((i) => i.bid != null).toList()
            ..sort((x, y) => x.bid!.totalSen.compareTo(y.bid!.totalSen));
          return RefreshIndicator(
            onRefresh: () => ref.refresh(companyRfqProvider(rfqId).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(s.title, style: t.titleLarge),
                const SizedBox(height: 4),
                Text(
                  [s.shopName, if (r.siteArea != null) r.siteArea!.of(lang), ?s.prNo].join(' · '),
                  style: t.bodyMedium?.copyWith(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                RfqChips(kind: s.kind, status: s.status),
                const SizedBox(height: 10),
                if (a != null) ...[
                  NoticeBanner(
                    key: const Key('rfq-award'),
                    color: a.isApproved
                        ? AppTheme.successBg
                        : a.isRejected
                        ? AppTheme.problemBg
                        : AppTheme.warningBg,
                    icon: a.isApproved
                        ? Icons.emoji_events_outlined
                        : a.isRejected
                        ? Icons.block
                        : Icons.hourglass_top,
                    text: a.isApproved
                        ? l.rfqAwardApproved(
                            a.suppliers
                                .map((x) => x.poNo == null ? x.wholesalerName : '${x.wholesalerName}（${x.poNo}）')
                                .join('、'),
                            formatRm(a.totalSen),
                          )
                        : a.isRejected
                        ? l.rfqAwardRejected(a.prNo)
                        : l.rfqAwardWaiting(a.prNo, formatRm(a.totalSen)),
                    action: a.isPending
                        ? TextButton(
                            key: const Key('rfq-award-open'),
                            onPressed: () => context.push('/company/requisitions/${a.requisitionId}'),
                            child: Text(l.rfqOpenRequisition),
                          )
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                Card(
                  key: const Key('rfq-progress'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (live || s.status == RfqStatus.scheduled) ...[
                          Row(
                            children: [
                              Icon(Icons.timer_outlined, color: s.isAuction ? AppTheme.problem : AppTheme.caution),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  s.status == RfqStatus.scheduled
                                      ? l.rfqAuctionStartsIn
                                      : s.isAuction
                                      ? l.rfqAuctionEndsIn
                                      : l.rfqClosesIn,
                                  style: t.bodyMedium,
                                ),
                              ),
                              RfqCountdown(
                                key: const Key('rfq-countdown'),
                                endsAt: s.status == RfqStatus.scheduled ? s.auctionStartsAt! : s.endsAt!,
                                serverNow: r.serverNow,
                                style: t.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                                onDone: reload,
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                        ],
                        AmountRow(label: l.rfqInvited, value: '${s.inviteCount}'),
                        AmountRow(label: l.rfqQuoted, value: '${s.bidCount}'),
                        AmountRow(
                          label: l.rfqDeclinedCount,
                          value: '${r.invites.where((i) => i.status == RfqInviteStatus.declined).length}',
                        ),
                        if (r.bestTotalSen != null)
                          AmountRow(
                            key: const Key('rfq-best'),
                            label: l.rfqBestNow,
                            value: formatRm(r.bestTotalSen!),
                            bold: true,
                          ),
                        if (s.endsAt != null && !live) AmountRow(label: l.rfqClosedOn, value: l.dateTime(s.endsAt!)),
                        if (s.neededBy != null) AmountRow(label: l.rfqNeededByLabel, value: l.date(s.neededBy!)),
                      ],
                    ),
                  ),
                ),
                if (s.kind == RfqKind.sealed && !r.pricesVisible && r.fullAccess) ...[
                  const SizedBox(height: 8),
                  InfoLine(key: const Key('rfq-sealed'), icon: Icons.lock_outline, text: l.rfqSealedCompanyHint),
                ],
                if (!r.fullAccess) ...[
                  const SizedBox(height: 8),
                  InfoLine(icon: Icons.visibility_off_outlined, text: l.rfqPricesAdminOnly),
                ],
                SectionHeader(title: l.rfqItems),
                GroupedCard(
                  children: [
                    for (final x in r.lines)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${x.lineNo}. ${x.description}', style: t.titleSmall),
                            if ((x.spec ?? '').isNotEmpty) Text(x.spec!, style: t.bodySmall),
                            Text(l.rfqQtyText(x.qty, l.unit(x.unit), x.packQty), style: t.bodySmall),
                            if (x.awardedWholesalerName != null && a != null && !a.isRejected)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: TagChip(
                                  label: l.rfqAwardedTo(x.awardedWholesalerName!),
                                  color: AppTheme.confirm,
                                  icon: Icons.emoji_events_outlined,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                SectionHeader(title: l.rfqSuppliers),
                GroupedCard(
                  children: [
                    for (final i in [...ranked, ...r.invites.where((i) => i.bid == null)])
                      Padding(
                        key: Key('rfq-supplier-${i.wholesalerId}'),
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    i.wholesalerName,
                                    style: t.bodyMedium,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      TagChip(
                                        label: i.hasBid && i.status != RfqInviteStatus.quoted
                                            ? l.rfqInvQuoted
                                            : l.rfqInviteLabel(i.status),
                                        color: i.hasBid ? AppTheme.confirm : AppTheme.textSecondary,
                                      ),
                                      if (i.bid?.rank != null) TagChip(label: '#${i.bid!.rank}', color: AppTheme.seed),
                                      if (i.bid?.status == BidStatus.awarded)
                                        TagChip(label: l.rfqWon, color: AppTheme.confirm),
                                      if (i.counters.any((c) => c.isOpen))
                                        TagChip(label: l.rfqCounterSentTag, color: AppTheme.caution),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (i.bid != null) Text(formatRm(i.bid!.totalSen), style: t.titleSmall),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
