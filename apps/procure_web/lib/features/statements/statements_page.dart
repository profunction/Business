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

/// 月结单和付款：每个月每家批发商一张，列出已经批准、还没付清的发票。平台不经手货款：这里只是记录
class StatementsPage extends ConsumerWidget {
  const StatementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final id = c.company.id;
        return ListView(
          children: [
            PageHeader(title: l.navStatements, subtitle: l.stmtHint),
            AsyncBody(
              value: ref.watch(supplierStatementsProvider(id)),
              onRetry: () => ref.invalidate(supplierStatementsProvider(id)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: DataPanel(
                  title: l.navStatements,
                  empty: l.stmtEmpty,
                  actionsWidth: 90,
                  columns: [
                    DataCol(l.stmtColNo, flex: 3),
                    DataCol(l.stmtColMonth, flex: 2),
                    DataCol(l.colSupplier, flex: 5),
                    DataCol(l.stmtColTotal, flex: 3, end: true),
                    DataCol(l.stmtColDue, flex: 3, end: true),
                    DataCol(l.colStatus, flex: 3),
                  ],
                  rows: [
                    for (final s in list)
                      DataLine(
                        key: Key('stmt-${s.statementNo}'),
                        dim: s.isSettled,
                        cells: [
                          Text(s.statementNo, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(fmtMonth(s.periodMonth)),
                          Text(s.wholesalerName),
                          Text(formatRm(s.totalSen)),
                          Text(formatRm(s.dueSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                          StatementTag(settled: s.isSettled),
                        ],
                        actions: [
                          TextButton(
                            key: Key('open-${s.statementNo}'),
                            onPressed: () => context.go('/statements/${s.id}'),
                            child: Text(l.open),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            AsyncBody(
              value: ref.watch(supplierPaymentsProvider(id)),
              onRetry: () => ref.invalidate(supplierPaymentsProvider(id)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: PaymentsPanel(payments: list, showSupplier: true),
              ),
            ),
          ],
        );
      },
    );
  }
}

class StatementTag extends StatelessWidget {
  const StatementTag({super.key, required this.settled});

  final bool settled;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Tag(settled ? l.stmtSettled : l.stmtOpen, color: settled ? ProcureTheme.good : ProcureTheme.caution);
  }
}

/// 付款记录（公司说付了 → 批发商确认收到才算）
class PaymentsPanel extends StatelessWidget {
  const PaymentsPanel({super.key, required this.payments, this.showSupplier = false});

  final List<SupplierPayment> payments;
  final bool showSupplier;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DataPanel(
      key: const Key('payments-panel'),
      title: l.payTitle,
      empty: l.payEmpty,
      actionsWidth: 0,
      columns: [
        DataCol(l.payColDate, flex: 3),
        if (showSupplier) DataCol(l.colSupplier, flex: 5),
        DataCol(l.colAmount, flex: 3, end: true),
        DataCol(l.payColReference, flex: 4),
        DataCol(l.colStatus, flex: 5),
      ],
      rows: [
        for (final p in payments)
          DataLine(
            key: Key('pay-${p.reference ?? p.id}'),
            cells: [
              Text(fmtDay(p.paidOn)),
              if (showSupplier) Text(p.wholesalerName),
              Text(formatRm(p.amountSen), style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(p.reference ?? '—'),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tag(
                    l.supplierPaymentStatus(p.status),
                    color: switch (p.status) {
                      PaymentRecordStatus.confirmed => ProcureTheme.good,
                      PaymentRecordStatus.disputed => ProcureTheme.problem,
                      PaymentRecordStatus.recorded => ProcureTheme.caution,
                    },
                  ),
                  if (p.disputeReason != null) Muted(p.disputeReason!),
                  if (p.unallocatedSen > 0) Muted(l.payUnallocated(formatRm(p.unallocatedSen))),
                ],
              ),
            ],
          ),
      ],
      footer: l.payFooter,
    );
  }
}

/// 一张月结单：发票、付款；finance 记录付款
class StatementPage extends ConsumerWidget {
  const StatementPage({super.key, required this.statementId});

  final String statementId;

  Future<void> _record(BuildContext context, WidgetRef ref, SupplierStatement st) async {
    final l = context.l10n;
    final api = ref.read(apiProvider);
    final r = await showDialog<({int amountSen, String reference})>(
      context: context,
      builder: (_) => _PaymentDialog(dueSen: st.summary.dueSen, supplier: st.summary.wholesalerName),
    );
    if (r == null || !context.mounted) return;
    final today = api.now().toUtc().add(const Duration(hours: 8));
    await runAction(
      context,
      () => api.recordSupplierPayment(
        st.summary.companyId,
        st.summary.wholesalerId,
        amountSen: r.amountSen,
        paidOn: DateTime(today.year, today.month, today.day),
        reference: r.reference,
        statementId: st.summary.id,
      ),
      success: l.payRecorded,
    );
    refreshReceiving(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return AsyncBody(
      value: ref.watch(supplierStatementProvider(statementId)),
      onRetry: () => ref.invalidate(supplierStatementProvider(statementId)),
      builder: (st) {
        final s = st.summary;
        return ListView(
          children: [
            PageHeader(
              title: s.statementNo,
              subtitle: l.stmtSubtitle(s.wholesalerName, fmtMonth(s.periodMonth)),
              actions: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/statements'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l.navStatements),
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
                              StatementTag(settled: s.isSettled),
                              Text(formatRm(s.dueSen), key: const Key('stmt-due'), style: t.titleLarge),
                              Muted(l.stmtTotals(formatRm(s.totalSen), formatRm(s.paidSen))),
                            ],
                          ),
                          if (st.canRecordPayment)
                            FilledButton.icon(
                              key: const Key('stmt-record-payment'),
                              onPressed: () => _record(context, ref, st),
                              icon: const Icon(Icons.payments_outlined),
                              label: Text(l.payRecord),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DataPanel(
                    title: l.stmtInvoices,
                    actionsWidth: 90,
                    columns: [
                      DataCol(l.invColNo, flex: 3),
                      DataCol(l.colPoNo, flex: 3),
                      DataCol(l.invColDue, flex: 3),
                      DataCol(l.colAmount, flex: 3, end: true),
                      DataCol(l.stmtColDue, flex: 3, end: true),
                      DataCol(l.colStatus, flex: 3),
                    ],
                    rows: [
                      for (final i in st.lines)
                        DataLine(
                          key: Key('stmt-line-${i.invoiceNo}'),
                          cells: [
                            Text(i.invoiceNo ?? '—', style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(i.poNo),
                            Text(fmtDay(i.dueDate)),
                            Text(formatRm(i.totalSen)),
                            Text(formatRm(i.dueSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                            InvoiceStatusTag(status: i.status),
                          ],
                          actions: [
                            TextButton(onPressed: () => context.go('/invoices/${i.invoiceId}'), child: Text(l.open)),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PaymentsPanel(payments: st.payments),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.dueSen, required this.supplier});

  final int dueSen;
  final String supplier;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  late final _amount = TextEditingController(text: senToInput(widget.dueSen));
  final _reference = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.payRecordTitle(widget.supplier)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.payRecordHelp, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            TextField(
              key: const Key('pay-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.colAmount, prefixText: 'RM ', errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('pay-reference'),
              controller: _reference,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: l.payColReference,
                helperText: l.payReferenceHelp,
                counterText: '',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('dialog-ok'),
          onPressed: () {
            final sen = parseRmToSen(_amount.text);
            if (sen == null) {
              setState(() => _error = l.errInvalidValue);
              return;
            }
            Navigator.pop(context, (amountSen: sen, reference: _reference.text));
          },
          child: Text(l.payRecord),
        ),
      ],
    );
  }
}
