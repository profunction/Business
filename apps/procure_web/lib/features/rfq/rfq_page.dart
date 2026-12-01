import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/procure_text.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/countdown.dart';
import 'rfq_edit_page.dart' show parseMyt;
import 'rfqs_page.dart' show RfqTags;

/// 一张询价：要的货、邀请了谁、报价（并排比较、还价、选中标）、竞价的实时看板、时间线。
/// 开着的时候每 5 秒重读一次（报价、出价进来马上看得到）
class RfqPage extends ConsumerStatefulWidget {
  const RfqPage({super.key, required this.rfqId});

  final String rfqId;

  @override
  ConsumerState<RfqPage> createState() => _RfqPageState();
}

class _RfqPageState extends ConsumerState<RfqPage> {
  Timer? _poll;
  bool _live = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _live) _reload();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _reload() {
    ref.invalidate(rfqProvider(widget.rfqId));
    ref.invalidate(rfqComparisonProvider(widget.rfqId));
  }

  Future<void> _do(Future<void> Function(ProcureApi api) action, String success) async {
    await runAction(context, () => action(ref.read(apiProvider)), success: success);
    if (mounted) refreshRfqs(ref, rfqId: widget.rfqId);
  }

  Future<void> _publish(Rfq r) async {
    final l = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l.rfqPublishTitle,
      body: l.rfqPublishBody(r.invites.length),
      okLabel: l.rfqPublish,
    );
    if (ok) await _do((api) => api.publishRfq(r.id), l.rfqPublished);
  }

  Future<void> _close(Rfq r) async {
    final l = context.l10n;
    final ok = await showConfirmDialog(context, title: l.rfqCloseTitle, body: l.rfqCloseBody, okLabel: l.rfqCloseNow);
    if (ok) await _do((api) => api.closeRfq(r.id), l.rfqClosedDone);
  }

  Future<void> _reopen(Rfq r) async {
    final l = context.l10n;
    final now = myt(ref.read(apiProvider).now()).add(const Duration(days: 2));
    final text = await showInputDialog(
      context,
      title: l.rfqReopenTitle,
      label: l.rfqFieldDeadline,
      initial: '${fmtDate(now)} 17:00',
      help: l.rfqReopenHelp,
      validator: (v) => parseMyt(v) == null ? l.rfqErrDateTime : null,
    );
    if (text == null) return;
    await _do((api) => api.reopenRfq(r.id, parseMyt(text)!), l.rfqReopened);
  }

  Future<void> _cancel(Rfq r) async {
    final l = context.l10n;
    final reason = await showInputDialog(
      context,
      title: l.rfqCancelTitle(r.summary.rfqNo),
      label: l.reasonLabel,
      help: l.rfqCancelHelp,
      maxLines: 2,
      validator: (v) => v.trim().isEmpty ? l.errNeedReason : null,
    );
    if (reason == null) return;
    await _do((api) => api.cancelRfq(r.id, reason), l.rfqCancelled);
  }

  Future<void> _invite(Rfq r) async {
    final l = context.l10n;
    final picked = await showDialog<List<String>>(
      context: context,
      builder: (_) => _InviteDialog(rfq: r),
    );
    if (picked == null) return;
    await _do((api) => api.setRfqInvites(r.id, picked), l.rfqInvitesSaved);
  }

  Future<void> _counter(Rfq r, RfqComparison c, RfqComparisonSupplier s) async {
    final l = context.l10n;
    final sent = await showDialog<({Map<String, int> prices, String message})>(
      context: context,
      builder: (_) => _CounterDialog(comparison: c, supplier: s),
    );
    if (sent == null) return;
    await _do(
      (api) => api.sendCounterOffer(
        rfqId: r.id,
        wholesalerId: s.wholesalerId,
        bidId: s.bid.id,
        unitPriceSenByLine: sent.prices,
        message: sent.message,
      ),
      l.rfqCounterSent,
    );
  }

  Future<void> _award(Rfq r, RfqComparison c, Map<String, String> picks) async {
    final l = context.l10n;
    final lines = [
      for (final e in picks.entries)
        AwardLine(rfqLineId: e.key, bidId: c.supplier(e.value)!.bid.id, wholesalerId: e.value),
    ];
    final used = picks.values.toSet();
    var total = 0;
    for (final w in used) {
      total += c.supplier(w)!.bid.shippingFeeSen;
    }
    for (final e in picks.entries) {
      total += c.lines.firstWhere((x) => x.line.id == e.key).cellFor(e.value)!.line.lineTotalSen ?? 0;
    }
    final ok = await showConfirmDialog(
      context,
      title: l.rfqAwardTitle,
      body: l.rfqAwardBody(lines.length, used.length, formatRm(total)),
      okLabel: l.rfqAward,
    );
    if (!ok || !mounted) return;
    AwardResult? res;
    await runAction(context, () async => res = await ref.read(apiProvider).awardRfq(r.id, lines));
    if (!mounted) return;
    if (res != null) {
      showSnack(context, res!.preApproved ? l.rfqAwardAuto(res!.prNo) : l.rfqAwardSent(res!.prNo));
    }
    refreshRfqs(ref, rfqId: widget.rfqId);
    refreshProcurement(ref);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return AsyncBody(
      value: ref.watch(rfqProvider(widget.rfqId)),
      onRetry: _reload,
      builder: (r) {
        final s = r.summary;
        final a = r.actions;
        _live = s.status == RfqStatus.open || s.status == RfqStatus.scheduled;
        final lang = l.lang;
        return ListView(
          children: [
            PageHeader(
              title: s.title,
              subtitle: '${s.rfqNo} · ${s.shopName}${r.siteArea == null ? '' : ' · ${r.siteArea!.of(lang)}'}',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/rfqs'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l.navRfqs),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 16,
                            runSpacing: 10,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              RfqTags(rfq: s),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (a.canEdit)
                                    OutlinedButton.icon(
                                      key: const Key('rfq-edit'),
                                      onPressed: () => context.go('/rfqs/${r.id}/edit'),
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      label: Text(l.rfqEdit),
                                    ),
                                  if (a.canInvite)
                                    OutlinedButton.icon(
                                      key: const Key('rfq-invite'),
                                      onPressed: () => _invite(r),
                                      icon: const Icon(Icons.group_add_outlined, size: 18),
                                      label: Text(l.rfqInvite),
                                    ),
                                  if (a.canPublish)
                                    FilledButton.icon(
                                      key: const Key('rfq-publish'),
                                      onPressed: () => _publish(r),
                                      icon: const Icon(Icons.send_outlined, size: 18),
                                      label: Text(l.rfqPublish),
                                    ),
                                  if (a.canClose)
                                    OutlinedButton(
                                      key: const Key('rfq-close'),
                                      onPressed: () => _close(r),
                                      child: Text(l.rfqCloseNow),
                                    ),
                                  if (a.canReopen)
                                    OutlinedButton(
                                      key: const Key('rfq-reopen'),
                                      onPressed: () => _reopen(r),
                                      child: Text(l.rfqReopen),
                                    ),
                                  if (a.canCancel)
                                    TextButton(
                                      key: const Key('rfq-cancel'),
                                      onPressed: () => _cancel(r),
                                      child: Text(l.rfqCancel),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              if (s.kind != RfqKind.reverseAuction && s.quoteDeadline != null)
                                InfoLine(l.rfqFieldDeadline, fmtDateTime(s.quoteDeadline)),
                              if (s.kind == RfqKind.reverseAuction && s.auctionStartsAt != null) ...[
                                InfoLine(l.rfqFieldStarts, fmtDateTime(s.auctionStartsAt)),
                                InfoLine(l.rfqFieldEnds, fmtDateTime(s.auctionEndsAt)),
                              ],
                              if (s.neededBy != null) InfoLine(l.rfqFieldNeededBy, fmtDay(s.neededBy)),
                              if (r.creditDaysWanted != null)
                                InfoLine(l.rfqFieldCredit, l.rfqDays(r.creditDaysWanted!)),
                              if (s.round > 1) InfoLine(l.rfqRound, '${s.round}'),
                              if (s.prNo != null) InfoLine(l.rfqFromPr, s.prNo!),
                              if (r.createdByName != null) InfoLine(l.rfqCreatedBy, r.createdByName!),
                            ],
                          ),
                          if (s.status == RfqStatus.open && s.kind != RfqKind.reverseAuction && s.endsAt != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 18, color: ProcureTheme.caution),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Wrap(
                                    spacing: 6,
                                    children: [
                                      Text(l.rfqClosesIn),
                                      Countdown(
                                        key: const Key('rfq-countdown'),
                                        endsAt: s.endsAt!,
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                        onDone: _reload,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if ((r.notes ?? '').isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(r.notes!, style: t.bodyMedium),
                          ],
                          if (s.status == RfqStatus.draft) ...[const SizedBox(height: 8), Muted(l.rfqDraftHelp)],
                          if (s.status == RfqStatus.cancelled && r.cancelReason != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              l.rfqCancelReason(r.cancelReason!),
                              style: const TextStyle(color: ProcureTheme.problem),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (r.award != null) ...[const SizedBox(height: 12), _AwardBanner(award: r.award!)],
                  if (s.kind == RfqKind.sealed && !r.pricesVisible && r.fullAccess) ...[
                    const SizedBox(height: 12),
                    _Banner(
                      key: const Key('rfq-sealed-banner'),
                      icon: Icons.lock_outline,
                      text: l.rfqSealedBanner(s.bidCount),
                    ),
                  ],
                  if (!r.fullAccess) ...[
                    const SizedBox(height: 12),
                    _Banner(icon: Icons.visibility_off_outlined, text: l.rfqBasicBanner(s.bidCount, s.inviteCount)),
                  ],
                  if (s.kind == RfqKind.reverseAuction && s.status != RfqStatus.draft && r.fullAccess) ...[
                    const SizedBox(height: 12),
                    _AuctionMonitor(rfq: r, onTick: _reload),
                  ],
                  const SizedBox(height: 12),
                  DataPanel(
                    key: const Key('rfq-lines'),
                    title: l.rfqSecLines,
                    columns: [
                      DataCol(l.colItem, flex: 7),
                      DataCol(l.colQty, flex: 3),
                      if (r.fullAccess) DataCol(l.rfqLineTarget, flex: 3, end: true),
                      if (r.award != null && !r.award!.isRejected) DataCol(l.rfqAwardedTo, flex: 5),
                    ],
                    rows: [
                      for (final x in r.lines)
                        DataLine(
                          cells: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${x.lineNo}. ${x.description}'),
                                if ((x.spec ?? '').isNotEmpty) Muted(x.spec!),
                              ],
                            ),
                            Text(l.rfqQtyUnit(x.qty, l.unit(x.unit), x.packQty)),
                            if (r.fullAccess)
                              Text(x.targetUnitPriceSen == null ? '—' : formatRm(x.targetUnitPriceSen!)),
                            if (r.award != null && !r.award!.isRejected) Text(x.awardedWholesalerName ?? '—'),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DataPanel(
                    key: const Key('rfq-invites'),
                    title: l.rfqSecInvites,
                    empty: l.rfqInvitesEmpty,
                    columns: [
                      DataCol(l.colSupplier, flex: 6),
                      DataCol(l.colStatus, flex: 3),
                      DataCol(l.rfqColQuote, flex: 4, end: true),
                      DataCol(l.rfqColTerms, flex: 4),
                    ],
                    rows: [
                      for (final i in r.invites)
                        DataLine(
                          key: Key('invite-${i.wholesalerName}'),
                          dim: i.status == RfqInviteStatus.declined,
                          cells: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(i.wholesalerName),
                                if (i.status == RfqInviteStatus.declined && i.declinedReason != null)
                                  Muted(i.declinedReason!),
                              ],
                            ),
                            Tag(l.rfqInviteStatus(i.status), color: ProcureColors.invite(i.status)),
                            i.bid != null
                                ? Text(
                                    i.bid!.rank == null
                                        ? formatRm(i.bid!.totalSen)
                                        : '${formatRm(i.bid!.totalSen)}  #${i.bid!.rank}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  )
                                : Muted(i.hasBid ? l.rfqQuotedHidden : '—'),
                            i.bid == null
                                ? const Muted('—')
                                : Muted(l.rfqTerms(i.bid!.leadTimeDays ?? 0, i.bid!.creditDays ?? 0)),
                          ],
                        ),
                    ],
                  ),
                  if (a.canCompare && s.bidCount > 0) ...[
                    const SizedBox(height: 12),
                    AsyncBody(
                      value: ref.watch(rfqComparisonProvider(r.id)),
                      onRetry: () => ref.invalidate(rfqComparisonProvider(r.id)),
                      builder: (c) => _Comparison(
                        rfq: r,
                        comparison: c,
                        onCounter: a.canCounter ? (sup) => _counter(r, c, sup) : null,
                        onAward: a.canAward ? (picks) => _award(r, c, picks) : null,
                      ),
                    ),
                  ],
                  if (r.events.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Section(
                      title: l.rfqSecTimeline,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final e in r.events.reversed.take(12))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(width: 132, child: Muted(fmtDateTime(e.createdAt))),
                                  Expanded(
                                    child: Text(
                                      [
                                        l.rfqEvent(e.action),
                                        if (e.wholesalerName != null) e.wholesalerName!,
                                        if (e.data['total_sen'] != null) formatRm(asInt(e.data['total_sen'])),
                                        if (e.data['new_total_sen'] != null) formatRm(asInt(e.data['new_total_sen'])),
                                        if (e.actorName != null) e.actorName!,
                                      ].join(' · '),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.icon, required this.text, this.color = ProcureTheme.caution, this.action});

  final IconData icon;
  final String text;
  final Color color;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(ProcureTheme.cardRadius),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
          ?action,
        ],
      ),
    );
  }
}

/// 中标：等审批 / 批了（哪几张采购单）/ 没批
class _AwardBanner extends StatelessWidget {
  const _AwardBanner({required this.award});

  final RfqAward award;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final names = award.suppliers
        .map((s) => s.poNo == null ? s.wholesalerName : '${s.wholesalerName}（${s.poNo}）')
        .join('、');
    return _Banner(
      key: const Key('rfq-award-banner'),
      icon: award.isApproved
          ? Icons.verified_outlined
          : award.isRejected
          ? Icons.block
          : Icons.hourglass_top,
      color: award.isApproved
          ? ProcureTheme.good
          : award.isRejected
          ? ProcureTheme.problem
          : ProcureTheme.caution,
      text: award.isApproved
          ? l.rfqAwardApproved(names, formatRm(award.totalSen))
          : award.isRejected
          ? l.rfqAwardRejected(award.prNo)
          : l.rfqAwardWaiting(award.prNo, names, formatRm(award.totalSen)),
      action: TextButton(
        key: const Key('rfq-award-open'),
        onPressed: () => context.go('/requisitions/${award.requisitionId}'),
        child: Text(award.prNo),
      ),
    );
  }
}

/// 竞价的实时看板：倒数、最低价、每家的名次、每一次出价
class _AuctionMonitor extends StatelessWidget {
  const _AuctionMonitor({required this.rfq, required this.onTick});

  final Rfq rfq;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final s = rfq.summary;
    final ranked = rfq.invites.where((i) => i.bid?.rank != null).toList()
      ..sort((a, b) => a.bid!.rank!.compareTo(b.bid!.rank!));
    final worst = ranked.isEmpty ? 1 : ranked.last.bid!.totalSen;
    final live = s.status == RfqStatus.open;
    return Card(
      key: const Key('auction-monitor'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.gavel_outlined, size: 20, color: live ? ProcureTheme.problem : ProcureTheme.neutral),
                const SizedBox(width: 8),
                Expanded(child: Text(l.rfqMonitorTitle, style: t.titleMedium)),
                if (live) Tag(l.rfqLive, color: ProcureTheme.problem, icon: Icons.circle),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 28,
              runSpacing: 12,
              children: [
                _Stat(
                  label: s.status == RfqStatus.scheduled ? l.rfqStartsIn : l.rfqEndsIn,
                  child: live || s.status == RfqStatus.scheduled
                      ? Countdown(
                          key: const Key('auction-countdown'),
                          endsAt: s.status == RfqStatus.scheduled ? s.auctionStartsAt! : s.auctionEndsAt!,
                          style: t.headlineSmall?.copyWith(color: live ? ProcureTheme.problem : null),
                          onDone: onTick,
                        )
                      : Text(l.rfqEnded, style: t.headlineSmall),
                ),
                _Stat(
                  label: l.rfqBestTotal,
                  child: Text(
                    rfq.bestTotalSen == null ? '—' : formatRm(rfq.bestTotalSen!),
                    key: const Key('auction-best'),
                    style: t.headlineSmall,
                  ),
                ),
                _Stat(
                  label: l.rfqBidders,
                  child: Text('${ranked.length} / ${s.inviteCount}', style: t.headlineSmall),
                ),
                _Stat(
                  label: l.rfqBidCount,
                  child: Text('${rfq.bidHistory.length}', style: t.headlineSmall),
                ),
                _Stat(
                  label: l.rfqExtensions,
                  child: Text('${rfq.extensionsUsed} / ${rfq.maxExtensions}', style: t.headlineSmall),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Muted(
              l.rfqAuctionRules(
                formatSen(rfq.minDecrementBp / 100),
                rfq.extendMinutes,
                rfq.auctionRule == 'beat_best' ? l.rfqRuleBest : l.rfqRuleOwn,
              ),
            ),
            const Divider(height: 28),
            Text(l.rfqRanking, style: t.titleSmall),
            const SizedBox(height: 8),
            if (ranked.isEmpty) Muted(l.rfqNoBidsYet),
            for (final i in ranked)
              Padding(
                key: Key('rank-${i.bid!.rank}'),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        '#${i.bid!.rank}',
                        style: t.titleMedium?.copyWith(color: i.bid!.rank == 1 ? ProcureTheme.good : null),
                      ),
                    ),
                    Expanded(flex: 5, child: Text(i.wholesalerName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (i.bid!.totalSen / worst).clamp(0.0, 1.0),
                            minHeight: 8,
                            color: i.bid!.rank == 1 ? ProcureTheme.good : ProcureTheme.info,
                            backgroundColor: ProcureTheme.border,
                          ),
                        ),
                      ),
                    ),
                    Text(formatRm(i.bid!.totalSen), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            if (rfq.bidHistory.isNotEmpty) ...[
              const Divider(height: 28),
              Text(l.rfqBidLog, style: t.titleSmall),
              const SizedBox(height: 6),
              for (final h in rfq.bidHistory.take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(width: 132, child: Muted(fmtDateTime(h.submittedAt))),
                      Expanded(child: Text(h.wholesalerName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      Text(formatRm(h.totalSen)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [Muted(label), const SizedBox(height: 2), child],
    );
  }
}

/// 报价并排比较：一行一行 × 一家一家。每行最低的标出来；可以每行选一家（或一键选最便宜），然后「选中标」
class _Comparison extends StatefulWidget {
  const _Comparison({required this.rfq, required this.comparison, this.onCounter, this.onAward});

  final Rfq rfq;
  final RfqComparison comparison;
  final void Function(RfqComparisonSupplier)? onCounter;
  final void Function(Map<String, String> picks)? onAward;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  /// rfq_line_id → wholesaler_id
  final _picks = <String, String>{};

  RfqComparison get c => widget.comparison;

  void _pickSingle() => setState(() {
    _picks.clear();
    final w = c.bestSingleWholesalerId;
    if (w == null) return;
    for (final l in c.lines) {
      _picks[l.line.id] = w;
    }
  });

  void _pickSplit() => setState(() {
    _picks
      ..clear()
      ..addEntries(c.bestSplit.map((l) => MapEntry(l.rfqLineId, l.wholesalerId)));
  });

  int get _pickedTotal {
    var total = 0;
    for (final w in _picks.values.toSet()) {
      total += c.supplier(w)?.bid.shippingFeeSen ?? 0;
    }
    for (final e in _picks.entries) {
      total += c.lines.firstWhere((x) => x.line.id == e.key).cellFor(e.value)?.line.lineTotalSen ?? 0;
    }
    return total;
  }

  Widget _cell(BuildContext context, RfqComparisonLine line, RfqComparisonSupplier s, int col) {
    final l = context.l10n;
    final cell = line.cellFor(s.wholesalerId);
    if (cell == null || !cell.line.canSupply) {
      return Padding(padding: const EdgeInsets.all(10), child: Muted(l.rfqCannotSupply));
    }
    final picked = _picks[line.line.id] == s.wholesalerId;
    final can = widget.onAward != null;
    final b = cell.line;
    return InkWell(
      key: Key('pick-${line.line.lineNo}-$col'),
      onTap: can
          ? () => setState(() => picked ? _picks.remove(line.line.id) : _picks[line.line.id] = s.wholesalerId)
          : null,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: picked ? Theme.of(context).colorScheme.primaryContainer : null,
          border: picked ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5) : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(formatRm(b.unitPriceSen ?? 0), style: const TextStyle(fontWeight: FontWeight.w700)),
                if (cell.isLowest) Tag(l.rfqLowest, color: ProcureTheme.good),
                if (picked) const Icon(Icons.check_circle, size: 16, color: ProcureTheme.seed),
              ],
            ),
            Muted(l.rfqLineTotal(formatRm(b.lineTotalSen ?? 0))),
            if ((b.packQty ?? 1) > 1 && b.pricePerBaseMillisen != null)
              Muted(l.rfqPerPiece(formatSen(b.pricePerBaseMillisen! / 1000))),
            if (b.altDescription != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l.rfqAlt(b.altDescription!),
                  style: const TextStyle(color: ProcureTheme.caution, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _supplierHead(BuildContext context, RfqComparisonSupplier s) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          s.wholesalerName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (s.bid.rank != null)
              Tag('#${s.bid.rank}', color: s.bid.rank == 1 ? ProcureTheme.good : ProcureTheme.neutral),
            if (s.bid.status == BidStatus.awarded) Tag(l.rfqBidAwarded, color: ProcureTheme.good),
            if (s.bid.status == BidStatus.notAwarded) Tag(l.rfqBidNotAwarded, color: ProcureTheme.neutral),
            if (s.bid.source == BidSource.buyerUpload) Tag(l.rfqSourceBuyer, color: ProcureTheme.caution),
            if (s.bid.source == BidSource.counter) Tag(l.rfqSourceCounter, color: ProcureTheme.info),
            if (s.openCounter != null) Tag(l.rfqCounterWaiting, color: ProcureTheme.caution),
            if (s.ratingCount > 0) Tag('★ ${s.ratingAvg?.toStringAsFixed(1)}', color: ProcureTheme.neutral),
          ],
        ),
      ],
    );
  }

  List<(String, String Function(RfqComparisonSupplier))> _totals(BuildContext context) {
    final l = context.l10n;
    return [
      (l.rfqGoods, (s) => formatRm(s.bid.goodsTotalSen)),
      (l.rfqShipping, (s) => formatRm(s.bid.shippingFeeSen)),
      (l.rfqTotal, (s) => formatRm(s.bid.totalSen)),
      (l.rfqLeadTime, (s) => s.bid.leadTimeDays == null ? '—' : l.rfqDays(s.bid.leadTimeDays!)),
      (l.rfqCreditTerms, (s) => (s.bid.creditDays ?? 0) == 0 ? l.rfqCod : l.rfqDays(s.bid.creditDays!)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final canAward = widget.onAward != null;
    return Card(
      key: const Key('rfq-compare'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.rfqSecCompare, style: t.titleMedium),
            const SizedBox(height: 4),
            Muted(canAward ? l.rfqCompareHelp : l.rfqCompareReadOnly),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (c.bestSingleTotalSen != null)
                  ActionChip(
                    key: const Key('pick-single'),
                    avatar: const Icon(Icons.storefront_outlined, size: 16),
                    label: Text(l.rfqBestSingle(formatRm(c.bestSingleTotalSen!))),
                    onPressed: canAward ? _pickSingle : null,
                  ),
                if (c.bestSplitTotalSen != null && c.bestSplitTotalSen != c.bestSingleTotalSen)
                  ActionChip(
                    key: const Key('pick-split'),
                    avatar: const Icon(Icons.call_split, size: 16),
                    label: Text(l.rfqBestSplit(formatRm(c.bestSplitTotalSen!))),
                    onPressed: canAward ? _pickSplit : null,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) => box.maxWidth >= 760 ? _wide(context) : _narrow(context)),
            if (canAward) ...[
              const Divider(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    key: const Key('award-submit'),
                    onPressed: _picks.isEmpty ? null : () => widget.onAward!(Map.of(_picks)),
                    icon: const Icon(Icons.emoji_events_outlined, size: 18),
                    label: Text(l.rfqAward),
                  ),
                  Text(
                    _picks.isEmpty ? l.rfqPickHint : l.rfqPicked(_picks.length, c.lines.length, formatRm(_pickedTotal)),
                    key: const Key('award-summary'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Muted(l.rfqAwardHelp),
            ],
          ],
        ),
      ),
    );
  }

  /// 电脑：批发商一家一栏
  Widget _wide(BuildContext context) {
    final l = context.l10n;
    final head = Theme.of(context).textTheme.labelSmall?.copyWith(color: ProcureTheme.textSecondary);
    const pad = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    const line = BorderSide(color: ProcureTheme.border);
    return Table(
      columnWidths: {
        0: const FlexColumnWidth(1.25),
        for (var i = 0; i < c.suppliers.length; i++) i + 1: const FlexColumnWidth(1),
      },
      border: const TableBorder(horizontalInside: line, top: line, bottom: line),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        TableRow(
          decoration: const BoxDecoration(color: ProcureTheme.tableHead),
          children: [
            Padding(
              padding: pad,
              child: Text(l.colItem, style: head),
            ),
            for (final s in c.suppliers) Padding(padding: pad, child: _supplierHead(context, s)),
          ],
        ),
        for (final x in c.lines)
          TableRow(
            children: [
              Padding(
                padding: pad,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${x.line.lineNo}. ${x.line.description}'),
                    Muted(l.rfqQtyUnit(x.line.qty, l.unit(x.line.unit), x.line.packQty)),
                    if (x.line.targetUnitPriceSen != null) Muted(l.rfqTargetIs(formatRm(x.line.targetUnitPriceSen!))),
                  ],
                ),
              ),
              for (final (i, s) in c.suppliers.indexed) _cell(context, x, s, i),
            ],
          ),
        for (final (label, value) in _totals(context))
          TableRow(
            decoration: label == l.rfqTotal ? const BoxDecoration(color: ProcureTheme.tableHead) : null,
            children: [
              Padding(
                padding: pad,
                child: Text(label, style: head),
              ),
              for (final s in c.suppliers)
                Padding(
                  padding: pad,
                  child: Text(
                    value(s),
                    style: TextStyle(fontWeight: label == l.rfqTotal ? FontWeight.w700 : FontWeight.w400),
                  ),
                ),
            ],
          ),
        if (widget.onCounter != null)
          TableRow(
            children: [
              Padding(
                padding: pad,
                child: Text(l.rfqCounter, style: head),
              ),
              for (final (i, s) in c.suppliers.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: _counterButton(context, s, i),
                ),
            ],
          ),
      ],
    );
  }

  Widget _counterButton(BuildContext context, RfqComparisonSupplier s, int i) {
    final l = context.l10n;
    final left = c.rfq.status == RfqStatus.awarded ? 0 : widget.rfq.maxCounterRounds - s.countersUsed;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: Key('counter-$i'),
        onPressed: left > 0 && s.bid.status == BidStatus.submitted ? () => widget.onCounter!(s) : null,
        icon: const Icon(Icons.swap_vert, size: 16),
        label: Text(left > 0 ? l.rfqCounterLeft(left) : l.rfqCounterNone),
      ),
    );
  }

  /// 手机：一行一块，里面一家一行
  Widget _narrow(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final x in c.lines) ...[
          Text('${x.line.lineNo}. ${x.line.description}', style: t.titleSmall),
          Muted(l.rfqQtyUnit(x.line.qty, l.unit(x.line.unit), x.line.packQty)),
          const SizedBox(height: 4),
          for (final (i, s) in c.suppliers.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(s.wholesalerName, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  Expanded(flex: 6, child: _cell(context, x, s, i)),
                ],
              ),
            ),
          const Divider(height: 20),
        ],
        for (final (i, s) in c.suppliers.indexed) ...[
          _supplierHead(context, s),
          const SizedBox(height: 4),
          for (final (label, value) in _totals(context))
            Row(
              children: [
                Expanded(child: Muted(label)),
                Text(value(s), style: TextStyle(fontWeight: label == l.rfqTotal ? FontWeight.w700 : FontWeight.w400)),
              ],
            ),
          if (widget.onCounter != null) _counterButton(context, s, i),
          const Divider(height: 20),
        ],
      ],
    );
  }
}

/// 邀请谁：系统建议的批发商（送这一区、有卖这些货的排前面），勾起来
class _InviteDialog extends ConsumerStatefulWidget {
  const _InviteDialog({required this.rfq});

  final Rfq rfq;

  @override
  ConsumerState<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends ConsumerState<_InviteDialog> {
  late final Set<String> _picked = {for (final i in widget.rfq.invites) i.wholesalerId};

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final draft = widget.rfq.status == RfqStatus.draft;
    final already = {for (final i in widget.rfq.invites) i.wholesalerId};
    return AlertDialog(
      title: Text(l.rfqInviteTitle),
      content: SizedBox(
        width: 520,
        child: AsyncBody(
          value: ref.watch(rfqSuggestionsProvider(widget.rfq.id)),
          onRetry: () => ref.invalidate(rfqSuggestionsProvider(widget.rfq.id)),
          builder: (list) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Muted(draft ? l.rfqInviteHelp : l.rfqInviteHelpLive),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (i, s) in list.indexed)
                      CheckboxListTile(
                        key: Key('invite-pick-$i'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _picked.contains(s.wholesalerId),
                        // 发出后只能加，不能拿掉
                        onChanged: !draft && already.contains(s.wholesalerId)
                            ? null
                            : (v) => setState(
                                () => v == true ? _picked.add(s.wholesalerId) : _picked.remove(s.wholesalerId),
                              ),
                        title: Text(s.name),
                        subtitle: Text(
                          [
                            s.delivers ? l.rfqSuggestDelivers : l.rfqSuggestNoDelivery,
                            if (s.matchedLines > 0) l.rfqSuggestMatched(s.matchedLines),
                            if (s.boughtBefore) l.rfqSuggestBought,
                            if (s.ratingCount > 0) '★ ${s.ratingAvg?.toStringAsFixed(1)}',
                          ].join(' · '),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('invite-save'),
          onPressed: () => Navigator.pop(context, _picked.toList()),
          child: Text(l.rfqInviteSave(_picked.length)),
        ),
      ],
    );
  }
}

/// 还价：这一家能供的每一行提一个价钱（不改的留空）
class _CounterDialog extends StatefulWidget {
  const _CounterDialog({required this.comparison, required this.supplier});

  final RfqComparison comparison;
  final RfqComparisonSupplier supplier;

  @override
  State<_CounterDialog> createState() => _CounterDialogState();
}

class _CounterDialogState extends State<_CounterDialog> {
  final _prices = <String, TextEditingController>{};
  final _message = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in _prices.values) {
      c.dispose();
    }
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.supplier;
    final lines = [
      for (final x in widget.comparison.lines)
        if (x.cellFor(s.wholesalerId)?.line.canSupply ?? false) x,
    ];
    return AlertDialog(
      title: Text(l.rfqCounterTitle(s.wholesalerName)),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Muted(l.rfqCounterHelp),
              const SizedBox(height: 10),
              for (final x in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${x.line.lineNo}. ${x.line.description}'),
                            Muted(l.rfqCounterNow(formatRm(x.cellFor(s.wholesalerId)!.line.unitPriceSen ?? 0))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 130,
                        child: TextField(
                          key: Key('counter-price-${x.line.lineNo}'),
                          controller: _prices.putIfAbsent(x.line.id, TextEditingController.new),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: l.rfqCounterPrice, prefixText: 'RM '),
                        ),
                      ),
                    ],
                  ),
                ),
              TextField(
                controller: _message,
                maxLines: 2,
                decoration: InputDecoration(labelText: l.rfqCounterMessage),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: const TextStyle(color: ProcureTheme.problem)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(key: const Key('counter-cancel'), onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('counter-send'),
          onPressed: () {
            final out = <String, int>{};
            for (final e in _prices.entries) {
              if (e.value.text.trim().isEmpty) continue;
              final sen = parseRmToSen(e.value.text);
              if (sen == null) {
                setState(() => _error = l.errInvalidAmount);
                return;
              }
              out[e.key] = sen;
            }
            if (out.isEmpty) {
              setState(() => _error = l.rfqCounterNeedPrice);
              return;
            }
            Navigator.pop(context, (prices: out, message: _message.text));
          },
          child: Text(l.rfqCounterSend),
        ),
      ],
    );
  }
}
