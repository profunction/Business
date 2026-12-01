import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/providers.dart';
import '../../app/seller_providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../company/receiving_text.dart';
import 'seller_device.dart';

/// 批发商首页的「公司采购」入口：要开发票（N）。没有公司客户的批发商看不到
class SellerProcurementEntry extends ConsumerWidget {
  const SellerProcurementEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(sellerProcurementProvider).value;
    // 只有询价、没有采购单 / 发票的批发商：这一块不用出现（询价有自己的入口）
    if (home == null || home.hasNoOrders) return const SizedBox.shrink();
    final l = context.l10n;
    final extra = [
      if (home.creditRequests.isNotEmpty) l.companySellerCreditCount(home.creditRequests.length),
      if (home.paymentsToConfirm.isNotEmpty) l.companySellerPaymentCount(home.paymentsToConfirm.length),
      if (home.statements.isNotEmpty) l.companySellerStatementCount(home.statements.length),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ActionTile(
        key: const Key('seller-procurement'),
        icon: Icons.request_quote_outlined,
        title: l.companySellerToInvoice(home.toInvoice.length),
        subtitle: extra.isEmpty ? l.companySellerProcurementHint : extra.join(' · '),
        onTap: () => context.push('/seller/procurement'),
      ),
    );
  }
}

/// 公司采购（批发商这边）：要开发票的采购单、记账申请、等确认的付款、月结单、我开的发票
class SellerProcurementPage extends ConsumerStatefulWidget {
  const SellerProcurementPage({super.key});

  @override
  ConsumerState<SellerProcurementPage> createState() => _SellerProcurementPageState();
}

class _SellerProcurementPageState extends ConsumerState<SellerProcurementPage> {
  String? _busy;

  Future<void> _run(String key, Future<void> Function() action, {String? done}) async {
    setState(() => _busy = key);
    try {
      await action();
      if (!mounted) return;
      refreshSellerProcurement(ref);
      if (done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, context.l10n.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// 「用收货数量开发票」：建草稿 → 去那一页看过再送出
  Future<void> _invoice(PoToInvoice p) => _run('inv-${p.po.id}', () async {
    final id = await ref.read(apiProvider).createInvoiceFromPo(p.po.id);
    if (mounted) await context.push('/seller/procurement/invoices/$id');
  });

  /// 拍自己的发票 → AI 读成草稿 → 去那一页核对
  Future<void> _photo(PoToInvoice p) async {
    final l = context.l10n;
    final PickedFile? file;
    try {
      file = await ref.read(sellerDeviceProvider).pickImage(PickSource.camera, purpose: PickPurpose.document);
    } catch (e) {
      if (mounted) showMessage(context, l.error(e), error: true);
      return;
    }
    if (file == null || !mounted) return;
    final picked = file;
    await _run('photo-${p.po.id}', () async {
      final api = ref.read(apiProvider);
      final ProcurementDocument doc;
      try {
        doc = await api.readProcurementDocument(
          kind: ProcDocKind.invoice,
          poId: p.po.id,
          ownerFolder: 'wholesaler/${p.po.wholesalerId}',
          bytes: await picked.read(),
          fileName: picked.name,
        );
      } on AppError catch (e) {
        if (mounted) {
          showMessage(
            context,
            e.code == 'AI_NOT_CONFIGURED' ? l.companyAiNotConfigured : l.companyAiFailed,
            error: true,
          );
        }
        return;
      }
      if (mounted && doc.resultRef != null) await context.push('/seller/procurement/invoices/${doc.resultRef}');
    });
  }

  Future<void> _credit(CreditTerms t, bool approve) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: approve ? l.companyCreditAgreeTitle(t.companyName) : l.companyCreditDeclineTitle(t.companyName),
      content: Text(
        approve
            ? l.companyCreditAgreeBody(
                t.pendingCreditDays ?? 0,
                t.pendingCreditLimitSen == null ? l.companyCreditNoLimit : formatRm(t.pendingCreditLimitSen!),
              )
            : l.companyCreditDeclineBody,
      ),
      confirmLabel: approve ? l.companyCreditAgree : l.companyCreditDecline,
      destructive: !approve,
    );
    if (!ok || !mounted) return;
    await _run(
      'credit-${t.companyId}',
      () => ref.read(apiProvider).respondCreditTerms(t.companyId, t.wholesalerId, approve: approve),
      done: approve ? l.companyCreditAgreed : l.companyCreditDeclined,
    );
  }

  Future<void> _confirmPayment(SupplierPayment p) async {
    final l = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l.companyPayConfirmTitle(formatRm(p.amountSen)),
      content: Text(l.companyPayConfirmBody(p.companyName)),
      confirmLabel: l.companyPayConfirm,
    );
    if (!ok || !mounted) return;
    await _run(
      'pay-${p.id}',
      () => ref.read(apiProvider).confirmSupplierPayment(p.id),
      done: l.companyPayConfirmedDone,
    );
  }

  Future<void> _disputePayment(SupplierPayment p) async {
    final l = context.l10n;
    final reason = await askReason(context, title: l.companyPayDisputeTitle, hint: l.companyPayDisputeHint);
    if (reason == null || !mounted) return;
    await _run(
      'pay-${p.id}',
      () => ref.read(apiProvider).disputeSupplierPayment(p.id, reason),
      done: l.companyPayDisputedDone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final home = ref.watch(sellerProcurementProvider);
    final invoices = ref.watch(sellerInvoicesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.companySellerProcurement)),
      body: AsyncView(
        value: home,
        onRetry: () => ref.invalidate(sellerProcurementProvider),
        builder: (h) => RefreshIndicator(
          onRefresh: () async {
            refreshSellerProcurement(ref);
            await ref.read(sellerProcurementProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              SectionHeader(title: l.companySellerToInvoice(h.toInvoice.length)),
              if (h.toInvoice.isEmpty)
                _Empty(text: l.companySellerToInvoiceEmpty)
              else
                for (final p in h.toInvoice)
                  Card(
                    key: Key('to-invoice-${p.po.poNo}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.companyName, style: t.titleSmall),
                                    const SizedBox(height: 2),
                                    Text('${p.po.poNo} · ${l.companyTerms(p.po.creditDays)}', style: t.bodySmall),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(formatRm(p.uninvoicedSen), style: t.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(l.companySellerUninvoicedHint, style: t.bodySmall),
                          const SizedBox(height: 10),
                          BusyButton(
                            key: Key('invoice-${p.po.poNo}'),
                            label: l.companySellerInvoiceFromGrn,
                            icon: Icons.receipt_long,
                            busy: _busy == 'inv-${p.po.id}',
                            onPressed: _busy == null ? () => _invoice(p) : null,
                          ),
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                            key: Key('invoice-photo-${p.po.poNo}'),
                            onPressed: _busy == null ? () => _photo(p) : null,
                            icon: _busy == 'photo-${p.po.id}'
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.photo_camera_outlined),
                            label: Text(_busy == 'photo-${p.po.id}' ? l.companyAiReading : l.companySellerInvoicePhoto),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (h.creditRequests.isNotEmpty) ...[
                SectionHeader(title: l.companySellerCreditRequests),
                for (final c in h.creditRequests)
                  Card(
                    key: Key('credit-${c.companyName}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(c.companyName, style: t.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            l.companyCreditAsk(
                              c.pendingCreditDays ?? 0,
                              c.pendingCreditLimitSen == null
                                  ? l.companyCreditNoLimit
                                  : formatRm(c.pendingCreditLimitSen!),
                            ),
                            style: t.bodyMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.status == TermsStatus.approved
                                ? l.companyCreditNow(l.companyTerms(c.creditDays), formatRm(c.exposureSen))
                                : l.companyCreditNowCod(formatRm(c.exposureSen)),
                            style: t.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  key: Key('credit-decline-${c.companyName}'),
                                  onPressed: _busy == null ? () => _credit(c, false) : null,
                                  child: Text(l.companyCreditDecline),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  key: Key('credit-agree-${c.companyName}'),
                                  onPressed: _busy == null ? () => _credit(c, true) : null,
                                  child: Text(l.companyCreditAgree),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              if (h.paymentsToConfirm.isNotEmpty) ...[
                SectionHeader(title: l.companySellerPayments),
                for (final p in h.paymentsToConfirm)
                  Card(
                    key: Key('payment-${p.reference ?? p.id}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(p.companyName, style: t.titleSmall)),
                              const SizedBox(width: 8),
                              Text(formatRm(p.amountSen), style: t.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(l.companyPayInfo(companyDay(p.paidOn), p.reference ?? '—'), style: t.bodySmall),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  key: Key('payment-dispute-${p.reference ?? p.id}'),
                                  onPressed: _busy == null ? () => _disputePayment(p) : null,
                                  child: Text(l.companyPayNotReceived),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  key: Key('payment-confirm-${p.reference ?? p.id}'),
                                  onPressed: _busy == null ? () => _confirmPayment(p) : null,
                                  child: Text(l.companyPayConfirm),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              if (h.statements.isNotEmpty) ...[
                SectionHeader(title: l.companySellerStatements),
                GroupedCard(
                  children: [
                    for (final s in h.statements)
                      InkWell(
                        key: Key('statement-${s.statementNo}'),
                        onTap: () => context.push('/seller/procurement/statements/${s.id}'),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.companyName, style: t.titleSmall),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.statementNo} · ${companyMonth(s.periodMonth)} · ${l.companyStatementInvoices(s.invoiceCount)}',
                                      style: t.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(formatRm(s.dueSen), style: t.titleMedium),
                              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              SectionHeader(title: l.companySellerInvoices),
              AsyncView(
                value: invoices,
                onRetry: () => ref.invalidate(sellerInvoicesProvider),
                builder: (list) => list.isEmpty
                    ? _Empty(text: l.companySellerInvoicesEmpty)
                    : GroupedCard(children: [for (final v in list.take(30)) _InvoiceTile(invoice: v)]),
              ),
              const SizedBox(height: 12),
              Text(l.companySellerNoMoney, style: t.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
    ),
  );
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice});

  final SupplierInvoiceSummary invoice;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final v = invoice;
    return InkWell(
      key: Key('invoice-row-${v.invoiceNo}'),
      onTap: () => context.push('/seller/procurement/invoices/${v.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.invoiceNo ?? l.companyInvNoNumber, style: t.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${v.companyName} · ${v.poNo}',
                    style: t.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  TagChip(label: l.companyInvoiceStatus(v.status), color: companyInvoiceColor(v.status)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatRm(v.totalSen), style: t.titleMedium),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// 问一句原因（没收到付款、作废发票）。按取消回传 null
Future<String?> askReason(BuildContext context, {required String title, required String hint}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        key: const Key('reason-field'),
        controller: c,
        autofocus: true,
        maxLines: 2,
        maxLength: 200,
        decoration: InputDecoration(hintText: hint),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancel)),
        FilledButton(
          key: const Key('reason-ok'),
          onPressed: () {
            if (c.text.trim().isNotEmpty) Navigator.pop(context, c.text.trim());
          },
          child: Text(context.l10n.companySend),
        ),
      ],
    ),
  );
}

/// 一张发票（批发商这边）：草稿可以改号码、送出；送出后看对账结果；还没批准的可以作废
class SellerInvoicePage extends ConsumerStatefulWidget {
  const SellerInvoicePage({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  ConsumerState<SellerInvoicePage> createState() => _SellerInvoicePageState();
}

class _SellerInvoicePageState extends ConsumerState<SellerInvoicePage> {
  bool _busy = false;

  Future<void> _do(Future<void> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      refreshSellerProcurement(ref);
      if (done != null) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, context.l10n.error(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editNo(SupplierInvoice v) async {
    final l = context.l10n;
    final c = TextEditingController(text: v.summary.invoiceNo ?? '');
    final no = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.companyInvNoTitle),
        content: TextField(
          key: const Key('invoice-no-field'),
          controller: c,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(hintText: l.companyInvNoHint),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
          FilledButton(
            key: const Key('invoice-no-ok'),
            onPressed: () => Navigator.pop(context, c.text.trim()),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (no == null || no.isEmpty || !mounted) return;
    await _do(() => ref.read(apiProvider).saveSupplierInvoice(invoiceId: v.summary.id, invoiceNo: no, lines: v.lines));
  }

  Future<void> _void(SupplierInvoice v) async {
    final l = context.l10n;
    String? reason;
    if (v.summary.status == SupplierInvoiceStatus.draft) {
      if (!await confirmDialog(
        context,
        title: l.companyInvVoidTitle,
        confirmLabel: l.companyInvVoid,
        destructive: true,
      )) {
        return;
      }
    } else {
      reason = await askReason(context, title: l.companyInvVoidTitle, hint: l.companyInvVoidHint);
      if (reason == null) return;
    }
    if (!mounted) return;
    await _do(() => ref.read(apiProvider).voidSupplierInvoice(v.summary.id, reason: reason), done: l.companyInvVoided);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final invoice = ref.watch(sellerInvoiceProvider(widget.invoiceId));
    return Scaffold(
      appBar: AppBar(title: Text(l.companyInvTitle)),
      body: AsyncView(
        value: invoice,
        onRetry: () => ref.invalidate(sellerInvoiceProvider(widget.invoiceId)),
        builder: (v) {
          final s = v.summary;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.invoiceNo ?? l.companyInvNoNumber,
                                key: const Key('invoice-no'),
                                style: t.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text('${s.companyName} · ${s.poNo}', style: t.bodySmall),
                            ],
                          ),
                        ),
                        if (v.canEdit)
                          TextButton(
                            key: const Key('invoice-edit-no'),
                            onPressed: _busy ? null : () => _editNo(v),
                            child: Text(l.companyInvChangeNo),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TagChip(label: l.companyInvoiceStatus(s.status), color: companyInvoiceColor(s.status)),
                    ),
                    if (s.status == SupplierInvoiceStatus.draft) ...[
                      const SizedBox(height: 10),
                      NoticeBanner(color: AppTheme.infoBg, icon: Icons.info_outline, text: l.companyInvDraftHint),
                    ],
                    if (s.status == SupplierInvoiceStatus.exception) ...[
                      const SizedBox(height: 10),
                      NoticeBanner(
                        key: const Key('invoice-exception'),
                        color: AppTheme.warningBg,
                        icon: Icons.error_outline,
                        text: l.companyInvExceptionHint,
                      ),
                    ],
                    if (v.disputeReason != null) ...[
                      const SizedBox(height: 10),
                      NoticeBanner(
                        key: const Key('invoice-dispute'),
                        color: AppTheme.problemBg,
                        icon: Icons.report_gmailerrorred,
                        text: l.companyInvDisputeHint(v.disputeReason!),
                      ),
                    ],
                    SectionHeader(title: l.companyInvLines),
                    GroupedCard(
                      children: [
                        for (final i in v.lines)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: Text(i.description, style: t.bodyLarge)),
                                    const SizedBox(width: 8),
                                    Text(formatRm(i.lineTotalSen), style: t.titleSmall),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(l.companyInvLineQty(i.qty, formatRm(i.unitPriceSen)), style: t.bodySmall),
                                if (i.result != null && i.result != MatchResult.matched) ...[
                                  const SizedBox(height: 6),
                                  TagChip(
                                    label: l.companyMatchResult(i.result!),
                                    color: AppTheme.problem,
                                    icon: Icons.error_outline,
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        child: Column(
                          children: [
                            AmountRow(label: l.companyInvGoods, value: formatRm(s.goodsSen)),
                            if (s.shippingSen > 0)
                              AmountRow(label: l.companyInvShipping, value: formatRm(s.shippingSen)),
                            if (s.taxSen > 0) AmountRow(label: l.companyInvTax, value: formatRm(s.taxSen)),
                            AmountRow(label: l.companyInvTotal, value: formatRm(s.totalSen), bold: true),
                            const Divider(height: 16),
                            AmountRow(label: l.companyInvDate, value: companyDay(s.invoiceDate)),
                            AmountRow(label: l.companyInvDue, value: companyDay(s.dueDate)),
                            // 马来文比较长：自己一行、排不下会换行
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                '${l.companyInvTerms}: ${l.companyTerms(s.creditDays)}',
                                style: t.bodySmall,
                                textAlign: TextAlign.end,
                              ),
                            ),
                            if (s.paidSen > 0) AmountRow(label: l.companyInvPaidAmount, value: formatRm(s.paidSen)),
                          ],
                        ),
                      ),
                    ),
                    if (v.canVoid) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        key: const Key('invoice-void'),
                        style: TextButton.styleFrom(foregroundColor: AppTheme.problem),
                        onPressed: _busy ? null : () => _void(v),
                        child: Text(l.companyInvVoid),
                      ),
                    ],
                  ],
                ),
              ),
              if (v.canSubmit)
                BottomAction(
                  child: BusyButton(
                    key: const Key('invoice-submit'),
                    label: l.companyInvSubmit,
                    icon: Icons.send,
                    busy: _busy,
                    onPressed: s.invoiceNo == null
                        ? null
                        : () => _do(
                            () => ref.read(apiProvider).submitSupplierInvoice(s.id),
                            done: l.companyInvSubmittedDone,
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 一张月结单（批发商这边）：发票、付款记录；公司说付了的可以确认收到
class SellerStatementPage extends ConsumerWidget {
  const SellerStatementPage({super.key, required this.statementId});

  final String statementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final st = ref.watch(sellerStatementProvider(statementId));
    return Scaffold(
      appBar: AppBar(title: Text(st.value?.summary.statementNo ?? l.companySellerStatements)),
      body: AsyncView(
        value: st,
        onRetry: () => ref.invalidate(sellerStatementProvider(statementId)),
        builder: (s) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(s.summary.companyName, style: t.titleMedium),
            const SizedBox(height: 2),
            Text(companyMonth(s.summary.periodMonth), style: t.bodySmall),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  children: [
                    AmountRow(label: l.companyStatementTotal, value: formatRm(s.summary.totalSen)),
                    AmountRow(label: l.companyStatementPaid, value: formatRm(s.summary.paidSen)),
                    AmountRow(
                      label: l.companyStatementDue,
                      value: formatRm(s.summary.dueSen),
                      bold: true,
                      valueColor: s.summary.isSettled ? AppTheme.confirm : null,
                    ),
                  ],
                ),
              ),
            ),
            SectionHeader(title: l.companySellerInvoices),
            GroupedCard(
              children: [
                for (final i in s.lines)
                  InkWell(
                    onTap: () => context.push('/seller/procurement/invoices/${i.invoiceId}'),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.invoiceNo ?? '—', style: t.titleSmall),
                                const SizedBox(height: 2),
                                Text('${i.poNo} · ${l.companyInvDueOn(companyDay(i.dueDate))}', style: t.bodySmall),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatRm(i.dueSen), style: t.titleSmall),
                          const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            SectionHeader(title: l.companySellerPaymentRecords),
            if (s.payments.isEmpty)
              _Empty(text: l.companySellerPaymentsEmpty)
            else
              GroupedCard(
                children: [
                  for (final p in s.payments)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.companyPayInfo(companyDay(p.paidOn), p.reference ?? '—'), style: t.bodyMedium),
                                const SizedBox(height: 4),
                                TagChip(
                                  label: l.companyPaymentStatus(p.status),
                                  color: switch (p.status) {
                                    PaymentRecordStatus.confirmed => AppTheme.confirm,
                                    PaymentRecordStatus.disputed => AppTheme.problem,
                                    PaymentRecordStatus.recorded => AppTheme.caution,
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatRm(p.amountSen), style: t.titleSmall),
                        ],
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Text(l.companySellerNoMoney, style: t.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
