import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 供应商和赊账：每一家买过的批发商——货到付款还是记账几天、额度、已经用了多少；向批发商申请记账
class SuppliersPage extends ConsumerWidget {
  const SuppliersPage({super.key});

  Future<void> _request(BuildContext context, WidgetRef ref, CreditTerms t) async {
    final l = context.l10n;
    final r = await showDialog<({int days, int? limitSen})>(
      context: context,
      builder: (_) => _RequestDialog(terms: t),
    );
    if (r == null || !context.mounted) return;
    await runAction(
      context,
      () => ref
          .read(apiProvider)
          .requestCreditTerms(t.companyId, t.wholesalerId, creditDays: r.days, creditLimitSen: r.limitSen),
      success: l.creditRequested,
    );
    refreshReceiving(ref);
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref, CreditTerms t) async {
    final l = context.l10n;
    if (!await showConfirmDialog(context, title: l.creditRevokeTitle(t.wholesalerName), body: l.creditRevokeBody)) {
      return;
    }
    if (!context.mounted) return;
    await runAction(
      context,
      () => ref.read(apiProvider).revokeCreditTerms(t.companyId, t.wholesalerId),
      success: l.creditRevoked,
    );
    refreshReceiving(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        final id = c.company.id;
        return ListView(
          children: [
            PageHeader(title: l.navSuppliers, subtitle: l.creditHint),
            AsyncBody(
              value: ref.watch(creditTermsProvider(id)),
              onRetry: () => ref.invalidate(creditTermsProvider(id)),
              builder: (list) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  empty: l.creditEmpty,
                  actionsWidth: 200,
                  columns: [
                    DataCol(l.colSupplier, flex: 6),
                    DataCol(l.creditColTerms, flex: 5),
                    DataCol(l.creditColLimit, flex: 3, end: true),
                    DataCol(l.creditColUsed, flex: 3, end: true),
                    DataCol(l.creditColPending, flex: 5),
                  ],
                  rows: [
                    for (final t in list)
                      DataLine(
                        key: Key('credit-${t.wholesalerName}'),
                        cells: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(t.wholesalerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Muted(l.creditPoCount(t.poCount)),
                            ],
                          ),
                          Tag(
                            t.status == TermsStatus.approved ? l.poCreditDays(t.creditDays) : l.poCod,
                            color: t.status == TermsStatus.approved ? ProcureTheme.good : ProcureTheme.neutral,
                          ),
                          Text(
                            t.status != TermsStatus.approved
                                ? '—'
                                : (t.creditLimitSen == null ? l.creditNoLimit : formatRm(t.creditLimitSen!)),
                          ),
                          Text(formatRm(t.exposureSen)),
                          t.hasPending
                              ? Tag(
                                  l.creditPending(
                                    t.pendingCreditDays!,
                                    t.pendingCreditLimitSen == null
                                        ? l.creditNoLimit
                                        : formatRm(t.pendingCreditLimitSen!),
                                  ),
                                  color: ProcureTheme.caution,
                                  icon: Icons.hourglass_empty,
                                )
                              : Muted(switch (t.status) {
                                  TermsStatus.declined => l.creditDeclined,
                                  TermsStatus.revoked => l.creditRevokedState,
                                  _ => '',
                                }),
                        ],
                        actions: [
                          if (c.canSeeBilling) ...[
                            TextButton(
                              key: Key('credit-request-${t.wholesalerName}'),
                              onPressed: () => _request(context, ref, t),
                              child: Text(t.status == TermsStatus.approved ? l.creditChange : l.creditRequest),
                            ),
                            if (t.status == TermsStatus.approved)
                              TextButton(
                                key: Key('credit-revoke-${t.wholesalerName}'),
                                style: TextButton.styleFrom(foregroundColor: ProcureTheme.problem),
                                onPressed: () => _revoke(context, ref, t),
                                child: Text(l.creditRevoke),
                              ),
                          ],
                        ],
                      ),
                  ],
                  footer: l.creditFooter,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RequestDialog extends StatefulWidget {
  const _RequestDialog({required this.terms});

  final CreditTerms terms;

  @override
  State<_RequestDialog> createState() => _RequestDialogState();
}

class _RequestDialogState extends State<_RequestDialog> {
  late int _days = widget.terms.pendingCreditDays ?? (widget.terms.creditDays == 0 ? 30 : widget.terms.creditDays);
  late final _limit = TextEditingController(
    text: switch (widget.terms.pendingCreditLimitSen ?? widget.terms.creditLimitSen) {
      final int v => senToInput(v),
      _ => '',
    },
  );
  String? _error;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.creditRequestTitle(widget.terms.wholesalerName)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.creditRequestHelp, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in creditDayOptions)
                  ChoiceChip(
                    key: Key('credit-days-$d'),
                    label: Text(l.creditDaysOption(d)),
                    selected: _days == d,
                    onSelected: (_) => setState(() => _days = d),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('credit-limit'),
              controller: _limit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l.creditLimitLabel,
                prefixText: 'RM ',
                helperText: l.creditLimitHelp,
                errorText: _error,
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
            final text = _limit.text.trim();
            final sen = text.isEmpty ? null : parseRmToSen(text);
            if (text.isNotEmpty && sen == null) {
              setState(() => _error = l.errInvalidValue);
              return;
            }
            Navigator.pop(context, (days: _days, limitSen: sen));
          },
          child: Text(l.creditSend),
        ),
      ],
    );
  }
}
