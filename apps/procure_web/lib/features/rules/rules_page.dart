import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 审批规则：一张申请单送出时，从上到下找第一条全部条件都符合的规则，照它的层去批。
/// 都不符合 = 默认一层（审批人）。只有 admin 能改；其他人可以看（知道谁会批）
class RulesPage extends ConsumerWidget {
  const RulesPage({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref, String companyId, List<ApprovalRule> rules) async {
    await runAction(
      context,
      () => ref.read(apiProvider).setApprovalRules(companyId, rules),
      success: context.l10n.rulesSaved,
    );
    ref.invalidate(approvalRulesProvider(companyId));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, CompanyContext c, ApprovalRulesData d, int? index) async {
    final members = c.isAdmin ? (await ref.read(membersProvider(c.company.id).future)).members : <CompanyMember>[];
    if (!context.mounted) return;
    final rule = await showDialog<ApprovalRule>(
      context: context,
      builder: (_) => _RuleDialog(
        rule: index == null ? null : d.rules[index],
        nextPriority: d.rules.isEmpty ? 10 : d.rules.map((r) => r.priority).reduce((a, b) => a > b ? a : b) + 10,
        data: d,
        sites: c.activeSites,
        members: members.where((m) => m.isActive).toList(),
      ),
    );
    if (rule == null || !context.mounted) return;
    final next = [...d.rules];
    index == null ? next.add(rule) : next[index] = rule;
    next.sort((a, b) => a.priority.compareTo(b.priority));
    await _save(context, ref, c.company.id, next);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) => AsyncBody(
        value: ref.watch(approvalRulesProvider(c.company.id)),
        onRetry: () => ref.invalidate(approvalRulesProvider(c.company.id)),
        builder: (d) {
          String siteName(String id) => c.sites.where((s) => s.id == id).firstOrNull?.name ?? '?';
          String catName(String id) => d.categories.where((x) => x.id == id).firstOrNull?.name.of(l.lang) ?? '?';
          final sep = l.lang == 'zh' ? '、' : ', ';
          return ListView(
            children: [
              PageHeader(
                title: l.navRules,
                subtitle: l.rulesHint,
                actions: [
                  if (c.isAdmin)
                    FilledButton.icon(
                      key: const Key('rule-add'),
                      onPressed: () => _edit(context, ref, c, d, null),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l.ruleAdd),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: DataPanel(
                  empty: l.rulesEmpty,
                  actionsWidth: 110,
                  columns: [
                    DataCol(l.ruleOrder, flex: 1),
                    DataCol(l.ruleName, flex: 5),
                    DataCol(l.ruleWhen, flex: 6),
                    DataCol(l.ruleWho, flex: 5),
                  ],
                  rows: [
                    for (final (i, r) in d.rules.indexed)
                      DataLine(
                        key: Key('rule-$i'),
                        dim: !r.isActive,
                        cells: [
                          Text('${i + 1}'),
                          Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            [
                              if (r.minTotalSen != null && r.maxTotalSen != null)
                                l.ruleBetween(formatRm(r.minTotalSen!), formatRm(r.maxTotalSen!))
                              else if (r.maxTotalSen != null)
                                l.ruleUpTo(formatRm(r.maxTotalSen!))
                              else if (r.minTotalSen != null)
                                l.ruleFrom(formatRm(r.minTotalSen!)),
                              if (r.shopIds.isNotEmpty) r.shopIds.map(siteName).join(sep),
                              if (r.categoryIds.isNotEmpty) r.categoryIds.map(catName).join(sep),
                              if (r.overBudgetOnly) l.ruleOverBudget,
                            ].join(' · ').ifEmpty(l.ruleAny),
                          ),
                          r.autoApprove
                              ? Tag(l.ruleAuto, color: ProcureTheme.good, icon: Icons.bolt)
                              : Text(
                                  r.steps
                                      .map((s) => s.approverName ?? l.role(s.approverRole ?? CompanyRole.approver))
                                      .join(' → '),
                                ),
                        ],
                        actions: [
                          if (c.isAdmin) ...[
                            IconButton(
                              key: Key('rule-edit-$i'),
                              tooltip: l.edit,
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _edit(context, ref, c, d, i),
                            ),
                            IconButton(
                              key: Key('rule-delete-$i'),
                              tooltip: l.remove,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                if (!await showConfirmDialog(context, title: l.ruleDeleteTitle(r.name))) return;
                                if (!context.mounted) return;
                                await _save(context, ref, c.company.id, [...d.rules]..removeAt(i));
                              },
                            ),
                          ],
                        ],
                      ),
                  ],
                  footer: d.multiTier ? l.rulesFooter : '${l.rulesFooter} ${l.rulesSingleTier}',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class _RuleDialog extends StatefulWidget {
  const _RuleDialog({
    required this.rule,
    required this.nextPriority,
    required this.data,
    required this.sites,
    required this.members,
  });

  final ApprovalRule? rule;
  final int nextPriority;
  final ApprovalRulesData data;
  final List<CompanySite> sites;
  final List<CompanyMember> members;

  @override
  State<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends State<_RuleDialog> {
  late final _name = TextEditingController(text: widget.rule?.name ?? '');
  late final _priority = TextEditingController(text: '${widget.rule?.priority ?? widget.nextPriority}');
  late final _min = TextEditingController(text: _rm(widget.rule?.minTotalSen));
  late final _max = TextEditingController(text: _rm(widget.rule?.maxTotalSen));
  late final Set<String> _sites = {...?widget.rule?.shopIds};
  late final Set<String> _cats = {...?widget.rule?.categoryIds};
  late bool _overBudget = widget.rule?.overBudgetOnly ?? false;
  late bool _auto = widget.rule?.autoApprove ?? false;
  late bool _active = widget.rule?.isActive ?? true;

  /// 每一层：`role:approver` / `user:<id>`
  late final List<String> _steps = [
    for (final s in widget.rule?.steps ?? const [ApprovalRuleStep(approverRole: CompanyRole.approver)])
      s.approverUserId != null ? 'user:${s.approverUserId}' : 'role:${(s.approverRole ?? CompanyRole.approver).name}',
  ];
  String? _error;

  static String _rm(int? sen) => sen == null ? '' : senToInput(sen);

  @override
  void dispose() {
    for (final c in [_name, _priority, _min, _max]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ok() {
    final l = context.l10n;
    int? amount(TextEditingController c) => c.text.trim().isEmpty ? null : parseRmToSen(c.text);
    final min = amount(_min), max = amount(_max);
    final error = _name.text.trim().isEmpty
        ? l.ruleNeedName
        : (_min.text.trim().isNotEmpty && min == null) ||
              (_max.text.trim().isNotEmpty && max == null) ||
              (min != null && max != null && min > max)
        ? l.ruleBadAmount
        : !_auto && _steps.isEmpty
        ? l.ruleNeedStep
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(
      context,
      ApprovalRule(
        name: _name.text.trim(),
        priority: int.tryParse(_priority.text.trim()) ?? widget.nextPriority,
        isActive: _active,
        minTotalSen: min,
        maxTotalSen: max,
        shopIds: _sites.toList(),
        categoryIds: _cats.toList(),
        overBudgetOnly: _overBudget,
        autoApprove: _auto,
        steps: [
          for (final s in _steps)
            s.startsWith('user:')
                ? ApprovalRuleStep(approverUserId: s.substring(5))
                : ApprovalRuleStep(approverRole: companyRoleFrom(s.substring(5))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final canAddStep = _steps.length < (widget.data.multiTier ? 5 : 1);
    final who = <DropdownMenuItem<String>>[
      for (final r in [CompanyRole.approver, CompanyRole.finance, CompanyRole.admin])
        DropdownMenuItem(value: 'role:${r.name}', child: Text(l.ruleStepRole(l.role(r)))),
      for (final m in widget.members)
        DropdownMenuItem(
          value: 'user:${m.userId}',
          child: Text(m.fullName ?? formatMalaysianMobile(m.phone), overflow: TextOverflow.ellipsis),
        ),
    ];
    return AlertDialog(
      title: Text(widget.rule == null ? l.ruleAdd : l.ruleEdit),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      key: const Key('rule-name'),
                      controller: _name,
                      maxLength: 80,
                      decoration: InputDecoration(labelText: l.ruleName, counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('rule-priority'),
                      controller: _priority,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.rulePriority),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(l.rulePriorityHelp, style: t.bodySmall),
              const SizedBox(height: 16),
              Text(l.ruleWhen, style: t.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('rule-min'),
                      controller: _min,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l.ruleMin, prefixText: 'RM '),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('rule-max'),
                      controller: _max,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l.ruleMax, prefixText: 'RM '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(l.ruleSites, style: t.bodySmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in widget.sites)
                    FilterChip(
                      label: Text(s.name),
                      selected: _sites.contains(s.id),
                      onSelected: (v) => setState(() => v ? _sites.add(s.id) : _sites.remove(s.id)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(l.ruleCategories, style: t.bodySmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.data.categories)
                    FilterChip(
                      label: Text(c.name.of(l.lang)),
                      selected: _cats.contains(c.id),
                      onSelected: (v) => setState(() => v ? _cats.add(c.id) : _cats.remove(c.id)),
                    ),
                ],
              ),
              SwitchListTile(
                key: const Key('rule-over-budget'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.ruleOverBudgetOnly),
                subtitle: widget.data.budgets ? null : Text(l.ruleNeedsBudgetPlan),
                value: _overBudget,
                onChanged: widget.data.budgets ? (v) => setState(() => _overBudget = v) : null,
              ),
              const Divider(),
              Text(l.ruleWho, style: t.titleSmall),
              SwitchListTile(
                key: const Key('rule-auto'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.ruleAutoSwitch),
                subtitle: Text(l.ruleAutoHelp),
                value: _auto,
                onChanged: (v) => setState(() => _auto = v),
              ),
              if (!_auto) ...[
                for (final (i, s) in _steps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(width: 64, child: Text(l.stepNo(i + 1))),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: Key('rule-step-$i'),
                            initialValue: who.any((w) => w.value == s) ? s : 'role:approver',
                            isExpanded: true,
                            items: who,
                            onChanged: (v) => setState(() => _steps[i] = v ?? s),
                          ),
                        ),
                        IconButton(
                          tooltip: l.remove,
                          icon: const Icon(Icons.close),
                          onPressed: _steps.length <= 1 ? null : () => setState(() => _steps.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('rule-add-step'),
                    onPressed: canAddStep ? () => setState(() => _steps.add('role:finance')) : null,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(widget.data.multiTier ? l.ruleAddStep : l.rulesSingleTier),
                  ),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.ruleActive),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(key: const Key('dialog-ok'), onPressed: _ok, child: Text(l.save)),
      ],
    );
  }
}
