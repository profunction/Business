import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../seller/seller_device.dart';
import 'company_providers.dart';
import 'receiving_text.dart';

/// 「公司采购」页的收货入口：等收货的采购单有几张
class CompanyReceivingEntry extends ConsumerWidget {
  const CompanyReceivingEntry({super.key, required this.company});

  final MyCompany company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final list = ref.watch(companyReceivablePosProvider(company.id)).value;
    final n = list?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ActionTile(
        key: Key('company-receiving-${company.id}'),
        icon: Icons.inventory_2_outlined,
        title: l.companyReceiving(n),
        subtitle: n > 0 ? l.companyReceivingHint : l.companyReceivingNone,
        onTap: () => context.push('/company/receiving/${company.id}'),
      ),
    );
  }
}

/// 收货：我分店的采购单（批发商确认了、还没收完）。按一张进去点数量
class CompanyReceivingPage extends ConsumerWidget {
  const CompanyReceivingPage({super.key, required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final list = ref.watch(companyReceivablePosProvider(companyId));
    return Scaffold(
      appBar: AppBar(title: Text(l.companyReceivingTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(companyReceivablePosProvider(companyId).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            AsyncView(
              value: list,
              onRetry: () => ref.invalidate(companyReceivablePosProvider(companyId)),
              builder: (pos) => pos.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(l.companyReceivingEmpty, textAlign: TextAlign.center, style: t.bodyMedium),
                      ),
                    )
                  : GroupedCard(children: [for (final p in pos) _PoTile(po: p)]),
            ),
          ],
        ),
      ),
    );
  }
}

class _PoTile extends StatelessWidget {
  const _PoTile({required this.po});

  final PurchaseOrderSummary po;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return InkWell(
      key: Key('recv-${po.poNo}'),
      onTap: () => context.push('/company/receive/${po.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(po.wholesalerName, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${po.poNo} · ${po.shopName}', style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      po.status == PoStatus.partiallyReceived
                          ? TagChip(label: l.companyPoPartly, color: AppTheme.caution)
                          : TagChip(label: l.companyPoToReceive, color: AppTheme.seed),
                      if (po.supplierDeliveredAt != null || po.orderStatus == OrderStatus.delivered)
                        TagChip(
                          label: l.companyPoSupplierDelivered,
                          color: AppTheme.confirm,
                          icon: Icons.local_shipping,
                        )
                      else if (po.orderStatus == OrderStatus.delivering)
                        TagChip(label: l.companyPoOnTheWay, color: AppTheme.textSecondary, icon: Icons.local_shipping),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatRm(po.totalSen), style: t.titleMedium),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// 一张采购单收货：每行 ＋／－ 到了几个、拒收几个（选原因）；可以拍送货单让 AI 先填好；「确认收货」
class CompanyReceivePage extends ConsumerWidget {
  const CompanyReceivePage({super.key, required this.poId});

  final String poId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final po = ref.watch(companyPurchaseOrderProvider(poId));
    return Scaffold(
      appBar: AppBar(title: Text(po.value?.summary.poNo ?? context.l10n.companyReceivingTitle)),
      body: AsyncView(
        value: po,
        onRetry: () => ref.invalidate(companyPurchaseOrderProvider(poId)),
        builder: (p) => _ReceiveForm(key: ValueKey('${p.summary.id}-${p.receipts.length}'), po: p),
      ),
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
  String? _doNo;
  bool _busy = false;
  bool _reading = false;

  /// AI 填好了（要人核对）；null = 没用 AI
  String? _aiNote;

  List<PurchaseOrderLine> get _open => [
    for (final l in widget.po.lines)
      if (!l.isOutOfStock && l.remainingQty > 0) l,
  ];

  int get _total => _received.values.fold(0, (a, b) => a + b);

  /// 拍送货单 → AI 读 → 预填数量（只是预填：还是要人看过按「确认收货」）
  Future<void> _scan() async {
    final l = context.l10n;
    final api = ref.read(apiProvider);
    final PickedFile? file;
    try {
      file = await ref.read(sellerDeviceProvider).pickImage(PickSource.camera, purpose: PickPurpose.document);
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
      return;
    }
    if (file == null || !mounted) return;
    setState(() => _reading = true);
    try {
      final bytes = await file.read();
      final doc = await api.readProcurementDocument(
        kind: ProcDocKind.deliveryOrder,
        poId: widget.po.summary.id,
        ownerFolder: 'company/${widget.po.summary.companyId}',
        bytes: bytes,
        fileName: file.name,
      );
      if (!mounted) return;
      final open = {for (final x in _open) x.id: x};
      setState(() {
        var filled = 0;
        for (final d in doc.lines) {
          final line = open[d.orderItemId];
          if (line == null || d.qty <= 0) continue;
          _received[line.id] = d.qty > line.remainingQty ? line.remainingQty : d.qty;
          filled++;
        }
        _doNo = doc.deliveryOrderNo ?? _doNo;
        _aiNote = doc.unmatchedCount > 0
            ? l.companyAiFilledUnmatched(filled, doc.unmatchedCount)
            : l.companyAiFilled(filled);
      });
    } catch (e) {
      if (mounted) {
        final code = e is AppError ? e.code : '';
        showMessage(context, code == 'AI_NOT_CONFIGURED' ? l.companyAiNotConfigured : l.companyAiFailed, error: true);
      }
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _submit() async {
    final l = context.l10n;
    for (final line in _open) {
      if ((_rejected[line.id] ?? 0) > 0 && _reasons[line.id] == null) {
        showMessage(context, l.companyRejectNeedReason, error: true);
        return;
      }
    }
    setState(() => _busy = true);
    try {
      final po = await ref.read(apiProvider).postGoodsReceipt(widget.po.summary.id, [
        for (final line in _open)
          if ((_received[line.id] ?? 0) > 0)
            NewReceiptLine(
              orderItemId: line.id,
              receivedQty: _received[line.id]!,
              rejectedQty: _rejected[line.id] ?? 0,
              rejectReason: _reasons[line.id],
            ),
      ], deliveryOrderNo: _doNo);
      if (!mounted) return;
      refreshCompany(ref);
      showMessage(
        context,
        po.summary.status == PoStatus.partiallyReceived ? l.companyReceivedPartly : l.companyReceivedAll,
      );
      context.pop();
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final po = widget.po;
    final s = po.summary;
    final done = po.lines.where((x) => !x.isOutOfStock && x.remainingQty == 0).toList();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Text(s.wholesalerName, style: t.titleMedium),
              const SizedBox(height: 2),
              Text(s.shopName, style: t.bodySmall),
              const SizedBox(height: 12),
              if (!po.canReceive)
                NoticeBanner(
                  key: const Key('recv-not-allowed'),
                  color: AppTheme.warningBg,
                  icon: Icons.info_outline,
                  text: l.companyReceiveNotAllowed,
                )
              else ...[
                OutlinedButton.icon(
                  key: const Key('recv-scan'),
                  onPressed: _reading || _busy ? null : _scan,
                  icon: _reading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.photo_camera_outlined),
                  label: Text(_reading ? l.companyAiReading : l.companyScanDo),
                ),
                if (_aiNote != null) ...[
                  const SizedBox(height: 10),
                  NoticeBanner(
                    key: const Key('recv-ai-note'),
                    color: AppTheme.infoBg,
                    icon: Icons.auto_awesome,
                    text: _aiNote!,
                  ),
                ],
                SectionHeader(
                  title: l.companyReceiveLines,
                  actionLabel: l.companyReceiveAll,
                  actionKey: const Key('recv-all'),
                  onAction: () => setState(() {
                    for (final line in _open) {
                      _received[line.id] = line.remainingQty;
                    }
                  }),
                ),
                for (final line in _open)
                  _LineCard(
                    line: line,
                    received: _received[line.id] ?? 0,
                    rejected: _rejected[line.id] ?? 0,
                    reason: _reasons[line.id],
                    onReceived: (v) => setState(() {
                      _received[line.id] = v;
                      if ((_rejected[line.id] ?? 0) > v) _rejected[line.id] = v;
                    }),
                    onRejected: (v) => setState(() {
                      _rejected[line.id] = v;
                      if (v == 0) _reasons.remove(line.id);
                    }),
                    onReason: (r) => setState(() => _reasons[line.id] = r),
                  ),
              ],
              if (done.isNotEmpty) ...[
                SectionHeader(title: l.companyReceiveDone),
                GroupedCard(
                  children: [
                    for (final x in done)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        child: Row(
                          children: [
                            Expanded(child: Text(x.name, style: t.bodyMedium)),
                            const SizedBox(width: 8),
                            Text(
                              x.rejectedQty > 0
                                  ? l.companyLineAcceptedRejected(x.acceptedQty, x.rejectedQty)
                                  : l.companyLineAccepted(x.acceptedQty),
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (po.canReceive)
          BottomAction(
            above: _doNo == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(l.companyDoNo(_doNo!), style: t.bodySmall, textAlign: TextAlign.center),
                  ),
            child: BusyButton(
              key: const Key('recv-submit'),
              label: l.companyConfirmReceipt,
              icon: Icons.inventory_2_outlined,
              busy: _busy,
              onPressed: _total == 0 || _reading ? null : _submit,
            ),
          ),
      ],
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({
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
  final ValueChanged<RejectReason> onReason;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return Card(
      key: Key('recv-line-${line.name}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.name, style: t.titleSmall),
            const SizedBox(height: 2),
            Text(l.companyLineInfo(line.qty, l.unit(line.unit), line.remainingQty), style: t.bodySmall),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text(l.companyArrived, style: t.bodyMedium)),
                QtyStepper(
                  key: Key('recv-qty-${line.name}'),
                  value: received,
                  min: 0,
                  max: line.remainingQty,
                  onChanged: onReceived,
                ),
              ],
            ),
            if (received > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(l.companyRecvRejected, style: t.bodyMedium)),
                  QtyStepper(
                    key: Key('recv-rej-${line.name}'),
                    value: rejected,
                    min: 0,
                    max: received,
                    onChanged: onRejected,
                  ),
                ],
              ),
            ],
            if (rejected > 0) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final r in RejectReason.values)
                    ChoiceChip(
                      key: Key('recv-reason-${line.name}-${r.name}'),
                      label: Text(l.companyRejectReason(r)),
                      selected: reason == r,
                      onSelected: (_) => onReason(r),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
