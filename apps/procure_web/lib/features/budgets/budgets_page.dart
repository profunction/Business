import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 这个月的预算：每个分店 / 分类一个数字；已送达 + 已承诺（已批还没下单、发出还没送完）算用掉的。
/// admin、finance 可以改；申请单会超预算时审批助手会标出来
class BudgetsPage extends ConsumerWidget {
  const BudgetsPage({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    DateTime month,
    List<BudgetLine> list,
  ) async {
    await runAction(
      context,
      () => ref.read(apiProvider).setCompanyBudgets(companyId, month, list),
      success: context.l10n.budgetsSaved,
    );
    ref.invalidate(budgetsProvider(companyId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        if (!c.hasFeature(CompanyFeature.budgets)) {
          return ListView(
            children: [
              PageHeader(title: l.navBudgets, subtitle: l.budgetsHint),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l.budgetsNotInPlan, key: const Key('budgets-not-in-plan')),
              ),
            ],
          );
        }
        final canEdit = c.canSeeBilling;
        return AsyncBody(
          value: ref.watch(budgetsProvider(c.company.id)),
          onRetry: () => ref.invalidate(budgetsProvider(c.company.id)),
          builder: (b) {
            Future<void> add() async {
              final cats = (await ref.read(approvalRulesProvider(c.company.id).future)).categories;
              if (!context.mounted) return;
              final line = await showDialog<BudgetLine>(
                context: context,
                builder: (_) => _BudgetDialog(sites: c.activeSites, categories: cats),
              );
              if (line == null || !context.mounted) return;
              if (b.budgets.any((x) => x.shopId == line.shopId && x.categoryId == line.categoryId)) {
                showSnack(context, l.budgetDuplicate);
                return;
              }
              await _save(context, ref, c.company.id, b.periodMonth, [...b.budgets, line]);
            }

            return ListView(
              children: [
                PageHeader(
                  title: l.navBudgets,
                  subtitle: l.budgetsHint,
                  actions: [
                    if (canEdit)
                      FilledButton.icon(
                        key: const Key('budget-add'),
                        onPressed: add,
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l.budgetAdd),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: DataPanel(
                    title: l.budgetMonth(fmtDate(b.periodMonth).substring(0, 7)),
                    empty: l.budgetsEmpty,
                    actionsWidth: 110,
                    columns: [
                      DataCol(l.budgetScope, flex: 5),
                      DataCol(l.budgetAmount, flex: 2, end: true),
                      DataCol(l.budgetReceived, flex: 2, end: true),
                      DataCol(l.budgetCommitted, flex: 2, end: true),
                      DataCol(l.budgetRemaining, flex: 4),
                    ],
                    rows: [
                      for (final (i, x) in b.budgets.indexed)
                        DataLine(
                          key: Key('budget-$i'),
                          cells: [
                            Text(
                              [
                                x.shopName ?? l.budgetAllSites,
                                x.categoryName?.of(l.lang) ?? l.budgetAllCategories,
                              ].join(' · '),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(formatRm(x.amountSen)),
                            Text(formatRm(x.receivedSen)),
                            Text(formatRm(x.committedSen)),
                            _Remaining(line: x),
                          ],
                          actions: [
                            if (canEdit) ...[
                              IconButton(
                                key: Key('budget-edit-$i'),
                                tooltip: l.edit,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () async {
                                  final v = await showInputDialog(
                                    context,
                                    title: l.budgetEditTitle,
                                    label: l.budgetAmount,
                                    initial: senToInput(x.amountSen),
                                    keyboard: const TextInputType.numberWithOptions(decimal: true),
                                    validator: (s) => parseRmToSen(s) == null ? l.budgetBadAmount : null,
                                  );
                                  if (v == null || !context.mounted) return;
                                  await _save(context, ref, c.company.id, b.periodMonth, [
                                    for (final (n, y) in b.budgets.indexed)
                                      n == i
                                          ? BudgetLine(
                                              shopId: y.shopId,
                                              categoryId: y.categoryId,
                                              amountSen: parseRmToSen(v)!,
                                            )
                                          : y,
                                  ]);
                                },
                              ),
                              IconButton(
                                key: Key('budget-delete-$i'),
                                tooltip: l.remove,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (!await showConfirmDialog(context, title: l.budgetDeleteTitle)) return;
                                  if (!context.mounted) return;
                                  await _save(context, ref, c.company.id, b.periodMonth, [...b.budgets]..removeAt(i));
                                },
                              ),
                            ],
                          ],
                        ),
                    ],
                    footer: l.budgetsFooter,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// 剩多少（条 + 数字；超了变红）
class _Remaining extends StatelessWidget {
  const _Remaining({required this.line});

  final BudgetLine line;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final over = line.remainingSen < 0;
    final ratio = line.amountSen <= 0 ? 0.0 : (line.usedSen / line.amountSen).clamp(0.0, 1.0);
    final color = over ? ProcureTheme.problem : (ratio > 0.85 ? ProcureTheme.caution : ProcureTheme.seed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          over ? l.budgetOverBy(formatRm(-line.remainingSen)) : formatRm(line.remainingSen),
          style: TextStyle(fontWeight: FontWeight.w600, color: over ? ProcureTheme.problem : null),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              color: color,
              backgroundColor: ProcureTheme.border,
            ),
          ),
        ),
      ],
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.sites, required this.categories});

  final List<CompanySite> sites;
  final List<({String id, LocalizedName name, String? parentId})> categories;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  String _site = '';
  String _cat = '';
  final _amount = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.budgetAdd),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              key: const Key('budget-site'),
              initialValue: _site,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.colSite),
              items: [
                DropdownMenuItem(value: '', child: Text(l.budgetAllSites)),
                for (final s in widget.sites) DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (v) => setState(() => _site = v ?? ''),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('budget-category'),
              initialValue: _cat,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.budgetCategory),
              items: [
                DropdownMenuItem(value: '', child: Text(l.budgetAllCategories)),
                for (final c in widget.categories) DropdownMenuItem(value: c.id, child: Text(c.name.of(l.lang))),
              ],
              onChanged: (v) => setState(() => _cat = v ?? ''),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('budget-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.budgetAmount, prefixText: 'RM ', errorText: _error),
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
              setState(() => _error = l.budgetBadAmount);
              return;
            }
            Navigator.pop(
              context,
              BudgetLine(shopId: _site.isEmpty ? null : _site, categoryId: _cat.isEmpty ? null : _cat, amountSen: sen),
            );
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
