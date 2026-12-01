import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'company_providers.dart';
import 'company_text.dart';

/// 一张申请单（手机）。
///   等我批的：上面是系统查到的地方（审批助手）+ AI 说明，下面三个大按钮「批准」「退回」「不批」。
///   我的草稿 / 被退回的：＋／－ 改数量，「送出审批」。
///   其他：看进度（等谁批、采购单发了没有）。
/// 警告是数据库的固定规则查的；AI 只写说明，批不批由人按。
class CompanyRequisitionPage extends ConsumerStatefulWidget {
  const CompanyRequisitionPage({super.key, required this.requisitionId});

  final String requisitionId;

  @override
  ConsumerState<CompanyRequisitionPage> createState() => _CompanyRequisitionPageState();
}

class _CompanyRequisitionPageState extends ConsumerState<CompanyRequisitionPage> {
  bool _busy = false;

  String get _id => widget.requisitionId;

  Future<bool> _run(Future<void> Function() action, {String? done}) async {
    final l = context.l10n;
    setState(() => _busy = true);
    var ok = false;
    try {
      await action();
      ok = true;
      if (mounted && done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
    } finally {
      if (mounted) {
        refreshCompany(ref, requisitionId: _id);
        setState(() => _busy = false);
      }
    }
    return ok;
  }

  Future<void> _approve(Requisition r) async {
    final l = context.l10n;
    final step = r.summary.currentStep;
    if (step == null) return;
    final ok = await confirmDialog(
      context,
      title: l.companyApproveTitle(formatRm(r.totalSen)),
      confirmLabel: l.companyApprove,
      content: r.insights?.hasHigh == true ? Text(l.companyApproveHighWarning) : null,
    );
    if (!ok || !mounted) return;
    await _run(() => ref.read(apiProvider).approveRequisition(r.id, step), done: l.companyApproved);
  }

  /// 退回 / 不批：一定要写原因
  Future<void> _decide(Requisition r, {required bool reject}) async {
    final l = context.l10n;
    final step = r.summary.currentStep;
    if (step == null) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReasonDialog(
        title: reject ? l.companyRejectTitle : l.companyReturnTitle,
        help: reject ? l.companyRejectHelp : l.companyReturnHelp,
        confirmLabel: reject ? l.companyReject : l.companyReturn,
      ),
    );
    if (reason == null || !mounted) return;
    final api = ref.read(apiProvider);
    await _run(
      () => reject ? api.rejectRequisition(r.id, step, reason) : api.returnRequisition(r.id, step, reason),
      done: reject ? l.companyRejected : l.companyReturned,
    );
  }

  Future<void> _setQty(Requisition r, RequisitionLine line, int qty) => _run(
    () => ref.read(apiProvider).saveRequisitionLines(r.id, [
      for (final x in r.lines)
        if (x.id != line.id) x.toDraft() else if (qty > 0) x.toDraft(qty: qty),
    ]),
  );

  Future<void> _submit(Requisition r) async {
    final l = context.l10n;
    SubmitResult? out;
    final ok = await _run(
      () async => out = await ref.read(apiProvider).submitRequisition(r.id, expectedTotalSen: r.totalSen),
    );
    if (ok && mounted && out != null) {
      showMessage(
        context,
        out!.status == RequisitionStatus.pendingApproval ? l.companySubmitted : l.companySubmittedAuto,
      );
    }
  }

  Future<void> _cancel(Requisition r) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l.companyCancelTitle,
      confirmLabel: l.companyCancelConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run(() => ref.read(apiProvider).cancelRequisition(r.id), done: l.companyCancelled);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(companyRequisitionProvider(_id));
    final r = value.value;
    return Scaffold(
      appBar: AppBar(title: Text(r?.prNo ?? l.companyRequisition)),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(companyRequisitionProvider(_id)),
        builder: (r) => _Body(requisition: r, busy: _busy, onQty: (line, qty) => _setQty(r, line, qty)),
      ),
      bottomNavigationBar: r == null ? null : _bottom(r),
    );
  }

  Widget? _bottom(Requisition r) {
    final l = context.l10n;
    final a = r.actions;
    if (a.canApprove) {
      // 大按钮：批准一整排；退回、不批在下面各一半
      return BottomAction(
        above: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              key: const Key('company-approve'),
              style: FilledButton.styleFrom(backgroundColor: AppTheme.confirm),
              onPressed: _busy ? null : () => _approve(r),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(l.companyApprove),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  key: const Key('company-return'),
                  onPressed: _busy ? null : () => _decide(r, reject: false),
                  icon: const Icon(Icons.undo),
                  label: Text(l.companyReturn),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  key: const Key('company-reject'),
                  style: OutlinedButton.styleFrom(foregroundColor: AppTheme.problem),
                  onPressed: _busy ? null : () => _decide(r, reject: true),
                  icon: const Icon(Icons.block),
                  label: Text(l.companyReject),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (a.canSubmit) {
      final can = r.quote?.canSubmit ?? false;
      return BottomAction(
        above: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: Text(l.companyTotal, style: Theme.of(context).textTheme.bodyLarge)),
              Text(
                formatRm(r.totalSen),
                key: const Key('company-total'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
        child: Row(
          children: [
            if (a.canCancel) ...[
              TextButton(
                key: const Key('company-cancel'),
                style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: _busy ? null : () => _cancel(r),
                child: Text(l.companyCancelShort),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: BusyButton(
                key: const Key('company-submit'),
                label: l.companySubmit,
                busy: _busy,
                onPressed: can ? () => _submit(r) : null,
              ),
            ),
          ],
        ),
      );
    }
    return null;
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.requisition, required this.busy, required this.onQty});

  final Requisition requisition;
  final bool busy;
  final void Function(RequisitionLine line, int qty) onQty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final r = requisition;
    final s = r.summary;
    final q = r.quote;
    final step = r.currentStep;
    final note = r.status == RequisitionStatus.returned || r.status == RequisitionStatus.rejected
        ? r.lastDecisionNote
        : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.title != null) Text(s.title!, style: t.titleLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(formatRm(r.totalSen), style: t.headlineSmall),
                    TagChip(label: l.companyReqStatus(r.status), color: companyReqColor(r.status)),
                  ],
                ),
                const SizedBox(height: 8),
                InfoLine(icon: Icons.store_outlined, text: s.shopName),
                InfoLine(icon: Icons.person_outline, text: l.companyRequestedBy(s.requesterName)),
                if (s.neededBy != null) InfoLine(icon: Icons.event, text: l.companyNeededBy(l.date(s.neededBy!))),
                if (r.note != null) InfoLine(icon: Icons.notes, text: r.note!),
                if (r.status == RequisitionStatus.pendingApproval && step != null)
                  InfoLine(
                    icon: Icons.hourglass_top,
                    color: AppTheme.caution,
                    text: l.companyStepOf(step.stepNo, r.approvals.length),
                  ),
              ],
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 12),
          NoticeBanner(
            key: const Key('company-return-note'),
            color: r.status == RequisitionStatus.rejected ? AppTheme.problemBg : AppTheme.warningBg,
            icon: Icons.undo,
            text: r.status == RequisitionStatus.rejected
                ? l.companyRejectedBecause(note)
                : l.companyReturnedBecause(note),
          ),
        ],
        if (r.insights != null && !r.isEditable) ...[const SizedBox(height: 12), _Assistant(requisition: r)],
        SectionHeader(title: l.companyLines(r.lines.where((x) => x.status != 'cancelled').length)),
        GroupedCard(
          children: [
            for (final line in r.lines.where((x) => x.status != 'cancelled'))
              Padding(
                key: Key('company-line-${line.lineNo}'),
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(line.description, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                          if (line.wholesalerName != null)
                            Text(
                              line.wholesalerName!,
                              style: t.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            line.unitPriceSen == null
                                ? l.companyNoPrice
                                : '${l.pricePerSellUnit(formatRm(line.unitPriceSen!), l.unit(line.unit))} × ${line.qty}',
                            style: t.bodySmall,
                          ),
                          if (r.isEditable && q?.problemOf(line.productId) != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: TagChip(
                                label: q!.problemOf(line.productId) == CartProblem.belowMinQty
                                    ? l.companyMinQty(line.minOrderQty ?? 1, l.unit(line.unit))
                                    : l.companyProblem(q.problemOf(line.productId)!),
                                color: AppTheme.problem,
                                icon: Icons.error_outline,
                              ),
                            ),
                          if (line.poNo != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: TagChip(label: line.poNo!, color: AppTheme.confirm, icon: Icons.receipt_long),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (r.actions.canEdit)
                      QtyStepper(value: line.qty, min: 0, onChanged: busy ? null : (v) => onQty(line, v))
                    else
                      Text(line.lineTotalSen == null ? '—' : formatRm(line.lineTotalSen!), style: t.titleSmall),
                  ],
                ),
              ),
          ],
        ),
        if (r.isEditable)
          for (final g in q?.catalog.groups ?? const <CartGroup>[])
            if (g.problem == CartProblem.belowMinOrder)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: NoticeBanner(
                  color: AppTheme.warningBg,
                  icon: Icons.info_outline,
                  text: l.companyGroupShort(g.wholesalerName, formatRm(g.shortBySen)),
                ),
              ),
        if (r.actions.canEdit)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              key: const Key('company-add-more'),
              onPressed: () => context.push('/company/browse/${s.shopId}'),
              icon: const Icon(Icons.add),
              label: Text(l.companyAddMore),
            ),
          ),
        if (r.approvals.isNotEmpty && !r.actions.canApprove) ...[
          SectionHeader(title: l.companyApprovalSteps),
          GroupedCard(
            children: [
              for (final a in r.approvals)
                ListTile(
                  dense: true,
                  leading: Icon(
                    a.decision == ApprovalDecision.approved
                        ? Icons.check_circle
                        : a.decision == ApprovalDecision.rejected
                        ? Icons.cancel
                        : Icons.radio_button_unchecked,
                    color: a.decision == ApprovalDecision.approved
                        ? AppTheme.confirm
                        : a.decision == ApprovalDecision.rejected
                        ? AppTheme.problem
                        : AppTheme.borderStrong,
                  ),
                  title: Text(
                    l.companyStepLine(
                      a.stepNo,
                      a.isAuto
                          ? l.companyStepAuto
                          : a.decidedByName ??
                                a.approverName ??
                                switch (a.approverRole) {
                                  CompanyRole.finance => l.companyRoleFinance,
                                  CompanyRole.admin => l.companyRoleAdmin,
                                  _ => l.companyRoleApprover,
                                },
                    ),
                  ),
                  subtitle: a.comment != null && !a.isAuto ? Text(a.comment!) : null,
                ),
            ],
          ),
        ],
        if (r.purchaseOrders.isNotEmpty) ...[
          SectionHeader(title: l.companyPurchaseOrders),
          GroupedCard(
            children: [
              for (final p in r.purchaseOrders)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text('${p.poNo} · ${formatRm(p.totalSen)}'),
                  subtitle: Text('${p.wholesalerName} · ${l.status(p.orderStatus)}'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 审批助手：系统查到的地方（颜色 + 文字说轻重）+ AI 说明
class _Assistant extends ConsumerWidget {
  const _Assistant({required this.requisition});

  final Requisition requisition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final i = requisition.insights!;
    return Card(
      key: const Key('company-assistant'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.fact_check_outlined, color: AppTheme.seed),
                const SizedBox(width: 8),
                Expanded(child: Text(l.companyAssistant, style: t.titleMedium)),
              ],
            ),
            Text(l.companyAssistantHint, style: t.bodySmall),
            const SizedBox(height: 10),
            if (i.flags.isEmpty)
              InfoLine(icon: Icons.check_circle_outline, color: AppTheme.confirm, text: l.companyNoFlags)
            else
              for (final f in i.flags)
                Padding(
                  key: Key('company-flag-${f.code}'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        f.severity == FlagSeverity.high
                            ? Icons.error_outline
                            : f.severity == FlagSeverity.medium
                            ? Icons.warning_amber
                            : Icons.info_outline,
                        size: 20,
                        color: companySeverityColor(f.severity),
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
                                Text(l.companyFlagTitle(f.code), style: t.titleSmall),
                                TagChip(label: l.companySeverity(f.severity), color: companySeverityColor(f.severity)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(l.companyFlagBody(f), style: t.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            if (i.flags.isNotEmpty) ...[const Divider(height: 20), _Ai(requisition: requisition)],
          ],
        ),
      ),
    );
  }
}

class _Ai extends ConsumerWidget {
  const _Ai({required this.requisition});

  final Requisition requisition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    Widget brief(AiBrief b) => Column(
      key: const Key('company-ai-brief'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TagChip(
              label: l.companyAiSuggests(l.companyRecommendation(b.recommendation)),
              color: switch (b.recommendation) {
                AiRecommendation.approve => AppTheme.confirm,
                AiRecommendation.review => AppTheme.caution,
                AiRecommendation.reject => AppTheme.problem,
              },
              icon: Icons.auto_awesome,
            ),
            Text(l.companyAiYouDecide, style: t.bodySmall),
          ],
        ),
        const SizedBox(height: 6),
        Text(b.summary.of(l.lang), style: t.bodyMedium),
      ],
    );
    final stored = requisition.aiBrief;
    if (stored != null) return brief(stored);
    return ref
        .watch(companyBriefProvider(requisition.id))
        .when(
          loading: () => Text(l.companyAiWriting, style: t.bodySmall),
          // AI 没设定 / 太忙 / 方案没有：上面的警告照样看得到，这里只说一句
          error: (_, _) => Text(l.companyAiUnavailable, key: const Key('company-ai-unavailable'), style: t.bodySmall),
          data: (res) => res.brief != null
              ? brief(res.brief!)
              : Text(res.state == AiBriefState.pending ? l.companyAiWriting : l.companyNoFlags, style: t.bodySmall),
        );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title, required this.help, required this.confirmLabel});

  final String title;
  final String help;
  final String confirmLabel;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.help),
          const SizedBox(height: 12),
          TextField(
            key: const Key('company-reason'),
            controller: _c,
            autofocus: true,
            maxLines: 3,
            maxLength: 500,
            decoration: InputDecoration(labelText: l.companyReason, errorText: _error, counterText: ''),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('company-reason-ok'),
          onPressed: () {
            if (_c.text.trim().isEmpty) {
              setState(() => _error = l.companyReasonRequired);
              return;
            }
            Navigator.pop(context, _c.text.trim());
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
