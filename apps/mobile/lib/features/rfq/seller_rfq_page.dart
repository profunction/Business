import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../seller/seller_device.dart';
import '../seller/seller_procurement_page.dart' show askReason;
import 'rfq_common.dart';

/// 一张询价（批发商这边）：
///   * 报价：一行一行填价钱（数字键盘），或「上传报价单」让 AI 先填好，看过再按「送出报价」
///   * 还价：公司提的价钱 →「接受」「不接受」
///   * 竞价：倒数、我的名次、（开了才有的）最低价、「出更低的价」
/// 看不到公司心里的价钱，也看不到别家的名字和价钱（服务器本来就不给）
class SellerRfqPage extends ConsumerStatefulWidget {
  const SellerRfqPage({super.key, required this.rfqId});

  final String rfqId;

  @override
  ConsumerState<SellerRfqPage> createState() => _SellerRfqPageState();
}

class _SellerRfqPageState extends ConsumerState<SellerRfqPage> {
  final _prices = <String, TextEditingController>{};
  final _noSupply = <String>{};
  final _shipping = TextEditingController();
  final _lead = TextEditingController();
  Timer? _poll;
  bool _live = false;
  String? _busy;

  /// 表格是照哪一版填的（草稿 / 上一版变了才重填，不会把正在打的字盖掉）
  String? _filledFrom;
  bool _aiFilled = false;

  @override
  void initState() {
    super.initState();
    // 竞价进行中：每 5 秒重读（名次、最低价、有没有延长）
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _live && _busy == null) ref.invalidate(sellerRfqProvider(widget.rfqId));
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    for (final c in _prices.values) {
      c.dispose();
    }
    _shipping.dispose();
    _lead.dispose();
    super.dispose();
  }

  void _fill(SellerRfq r) {
    final from = r.draft ?? r.myBid;
    // 草稿送出之后 id 一样、状态变了：也要重填（「AI 先填好」的提示才会收起来）
    final key = '${from?.id}:${from?.status.name}:${from?.revision}';
    if (_filledFrom == key) return;
    _filledFrom = key;
    _noSupply.clear();
    for (final l in r.lines) {
      final bl = from?.lineFor(l.id);
      final c = _prices.putIfAbsent(l.id, TextEditingController.new);
      c.text = bl?.unitPriceSen == null ? '' : senToInput(bl!.unitPriceSen!);
      if (bl != null && !bl.canSupply) _noSupply.add(l.id);
    }
    _shipping.text = from == null || from.shippingFeeSen == 0 ? '' : senToInput(from.shippingFeeSen);
    _lead.text = from?.leadTimeDays?.toString() ?? '';
    _aiFilled = r.draft?.source == BidSource.uploadAi || r.draft?.source == BidSource.whatsappAi;
  }

  int get _shippingSen => _shipping.text.trim().isEmpty ? 0 : (parseRmToSen(_shipping.text) ?? -1);

  /// 现在填的总额（没填完 / 填错 = null）
  int? _total(SellerRfq r) {
    if (_shippingSen < 0) return null;
    var total = _shippingSen;
    var any = false;
    for (final l in r.lines) {
      if (_noSupply.contains(l.id)) continue;
      final sen = parseRmToSen(_prices[l.id]?.text ?? '');
      if (sen == null) return null;
      total += sen * l.qty;
      any = true;
    }
    return any ? total : null;
  }

  Future<void> _run(String key, Future<void> Function() action, {String? done}) async {
    setState(() => _busy = key);
    try {
      await action();
      if (!mounted) return;
      refreshSellerRfqs(ref, rfqId: widget.rfqId);
      if (done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, _errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  String _errorText(Object e) {
    final l = context.l10n;
    if (e is AppError) {
      switch (e.code) {
        case 'BID_TOO_HIGH':
          return l.rfqErrTooHigh(formatRm(int.tryParse(e.detail ?? '') ?? 0));
        case 'BID_NOT_LOWEST':
          return l.rfqErrNotLowest;
        case 'BID_INCOMPLETE':
          return l.rfqErrIncomplete;
        case 'AUCTION_NOT_LIVE':
          return l.rfqErrNotLive;
        case 'RFQ_NOT_OPEN':
          return l.rfqErrClosed;
        case 'COUNTER_NOT_ALLOWED':
          return l.rfqErrCounter;
        case 'AI_NOT_CONFIGURED':
          return l.rfqAiNotConfigured;
        case 'UNSUPPORTED_FILE' || 'FILE_TOO_LARGE':
          return l.rfqAiBadFile;
      }
      if (e.code.startsWith('AI_') || e.code == 'TOO_MANY_AI_RUNS') return l.rfqAiFailed;
    }
    return l.error(e);
  }

  BidDraft _draft(SellerRfq r) => BidDraft(
    shippingFeeSen: _shippingSen < 0 ? 0 : _shippingSen,
    leadTimeDays: int.tryParse(_lead.text.trim()),
    lines: [
      for (final l in r.lines)
        BidDraftLine(
          rfqLineId: l.id,
          canSupply: !_noSupply.contains(l.id),
          unitPriceSen: parseRmToSen(_prices[l.id]?.text ?? ''),
          altDescription: (r.draft ?? r.myBid)?.lineFor(l.id)?.altDescription,
        ),
    ],
  );

  /// 「送出报价」：先存草稿（整份取代），再送出
  Future<void> _submit(SellerRfq r) async {
    final l = context.l10n;
    if (_total(r) == null) {
      showMessage(context, l.rfqErrIncomplete, error: true);
      return;
    }
    final wid = ref.read(wholesalerIdProvider);
    await _run('submit', () async {
      final api = ref.read(apiProvider);
      final id = await api.saveBidDraft(r.rfqId, wid, _draft(r));
      await api.submitBid(id);
      _filledFrom = null;
    }, done: l.rfqBidSent);
  }

  /// 「上传报价单」：拍照 / 选照片 / 选文件 → AI 读成草稿 → 表格先填好，看过才送出
  Future<void> _upload(SellerRfq r) async {
    final l = context.l10n;
    final source = await showModalBottomSheet<PickSource>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(l.rfqUploadTitle, style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(l.rfqUploadHint, style: Theme.of(context).textTheme.bodySmall),
            ),
            ListTile(
              key: const Key('upload-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l.rfqUploadCamera),
              onTap: () => Navigator.pop(context, PickSource.camera),
            ),
            ListTile(
              key: const Key('upload-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l.rfqUploadGallery),
              onTap: () => Navigator.pop(context, PickSource.gallery),
            ),
            ListTile(
              key: const Key('upload-file'),
              leading: const Icon(Icons.description_outlined),
              title: Text(l.rfqUploadFile),
              onTap: () => Navigator.pop(context, PickSource.file),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final device = ref.read(sellerDeviceProvider);
    final PickedFile? file;
    try {
      file = source == PickSource.file
          ? await device.pickFile(extensions: const ['pdf', 'xlsx', 'xls', 'csv', 'jpg', 'jpeg', 'png'])
          : await device.pickImage(source, purpose: PickPurpose.document);
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
      return;
    }
    if (file == null || !mounted) return;
    final picked = file;
    final wid = ref.read(wholesalerIdProvider);
    await _run('upload', () async {
      await ref
          .read(apiProvider)
          .readQuoteDocument(rfqId: r.rfqId, wholesalerId: wid, bytes: await picked.read(), fileName: picked.name);
      _filledFrom = null;
    }, done: l.rfqAiDone);
  }

  Future<void> _withdraw(SellerRfq r) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l.rfqWithdrawTitle,
      content: Text(l.rfqWithdrawBody),
      confirmLabel: l.rfqWithdraw,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run('withdraw', () async {
      await ref.read(apiProvider).withdrawBid(r.myBid!.id);
      _filledFrom = null;
    }, done: l.rfqWithdrawn);
  }

  Future<void> _decline(SellerRfq r) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l.rfqDeclineTitle,
      content: Text(l.rfqDeclineBody),
      confirmLabel: l.rfqDecline,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final wid = ref.read(wholesalerIdProvider);
    await _run('decline', () => ref.read(apiProvider).declineRfq(r.rfqId, wid), done: l.rfqDeclined);
  }

  Future<void> _counter(RfqCounter c, {required bool accept}) async {
    final l = context.l10n;
    if (accept) {
      final ok = await confirmDialog(
        context,
        title: l.rfqCounterAcceptTitle,
        content: Text(l.rfqCounterAcceptBody(formatRm(c.newTotalSen ?? 0))),
        confirmLabel: l.rfqCounterAccept,
      );
      if (!ok || !mounted) return;
      await _run('counter', () async {
        await ref.read(apiProvider).acceptCounter(c.id);
        _filledFrom = null;
      }, done: l.rfqCounterAccepted);
    } else {
      final reason = await askReason(context, title: l.rfqCounterRejectTitle, hint: l.rfqCounterRejectHint);
      if (reason == null || !mounted) return;
      await _run(
        'counter',
        () => ref.read(apiProvider).rejectCounter(c.id, reason: reason),
        done: l.rfqCounterRejected,
      );
    }
  }

  /// 「出更低的价」
  Future<void> _bid(SellerRfq r) async {
    final l = context.l10n;
    final total = _total(r);
    if (total == null || _noSupply.isNotEmpty) {
      showMessage(context, l.rfqErrAuctionLines, error: true);
      return;
    }
    final max = r.auction?.maxNextTotalSen;
    if (max != null && total > max) {
      showMessage(context, l.rfqErrTooHigh(formatRm(max)), error: true);
      return;
    }
    final ok = await confirmDialog(
      context,
      title: l.rfqBidConfirmTitle(formatRm(total)),
      content: Text(l.rfqBidConfirmBody),
      confirmLabel: l.rfqBidLower,
    );
    if (!ok || !mounted) return;
    final wid = ref.read(wholesalerIdProvider);
    await _run('bid', () async {
      final res = await ref.read(apiProvider).placeAuctionBid(r.rfqId, wid, {
        for (final x in r.lines) x.id: parseRmToSen(_prices[x.id]!.text)!,
      }, shippingFeeSen: _shippingSen);
      _filledFrom = null;
      if (mounted) {
        showMessage(
          context,
          [
            res.rank == null ? l.rfqBidPlaced : l.rfqBidPlacedRank(res.rank!),
            if (res.extended) l.rfqBidExtended,
          ].join(' '),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(sellerRfqProvider(widget.rfqId));
    final r = value.value;
    if (r != null) {
      _fill(r);
      _live = r.isAuction && (r.status == RfqStatus.open || r.status == RfqStatus.scheduled);
    }
    return Scaffold(
      appBar: AppBar(title: Text(r?.rfqNo ?? l.rfqSellerTitle)),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(sellerRfqProvider(widget.rfqId)),
        builder: (r) => _body(context, r),
      ),
      bottomNavigationBar: r == null ? null : _bottom(context, r),
    );
  }

  Widget? _bottom(BuildContext context, SellerRfq r) {
    final l = context.l10n;
    if (r.canBid) {
      final total = _total(r);
      return BottomAction(
        above: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: AmountRow(
            key: const Key('bid-total'),
            label: l.rfqYourTotal,
            value: total == null ? '—' : formatRm(total),
            bold: true,
          ),
        ),
        child: BusyButton(
          key: const Key('bid-lower'),
          label: r.myBid == null ? l.rfqBidFirst : l.rfqBidLower,
          icon: Icons.south,
          busy: _busy == 'bid',
          onPressed: _busy == null ? () => _bid(r) : null,
        ),
      );
    }
    if (!r.canQuote) return null;
    final total = _total(r);
    return BottomAction(
      above: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: AmountRow(
          key: const Key('bid-total'),
          label: l.rfqYourTotal,
          value: total == null ? '—' : formatRm(total),
          bold: true,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('bid-upload'),
              onPressed: _busy == null ? () => _upload(r) : null,
              icon: _busy == 'upload'
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file, size: 20),
              label: Text(l.rfqUpload, textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BusyButton(
              key: const Key('bid-submit'),
              label: r.myBid == null ? l.rfqSubmit : l.rfqSubmitAgain,
              busy: _busy == 'submit',
              onPressed: _busy == null ? () => _submit(r) : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, SellerRfq r) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final lang = l.localeName.split('_').first;
    final editable = r.canQuote || r.canBid;
    final counter = r.canRespondCounter ? r.openCounter : null;
    final shown = r.myBid;
    return RefreshIndicator(
      onRefresh: () => ref.refresh(sellerRfqProvider(widget.rfqId).future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(r.title, style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            [r.companyName, if (r.siteArea != null) l.rfqDeliverTo(r.siteArea!.of(lang))].join(' · '),
            style: t.bodyMedium?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          RfqChips(kind: r.kind, status: r.status),
          const SizedBox(height: 10),
          if (r.result != null) ...[_ResultBanner(rfq: r), const SizedBox(height: 10)],
          if (r.inviteStatus == RfqInviteStatus.declined && r.result == null) ...[
            NoticeBanner(color: AppTheme.warningBg, icon: Icons.do_not_disturb_alt, text: l.rfqYouDeclined),
            const SizedBox(height: 10),
          ],
          if (r.isAuction && r.status != RfqStatus.cancelled && r.status != RfqStatus.awarded)
            _AuctionPanel(rfq: r, onDone: () => ref.invalidate(sellerRfqProvider(widget.rfqId)))
          else if (r.status == RfqStatus.open && r.endsAt != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: AppTheme.caution),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.rfqClosesIn, style: t.bodySmall),
                          RfqCountdown(
                            key: const Key('rfq-countdown'),
                            endsAt: r.endsAt!,
                            serverNow: r.serverNow,
                            style: t.titleLarge,
                            onDone: () => ref.invalidate(sellerRfqProvider(widget.rfqId)),
                          ),
                          Text(l.rfqClosesAt(l.dateTime(r.endsAt!)), style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (r.kind == RfqKind.sealed && r.status == RfqStatus.open) ...[
            const SizedBox(height: 8),
            InfoLine(icon: Icons.lock_outline, text: l.rfqSealedSellerHint),
          ],
          if (r.neededBy != null || r.creditDaysWanted != null || (r.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (r.neededBy != null)
                      InfoLine(icon: Icons.event_outlined, text: l.rfqNeededBy(l.date(r.neededBy!))),
                    if (r.creditDaysWanted != null)
                      InfoLine(
                        icon: Icons.account_balance_wallet_outlined,
                        text: l.rfqCreditWanted(r.creditDaysWanted!),
                      ),
                    if ((r.notes ?? '').isNotEmpty) InfoLine(icon: Icons.sticky_note_2_outlined, text: r.notes!),
                  ],
                ),
              ),
            ),
          ],
          if (counter != null) ...[
            const SizedBox(height: 12),
            _CounterCard(
              counter: counter,
              serverNow: r.serverNow,
              busy: _busy == 'counter',
              onAccept: () => _counter(counter, accept: true),
              onReject: () => _counter(counter, accept: false),
            ),
          ],
          SectionHeader(title: editable ? l.rfqYourPrices : l.rfqItems),
          if (_aiFilled && editable) ...[
            NoticeBanner(
              key: const Key('bid-ai-banner'),
              color: AppTheme.infoBg,
              icon: Icons.auto_awesome_outlined,
              text: l.rfqAiCheck,
            ),
            const SizedBox(height: 8),
          ],
          for (final x in r.lines) _line(context, r, x, editable, shown),
          if (editable) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('bid-shipping'),
                    controller: _shipping,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    decoration: InputDecoration(labelText: l.rfqShippingFee, prefixText: 'RM ', hintText: '0.00'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (r.canQuote) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('bid-lead'),
                      controller: _lead,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l.rfqLeadDays),
                    ),
                  ),
                ],
              ],
            ),
          ] else if (shown != null) ...[
            const SizedBox(height: 4),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  children: [
                    AmountRow(label: l.rfqGoods, value: formatRm(shown.goodsTotalSen)),
                    AmountRow(label: l.rfqShippingFee, value: formatRm(shown.shippingFeeSen)),
                    AmountRow(
                      key: const Key('my-total'),
                      label: l.rfqYourTotal,
                      value: formatRm(shown.totalSen),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (r.history.length > 1) ...[
            SectionHeader(title: l.rfqHistory),
            GroupedCard(
              children: [
                for (final h in r.history)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            [
                              l.rfqRevision(h.revision),
                              if (h.source == BidSource.counter) l.rfqViaCounter,
                              if (h.submittedAt != null) l.dateTime(h.submittedAt!),
                            ].join(' · '),
                            style: t.bodySmall,
                          ),
                        ),
                        Text(
                          formatRm(h.totalSen),
                          style: h.status == BidStatus.superseded ? t.bodySmall : t.titleSmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          if (r.canWithdraw || r.canDecline) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                if (r.canWithdraw)
                  TextButton(
                    key: const Key('bid-withdraw'),
                    onPressed: _busy == null ? () => _withdraw(r) : null,
                    child: Text(l.rfqWithdraw),
                  ),
                if (r.canDecline)
                  TextButton(
                    key: const Key('bid-decline'),
                    onPressed: _busy == null ? () => _decline(r) : null,
                    child: Text(l.rfqDecline),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 一行货：要什么、要几个；可以报价时右边是价钱的输入框（数字键盘）
  Widget _line(BuildContext context, SellerRfq r, RfqLine x, bool editable, RfqBid? shown) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final no = _noSupply.contains(x.id);
    final sen = parseRmToSen(_prices[x.id]?.text ?? '');
    final bl = shown?.lineFor(x.id);
    return Card(
      key: Key('bid-line-${x.lineNo}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${x.lineNo}. ${x.description}', style: t.titleSmall),
            if ((x.spec ?? '').isNotEmpty) Text(x.spec!, style: t.bodySmall),
            const SizedBox(height: 2),
            Text(l.rfqWanted(l.rfqQtyText(x.qty, l.unit(x.unit), x.packQty)), style: t.bodySmall),
            const SizedBox(height: 8),
            if (editable)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      key: Key('bid-price-${x.lineNo}'),
                      controller: _prices[x.id],
                      enabled: !no,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                      decoration: InputDecoration(
                        labelText: l.rfqPricePer(l.unit(x.unit)),
                        prefixText: 'RM ',
                        hintText: '0.00',
                        helperText: no || sen == null ? null : l.rfqLineTotal(formatRm(sen * x.qty)),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (r.canQuote) ...[
                    const SizedBox(width: 6),
                    FilterChip(
                      key: Key('bid-nosupply-${x.lineNo}'),
                      label: Text(l.rfqNoSupply),
                      selected: no,
                      onSelected: (v) => setState(() => v ? _noSupply.add(x.id) : _noSupply.remove(x.id)),
                    ),
                  ],
                ],
              )
            else if (bl != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bl.canSupply ? l.rfqPriceEach(formatRm(bl.unitPriceSen ?? 0), l.unit(x.unit)) : l.rfqNoSupply,
                      style: t.bodyMedium,
                    ),
                  ),
                  if (bl.canSupply) Text(formatRm(bl.lineTotalSen ?? 0), style: t.titleSmall),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// 结果：中了（哪几行、采购单号）/ 没中 / 公司取消了
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.rfq});

  final SellerRfq rfq;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final res = rfq.result!;
    final (color, icon, text) = switch (res.status) {
      'won' => (
        AppTheme.successBg,
        Icons.emoji_events_outlined,
        res.lineNos.length == rfq.lines.length
            ? l.rfqResultWon(res.poNo ?? '')
            : l.rfqResultWonLines(res.lineNos.join('、'), res.poNo ?? ''),
      ),
      'cancelled' => (AppTheme.warningBg, Icons.cancel_outlined, l.rfqResultCancelled),
      _ => (AppTheme.warningBg, Icons.info_outline, l.rfqResultLost),
    };
    return NoticeBanner(
      key: const Key('rfq-result'),
      color: color,
      icon: icon,
      text: text,
      action: res.won && res.orderId != null
          ? TextButton(
              key: const Key('rfq-open-order'),
              onPressed: () => context.push('/seller/orders/${res.orderId}'),
              child: Text(l.rfqOpenOrder),
            )
          : null,
    );
  }
}

/// 还价：公司对我这一版报价提的价钱。「接受」→ 变成我新的一版报价；「不接受」→ 原来的照旧
class _CounterCard extends StatelessWidget {
  const _CounterCard({
    required this.counter,
    required this.serverNow,
    required this.busy,
    required this.onAccept,
    required this.onReject,
  });

  final RfqCounter counter;
  final DateTime? serverNow;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return Card(
      key: const Key('counter-card'),
      color: AppTheme.warningBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: const BorderSide(color: AppTheme.warningBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.swap_vert, color: AppTheme.caution),
                const SizedBox(width: 8),
                Expanded(child: Text(l.rfqCounterTitle, style: t.titleMedium)),
              ],
            ),
            if ((counter.message ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('「${counter.message}」', style: t.bodyMedium),
            ],
            const SizedBox(height: 8),
            for (final x in counter.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text('${x.lineNo}. ${x.description}', style: t.bodyMedium)),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatRm(x.bidUnitPriceSen ?? 0),
                          style: t.bodySmall?.copyWith(decoration: TextDecoration.lineThrough),
                        ),
                        Text(formatRm(x.unitPriceSen), style: t.titleSmall?.copyWith(color: AppTheme.problem)),
                      ],
                    ),
                  ],
                ),
              ),
            const Divider(height: 18),
            AmountRow(
              key: const Key('counter-total'),
              label: l.rfqCounterNewTotal,
              value: formatRm(counter.newTotalSen ?? 0),
              bold: true,
            ),
            if (counter.expiresAt != null)
              Wrap(
                children: [
                  Text('${l.rfqCounterExpires} ', style: t.bodySmall),
                  RfqCountdown(endsAt: counter.expiresAt!, serverNow: serverNow, style: t.bodySmall),
                ],
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('counter-reject'),
                    onPressed: busy ? null : onReject,
                    child: Text(l.rfqCounterReject, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BusyButton(
                    key: const Key('counter-accept'),
                    label: l.rfqCounterAccept,
                    busy: busy,
                    onPressed: busy ? null : onAccept,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 竞价：倒数、我的名次、（开了才有）现在的最低总价、下一次最多可以出多少
class _AuctionPanel extends StatelessWidget {
  const _AuctionPanel({required this.rfq, required this.onDone});

  final SellerRfq rfq;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final a = rfq.auction!;
    final live = rfq.status == RfqStatus.open;
    final scheduled = rfq.status == RfqStatus.scheduled;
    return Card(
      key: const Key('auction-panel'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.gavel_outlined, color: live ? AppTheme.problem : AppTheme.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    scheduled
                        ? l.rfqAuctionStartsIn
                        : live
                        ? l.rfqAuctionEndsIn
                        : l.rfqAuctionEnded,
                    style: t.titleSmall,
                  ),
                ),
                if (live || scheduled)
                  RfqCountdown(
                    key: const Key('auction-countdown'),
                    endsAt: scheduled ? rfq.auctionStartsAt! : rfq.auctionEndsAt!,
                    serverNow: rfq.serverNow,
                    style: t.headlineSmall?.copyWith(
                      color: live ? AppTheme.problem : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    onDone: onDone,
                  ),
              ],
            ),
            const Divider(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Stat(
                    key: const Key('auction-rank'),
                    label: l.rfqMyRank,
                    value: a.myRank == null
                        ? (a.showRank && a.myTotalSen == null ? l.rfqNoBidYet : '—')
                        : '#${a.myRank}',
                    color: a.myRank == 1 ? AppTheme.confirm : null,
                  ),
                ),
                if (a.showBestPrice)
                  Expanded(
                    child: _Stat(
                      key: const Key('auction-best'),
                      label: l.rfqBestNow,
                      value: a.bestTotalSen == null ? '—' : formatRm(a.bestTotalSen!),
                    ),
                  ),
                Expanded(
                  child: _Stat(
                    key: const Key('auction-mine'),
                    label: l.rfqMyBid,
                    value: a.myTotalSen == null ? '—' : formatRm(a.myTotalSen!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (live && a.maxNextTotalSen != null)
              InfoLine(
                key: const Key('auction-next'),
                icon: Icons.south,
                text: l.rfqNextMax(formatRm(a.maxNextTotalSen!)),
                color: AppTheme.caution,
              ),
            InfoLine(
              icon: Icons.rule,
              text: [
                l.rfqRuleDrop(formatSen(a.minDecrementBp / 100)),
                if (a.beatBest) l.rfqRuleBeatBest,
                if (a.extendMinutes > 0) l.rfqRuleExtend(a.extendMinutes),
              ].join(' '),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.bodySmall, maxLines: 2),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: t.titleLarge?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
