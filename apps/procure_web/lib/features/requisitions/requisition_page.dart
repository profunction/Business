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
import '../../widgets/insights_panel.dart';

/// 一张申请单。草稿 / 退回：改行、改数量、送出；等审批：审批助手 + 批准 / 退回 / 不批；
/// 批了：采购单（公司关掉自动发的话，admin 在这里发）；下面是时间线
class RequisitionPage extends ConsumerStatefulWidget {
  const RequisitionPage({super.key, required this.requisitionId});

  final String requisitionId;

  @override
  ConsumerState<RequisitionPage> createState() => _RequisitionPageState();
}

class _RequisitionPageState extends ConsumerState<RequisitionPage> {
  bool _busy = false;

  String get _id => widget.requisitionId;

  /// 做一件事，做完重读（失败也重读：别人可能刚改过）
  Future<bool> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    final ok = await runAction(context, action, success: success);
    if (mounted) {
      refreshProcurement(ref, requisitionId: _id);
      setState(() => _busy = false);
    }
    return ok;
  }

  Future<void> _saveLines(Requisition r, List<NewRequisitionLine> lines, {Json? header}) =>
      _run(() => ref.read(apiProvider).saveRequisitionLines(r.id, lines, header: header));

  Future<void> _setQty(Requisition r, RequisitionLine line, int qty) => _saveLines(r, [
    for (final l in r.lines)
      if (l.id != line.id) l.toDraft() else if (qty > 0) l.toDraft(qty: qty),
  ]);

  Future<void> _addFreeText(Requisition r) async {
    final line = await showDialog<NewRequisitionLine>(context: context, builder: (_) => const _FreeTextDialog());
    if (line == null || !mounted) return;
    await _saveLines(r, [for (final l in r.lines) l.toDraft(), line]);
  }

  Future<void> _editHeader(Requisition r) async {
    final header = await showDialog<Json>(
      context: context,
      builder: (_) => _HeaderDialog(requisition: r),
    );
    if (header == null || !mounted) return;
    await _saveLines(r, [for (final l in r.lines) l.toDraft()], header: header);
  }

  Future<void> _submit(Requisition r) async {
    final l = context.l10n;
    SubmitResult? out;
    final ok = await _run(
      () async => out = await ref.read(apiProvider).submitRequisition(r.id, expectedTotalSen: r.totalSen),
    );
    if (!ok || !mounted || out == null) return;
    showSnack(context, switch (out!.status) {
      RequisitionStatus.pendingApproval => l.reqSubmittedPending(out!.steps),
      _ => l.reqSubmittedAuto,
    });
  }

  Future<void> _approve(Requisition r) async {
    final l = context.l10n;
    final step = r.summary.currentStep;
    if (step == null) return;
    final comment = await showInputDialog(
      context,
      title: l.approveTitle(r.prNo),
      label: l.approveComment,
      help: r.insights?.hasHigh == true ? l.approveHighWarning : null,
      maxLines: 2,
    );
    if (comment == null || !mounted) return;
    await _run(() => ref.read(apiProvider).approveRequisition(r.id, step, comment: comment), success: l.approved);
  }

  Future<void> _decide(Requisition r, {required bool reject}) async {
    final l = context.l10n;
    final step = r.summary.currentStep;
    if (step == null) return;
    final reason = await showInputDialog(
      context,
      title: reject ? l.rejectTitle(r.prNo) : l.returnTitle(r.prNo),
      label: l.reasonLabel,
      help: reject ? l.rejectHelp : l.returnHelp,
      maxLines: 3,
      validator: (v) => v.trim().isEmpty ? l.reasonRequired : null,
    );
    if (reason == null || !mounted) return;
    final api = ref.read(apiProvider);
    await _run(
      () => reject ? api.rejectRequisition(r.id, step, reason) : api.returnRequisition(r.id, step, reason),
      success: reject ? l.rejected : l.returned,
    );
  }

  Future<void> _cancel(Requisition r) async {
    final l = context.l10n;
    if (!await showConfirmDialog(context, title: l.cancelReqTitle(r.prNo), body: l.cancelReqBody)) return;
    if (!mounted) return;
    await _run(() => ref.read(apiProvider).cancelRequisition(r.id), success: l.reqCancelledDone);
  }

  /// 把在找货的行变成一张询价草稿，过去那一页邀请批发商
  Future<void> _createRfq(Requisition r) async {
    final l = context.l10n;
    String? id;
    final ok = await _run(
      () async => id = await ref.read(apiProvider).createRfqFromRequisition(r.id),
      success: l.rfqFromRequisitionDone,
    );
    if (!ok || !mounted || id == null) return;
    refreshRfqs(ref);
    context.go('/rfqs/$id');
  }

  Future<void> _issue(Requisition r) async {
    final l = context.l10n;
    IssueResult? out;
    final ok = await _run(() async => out = await ref.read(apiProvider).issuePurchaseOrders(r.id));
    if (!ok || !mounted || out == null) return;
    final o = out!;
    showSnack(
      context,
      o.blocked == 'REAPPROVAL_REQUIRED'
          ? l.issueReapproval
          : [
              if (o.purchaseOrders.isNotEmpty) l.issueDone(o.purchaseOrders.length),
              for (final s in o.skipped) l.issueSkipped(s.wholesalerName, l.problemCode(s.reason)),
            ].join(' '),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) => AsyncBody(
        value: ref.watch(requisitionProvider(_id)),
        onRetry: () => ref.invalidate(requisitionProvider(_id)),
        builder: (r) {
          final a = r.actions;
          final returnNote = r.status == RequisitionStatus.returned || r.status == RequisitionStatus.rejected
              ? r.lastDecisionNote
              : null;
          final main = <Widget>[
            if (returnNote != null) ...[
              _Note(
                key: const Key('return-note'),
                icon: Icons.undo,
                color: r.status == RequisitionStatus.rejected ? ProcureTheme.problem : ProcureTheme.caution,
                text: r.status == RequisitionStatus.rejected
                    ? l.rejectedBecause(returnNote)
                    : l.returnedBecause(returnNote),
              ),
              const SizedBox(height: 12),
            ],
            _Header(requisition: r, onEdit: a.canEdit && !_busy ? () => _editHeader(r) : null),
            const SizedBox(height: 12),
            _Lines(
              requisition: r,
              busy: _busy,
              onQty: (line, qty) => _setQty(r, line, qty),
              onAddFreeText: () => _addFreeText(r),
              onBrowse: () => context.go('/browse?site=${r.summary.shopId}'),
            ),
            // 第 4 期：没上架的货（在找货的行）→ 开一张询价请批发商报价
            if (c.isAdmin &&
                c.hasFeature(CompanyFeature.rfq) &&
                (r.status == RequisitionStatus.approved || r.status == RequisitionStatus.partiallyOrdered) &&
                r.lines.any((x) => x.status == 'sourcing')) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l.reqPartiallyHint),
                      FilledButton.tonalIcon(
                        key: const Key('req-create-rfq'),
                        onPressed: _busy ? null : () => _createRfq(r),
                        icon: const Icon(Icons.gavel_outlined, size: 18),
                        label: Text(l.rfqFromRequisition),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (r.purchaseOrders.isNotEmpty) ...[const SizedBox(height: 12), _PurchaseOrders(orders: r.purchaseOrders)],
          ];
          final side = <Widget>[
            if (r.insights != null && !r.isEditable) ...[
              InsightsPanel(requisition: r, aiEnabled: c.hasFeature(CompanyFeature.aiInsights)),
              const SizedBox(height: 12),
            ],
            if (r.approvals.isNotEmpty) ...[_Approvals(requisition: r), const SizedBox(height: 12)],
            _Timeline(events: r.events),
          ];
          return ListView(
            children: [
              PageHeader(
                title: r.summary.title == null ? r.prNo : '${r.prNo} · ${r.summary.title}',
                subtitle: l.reqSubtitle(r.summary.shopName, r.summary.requesterName),
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/requisitions'),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(l.navRequisitions),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ActionBar(
                      requisition: r,
                      busy: _busy,
                      onSubmit: () => _submit(r),
                      onApprove: () => _approve(r),
                      onReturn: () => _decide(r, reject: false),
                      onReject: () => _decide(r, reject: true),
                      onCancel: () => _cancel(r),
                      onIssue: () => _issue(r),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      // 草稿在改的时候表格要宽：记录放下面
                      builder: (context, box) => box.maxWidth >= 980 && !r.isEditable
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: main),
                                ),
                                const SizedBox(width: 16),
                                SizedBox(
                                  width: 400,
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side),
                                ),
                              ],
                            )
                          // 窄的画面：先看警告，再看行
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (side.length > 1) ...side.take(side.length - 1),
                                ...main,
                                const SizedBox(height: 12),
                                side.last,
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(ProcureTheme.cardRadius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// 状态 + 总额 + 现在可以按的按钮
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.requisition,
    required this.busy,
    required this.onSubmit,
    required this.onApprove,
    required this.onReturn,
    required this.onReject,
    required this.onCancel,
    required this.onIssue,
  });

  final Requisition requisition;
  final bool busy;
  final VoidCallback onSubmit;
  final VoidCallback onApprove;
  final VoidCallback onReturn;
  final VoidCallback onReject;
  final VoidCallback onCancel;
  final VoidCallback onIssue;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final r = requisition;
    final a = r.actions;
    final q = r.quote;
    final step = r.currentStep;
    final hint = switch (r.status) {
      RequisitionStatus.pendingApproval when step != null => l.reqWaitingFor(
        step.stepNo,
        r.approvals.length,
        l.approver(step),
      ),
      RequisitionStatus.draft ||
      RequisitionStatus.returned when q != null && !q.canSubmit && q.lineCount > 0 => l.reqHasProblems,
      RequisitionStatus.draft || RequisitionStatus.returned when (q?.lineCount ?? 0) == 0 => l.reqEmpty,
      RequisitionStatus.approved when a.canIssue => l.reqApprovedIssue,
      RequisitionStatus.partiallyOrdered => l.reqPartiallyHint,
      _ => null,
    };
    return Card(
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
                Tag(l.reqStatus(r.status), color: ProcureColors.requisition(r.status)),
                Text(formatRm(r.totalSen), key: const Key('req-total'), style: t.titleLarge),
                if (r.shippingTotalSen > 0 || (q?.shippingTotalSen ?? 0) > 0)
                  Muted(l.reqInclShipping(formatRm(r.isEditable ? q?.shippingTotalSen ?? 0 : r.shippingTotalSen))),
                if (hint != null) Text(hint, style: t.bodySmall),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (a.canSubmit)
                  FilledButton.icon(
                    key: const Key('req-submit'),
                    onPressed: busy || !(q?.canSubmit ?? false) ? null : onSubmit,
                    icon: const Icon(Icons.send, size: 18),
                    label: Text(l.reqSubmit),
                  ),
                if (a.canApprove)
                  FilledButton.icon(
                    key: const Key('req-approve'),
                    onPressed: busy ? null : onApprove,
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(l.approve),
                  ),
                if (a.canReturn)
                  OutlinedButton.icon(
                    key: const Key('req-return'),
                    onPressed: busy ? null : onReturn,
                    icon: const Icon(Icons.undo, size: 18),
                    label: Text(l.returnForChanges),
                  ),
                if (a.canReject)
                  OutlinedButton.icon(
                    key: const Key('req-reject'),
                    style: OutlinedButton.styleFrom(foregroundColor: ProcureTheme.problem),
                    onPressed: busy ? null : onReject,
                    icon: const Icon(Icons.close, size: 18),
                    label: Text(l.reject),
                  ),
                if (a.canIssue)
                  FilledButton.icon(
                    key: const Key('req-issue'),
                    onPressed: busy ? null : onIssue,
                    icon: const Icon(Icons.outbox_outlined, size: 18),
                    label: Text(l.issuePo),
                  ),
                if (a.canCancel)
                  TextButton(key: const Key('req-cancel'), onPressed: busy ? null : onCancel, child: Text(l.cancelReq)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.requisition, this.onEdit});

  final Requisition requisition;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = requisition;
    final s = r.summary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 28,
                runSpacing: 4,
                children: [
                  InfoLine(l.colSite, s.shopName),
                  InfoLine(l.colRequester, s.requesterName),
                  if (s.neededBy != null) InfoLine(l.reqNeededBy, fmtDay(s.neededBy)),
                  if (s.submittedAt != null) InfoLine(l.reqSubmittedAt, fmtDateTime(s.submittedAt)),
                  if (r.ruleName != null) InfoLine(l.reqRule, r.ruleName!),
                  if (r.note != null) InfoLine(l.reqNote, r.note!),
                ],
              ),
            ),
            if (onEdit != null)
              TextButton.icon(
                key: const Key('req-edit-header'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(l.edit),
              ),
          ],
        ),
      ),
    );
  }
}

/// 行：草稿可以改数量 / 拿掉；有问题的行标出来（起订量、缺货、不到最低消费……）
class _Lines extends StatelessWidget {
  const _Lines({
    required this.requisition,
    required this.busy,
    required this.onQty,
    required this.onAddFreeText,
    required this.onBrowse,
  });

  final Requisition requisition;
  final bool busy;
  final void Function(RequisitionLine line, int qty) onQty;
  final VoidCallback onAddFreeText;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = requisition;
    final q = r.quote;
    final edit = r.actions.canEdit;
    final groupProblems = [
      for (final g in q?.catalog.groups ?? const <CartGroup>[])
        if (g.problem != null) (g.wholesalerName, g.problem!, g.shortBySen),
    ];
    return DataPanel(
      title: l.reqLines,
      actionsWidth: requisition.actions.canEdit ? 96 : 0,
      wideFrom: 600,
      trailing: edit
          ? Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('req-add-product'),
                  onPressed: busy ? null : onBrowse,
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: Text(l.reqAddProduct),
                ),
                OutlinedButton.icon(
                  key: const Key('req-add-free'),
                  onPressed: busy ? null : onAddFreeText,
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: Text(l.reqAddFreeText),
                ),
              ],
            )
          : null,
      empty: l.reqNoLines,
      columns: [
        DataCol(l.colItem, flex: 6),
        DataCol(l.colSupplier, flex: 4),
        DataCol(l.colQty, flex: 2),
        DataCol(l.colPrice, flex: 3, end: true),
        DataCol(l.colAmount, flex: 3, end: true),
        DataCol(l.colStatus, flex: 3),
      ],
      rows: [
        for (final line in r.lines.where((x) => x.status != 'cancelled'))
          DataLine(
            key: Key('line-${line.lineNo}'),
            cells: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(line.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Muted(
                    [
                      l.lineNo(line.lineNo),
                      if (line.kind == RequisitionLineKind.catalog) l.browsePack(l.unit(line.unit), line.packQty),
                      if (line.costCenter != null) line.costCenter!,
                      if (line.note != null) line.note!,
                    ].join(' · '),
                  ),
                ],
              ),
              Text(line.wholesalerName ?? l.lineNoSupplier),
              Text('${line.qty} ${l.unit(line.unit)}'),
              Text(line.unitPriceSen == null ? l.lineNoPrice : formatRm(line.unitPriceSen!)),
              Text(
                line.lineTotalSen == null ? '—' : formatRm(line.lineTotalSen!),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Builder(
                builder: (context) {
                  final p = r.isEditable ? q?.problemOf(line.productId) : null;
                  if (p != null) {
                    return Tag(
                      p == CartProblem.belowMinQty ? l.probBelowMinQtyN(line.minOrderQty ?? 1) : l.problem(p),
                      color: ProcureTheme.problem,
                      icon: Icons.error_outline,
                    );
                  }
                  if (line.kind == RequisitionLineKind.freeText && r.isEditable) {
                    return Tag(l.lineFreeText, color: ProcureTheme.neutral);
                  }
                  if (r.isEditable) return emptyCell;
                  return line.poNo != null
                      ? Tag(line.poNo!, color: ProcureTheme.good, icon: Icons.receipt_long_outlined)
                      : Tag(
                          l.lineStatus(line.status),
                          color: line.status == 'sourcing' ? ProcureTheme.caution : ProcureTheme.neutral,
                        );
                },
              ),
            ],
            actions: [
              if (edit) ...[
                IconButton(
                  key: Key('line-minus-${line.lineNo}'),
                  tooltip: l.qtyLess,
                  onPressed: busy ? null : () => onQty(line, line.qty - 1),
                  icon: Icon(line.qty <= 1 ? Icons.delete_outline : Icons.remove_circle_outline),
                ),
                IconButton(
                  key: Key('line-plus-${line.lineNo}'),
                  tooltip: l.qtyMore,
                  onPressed: busy ? null : () => onQty(line, line.qty + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ],
          ),
      ],
      footer: groupProblems.isEmpty
          ? (q != null && q.unpricedCount > 0 ? l.reqUnpriced(q.unpricedCount) : null)
          : groupProblems
                .map(
                  (g) => g.$2 == CartProblem.belowMinOrder
                      ? l.reqGroupShort(g.$1, formatRm(g.$3))
                      : '${g.$1}：${l.problem(g.$2)}',
                )
                .join('\n'),
    );
  }
}

class _PurchaseOrders extends StatelessWidget {
  const _PurchaseOrders({required this.orders});

  final List<PurchaseOrderSummary> orders;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DataPanel(
      title: l.navPurchaseOrders,
      actionsWidth: 90,
      wideFrom: 600,
      columns: [
        DataCol(l.colPoNo, flex: 3),
        DataCol(l.colSupplier, flex: 5),
        DataCol(l.colAmount, flex: 2, end: true),
        DataCol(l.colStatus, flex: 4),
      ],
      rows: [
        for (final p in orders)
          DataLine(
            key: Key('req-po-${p.poNo}'),
            dim: p.status == PoStatus.cancelled,
            cells: [
              Text(p.poNo, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(p.wholesalerName),
              Text(formatRm(p.totalSen)),
              PoStatusTags(po: p),
            ],
            actions: [TextButton(onPressed: () => context.go('/purchase-orders/${p.id}'), child: Text(l.open))],
          ),
      ],
    );
  }
}

/// 采购单的状态 + 批发商那边的订单状态（这一期收货还没做：批发商送到了，采购单还是「已确认」）
class PoStatusTags extends StatelessWidget {
  const PoStatusTags({super.key, required this.po});

  final PurchaseOrderSummary po;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        Tag(l.poStatus(po.status), color: ProcureColors.purchaseOrder(po.status)),
        if (po.status != PoStatus.cancelled && po.orderStatus != OrderStatus.pending)
          Tag(l.poSupplier(l.orderStatus(po.orderStatus)), color: ProcureColors.order(po.orderStatus)),
      ],
    );
  }
}

/// 审批层：谁批、批了没有、说了什么
class _Approvals extends StatelessWidget {
  const _Approvals({required this.requisition});

  final Requisition requisition;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return Section(
      title: l.approvalSteps,
      child: Column(
        children: [
          for (final a in requisition.approvals)
            Padding(
              key: Key('step-${a.stepNo}'),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (a.decision) {
                      ApprovalDecision.approved => Icons.check_circle,
                      ApprovalDecision.rejected => Icons.cancel,
                      ApprovalDecision.skipped => Icons.remove_circle_outline,
                      _ => a.isCurrent ? Icons.pending : Icons.radio_button_unchecked,
                    },
                    size: 20,
                    color: switch (a.decision) {
                      ApprovalDecision.approved => ProcureTheme.good,
                      ApprovalDecision.rejected => ProcureTheme.problem,
                      _ => a.isCurrent ? ProcureTheme.caution : ProcureTheme.borderStrong,
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.stepLine(a.stepNo, l.approver(a)),
                          style: TextStyle(fontWeight: a.isCurrent ? FontWeight.w700 : FontWeight.w500),
                        ),
                        Text(
                          a.decision == ApprovalDecision.pending
                              ? (a.isCurrent ? l.stepCurrent : l.stepWaiting)
                              : [
                                  l.decision(a.decision),
                                  if (a.decidedByName != null) a.decidedByName!,
                                  if (a.decidedAt != null) fmtDateTime(a.decidedAt),
                                ].join(' · '),
                          style: t.bodySmall,
                        ),
                        if (a.comment != null && !a.isAuto) Text('「${a.comment}」', style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<RequisitionEvent> events;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return Section(
      title: l.timeline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in events.reversed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${fmtDateTime(e.createdAt)}  ', style: t.bodySmall),
                    TextSpan(text: l.eventText(e)),
                    TextSpan(text: '  ${e.actorName ?? l.actorSystem}', style: t.bodySmall),
                    if (l.eventNote(e) != null) TextSpan(text: '\n${l.eventNote(e)}', style: t.bodySmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 改标题、哪天要、备注
class _HeaderDialog extends StatefulWidget {
  const _HeaderDialog({required this.requisition});

  final Requisition requisition;

  @override
  State<_HeaderDialog> createState() => _HeaderDialogState();
}

class _HeaderDialogState extends State<_HeaderDialog> {
  late final _title = TextEditingController(text: widget.requisition.summary.title ?? '');
  late final _note = TextEditingController(text: widget.requisition.note ?? '');
  late DateTime? _neededBy = widget.requisition.summary.neededBy;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.reqEditHeader),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('header-title'),
              controller: _title,
              maxLength: 120,
              decoration: InputDecoration(labelText: l.reqTitleLabel, counterText: ''),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: l.reqNeededBy),
                    child: Text(_neededBy == null ? l.reqNeededByNone : fmtDay(_neededBy)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: l.reqNeededBy,
                  icon: const Icon(Icons.event),
                  onPressed: () async {
                    final base = DateUtils.dateOnly(_neededBy ?? widget.requisition.summary.createdAt);
                    final d = await showDatePicker(
                      context: context,
                      initialDate: base,
                      firstDate: base.subtract(const Duration(days: 1)),
                      lastDate: base.add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _neededBy = d);
                  },
                ),
                if (_neededBy != null)
                  IconButton(
                    tooltip: l.reqNeededByNone,
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _neededBy = null),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('header-note'),
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.reqNote, counterText: ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('dialog-ok'),
          onPressed: () => Navigator.pop(
            context,
            RequisitionApi.requisitionHeader(title: _title.text, neededBy: _neededBy, note: _note.text),
          ),
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// 加一行没上架的货（估价可以不填：之后询价）
class _FreeTextDialog extends StatefulWidget {
  const _FreeTextDialog();

  @override
  State<_FreeTextDialog> createState() => _FreeTextDialogState();
}

class _FreeTextDialogState extends State<_FreeTextDialog> {
  final _desc = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _price = TextEditingController();
  SellUnit _unit = SellUnit.piece;
  String? _error;

  @override
  void dispose() {
    _desc.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  void _ok() {
    final l = context.l10n;
    final qty = int.tryParse(_qty.text.trim());
    final price = _price.text.trim().isEmpty ? null : parseRmToSen(_price.text);
    final error = _desc.text.trim().isEmpty
        ? l.freeTextNeedDesc
        : qty == null || qty < 1 || qty > 100000
        ? l.freeTextNeedQty
        : _price.text.trim().isNotEmpty && price == null
        ? l.freeTextBadPrice
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(
      context,
      NewRequisitionLine(
        kind: RequisitionLineKind.freeText,
        description: _desc.text,
        unit: _unit,
        packQty: 1,
        qty: qty!,
        unitPriceSen: price,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.reqAddFreeText),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.freeTextHelp),
            const SizedBox(height: 12),
            TextField(
              key: const Key('free-desc'),
              controller: _desc,
              autofocus: true,
              maxLength: 300,
              decoration: InputDecoration(labelText: l.freeTextDesc, counterText: ''),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('free-qty'),
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l.colQty),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<SellUnit>(
                    initialValue: _unit,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.freeTextUnit),
                    items: [
                      for (final u in SellUnit.values.where((u) => u != SellUnit.unknown))
                        DropdownMenuItem(value: u, child: Text(l.unit(u))),
                    ],
                    onChanged: (v) => setState(() => _unit = v ?? SellUnit.piece),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('free-price'),
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.freeTextPrice, prefixText: 'RM ', errorText: _error),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(key: const Key('dialog-ok'), onPressed: _ok, child: Text(l.confirm)),
      ],
    );
  }
}
