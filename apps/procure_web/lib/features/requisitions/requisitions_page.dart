import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/procure_text.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 列表上面的筛选：全部 / 我的 / 一个状态
enum _Filter { all, mine, draft, pending, returned, approved, ordered, ended }

/// 申请单列表：筛选、开新的申请单
class RequisitionsPage extends ConsumerStatefulWidget {
  const RequisitionsPage({super.key});

  @override
  ConsumerState<RequisitionsPage> createState() => _RequisitionsPageState();
}

class _RequisitionsPageState extends ConsumerState<RequisitionsPage> {
  _Filter _filter = _Filter.all;

  Future<void> _create(CompanyContext c) async {
    final l = context.l10n;
    final sites = c.activeSites;
    if (sites.isEmpty) {
      showSnack(context, l.browseNoSite);
      return;
    }
    final picked = await showDialog<({String siteId, String title})>(
      context: context,
      builder: (_) => _NewDialog(sites: sites),
    );
    if (picked == null || !mounted) return;
    String? id;
    final ok = await runAction(
      context,
      () async => id = await ref.read(apiProvider).createRequisition(picked.siteId, title: picked.title),
    );
    if (!ok || !mounted || id == null) return;
    refreshProcurement(ref);
    context.go('/requisitions/$id');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final status = switch (_filter) {
          _Filter.draft => RequisitionStatus.draft,
          _Filter.pending => RequisitionStatus.pendingApproval,
          _Filter.returned => RequisitionStatus.returned,
          _Filter.approved => RequisitionStatus.approved,
          _Filter.ordered => RequisitionStatus.ordered,
          _ => null,
        };
        final query = (companyId: c.company.id, status: status, mine: _filter == _Filter.mine);
        final value = ref.watch(requisitionsProvider(query));
        return ListView(
          children: [
            PageHeader(
              title: l.navRequisitions,
              subtitle: l.requisitionsHint,
              actions: [
                if (c.canRequest)
                  FilledButton.icon(
                    key: const Key('req-new'),
                    onPressed: () => _create(c),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l.reqNew),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in _Filter.values)
                    ChoiceChip(
                      key: Key('req-filter-${f.name}'),
                      label: Text(switch (f) {
                        _Filter.all => l.filterAll,
                        _Filter.mine => l.filterMine,
                        _Filter.draft => l.reqDraft,
                        _Filter.pending => l.reqPending,
                        _Filter.returned => l.reqReturned,
                        _Filter.approved => l.reqApproved,
                        _Filter.ordered => l.reqOrdered,
                        _Filter.ended => l.filterEnded,
                      }),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                ],
              ),
            ),
            AsyncBody(
              value: value,
              onRetry: () => ref.invalidate(requisitionsProvider(query)),
              builder: (all) {
                const ended = {RequisitionStatus.rejected, RequisitionStatus.cancelled, RequisitionStatus.closed};
                final list = _filter == _Filter.ended
                    ? all.where((r) => ended.contains(r.status)).toList()
                    : _filter == _Filter.approved
                    ? all
                    : all;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: RequisitionTable(
                    rows: list,
                    empty: c.canRequest ? l.requisitionsEmptyNew : l.requisitionsEmpty,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// 申请单的表格（列表页、待我审批页都用）
class RequisitionTable extends StatelessWidget {
  const RequisitionTable({super.key, required this.rows, required this.empty, this.approving = false});

  final List<RequisitionSummary> rows;
  final String empty;

  /// 待我审批：按钮写「去审批」
  final bool approving;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DataPanel(
      empty: empty,
      actionsWidth: 110,
      columns: [
        DataCol(l.colRequisition, flex: 5),
        DataCol(l.colSite, flex: 3),
        DataCol(l.colRequester, flex: 2),
        DataCol(l.colAmount, flex: 2, end: true),
        DataCol(l.colStatus, flex: 4),
        DataCol(l.colSubmitted, flex: 3),
      ],
      rows: [
        for (final r in rows)
          DataLine(
            key: Key('req-${r.prNo}'),
            dim: const {RequisitionStatus.cancelled, RequisitionStatus.rejected}.contains(r.status),
            cells: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(r.title ?? r.prNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                  // 第 4 期：询价的中标申请单
                  if (r.isRfqAward)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Tag(context.l10n.reqFromRfq, color: ProcureTheme.info, icon: Icons.gavel_outlined),
                    ),
                  Muted('${r.prNo} · ${l.reqLineCount(r.lineCount)}'),
                ],
              ),
              Text(r.shopName),
              Text(r.requesterName),
              Text(formatRm(r.totalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Tag(
                    r.status == RequisitionStatus.pendingApproval && r.stepCount > 1
                        ? l.reqPendingStep(r.currentStep ?? 1, r.stepCount)
                        : l.reqStatus(r.status),
                    color: ProcureColors.requisition(r.status),
                  ),
                  if (r.highFlagCount > 0)
                    Tag(l.flagsHigh(r.highFlagCount), color: ProcureTheme.problem, icon: Icons.error_outline)
                  else if (r.flagCount > 0 && r.status == RequisitionStatus.pendingApproval)
                    Tag(l.flagsSome(r.flagCount), color: ProcureTheme.caution),
                ],
              ),
              r.submittedAt == null ? Muted(l.reqNotSubmitted) : Text(fmtDateTime(r.submittedAt)),
            ],
            actions: [
              approving
                  ? FilledButton.tonal(
                      key: Key('open-${r.prNo}'),
                      onPressed: () => context.go('/requisitions/${r.id}'),
                      child: Text(l.goApprove),
                    )
                  : TextButton(
                      key: Key('open-${r.prNo}'),
                      onPressed: () => context.go('/requisitions/${r.id}'),
                      child: Text(l.open),
                    ),
            ],
          ),
      ],
    );
  }
}

class _NewDialog extends StatefulWidget {
  const _NewDialog({required this.sites});

  final List<CompanySite> sites;

  @override
  State<_NewDialog> createState() => _NewDialogState();
}

class _NewDialogState extends State<_NewDialog> {
  late String _site = widget.sites.first.id;
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.reqNew),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.reqNewHelp),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('new-req-site'),
              initialValue: _site,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.reqDeliverTo),
              items: [
                for (final s in widget.sites)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _site = v ?? _site),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('new-req-title'),
              controller: _title,
              maxLength: 120,
              decoration: InputDecoration(labelText: l.reqTitleLabel, counterText: ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('dialog-ok'),
          onPressed: () => Navigator.pop(context, (siteId: _site, title: _title.text)),
          child: Text(l.confirm),
        ),
      ],
    );
  }
}
