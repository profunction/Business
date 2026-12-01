import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../app/l10n_x.dart';
import '../app/procure_text.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import 'common.dart';

/// 审批助手：系统照固定规则查出来的警告（拆单、超预算、价钱偏高……）+ AI 把它写成的说明。
/// 警告和数字都是数据库算的；AI 只写说明和一个「建议」，批不批由人决定。
class InsightsPanel extends ConsumerWidget {
  const InsightsPanel({super.key, required this.requisition, required this.aiEnabled});

  final Requisition requisition;

  /// 公司的方案有没有 AI 审批助手
  final bool aiEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final i = requisition.insights;
    if (i == null) return const SizedBox.shrink();
    return Card(
      key: const Key('insights-panel'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.fact_check_outlined, size: 20, color: ProcureTheme.seed),
                const SizedBox(width: 8),
                Expanded(child: Text(l.assistantTitle, style: t.titleMedium)),
              ],
            ),
            const SizedBox(height: 2),
            Text(l.assistantHint, style: t.bodySmall),
            const SizedBox(height: 12),
            if (i.flags.isEmpty)
              Row(
                children: [
                  const Icon(Icons.check_circle_outline, size: 18, color: ProcureTheme.good),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.assistantNoFlags)),
                ],
              )
            else
              for (final (n, f) in i.flags.indexed) ...[if (n > 0) const SizedBox(height: 10), _FlagRow(flag: f)],
            if (i.budget != null) ...[const SizedBox(height: 14), _BudgetBar(budget: i.budget!)],
            if (i.autoApproveBlocked) ...[const SizedBox(height: 12), Text(l.assistantAutoBlocked, style: t.bodySmall)],
            if (i.flags.isNotEmpty) ...[
              const Divider(height: 28),
              _AiSection(requisition: requisition, enabled: aiEnabled),
            ],
          ],
        ),
      ),
    );
  }
}

class _FlagRow extends StatelessWidget {
  const _FlagRow({required this.flag});

  final InsightFlag flag;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = ProcureColors.severity(flag.severity);
    return Row(
      key: Key('flag-${flag.code}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(ProcureColors.severityIcon(flag.severity), size: 18, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.flagTitle(flag.code), style: const TextStyle(fontWeight: FontWeight.w600)),
                  Tag(l.severity(flag.severity), color: color),
                  if (flag.lineNo != null) Muted(l.lineNo(flag.lineNo!)),
                ],
              ),
              const SizedBox(height: 2),
              Text(l.flagBody(flag), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// 预算：用了多少、批了这张之后剩多少
class _BudgetBar extends StatelessWidget {
  const _BudgetBar({required this.budget});

  final InsightBudget budget;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final over = budget.afterSen < 0;
    final after = budget.amountSen - budget.afterSen;
    final ratio = budget.amountSen <= 0 ? 0.0 : (after / budget.amountSen).clamp(0.0, 1.0);
    final color = over ? ProcureTheme.problem : ProcureTheme.seed;
    return Column(
      key: const Key('insights-budget'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          over
              ? l.budgetAfterOver(formatRm(budget.amountSen), formatRm(-budget.afterSen))
              : l.budgetAfterLeft(formatRm(budget.amountSen), formatRm(budget.afterSen)),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: over ? ProcureTheme.problem : null),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            color: color,
            backgroundColor: ProcureTheme.border,
          ),
        ),
      ],
    );
  }
}

/// AI 写的说明：申请单里已经有（同一份警告写过）就直接用；没有就叫 Edge Function 写
class _AiSection extends ConsumerWidget {
  const _AiSection({required this.requisition, required this.enabled});

  final Requisition requisition;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final header = Row(
      children: [
        const Icon(Icons.auto_awesome_outlined, size: 18, color: ProcureTheme.seed),
        const SizedBox(width: 8),
        Expanded(child: Text(l.aiTitle, style: t.titleSmall)),
      ],
    );
    if (!enabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 4),
          Text(l.aiNotInPlan, style: t.bodySmall),
        ],
      );
    }
    final stored = requisition.aiBrief;
    if (stored != null) return _Brief(header: header, brief: stored, requisitionId: requisition.id);
    final value = ref.watch(approverBriefProvider(requisition.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 6),
        value.when(
          loading: () => Row(
            children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 10),
              Expanded(child: Text(l.aiWriting, style: t.bodySmall)),
            ],
          ),
          error: (e, _) => _AiMessage(
            key: const Key('ai-error'),
            text: switch (e is AppError ? e.code : '') {
              'AI_NOT_CONFIGURED' => l.aiNotConfigured,
              'TOO_MANY_AI_RUNS' => l.aiTooMany,
              'PLAN_FEATURE_REQUIRED' => l.aiNotInPlan,
              _ => l.aiFailed,
            },
            onRetry: () => ref.invalidate(approverBriefProvider(requisition.id)),
          ),
          data: (r) => switch (r.state) {
            AiBriefState.ready when r.brief != null => _BriefBody(brief: r.brief!),
            AiBriefState.pending => _AiMessage(
              text: l.aiPending,
              onRetry: () => ref.invalidate(requisitionProvider(requisition.id)),
            ),
            _ => Text(l.assistantNoFlags, style: t.bodySmall),
          },
        ),
      ],
    );
  }
}

class _AiMessage extends StatelessWidget {
  const _AiMessage({super.key, required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(text, style: Theme.of(context).textTheme.bodySmall),
        TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ],
    );
  }
}

class _Brief extends ConsumerStatefulWidget {
  const _Brief({required this.header, required this.brief, required this.requisitionId});

  final Widget header;
  final AiBrief brief;
  final String requisitionId;

  @override
  ConsumerState<_Brief> createState() => _BriefState();
}

class _BriefState extends ConsumerState<_Brief> {
  bool _busy = false;

  /// 「重新分析」：叫 AI 再写一次（占用量），写好重读申请单
  Future<void> _again() async {
    setState(() => _busy = true);
    await runAction(context, () async {
      await ref.read(apiProvider).requestApproverBrief(widget.requisitionId, force: true);
      ref.invalidate(requisitionProvider(widget.requisitionId));
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.header,
        const SizedBox(height: 8),
        _BriefBody(brief: widget.brief),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('ai-again'),
            onPressed: _busy ? null : _again,
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(context.l10n.aiAgain),
          ),
        ),
      ],
    );
  }
}

class _BriefBody extends StatelessWidget {
  const _BriefBody({required this.brief});

  final AiBrief brief;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final color = switch (brief.recommendation) {
      AiRecommendation.approve => ProcureTheme.good,
      AiRecommendation.review => ProcureTheme.caution,
      AiRecommendation.reject => ProcureTheme.problem,
    };
    return Column(
      key: const Key('ai-brief'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Tag(l.aiSuggests(l.recommendation(brief.recommendation)), color: color),
            Text(l.aiYouDecide, style: t.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        Text(brief.summary.of(l.lang)),
        for (final p in brief.points)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 8),
                  child: Icon(Icons.circle, size: 5, color: ProcureTheme.textSecondary),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${l.flagTitle(p.code)}${p.lineNo == null ? '' : ' · ${l.lineNo(p.lineNo!)}'}  ',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(text: p.text.of(l.lang)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
