import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/procure_text.dart';
import '../../app/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';
import '../../widgets/countdown.dart';

/// 方式（报价 / 密封 / 竞价）和状态的小标签
class RfqTags extends StatelessWidget {
  const RfqTags({super.key, required this.rfq});

  final RfqSummary rfq;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        Tag(l.rfqStatus(rfq.status), color: ProcureColors.rfq(rfq.status)),
        Tag(l.rfqKind(rfq.kind), color: ProcureColors.rfqKind(rfq.kind), icon: ProcureColors.rfqKindIcon(rfq.kind)),
        if (rfq.pendingAward) Tag(l.rfqAwardPending, color: ProcureColors.rfq(RfqStatus.closed)),
      ],
    );
  }
}

/// 截止时间：开着的显示还剩多久，其他显示日期
class RfqDeadline extends StatelessWidget {
  const RfqDeadline({super.key, required this.rfq});

  final RfqSummary rfq;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (rfq.status == RfqStatus.scheduled && rfq.auctionStartsAt != null) {
      return Text(l.rfqStartsAt(fmtDateTime(rfq.auctionStartsAt)));
    }
    final end = rfq.endsAt;
    if (end == null) return const Muted('—');
    if (rfq.status != RfqStatus.open) return Text(fmtDateTime(end));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Countdown(
          endsAt: end,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Muted(fmtDateTime(end)),
      ],
    );
  }
}

/// 询价列表：没上架的货、大量的货，邀请批发商报价 / 竞价
class RfqsPage extends ConsumerStatefulWidget {
  const RfqsPage({super.key});

  @override
  ConsumerState<RfqsPage> createState() => _RfqsPageState();
}

class _RfqsPageState extends ConsumerState<RfqsPage> {
  RfqStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final query = (companyId: c.company.id, status: _status);
        return ListView(
          children: [
            PageHeader(
              title: l.navRfqs,
              subtitle: l.rfqsHint,
              actions: [
                if (c.isAdmin)
                  FilledButton.icon(
                    key: const Key('rfq-new'),
                    onPressed: c.hasFeature(CompanyFeature.rfq) ? () => context.go('/rfqs/new') : null,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l.rfqNew),
                  ),
              ],
            ),
            if (!c.hasFeature(CompanyFeature.rfq))
              Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), child: Muted(l.errPlanFeature)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in <RfqStatus?>[
                    null,
                    RfqStatus.draft,
                    RfqStatus.open,
                    RfqStatus.closed,
                    RfqStatus.awarded,
                    RfqStatus.cancelled,
                  ])
                    ChoiceChip(
                      key: Key('rfq-filter-${s?.name ?? 'all'}'),
                      label: Text(s == null ? l.filterAll : l.rfqStatus(s)),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ],
              ),
            ),
            AsyncBody(
              value: ref.watch(rfqsProvider(query)),
              onRetry: () => ref.invalidate(rfqsProvider(query)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  key: const Key('rfq-list'),
                  empty: l.rfqsEmpty,
                  actionsWidth: 90,
                  columns: [
                    DataCol(l.colRfq, flex: 6),
                    DataCol(l.colSite, flex: 4),
                    DataCol(l.colQuotes, flex: 2),
                    DataCol(l.colDeadline, flex: 4),
                    DataCol(l.colStatus, flex: 5),
                  ],
                  rows: [
                    for (final r in list)
                      DataLine(
                        key: Key('rfq-${r.rfqNo}'),
                        dim: r.status == RfqStatus.cancelled,
                        cells: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Muted(r.prNo == null ? r.rfqNo : '${r.rfqNo} · ${r.prNo}'),
                            ],
                          ),
                          Text(r.shopName),
                          Text(l.rfqQuoteCount(r.bidCount, r.inviteCount)),
                          RfqDeadline(rfq: r),
                          RfqTags(rfq: r),
                        ],
                        actions: [
                          TextButton(
                            key: Key('open-${r.rfqNo}'),
                            onPressed: () => context.go('/rfqs/${r.id}'),
                            child: Text(l.open),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
