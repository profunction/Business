import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/seller_providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'rfq_common.dart';

/// 批发商首页的「询价（N）」：公司邀请我报价 / 竞价。没被邀请过的批发商看不到
class SellerRfqEntry extends ConsumerWidget {
  const SellerRfqEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(sellerProcurementProvider).value;
    if (home == null || home.rfqInvites == 0) return const SizedBox.shrink();
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ActionTile(
        key: const Key('seller-rfqs'),
        icon: Icons.gavel_outlined,
        title: l.rfqSellerTile(home.rfqs),
        subtitle: home.rfqCounters > 0
            ? l.rfqSellerTileCounters(home.rfqCounters)
            : home.rfqs > 0
            ? l.rfqSellerTileHint
            : l.rfqSellerTileNone,
        onTap: () => context.push('/seller/rfqs'),
      ),
    );
  }
}

/// 询价列表（批发商）：要处理的 / 报了等结果的 / 结束的
class SellerRfqsPage extends ConsumerStatefulWidget {
  const SellerRfqsPage({super.key});

  @override
  ConsumerState<SellerRfqsPage> createState() => _SellerRfqsPageState();
}

class _SellerRfqsPageState extends ConsumerState<SellerRfqsPage> {
  String _tab = 'open';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = ref.watch(sellerRfqsProvider(_tab));
    return Scaffold(
      appBar: AppBar(title: Text(l.rfqSellerTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 'open',
                  label: Text(l.rfqTabOpen, key: const Key('rfq-tab-open')),
                ),
                ButtonSegment(
                  value: 'submitted',
                  label: Text(l.rfqTabSubmitted, key: const Key('rfq-tab-submitted')),
                ),
                ButtonSegment(
                  value: 'closed',
                  label: Text(l.rfqTabClosed, key: const Key('rfq-tab-closed')),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: list,
              onRetry: () => ref.invalidate(sellerRfqsProvider(_tab)),
              builder: (rows) => RefreshIndicator(
                onRefresh: () => ref.refresh(sellerRfqsProvider(_tab).future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (rows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          switch (_tab) {
                            'open' => l.rfqSellerEmptyOpen,
                            'submitted' => l.rfqSellerEmptySubmitted,
                            _ => l.rfqSellerEmptyClosed,
                          },
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
                        ),
                      ),
                    for (final r in rows) _SellerRfqCard(rfq: r),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerRfqCard extends StatelessWidget {
  const _SellerRfqCard({required this.rfq});

  final SellerRfqSummary rfq;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final r = rfq;
    final when = r.status == RfqStatus.scheduled && r.auctionStartsAt != null
        ? l.rfqStartsAt(l.dateTime(r.auctionStartsAt!))
        : r.endsAt == null
        ? null
        : r.status == RfqStatus.open
        ? l.rfqClosesAt(l.dateTime(r.endsAt!))
        : l.rfqClosedAt(l.dateTime(r.endsAt!));
    return Card(
      key: Key('seller-rfq-${r.rfqNo}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => context.push('/seller/rfqs/${r.rfqId}'),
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
                      '${r.companyName} · ${l.rfqLineCount(r.lineCount)}',
                      style: t.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (when != null) Text(when, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    RfqChips(
                      kind: r.kind,
                      status: r.status,
                      extra: [
                        if (r.openCounter)
                          TagChip(label: l.rfqCounterWaiting, color: AppTheme.caution, icon: Icons.swap_vert),
                        if (r.myRank != null) TagChip(label: l.rfqMyRankShort(r.myRank!), color: AppTheme.seed),
                        if (r.hasDraft && !r.openCounter) TagChip(label: l.rfqHasDraft, color: AppTheme.caution),
                        if (r.myBidStatus == BidStatus.awarded) TagChip(label: l.rfqWon, color: AppTheme.confirm),
                        if (r.myBidStatus == BidStatus.notAwarded)
                          TagChip(label: l.rfqLost, color: AppTheme.textSecondary),
                      ],
                    ),
                  ],
                ),
              ),
              if (r.myTotalSen != null) ...[
                const SizedBox(width: 8),
                Text(formatRm(r.myTotalSen!), style: t.titleSmall),
              ],
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
