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

/// 批发商的发票：系统跟采购单、收货单逐行对过；finance 批准或提出疑问
class InvoicesPage extends ConsumerStatefulWidget {
  const InvoicesPage({super.key});

  @override
  ConsumerState<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends ConsumerState<InvoicesPage> {
  SupplierInvoiceStatus? _status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final query = (companyId: c.company.id, status: _status);
        return ListView(
          children: [
            PageHeader(title: l.navInvoices, subtitle: l.invHint),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in <SupplierInvoiceStatus?>[
                    null,
                    SupplierInvoiceStatus.exception,
                    SupplierInvoiceStatus.matched,
                    SupplierInvoiceStatus.approved,
                    SupplierInvoiceStatus.paid,
                  ])
                    ChoiceChip(
                      key: Key('inv-filter-${s?.name ?? 'all'}'),
                      label: Text(s == null ? l.filterAll : l.supplierInvoiceStatus(s)),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ],
              ),
            ),
            AsyncBody(
              value: ref.watch(supplierInvoicesProvider(query)),
              onRetry: () => ref.invalidate(supplierInvoicesProvider(query)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  empty: l.invEmpty,
                  actionsWidth: 90,
                  columns: [
                    DataCol(l.invColNo, flex: 3),
                    DataCol(l.colSupplier, flex: 5),
                    DataCol(l.colPoNo, flex: 3),
                    DataCol(l.colAmount, flex: 2, end: true),
                    DataCol(l.invColMatch, flex: 4),
                    DataCol(l.invColDue, flex: 3),
                  ],
                  rows: [
                    for (final v in list)
                      DataLine(
                        key: Key('inv-${v.invoiceNo}'),
                        dim: v.status == SupplierInvoiceStatus.voided,
                        cells: [
                          Text(v.invoiceNo ?? '—', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(v.wholesalerName),
                          Text(v.poNo),
                          Text(formatRm(v.totalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                          InvoiceStatusTag(status: v.status, exceptionCount: v.exceptionCount),
                          Text(fmtDay(v.dueDate)),
                        ],
                        actions: [
                          TextButton(
                            key: Key('open-inv-${v.invoiceNo}'),
                            onPressed: () => context.go('/invoices/${v.id}'),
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

class InvoiceStatusTag extends StatelessWidget {
  const InvoiceStatusTag({super.key, required this.status, this.exceptionCount = 0});

  final SupplierInvoiceStatus status;
  final int exceptionCount;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        Tag(
          l.supplierInvoiceStatus(status),
          color: ProcureColors.invoice(status),
          icon: switch (status) {
            SupplierInvoiceStatus.matched => Icons.check_circle_outline,
            SupplierInvoiceStatus.exception => Icons.error_outline,
            _ => null,
          },
        ),
        if (status == SupplierInvoiceStatus.exception && exceptionCount > 0)
          Tag(l.invExceptionLines(exceptionCount), color: ProcureTheme.problem),
      ],
    );
  }
}

/// 一张发票：三方对账（订的 / 收的 / 开票的、采购单价 / 发票单价），finance 批准或提出疑问
class InvoicePage extends ConsumerWidget {
  const InvoicePage({super.key, required this.invoiceId});

  final String invoiceId;

  Future<void> _approve(BuildContext context, WidgetRef ref, SupplierInvoice v) async {
    final l = context.l10n;
    final exception = v.summary.status == SupplierInvoiceStatus.exception;
    String? note;
    if (exception) {
      note = await showInputDialog(
        context,
        title: l.invApproveTitle(v.summary.invoiceNo ?? ''),
        label: l.reasonLabel,
        help: l.invApproveExceptionHelp,
        maxLines: 2,
        validator: (x) => x.trim().isEmpty ? l.errNeedReason : null,
      );
      if (note == null) return;
    } else if (!await showConfirmDialog(
      context,
      title: l.invApproveTitle(v.summary.invoiceNo ?? ''),
      body: l.invApproveBody(formatRm(v.summary.totalSen), fmtDay(v.summary.dueDate)),
      okLabel: l.invApprove,
    )) {
      return;
    }
    if (!context.mounted) return;
    await runAction(
      context,
      () => ref.read(apiProvider).approveSupplierInvoice(v.summary.id, note: note),
      success: l.invApproved,
    );
    refreshReceiving(ref);
  }

  Future<void> _dispute(BuildContext context, WidgetRef ref, SupplierInvoice v) async {
    final l = context.l10n;
    final reason = await showInputDialog(
      context,
      title: l.invDisputeTitle(v.summary.invoiceNo ?? ''),
      label: l.reasonLabel,
      help: l.invDisputeHelp,
      maxLines: 2,
      validator: (x) => x.trim().isEmpty ? l.errNeedReason : null,
    );
    if (reason == null || !context.mounted) return;
    await runAction(
      context,
      () => ref.read(apiProvider).disputeSupplierInvoice(v.summary.id, reason),
      success: l.invDisputed,
    );
    refreshReceiving(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return AsyncBody(
      value: ref.watch(supplierInvoiceProvider(invoiceId)),
      onRetry: () => ref.invalidate(supplierInvoiceProvider(invoiceId)),
      builder: (v) {
        final s = v.summary;
        return ListView(
          children: [
            PageHeader(
              title: l.invTitle(s.invoiceNo ?? '—'),
              subtitle: l.invSubtitle(s.wholesalerName, s.poNo),
              actions: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/invoices'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l.navInvoices),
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
                              InvoiceStatusTag(status: s.status, exceptionCount: s.exceptionCount),
                              Text(formatRm(s.totalSen), key: const Key('inv-total'), style: t.titleLarge),
                              Muted(l.invBreakdown(formatRm(s.goodsSen), formatRm(s.shippingSen), formatRm(s.taxSen))),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                key: const Key('inv-open-po'),
                                onPressed: () => context.go('/purchase-orders/${s.purchaseOrderId}'),
                                child: Text(s.poNo),
                              ),
                              if (v.canDispute)
                                OutlinedButton(
                                  key: const Key('inv-dispute'),
                                  style: OutlinedButton.styleFrom(foregroundColor: ProcureTheme.problem),
                                  onPressed: () => _dispute(context, ref, v),
                                  child: Text(l.invDispute),
                                ),
                              if (v.canApprove)
                                FilledButton(
                                  key: const Key('inv-approve'),
                                  onPressed: () => _approve(context, ref, v),
                                  child: Text(l.invApprove),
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
                          InfoLine(l.invDate, fmtDay(s.invoiceDate)),
                          InfoLine(l.invColDue, fmtDay(s.dueDate)),
                          InfoLine(l.poTerms, s.creditDays == 0 ? l.poCod : l.poCreditDays(s.creditDays)),
                          if (s.paidSen > 0) InfoLine(l.invPaid, formatRm(s.paidSen)),
                          if (v.approvedByName != null)
                            InfoLine(l.invApprovedBy, '${v.approvedByName}  ${fmtDateTime(v.approvedAt)}'),
                          if (v.exceptionNote != null) InfoLine(l.invExceptionNote, v.exceptionNote!),
                          if (v.disputeReason != null) InfoLine(l.invDisputeReason, v.disputeReason!),
                          if (v.voidReason != null) InfoLine(l.invVoidReason, v.voidReason!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DataPanel(
                    key: const Key('inv-match'),
                    title: l.invMatchTitle,
                    columns: [
                      DataCol(l.colItem, flex: 6),
                      DataCol(l.invColOrdered, flex: 2, end: true),
                      DataCol(l.invColReceived, flex: 2, end: true),
                      DataCol(l.invColInvoiced, flex: 2, end: true),
                      DataCol(l.invColPoPrice, flex: 3, end: true),
                      DataCol(l.invColPrice, flex: 3, end: true),
                      DataCol(l.invColResult, flex: 4),
                    ],
                    rows: [
                      for (final i in v.lines)
                        DataLine(
                          key: Key('inv-line-${i.lineNo}'),
                          cells: [
                            Text(i.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(i.orderedQty?.toString() ?? '—'),
                            Text(i.acceptedQty?.toString() ?? '—'),
                            Text(
                              (i.otherInvoicedQty ?? 0) > 0 ? '${i.qty} (+${i.otherInvoicedQty})' : '${i.qty}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: i.result == MatchResult.qtyVariance ? ProcureTheme.problem : null,
                              ),
                            ),
                            Text(i.poUnitPriceSen == null ? '—' : formatRm(i.poUnitPriceSen!)),
                            Text(
                              formatRm(i.unitPriceSen),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: (i.poUnitPriceSen != null && i.unitPriceSen > i.poUnitPriceSen!)
                                    ? ProcureTheme.problem
                                    : null,
                              ),
                            ),
                            i.result == null
                                ? emptyCell
                                : Tag(
                                    l.matchResult(i.result!),
                                    color: i.result == MatchResult.matched ? ProcureTheme.good : ProcureTheme.problem,
                                  ),
                          ],
                        ),
                    ],
                    footer: v.shippingOverSen > 0
                        ? l.invShippingOver(formatRm(s.shippingSen), formatRm(v.shippingAllowedSen ?? 0))
                        : l.invMatchFooter,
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
