import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wholesale_core/wholesale_core.dart';

import '../../app/l10n_x.dart';
import '../../app/procure_text.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/company_scope.dart';

/// 'YYYY-MM-DD HH:MM'（马来西亚时间）→ UTC 的时间；看不懂 → null
DateTime? parseMyt(String text) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})[ T](\d{1,2}):(\d{2})$').firstMatch(text.trim());
  if (m == null) return null;
  final p = [for (var i = 1; i <= 5; i++) int.parse(m.group(i)!)];
  if (p[1] < 1 || p[1] > 12 || p[2] < 1 || p[2] > 31 || p[3] > 23 || p[4] > 59) return null;
  return DateTime.utc(p[0], p[1], p[2], p[3], p[4]).subtract(const Duration(hours: 8));
}

/// 'YYYY-MM-DD' → 日期；空的 / 看不懂 → null
DateTime? parseDay(String text) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(text.trim());
  if (m == null) return null;
  final mo = int.parse(m.group(2)!), d = int.parse(m.group(3)!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(int.parse(m.group(1)!), mo, d);
}

class _LineEdit {
  _LineEdit({
    String description = '',
    String spec = '',
    this.unit = SellUnit.carton,
    String pack = '',
    String qty = '',
    String target = '',
  }) : description = TextEditingController(text: description),
       spec = TextEditingController(text: spec),
       pack = TextEditingController(text: pack),
       qty = TextEditingController(text: qty),
       target = TextEditingController(text: target);

  final TextEditingController description;
  final TextEditingController spec;
  final TextEditingController pack;
  final TextEditingController qty;
  final TextEditingController target;
  SellUnit unit;
  String? catalogItemId;

  void dispose() {
    for (final c in [description, spec, pack, qty, target]) {
      c.dispose();
    }
  }
}

/// 建一张询价（或改草稿）：要什么货、哪一种方式、什么时候截止。存好之后在询价页邀请批发商、发出
class RfqEditPage extends ConsumerStatefulWidget {
  const RfqEditPage({super.key, this.rfqId});

  /// null = 新的
  final String? rfqId;

  @override
  ConsumerState<RfqEditPage> createState() => _RfqEditPageState();
}

class _RfqEditPageState extends ConsumerState<RfqEditPage> {
  final _title = TextEditingController();
  final _neededBy = TextEditingController();
  final _deadline = TextEditingController();
  final _starts = TextEditingController();
  final _ends = TextEditingController();
  final _decrement = TextEditingController(text: '0.5');
  final _extend = TextEditingController(text: '2');
  final _credit = TextEditingController();
  final _notes = TextEditingController();
  final _lines = <_LineEdit>[];
  RfqKind _kind = RfqKind.quotation;
  String? _siteId;
  String _rule = 'beat_own';
  bool _showRank = true;
  bool _showBest = false;
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _neededBy, _deadline, _starts, _ends, _decrement, _extend, _credit, _notes]) {
      c.dispose();
    }
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// 新的：默认 3 天后下午 5 点截止（马来西亚时间）；竞价默认明天早上 10 点开始、1 小时
  void _defaults() {
    final now = myt(ref.read(apiProvider).now());
    final d = now.add(const Duration(days: 3));
    final t = now.add(const Duration(days: 1));
    _deadline.text = '${fmtDate(d)} 17:00';
    _starts.text = '${fmtDate(t)} 10:00';
    _ends.text = '${fmtDate(t)} 11:00';
    _lines.add(_LineEdit());
  }

  void _fill(Rfq r) {
    final s = r.summary;
    _title.text = s.title;
    _kind = s.kind;
    _siteId = s.shopId;
    _neededBy.text = fmtDate(s.neededBy);
    _deadline.text = fmtDateTime(s.quoteDeadline);
    _starts.text = fmtDateTime(s.auctionStartsAt);
    _ends.text = fmtDateTime(s.auctionEndsAt);
    _decrement.text = formatSen(r.minDecrementBp / 100);
    _extend.text = '${r.extendMinutes}';
    _credit.text = r.creditDaysWanted?.toString() ?? '';
    _notes.text = r.notes ?? '';
    _rule = r.auctionRule;
    _showRank = r.showRank;
    _showBest = r.showBestPrice;
    for (final l in r.lines) {
      _lines.add(
        _LineEdit(
          description: l.description,
          spec: l.spec ?? '',
          unit: l.unit == SellUnit.unknown ? SellUnit.piece : l.unit,
          pack: l.packQty?.toString() ?? '',
          qty: '${l.qty}',
          target: l.targetUnitPriceSen == null ? '' : senToInput(l.targetUnitPriceSen!),
        )..catalogItemId = l.catalogItemId,
      );
    }
    if (_lines.isEmpty) _lines.add(_LineEdit());
    if (_deadline.text.isEmpty || _starts.text.isEmpty) {
      final keepLines = [..._lines];
      _lines.clear();
      final d = _deadline.text, a = _starts.text, b = _ends.text;
      _defaults();
      _lines
        ..clear()
        ..addAll(keepLines);
      if (d.isNotEmpty) _deadline.text = d;
      if (a.isNotEmpty) _starts.text = a;
      if (b.isNotEmpty) _ends.text = b;
    }
  }

  Future<void> _save(CompanyContext c) async {
    final l = context.l10n;
    final auction = _kind == RfqKind.reverseAuction;
    String? err;
    final lines = <NewRfqLine>[];
    for (final (i, e) in _lines.indexed) {
      final qty = int.tryParse(e.qty.text.trim());
      final pack = e.pack.text.trim().isEmpty ? null : int.tryParse(e.pack.text.trim());
      final target = e.target.text.trim().isEmpty ? null : parseRmToSen(e.target.text);
      if (e.description.text.trim().isEmpty || qty == null || qty <= 0) {
        err = l.rfqErrLine(i + 1);
        break;
      }
      if ((e.pack.text.trim().isNotEmpty && (pack == null || pack <= 0)) ||
          (e.target.text.trim().isNotEmpty && target == null)) {
        err = l.rfqErrLine(i + 1);
        break;
      }
      lines.add(
        NewRfqLine(
          description: e.description.text,
          spec: e.spec.text,
          unit: e.unit,
          packQty: pack,
          qty: qty,
          targetUnitPriceSen: target,
          catalogItemId: e.catalogItemId,
        ),
      );
    }
    final deadline = parseMyt(_deadline.text), starts = parseMyt(_starts.text), ends = parseMyt(_ends.text);
    final dec = double.tryParse(_decrement.text.trim());
    final ext = int.tryParse(_extend.text.trim());
    final credit = _credit.text.trim().isEmpty ? null : int.tryParse(_credit.text.trim());
    if (_title.text.trim().isEmpty) {
      err ??= l.rfqErrTitle;
    } else if (_siteId == null) {
      err ??= l.rfqErrSite;
    } else if (_neededBy.text.trim().isNotEmpty && parseDay(_neededBy.text) == null) {
      err ??= l.rfqErrDate;
    } else if (!auction && deadline == null) {
      err ??= l.rfqErrDateTime;
    } else if (auction && (starts == null || ends == null)) {
      err ??= l.rfqErrDateTime;
    } else if (auction && (dec == null || dec < 0 || dec > 50 || ext == null || ext < 0 || ext > 30)) {
      err ??= l.errInvalidValue;
    } else if (_credit.text.trim().isNotEmpty && (credit == null || credit < 0 || credit > 120)) {
      err ??= l.errInvalidValue;
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final settings = RfqSettings(
      neededBy: parseDay(_neededBy.text),
      quoteDeadline: auction ? null : deadline,
      auctionStartsAt: auction ? starts : null,
      auctionEndsAt: auction ? ends : null,
      auctionRule: auction ? _rule : null,
      minDecrementBp: auction ? (dec! * 100).round() : null,
      extendMinutes: auction ? ext : null,
      showRank: auction ? _showRank : null,
      showBestPrice: auction ? _showBest : null,
      creditDaysWanted: credit,
      notes: _notes.text.trim(),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = ref.read(apiProvider);
    String? id = widget.rfqId;
    final ok = await runAction(context, () async {
      if (id == null) {
        id = await api.createRfq(
          companyId: c.company.id,
          shopId: _siteId!,
          kind: _kind,
          title: _title.text,
          lines: lines,
          settings: settings,
        );
      } else {
        await api.updateRfq(id!, title: _title.text, kind: _kind, shopId: _siteId, settings: settings, lines: lines);
      }
    }, success: l.rfqSaved);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      refreshRfqs(ref, rfqId: id);
      context.go('/rfqs/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return CompanyScope(
      builder: (context, c) {
        if (widget.rfqId == null) {
          if (!_loaded) {
            _loaded = true;
            _defaults();
            _siteId = c.sites.where((s) => s.isActive).map((s) => s.id).firstOrNull;
          }
          return _form(context, c);
        }
        return AsyncBody(
          value: ref.watch(rfqProvider(widget.rfqId!)),
          onRetry: () => ref.invalidate(rfqProvider(widget.rfqId!)),
          builder: (r) {
            if (!_loaded) {
              _loaded = true;
              _fill(r);
            }
            if (!r.actions.canEdit) {
              return Padding(padding: const EdgeInsets.all(24), child: Muted(l.errStateChanged));
            }
            return _form(context, c);
          },
        );
      },
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? key,
    String? hint,
    double width = 220,
    TextInputType? keyboard,
    int maxLines = 1,
  }) => SizedBox(
    width: width,
    child: TextField(
      key: key == null ? null : Key(key),
      controller: c,
      maxLines: maxLines,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, hintText: hint),
    ),
  );

  Widget _form(BuildContext context, CompanyContext c) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final auction = _kind == RfqKind.reverseAuction;
    final canAuction = c.hasFeature(CompanyFeature.reverseAuction);
    final sites = c.sites.where((s) => s.isActive).toList();
    return ListView(
      children: [
        PageHeader(
          title: widget.rfqId == null ? l.rfqNew : l.rfqEditTitle,
          subtitle: l.rfqEditHint,
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go(widget.rfqId == null ? '/rfqs' : '/rfqs/${widget.rfqId}'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(l.cancel),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Section(
                title: l.rfqSecBasics,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _field(_title, l.rfqFieldTitle, key: 'rfq-title', width: 360),
                        SizedBox(
                          width: 260,
                          child: DropdownButtonFormField<String>(
                            key: const Key('rfq-site'),
                            initialValue: sites.any((s) => s.id == _siteId) ? _siteId : null,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: l.rfqFieldSite),
                            items: [
                              for (final s in sites)
                                DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name, overflow: TextOverflow.ellipsis),
                                ),
                            ],
                            onChanged: (v) => setState(() => _siteId = v),
                          ),
                        ),
                        _field(_neededBy, l.rfqFieldNeededBy, key: 'rfq-needed', hint: 'YYYY-MM-DD', width: 170),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(l.rfqFieldKind, style: t.labelMedium),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in RfqKind.values)
                          ChoiceChip(
                            key: Key('rfq-kind-${k.name}'),
                            avatar: Icon(ProcureColors.rfqKindIcon(k), size: 16),
                            label: Text(l.rfqKind(k)),
                            selected: _kind == k,
                            onSelected: k == RfqKind.reverseAuction && !canAuction
                                ? null
                                : (_) => setState(() => _kind = k),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Muted(l.rfqKindHelp(_kind)),
                    if (!canAuction)
                      Padding(padding: const EdgeInsets.only(top: 4), child: Muted(l.rfqAuctionNeedsPlan)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Section(
                title: auction ? l.rfqSecAuction : l.rfqSecDeadline,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!auction)
                      _field(_deadline, l.rfqFieldDeadline, key: 'rfq-deadline', hint: 'YYYY-MM-DD HH:MM', width: 230)
                    else ...[
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _field(_starts, l.rfqFieldStarts, key: 'rfq-starts', hint: 'YYYY-MM-DD HH:MM', width: 230),
                          _field(_ends, l.rfqFieldEnds, key: 'rfq-ends', hint: 'YYYY-MM-DD HH:MM', width: 230),
                          _field(
                            _decrement,
                            l.rfqFieldDecrement,
                            key: 'rfq-decrement',
                            width: 200,
                            keyboard: TextInputType.number,
                          ),
                          _field(
                            _extend,
                            l.rfqFieldExtend,
                            key: 'rfq-extend',
                            width: 230,
                            keyboard: TextInputType.number,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final r in const ['beat_own', 'beat_best'])
                            ChoiceChip(
                              key: Key('rfq-rule-$r'),
                              label: Text(r == 'beat_own' ? l.rfqRuleOwn : l.rfqRuleBest),
                              selected: _rule == r,
                              onSelected: (_) => setState(() => _rule = r),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SwitchListTile(
                        key: const Key('rfq-show-rank'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(l.rfqShowRank),
                        value: _showRank,
                        onChanged: (v) => setState(() => _showRank = v),
                      ),
                      SwitchListTile(
                        key: const Key('rfq-show-best'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(l.rfqShowBest),
                        subtitle: Text(l.rfqShowBestHelp),
                        value: _showBest,
                        onChanged: (v) => setState(() => _showBest = v),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Muted(l.rfqTimeHelp),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Section(
                title: l.rfqSecLines,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Muted(l.rfqLinesHelp),
                    const SizedBox(height: 8),
                    for (final (i, e) in _lines.indexed)
                      Container(
                        key: Key('rfq-line-$i'),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: ProcureTheme.border),
                          borderRadius: BorderRadius.circular(ProcureTheme.radius),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 12, right: 8),
                              child: Text('${i + 1}', style: t.labelMedium),
                            ),
                            Expanded(
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _field(e.description, l.rfqLineDescription, key: 'rfq-line-desc-$i', width: 280),
                                  _field(e.spec, l.rfqLineSpec, width: 220),
                                  _field(
                                    e.qty,
                                    l.rfqLineQty,
                                    key: 'rfq-line-qty-$i',
                                    width: 100,
                                    keyboard: TextInputType.number,
                                  ),
                                  SizedBox(
                                    width: 130,
                                    child: DropdownButtonFormField<SellUnit>(
                                      initialValue: e.unit,
                                      isExpanded: true,
                                      decoration: InputDecoration(labelText: l.rfqLineUnit),
                                      items: [
                                        for (final u in SellUnit.values.where((u) => u != SellUnit.unknown))
                                          DropdownMenuItem(value: u, child: Text(l.unit(u))),
                                      ],
                                      onChanged: (v) => setState(() => e.unit = v ?? e.unit),
                                    ),
                                  ),
                                  _field(e.pack, l.rfqLinePack, width: 130, keyboard: TextInputType.number),
                                  _field(
                                    e.target,
                                    l.rfqLineTarget,
                                    key: 'rfq-line-target-$i',
                                    width: 170,
                                    keyboard: TextInputType.number,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: l.rfqLineRemove,
                              onPressed: _lines.length <= 1 ? null : () => setState(() => _lines.removeAt(i).dispose()),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                      ),
                    OutlinedButton.icon(
                      key: const Key('rfq-line-add'),
                      onPressed: () => setState(() => _lines.add(_LineEdit())),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l.rfqLineAdd),
                    ),
                    const SizedBox(height: 4),
                    Muted(l.rfqTargetHelp),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Section(
                title: l.rfqSecTerms,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 200,
                      child: TextField(
                        controller: _credit,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(labelText: l.rfqFieldCredit),
                      ),
                    ),
                    _field(_notes, l.rfqFieldNotes, key: 'rfq-notes', width: 480, maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    key: const Key('rfq-error'),
                    style: const TextStyle(color: ProcureTheme.problem),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('rfq-save'),
                  onPressed: _busy ? null : () => _save(c),
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(l.rfqSaveDraft),
                ),
              ),
              const SizedBox(height: 6),
              Muted(l.rfqSaveHelp),
            ],
          ),
        ),
      ],
    );
  }
}
