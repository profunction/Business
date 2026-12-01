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
import '../invoices/invoices_page.dart' show InvoiceStatusTag;
import '../receiving/receiving_page.dart' show ReceiptsPanel;
import '../requisitions/requisition_page.dart' show PoStatusTags;

/// 采购单列表：发给批发商的单（每家一张）。批发商那边就是一张普通订单
class PurchaseOrdersPage extends ConsumerStatefulWidget {
  const PurchaseOrdersPage({super.key});

  @override
  ConsumerState<PurchaseOrdersPage> createState() => _PurchaseOrdersPageState();
}

class _PurchaseOrdersPageState extends ConsumerState<PurchaseOrdersPage> {
  PoStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final query = (companyId: c.company.id, status: _status);
        return ListView(
          children: [
            PageHeader(title: l.navPurchaseOrders, subtitle: l.purchaseOrdersHint),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in <PoStatus?>[
                    null,
                    PoStatus.issued,
                    PoStatus.acknowledged,
                    PoStatus.partiallyReceived,
                    PoStatus.received,
                    PoStatus.closed,
                    PoStatus.cancelled,
                  ])
                    ChoiceChip(
                      key: Key('po-filter-${s?.name ?? 'all'}'),
                      label: Text(s == null ? l.filterAll : l.poStatus(s)),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ],
              ),
            ),
            AsyncBody(
              value: ref.watch(purchaseOrdersProvider(query)),
              onRetry: () => ref.invalidate(purchaseOrdersProvider(query)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  empty: l.purchaseOrdersEmpty,
                  actionsWidth: 90,
                  columns: [
                    DataCol(l.colPoNo, flex: 3),
                    DataCol(l.colSupplier, flex: 5),
                    DataCol(l.colSite, flex: 4),
                    DataCol(l.colAmount, flex: 2, end: true),
                    DataCol(l.colStatus, flex: 4),
                    DataCol(l.colIssued, flex: 3),
                  ],
                  rows: [
                    for (final p in list)
                      DataLine(
                        key: Key('po-${p.poNo}'),
                        dim: p.status == PoStatus.cancelled,
                        cells: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(p.poNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (p.prNo != null) Muted(p.prNo!),
                            ],
                          ),
                          Text(p.wholesalerName),
                          Text(p.shopName),
                          Text(formatRm(p.totalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                          PoStatusTags(po: p),
                          Text(fmtDateTime(p.issuedAt)),
                        ],
                        actions: [
                          TextButton(
                            key: Key('open-${p.poNo}'),
                            onPressed: () => context.go('/purchase-orders/${p.id}'),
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

/// 一张采购单：表头、行、批发商那边的进度；admin 可以取消（批发商还没送货）
class PurchaseOrderPage extends ConsumerWidget {
  const PurchaseOrderPage({super.key, required this.poId});

  final String poId;

  Future<void> _cancel(BuildContext context, WidgetRef ref, PurchaseOrder po) async {
    final l = context.l10n;
    final reason = await showInputDialog(
      context,
      title: l.poCancelTitle(po.summary.poNo),
      label: l.reasonLabel,
      help: l.poCancelHelp,
      maxLines: 2,
    );
    if (reason == null || !context.mounted) return;
    await runAction(
      context,
      () => ref.read(apiProvider).cancelPurchaseOrder(po.summary.id, reason: reason),
      success: l.poCancelDone,
    );
    refreshProcurement(ref);
  }

  Future<void> _close(BuildContext context, WidgetRef ref, PurchaseOrder po, {required bool short}) async {
    final l = context.l10n;
    final reason = await showInputDialog(
      context,
      title: short ? l.poCloseShortTitle(po.summary.poNo) : l.poCloseTitle(po.summary.poNo),
      label: l.reasonLabel,
      help: short ? l.poCloseShortHelp : l.poCloseHelp,
      maxLines: 2,
      validator: (v) => v.trim().isEmpty ? l.errNeedReason : null,
    );
    if (reason == null || !context.mounted) return;
    final api = ref.read(apiProvider);
    await runAction(
      context,
      () => short ? api.closePoShort(po.summary.id, reason) : api.closePurchaseOrder(po.summary.id, reason),
      success: short ? l.poCloseShortDone : l.poCloseDone,
    );
    refreshReceiving(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return AsyncBody(
      value: ref.watch(purchaseOrderProvider(poId)),
      onRetry: () => ref.invalidate(purchaseOrderProvider(poId)),
      builder: (po) {
        final s = po.summary;
        return ListView(
          children: [
            PageHeader(
              title: s.poNo,
              subtitle: l.poSubtitle(s.wholesalerName, s.shopName),
              actions: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/purchase-orders'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l.navPurchaseOrders),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PoStatusTags(po: s),
                              Text(formatRm(s.totalSen), key: const Key('po-total'), style: t.titleLarge),
                              Muted(l.reqInclShipping(formatRm(s.shippingFeeSen))),
                              if (s.receiptCount > 0) Muted(l.poReceivedValue(formatRm(s.acceptedValueSen))),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (s.requisitionId != null)
                                OutlinedButton(
                                  key: const Key('po-open-req'),
                                  onPressed: () => context.go('/requisitions/${s.requisitionId}'),
                                  child: Text(s.prNo ?? l.navRequisitions),
                                ),
                              if (po.canReceive)
                                FilledButton.icon(
                                  key: const Key('po-receive'),
                                  onPressed: () => context.go('/receiving/${s.id}'),
                                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                                  label: Text(l.recvReceive),
                                ),
                              if (po.canCloseShort)
                                OutlinedButton(
                                  key: const Key('po-close-short'),
                                  onPressed: () => _close(context, ref, po, short: true),
                                  child: Text(l.poCloseShort),
                                ),
                              if (po.canClose)
                                OutlinedButton(
                                  key: const Key('po-close'),
                                  onPressed: () => _close(context, ref, po, short: false),
                                  child: Text(l.poClose),
                                ),
                              if (po.canCancel)
                                OutlinedButton(
                                  key: const Key('po-cancel'),
                                  style: OutlinedButton.styleFrom(foregroundColor: ProcureTheme.problem),
                                  onPressed: () => _cancel(context, ref, po),
                                  child: Text(l.poCancel),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Wrap(
                        spacing: 28,
                        runSpacing: 4,
                        children: [
                          InfoLine(l.colSupplier, s.wholesalerName),
                          InfoLine(l.colSite, s.shopName),
                          if (po.site?.address != null) InfoLine(l.siteAddress, po.site!.address!),
                          InfoLine(l.poOrderNo, s.orderNo),
                          InfoLine(l.colIssued, fmtDateTime(s.issuedAt)),
                          InfoLine(l.poIssuedBy, po.issuedByName ?? l.actorSystem),
                          InfoLine(l.poTerms, s.creditDays == 0 ? l.poCod : l.poCreditDays(s.creditDays)),
                          if (s.expectedDeliveryDate != null) InfoLine(l.poExpected, fmtDay(s.expectedDeliveryDate)),
                          if (po.supplierDeliveredAt != null)
                            InfoLine(l.poSupplierDelivered, fmtDateTime(po.supplierDeliveredAt)),
                          if (po.closeReason != null && s.status == PoStatus.cancelled)
                            InfoLine(l.reasonLabel, switch (po.closeReason!) {
                              'OUT_OF_STOCK' => l.poClosedOos,
                              'CANCELLED' => l.poCancelled,
                              final r => r,
                            }),
                          if (po.shortCloseReason != null) InfoLine(l.poShortClosed, po.shortCloseReason!),
                          if (po.closeReason != null && s.status == PoStatus.closed && po.closeReason != 'INVOICED')
                            InfoLine(l.poClose, po.closeReason!),
                          if (po.note != null) InfoLine(l.reqNote, po.note!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DataPanel(
                    title: l.reqLines,
                    columns: [
                      DataCol(l.colItem, flex: 6),
                      DataCol(l.colQty, flex: 2),
                      DataCol(l.colPrice, flex: 2, end: true),
                      DataCol(l.colAmount, flex: 2, end: true),
                      DataCol(l.poColReceived, flex: 2, end: true),
                      DataCol(l.poColInvoiced, flex: 2, end: true),
                      const DataCol('', flex: 2),
                    ],
                    rows: [
                      for (final i in po.lines)
                        DataLine(
                          dim: i.isOutOfStock,
                          cells: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Muted(l.browsePack(l.unit(i.unit), i.packQty)),
                              ],
                            ),
                            Text('${i.qty} ${l.unit(i.unit)}'),
                            Text(formatRm(i.unitPriceSen)),
                            Text(formatRm(i.lineTotalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(
                              '${i.acceptedQty} / ${i.rejectedQty}',
                              style: TextStyle(color: i.rejectedQty > 0 ? ProcureTheme.problem : null),
                            ),
                            Text('${i.invoicedQty}'),
                            i.isOutOfStock ? Tag(l.browseOutOfStock, color: ProcureTheme.problem) : emptyCell,
                          ],
                        ),
                    ],
                    footer: l.poLinesFooter,
                  ),
                  if (po.receipts.isNotEmpty) ...[const SizedBox(height: 12), ReceiptsPanel(po: po)],
                  if (po.invoices.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DataPanel(
                      key: const Key('po-invoices'),
                      title: l.poInvoices,
                      actionsWidth: 90,
                      columns: [
                        DataCol(l.invColNo, flex: 3),
                        DataCol(l.colAmount, flex: 3, end: true),
                        DataCol(l.invColMatch, flex: 5),
                        DataCol(l.invColDue, flex: 3),
                      ],
                      rows: [
                        for (final v in po.invoices)
                          DataLine(
                            cells: [
                              Text(v.invoiceNo ?? '—', style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(formatRm(v.totalSen)),
                              InvoiceStatusTag(status: v.status, exceptionCount: v.exceptionCount),
                              Text(fmtDay(v.dueDate)),
                            ],
                            actions: [
                              TextButton(onPressed: () => context.go('/invoices/${v.id}'), child: Text(l.open)),
                            ],
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Section(
                    title: l.poProgress,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final e in po.events.reversed)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(text: '${fmtDateTime(e.createdAt)}  ', style: t.bodySmall),
                                  TextSpan(text: l.orderStatus(e.toStatus)),
                                  if (e.note != null) TextSpan(text: '  ${e.note}', style: t.bodySmall),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
