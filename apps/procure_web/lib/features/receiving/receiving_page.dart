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
import '../requisitions/requisition_page.dart' show PoStatusTags;

/// true = 等收货的（批发商确认了、还没收完）；false = 已经收完的
typedef ReceivingQuery = ({String companyId, bool open});

final receivingProvider = FutureProvider.autoDispose.family<List<PurchaseOrderSummary>, ReceivingQuery>(
  (ref, q) => ref
      .watch(apiProvider)
      .listPurchaseOrders(
        q.companyId,
        statuses: q.open ? {PoStatus.acknowledged, PoStatus.partiallyReceived} : {PoStatus.received, PoStatus.closed},
      ),
);

/// 收货：批发商确认了的采购单，货到了在这里开收货单（可以分几次收、可以拒收）
class ReceivingPage extends ConsumerStatefulWidget {
  const ReceivingPage({super.key});

  @override
  ConsumerState<ReceivingPage> createState() => _ReceivingPageState();
}

class _ReceivingPageState extends ConsumerState<ReceivingPage> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final query = (companyId: c.company.id, open: _open);
        final canReceive = c.has(CompanyRole.admin) || c.has(CompanyRole.approver) || c.has(CompanyRole.requester);
        return ListView(
          children: [
            PageHeader(title: l.navReceiving, subtitle: l.recvHint),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('recv-filter-open'),
                    label: Text(l.recvFilterOpen),
                    selected: _open,
                    onSelected: (_) => setState(() => _open = true),
                  ),
                  ChoiceChip(
                    key: const Key('recv-filter-done'),
                    label: Text(l.recvFilterDone),
                    selected: !_open,
                    onSelected: (_) => setState(() => _open = false),
                  ),
                ],
              ),
            ),
            AsyncBody(
              value: ref.watch(receivingProvider(query)),
              onRetry: () => ref.invalidate(receivingProvider(query)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  empty: _open ? l.recvEmpty : l.recvEmptyDone,
                  actionsWidth: 110,
                  columns: [
                    DataCol(l.colPoNo, flex: 3),
                    DataCol(l.colSupplier, flex: 5),
                    DataCol(l.colSite, flex: 4),
                    DataCol(l.recvColReceived, flex: 4),
                    DataCol(l.colStatus, flex: 4),
                  ],
                  rows: [
                    for (final p in list)
                      DataLine(
                        key: Key('recv-${p.poNo}'),
                        cells: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(p.poNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (p.expectedDeliveryDate != null)
                                Muted('${l.poExpected} ${fmtDay(p.expectedDeliveryDate)}'),
                            ],
                          ),
                          Text(p.wholesalerName),
                          Text(p.shopName),
                          Text(l.recvProgress(formatRm(p.acceptedValueSen), formatRm(p.goodsTotalSen))),
                          PoStatusTags(po: p),
                        ],
                        actions: [
                          if (_open && canReceive)
                            FilledButton(
                              key: Key('receive-${p.poNo}'),
                              onPressed: () => context.go('/receiving/${p.id}'),
                              child: Text(l.recvReceive),
                            )
                          else
                            TextButton(onPressed: () => context.go('/purchase-orders/${p.id}'), child: Text(l.open)),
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

/// 开一张收货单：每一行这次到了几个、拒收几个（要选原因）
class ReceivePage extends ConsumerWidget {
  const ReceivePage({super.key, required this.poId});

  final String poId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncBody(
      value: ref.watch(purchaseOrderProvider(poId)),
      onRetry: () => ref.invalidate(purchaseOrderProvider(poId)),
      builder: (po) => _ReceiveForm(key: ValueKey('${po.summary.id}-${po.receipts.length}'), po: po),
    );
  }
}

class _ReceiveForm extends ConsumerStatefulWidget {
  const _ReceiveForm({super.key, required this.po});

  final PurchaseOrder po;

  @override
  ConsumerState<_ReceiveForm> createState() => _ReceiveFormState();
}

class _ReceiveFormState extends ConsumerState<_ReceiveForm> {
  final _received = <String, int>{};
  final _rejected = <String, int>{};
  final _reasons = <String, RejectReason>{};
  final _doNo = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;

  List<PurchaseOrderLine> get _open => [
    for (final l in widget.po.lines)
      if (!l.isOutOfStock && l.remainingQty > 0) l,
  ];

  @override
  void dispose() {
    _doNo.dispose();
    _note.dispose();
    super.dispose();
  }

  int get _total => _received.values.fold(0, (a, b) => a + b);

  Future<void> _submit() async {
    final l = context.l10n;
    for (final line in _open) {
      if ((_rejected[line.id] ?? 0) > 0 && _reasons[line.id] == null) {
        showSnack(context, l.recvNeedReason);
        return;
      }
    }
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref
          .read(apiProvider)
          .postGoodsReceipt(
            widget.po.summary.id,
            [
              for (final line in _open)
                if ((_received[line.id] ?? 0) > 0)
                  NewReceiptLine(
                    orderItemId: line.id,
                    receivedQty: _received[line.id]!,
                    rejectedQty: _rejected[line.id] ?? 0,
                    rejectReason: _reasons[line.id],
                  ),
            ],
            deliveryOrderNo: _doNo.text,
            note: _note.text,
          ),
      success: l.recvDone,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      refreshReceiving(ref);
      context.go('/purchase-orders/${widget.po.summary.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final po = widget.po;
    final s = po.summary;
    final t = Theme.of(context).textTheme;
    return ListView(
      children: [
        PageHeader(
          title: l.recvTitle(s.poNo),
          subtitle: l.poSubtitle(s.wholesalerName, s.shopName),
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go('/receiving'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(l.navReceiving),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!po.canReceive)
                Section(child: Text(l.recvNotAllowed, key: const Key('recv-not-allowed')))
              else ...[
                Section(
                  title: l.recvLinesTitle,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('recv-all'),
                          onPressed: () => setState(() {
                            for (final line in _open) {
                              _received[line.id] = line.remainingQty;
                            }
                          }),
                          icon: const Icon(Icons.done_all, size: 18),
                          label: Text(l.recvAllArrived),
                        ),
                      ),
                      for (final line in _open) ...[
                        const Divider(height: 1),
                        _LineEditor(
                          line: line,
                          received: _received[line.id] ?? 0,
                          rejected: _rejected[line.id] ?? 0,
                          reason: _reasons[line.id],
                          onReceived: (v) => setState(() {
                            _received[line.id] = v;
                            if ((_rejected[line.id] ?? 0) > v) _rejected[line.id] = v;
                          }),
                          onRejected: (v) => setState(() => _rejected[line.id] = v),
                          onReason: (r) => setState(() => r == null ? _reasons.remove(line.id) : _reasons[line.id] = r),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 260,
                            child: TextField(
                              key: const Key('recv-do-no'),
                              controller: _doNo,
                              maxLength: 60,
                              decoration: InputDecoration(labelText: l.recvDoNo, counterText: ''),
                            ),
                          ),
                          SizedBox(
                            width: 420,
                            child: TextField(
                              key: const Key('recv-note'),
                              controller: _note,
                              maxLength: 500,
                              decoration: InputDecoration(labelText: l.recvNote, counterText: ''),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.icon(
                            key: const Key('recv-submit'),
                            onPressed: _busy || _total == 0 ? null : _submit,
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: Text(l.recvConfirm),
                          ),
                          Text(l.recvFinal, style: t.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (po.receipts.isNotEmpty) ...[const SizedBox(height: 12), ReceiptsPanel(po: po)],
            ],
          ),
        ),
      ],
    );
  }
}

class _LineEditor extends StatelessWidget {
  const _LineEditor({
    required this.line,
    required this.received,
    required this.rejected,
    required this.reason,
    required this.onReceived,
    required this.onRejected,
    required this.onReason,
  });

  final PurchaseOrderLine line;
  final int received;
  final int rejected;
  final RejectReason? reason;
  final ValueChanged<int> onReceived;
  final ValueChanged<int> onRejected;
  final ValueChanged<RejectReason?> onReason;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      key: Key('recv-line-${line.name}'),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(line.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Muted(
                  l.recvLineInfo(line.qty, l.unit(line.unit), line.acceptedQty + line.rejectedQty, line.remainingQty),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              QtyStepper(
                keyPrefix: 'recv-qty-${line.name}',
                label: l.recvArrived,
                value: received,
                max: line.remainingQty,
                onChanged: onReceived,
              ),
              QtyStepper(
                keyPrefix: 'recv-rej-${line.name}',
                label: l.recvRejected,
                value: rejected,
                max: received,
                onChanged: onRejected,
              ),
              if (rejected > 0)
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<RejectReason>(
                    key: Key('recv-reason-${line.name}'),
                    initialValue: reason,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.recvReason, isDense: true),
                    items: [
                      for (final r in RejectReason.values)
                        DropdownMenuItem(
                          value: r,
                          child: Text(l.rejectReason(r), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: onReason,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 数量的 － / ＋
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String keyPrefix;
  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.bodySmall),
        const SizedBox(width: 6),
        IconButton.outlined(
          key: Key('$keyPrefix-minus'),
          visualDensity: VisualDensity.compact,
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 40,
          child: Text('$value', key: Key('$keyPrefix-value'), textAlign: TextAlign.center, style: t.titleMedium),
        ),
        IconButton.outlined(
          key: Key('$keyPrefix-plus'),
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

/// 这张采购单的收货单（采购单页、收货页都用）。admin 可以作废
class ReceiptsPanel extends ConsumerWidget {
  const ReceiptsPanel({super.key, required this.po});

  final PurchaseOrder po;

  Future<void> _void(BuildContext context, WidgetRef ref, GoodsReceipt g) async {
    final l = context.l10n;
    final reason = await showInputDialog(
      context,
      title: l.recvVoidTitle(g.grnNo),
      label: l.reasonLabel,
      help: l.recvVoidHelp,
      validator: (v) => v.trim().isEmpty ? l.errNeedReason : null,
    );
    if (reason == null || !context.mounted) return;
    await runAction(context, () => ref.read(apiProvider).voidGoodsReceipt(g.id, reason), success: l.recvVoidDone);
    refreshReceiving(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return DataPanel(
      key: const Key('receipts-panel'),
      title: l.recvReceipts,
      actionsWidth: 90,
      columns: [
        DataCol(l.recvColGrn, flex: 3),
        DataCol(l.recvColWhen, flex: 3),
        DataCol(l.recvColBy, flex: 3),
        DataCol(l.recvColItems, flex: 7),
      ],
      rows: [
        for (final g in po.receipts)
          DataLine(
            key: Key('grn-${g.grnNo}'),
            dim: g.isVoid,
            cells: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(g.grnNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (g.deliveryOrderNo != null) Muted(g.deliveryOrderNo!),
                  if (g.isVoid) Tag(l.recvVoided, color: ProcureTheme.neutral),
                ],
              ),
              Text(fmtDateTime(g.receivedAt)),
              Text(g.isAuto ? l.recvAuto : (g.receivedByName ?? l.actorSystem)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final gl in g.lines)
                    Text(
                      gl.rejectedQty > 0
                          ? l.recvLineRejected(gl.name, gl.acceptedQty, gl.rejectedQty, l.rejectReason(gl.rejectReason))
                          : l.recvLineAccepted(gl.name, gl.acceptedQty),
                    ),
                  if (g.note != null) Muted(g.note!),
                  if (g.voidReason != null) Muted(g.voidReason!),
                ],
              ),
            ],
            actions: [
              if (po.canVoidReceipt && !g.isVoid)
                TextButton(
                  key: Key('void-${g.grnNo}'),
                  style: TextButton.styleFrom(foregroundColor: ProcureTheme.problem),
                  onPressed: () => _void(context, ref, g),
                  child: Text(l.recvVoid),
                ),
            ],
          ),
      ],
    );
  }
}
