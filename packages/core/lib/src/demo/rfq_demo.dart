import 'dart:convert';
import 'dart:typed_data';

import '../api.dart';
import '../clock.dart';
import '../json.dart';
import '../models/receiving.dart';
import '../models/rfq.dart';
import 'requisition_demo.dart';

/// 示范模式用的询价、报价、还价、竞价、中标（公司采购网页、手机 App 两边、客服后台的示范共用）。
/// 资料来自本机数据库导出的原始样本（procure_rfq_store：每张询价的表头、行、邀请、每一版报价、还价、中标、时间线），
/// 两边看到的样子（get_rfq、get_rfq_comparison、get_seller_rfq……）都在这里照数据库函数
/// （supabase/migrations/20261205000100_rfq.sql）算出来：sealed 截止前公司这边没有金额；批发商这边没有 target、没有别家。
/// 按了按钮会跟着变，只放在记忆体里。「现在」用 [now]（示范的钟从样本导出的那一刻开始走），所以竞价的倒数是真的在走。
/// [sellerWholesalerId] 有给 = 批发商那一边在看。
class DemoRfqStore {
  DemoRfqStore({
    required List<Json> data,
    required this.now,
    required this.userName,
    required this.roles,
    this.sellerWholesalerId,
    this.requisitions,
    List<Json> suggestions = const [],
    List<Json> whatsappQuotes = const [],
  }) : _all = [for (final d in data) _copy(d)],
       _suggestions = [for (final s in suggestions) _copy(s)],
       _whatsapp = [for (final q in whatsappQuotes) _copy(q)] {
    requisitions?.onAwardDecided = _onAwardDecided;
  }

  final Clock now;
  final String userName;
  final Set<String> Function() roles;
  final String? sellerWholesalerId;

  /// 中标申请单放进这里（公司那边的示范）
  final DemoRequisitionStore? requisitions;

  final List<Json> _all;
  final List<Json> _suggestions;
  final List<Json> _whatsapp;
  int _seq = 0;

  static Json _copy(Json j) => jsonDecode(jsonEncode(j)) as Json;

  bool get _seller => sellerWholesalerId != null;
  bool get _admin => !_seller && roles().contains('admin');
  bool get _full => !_seller && (roles().contains('admin') || roles().contains('finance'));

  DateTime get _t => now().toUtc();
  String get _nowIso => _t.toIso8601String();
  String get _today => _t.add(const Duration(hours: 8)).toIso8601String().substring(0, 10);
  String get _yymm => '${_today.substring(2, 4)}${_today.substring(5, 7)}';

  String _id(String kind) =>
      '00000000-0000-4000-e200-${kind.padRight(4, '0').substring(0, 4)}${(++_seq).toString().padLeft(8, '0')}';

  // ---------------- 读原始资料的小工具 ----------------

  Json _entry(String rfqId) {
    final e = _all.firstWhere(
      (e) => asJson(e['rfq'])['id'] == rfqId,
      orElse: () => throw const AppError('RFQ_NOT_FOUND'),
    );
    _sync(e);
    return e;
  }

  Json _r(Json e) => e['rfq'] as Json;

  List<Json> _list(Json e, String key) {
    final v = e[key];
    if (v is List<Json>) return v;
    final list = asJsonList(v);
    e[key] = list;
    return list;
  }

  List<Json> _lines(Json e) => _list(e, 'lines');
  List<Json> _invites(Json e) => _list(e, 'invites');
  List<Json> _bids(Json e) => _list(e, 'bids');
  List<Json> _counters(Json e) => _list(e, 'counters');
  List<Json> _awards(Json e) => _list(e, 'awards');

  DateTime? _dt(Object? v) => asDateTimeOrNull(v)?.toUtc();

  DateTime? _endsAt(Json r) => _dt(r['kind'] == 'reverse_auction' ? r['auction_ends_at'] : r['quote_deadline']);

  void _event(Json e, String action, {String? wholesalerId, Json data = const {}, bool system = false}) {
    _list(e, 'events').add({
      'action': action,
      'actor_name': system || _seller ? null : userName,
      'wholesaler_id': wholesalerId,
      'wholesaler_name': wholesalerId == null ? null : _invite(e, wholesalerId)?['wholesaler_name'],
      'data': data,
      'created_at': _nowIso,
    });
  }

  /// 时间到了的状态写进去（跟 _rfq_sync 一样：不等定时任务）
  void _sync(Json e) {
    final r = _r(e);
    final t = _t;
    if (r['status'] == 'scheduled' && !t.isBefore(_dt(r['auction_starts_at'])!)) {
      r['status'] = 'open';
      _event(e, 'auction_started', system: true);
    }
    if (r['status'] == 'open') {
      final end = _endsAt(r);
      if (end != null && !t.isBefore(end)) {
        r
          ..['status'] = 'closed'
          ..['closed_at'] = end.toIso8601String();
        _event(e, 'closed', data: {'reason': 'deadline'}, system: true);
      }
    }
  }

  Json? _invite(Json e, String wholesalerId) {
    for (final i in _invites(e)) {
      if (i['wholesaler_id'] == wholesalerId) return i;
    }
    return null;
  }

  static const _counted = {'submitted', 'awarded', 'not_awarded'};

  /// 这家现在算数的那一版
  Json? _current(Json e, String wholesalerId) {
    Json? best;
    for (final b in _bids(e)) {
      if (b['wholesaler_id'] != wholesalerId || !_counted.contains(b['status'])) continue;
      if (best == null || asInt(b['revision']) > asInt(best['revision'])) best = b;
    }
    return best;
  }

  Json? _draft(Json e, String wholesalerId) {
    for (final b in _bids(e)) {
      if (b['wholesaler_id'] == wholesalerId && b['status'] == 'draft') return b;
    }
    return null;
  }

  /// 有效的报价照总价排（同价先到的在前）
  List<Json> _ranked(Json e, {Set<String> statuses = const {'submitted'}}) =>
      _bids(e).where((b) => statuses.contains(b['status'])).toList()..sort((a, b) {
        final c = asInt(a['total_sen']).compareTo(asInt(b['total_sen']));
        if (c != 0) return c;
        final d = '${a['submitted_at']}'.compareTo('${b['submitted_at']}');
        return d != 0 ? d : '${a['id']}'.compareTo('${b['id']}');
      });

  int? _rank(Json e, String wholesalerId) {
    final i = _ranked(e).indexWhere((b) => b['wholesaler_id'] == wholesalerId);
    return i < 0 ? null : i + 1;
  }

  int? _best(Json e) {
    final r = _ranked(e);
    return r.isEmpty ? null : asInt(r.first['total_sen']);
  }

  bool _pricesVisible(Json r) => r['kind'] != 'sealed' || r['status'] == 'closed' || r['status'] == 'awarded';

  bool _pendingAward(Json e) => _awards(e).any((a) => a['status'] == 'pending_approval');

  bool _counterOpen(Json c) => c['status'] == 'open' && _dt(c['expires_at'])!.isAfter(_t);

  int _next(int totalSen, int bp) => totalSen * (10000 - bp) ~/ 10000;

  void _recalc(Json e, Json bid) {
    var goods = 0;
    for (final bl in _list(bid, 'lines')) {
      final line = _lines(e).firstWhere((l) => l['id'] == bl['rfq_line_id']);
      final price = asIntOrNull(bl['unit_price_sen']);
      final qty = asIntOrNull(bl['offered_qty']);
      final ok = bl['can_supply'] == true && price != null && qty != null;
      bl
        ..['line_no'] = line['line_no']
        ..['unit'] = bl['unit'] ?? line['unit']
        ..['pack_qty'] = bl['pack_qty'] ?? line['pack_qty']
        ..['line_total_sen'] = ok ? price * qty : null
        ..['price_per_base_millisen'] = ok
            ? (price * 1000 / asInt(bl['pack_qty'] ?? line['pack_qty'], 1)).round()
            : null;
      if (ok) goods += price * qty;
    }
    _list(bid, 'lines').sort((a, b) => asInt(a['line_no']).compareTo(asInt(b['line_no'])));
    bid
      ..['goods_total_sen'] = goods
      ..['total_sen'] = goods + asInt(bid['shipping_fee_sen']);
  }

  Json _bidJson(Json b, {bool lines = true}) => {
    for (final k in const [
      'id',
      'rfq_id',
      'wholesaler_id',
      'revision',
      'round',
      'status',
      'goods_total_sen',
      'shipping_fee_sen',
      'total_sen',
      'lead_time_days', 'valid_until', 'credit_days', 'note', 'source', 'document_id', 'submitted_at', 'created_at', //
    ])
      k: b[k],
    if (lines) 'lines': b['lines'],
  };

  Json _counterJson(Json e, Json c) {
    final bid = _bids(e).firstWhere((b) => b['id'] == c['bid_id']);
    final asked = {for (final x in asJsonList(c['lines'])) '${x['rfq_line_id']}': asInt(x['unit_price_sen'])};
    var total = asInt(bid['shipping_fee_sen']);
    for (final bl in asJsonList(bid['lines'])) {
      if (bl['can_supply'] != true) continue;
      total += (asked[bl['rfq_line_id']] ?? asInt(bl['unit_price_sen'])) * asInt(bl['offered_qty']);
    }
    return {
      'id': c['id'],
      'rfq_id': c['rfq_id'],
      'wholesaler_id': c['wholesaler_id'],
      'bid_id': c['bid_id'],
      'counter_round': c['counter_round'],
      'message': c['message'],
      'status': c['status'] == 'open' && !_counterOpen(c) ? 'expired' : c['status'],
      'expires_at': c['expires_at'],
      'responded_at': c['responded_at'],
      'response_note': c['response_note'],
      'created_at': c['created_at'],
      'lines': [
        for (final l in _lines(e))
          if (asked.containsKey(l['id']))
            {
              'rfq_line_id': l['id'],
              'line_no': l['line_no'],
              'description': l['description'],
              'unit_price_sen': asked[l['id']],
              'bid_unit_price_sen': asJsonList(bid['lines'])
                  .firstWhere((x) => x['rfq_line_id'] == l['id'])['unit_price_sen'],
              'offered_qty': asJsonList(bid['lines']).firstWhere((x) => x['rfq_line_id'] == l['id'])['offered_qty'],
            },
      ],
      'new_total_sen': total,
    };
  }

  Json _row(Json e) {
    final r = _r(e);
    return {
      for (final k in const [
        'id',
        'rfq_no',
        'company_id',
        'title',
        'kind',
        'status',
        'round',
        'shop_id',
        'shop_name',
        'requisition_id',
        'pr_no',
        'needed_by',
        'quote_deadline',
        'auction_starts_at',
        'auction_ends_at',
        'published_at',
        'closed_at',
        'awarded_at',
        'created_at', //
      ])
        k: r[k],
      'ends_at': r['kind'] == 'reverse_auction' ? r['auction_ends_at'] : r['quote_deadline'],
      'line_count': _lines(e).length,
      'invite_count': _invites(e).length,
      'bid_count': _bids(e).where((b) => _counted.contains(b['status'])).length,
      'pending_award': _pendingAward(e),
    };
  }

  // ---------------- 公司这边：读 ----------------

  List<Json> listRfqs({Set<String> statuses = const {}}) {
    for (final e in _all) {
      _sync(e);
    }
    final out = _all
        .where((e) => _full || _r(e)['status'] != 'draft')
        .where((e) => statuses.isEmpty || statuses.contains(_r(e)['status']))
        .map(_row)
        .toList();
    out.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
    return asJsonList(_copy({'v': out})['v']);
  }

  Json getRfq(String rfqId) {
    final e = _entry(rfqId);
    final r = _r(e);
    if (_seller) throw const AppError('NOT_ALLOWED');
    if (!_full && r['status'] == 'draft') throw const AppError('NOT_ALLOWED');
    final prices = _full && _pricesVisible(r);
    final pending = _pendingAward(e);
    final status = '${r['status']}';
    final auction = r['kind'] == 'reverse_auction';
    final awards = _awards(e);
    Json? award;
    if (awards.isNotEmpty) {
      final latest = awards.lastWhere((a) => a['status'] != 'rejected', orElse: () => awards.last);
      final same = awards.where((a) => a['requisition_id'] == latest['requisition_id']).toList();
      award = {
        'requisition_id': latest['requisition_id'],
        'pr_no': latest['pr_no'],
        'requisition_status': latest['requisition_status'],
        'status': latest['status'],
        'total_sen': latest['total_sen'],
        'created_at': latest['created_at'],
        'suppliers': [
          for (final a in same)
            {
              'wholesaler_id': a['wholesaler_id'],
              'wholesaler_name': a['wholesaler_name'],
              'status': a['status'],
              'purchase_order_id': a['purchase_order_id'],
              'po_no': a['po_no'],
              'line_count': asStringList(a['rfq_line_ids']).length,
            },
        ],
      };
    }
    final history = _bids(e).where((b) => b['status'] != 'draft' && b['submitted_at'] != null).toList()
      ..sort((a, b) => '${b['submitted_at']}'.compareTo('${a['submitted_at']}'));
    return _copy({
      ..._row(e),
      'access': _full ? 'full' : 'basic',
      'prices_visible': prices,
      'server_now': _nowIso,
      for (final k in const [
        'notes', 'site_area', 'created_by_name', 'auction_rule', 'min_decrement_bp', 'extend_minutes', 'max_extensions',
        'extensions_used',
        'show_rank',
        'show_best_price',
        'max_counter_rounds',
        'credit_days_wanted',
        'cancel_reason', //
      ])
        k: r[k],
      'lines': [
        for (final l in _lines(e))
          {
            for (final k in const [
              'id',
              'line_no',
              'catalog_item_id',
              'requisition_line_id',
              'description',
              'spec',
              'unit',
              'pack_qty',
              'qty',
            ])
              k: l[k],
            'target_unit_price_sen': _full ? l['target_unit_price_sen'] : null,
            'awarded_wholesaler_name': awards
                .where((a) => a['status'] != 'rejected' && asStringList(a['rfq_line_ids']).contains(l['id']))
                .map((a) => a['wholesaler_name'])
                .firstOrNull,
          },
      ],
      'invites': [
        for (final i in _invites(e))
          () {
            final wid = '${i['wholesaler_id']}';
            final b = _current(e, wid);
            return {
              ...i,
              'has_bid': b != null,
              'bid': prices && b != null ? {..._bidJson(b, lines: false), 'rank': _rank(e, wid)} : null,
              'counters': prices
                  ? [
                      for (final c in _counters(e))
                        if (c['wholesaler_id'] == wid) _counterJson(e, c),
                    ]
                  : <Json>[],
            };
          }(),
      ],
      'bid_history': prices && auction
          ? [
              for (final b in history)
                {
                  'bid_id': b['id'],
                  'wholesaler_id': b['wholesaler_id'],
                  'wholesaler_name': _invite(e, '${b['wholesaler_id']}')?['wholesaler_name'],
                  'revision': b['revision'],
                  'total_sen': b['total_sen'],
                  'submitted_at': b['submitted_at'],
                  'status': b['status'],
                },
            ]
          : <Json>[],
      'award': award,
      'events': _full
          ? [
              for (final ev in _list(e, 'events'))
                {
                  ...ev,
                  if (!prices)
                    'data': {...asJson(ev['data'])}
                      ..remove('total_sen')
                      ..remove('new_total_sen'),
                },
            ]
          : <Json>[],
      'live': {
        'status': status,
        'ends_at': r['kind'] == 'reverse_auction' ? r['auction_ends_at'] : r['quote_deadline'],
        'bid_count': _bids(e).where((b) => _counted.contains(b['status'])).length,
        'best_total_sen': prices ? _best(e) : null,
      },
      'actions': {
        'can_edit': _admin && status == 'draft',
        'can_publish': _admin && status == 'draft',
        'can_invite': _admin && const ['draft', 'scheduled', 'open'].contains(status),
        'can_close': _admin && status == 'open',
        'can_reopen': _admin && status == 'closed' && !auction && asInt(r['round'], 1) < 3 && !pending,
        'can_cancel': _admin && status != 'awarded' && status != 'cancelled' && !pending,
        'can_counter': _admin && prices && !auction && (status == 'open' || status == 'closed') && !pending,
        'can_award':
            _admin &&
            !pending &&
            (status == 'closed' || (status == 'open' && r['kind'] == 'quotation')) &&
            _ranked(e).isNotEmpty,
        'can_compare': prices,
      },
    });
  }

  Json getComparison(String rfqId) {
    final e = _entry(rfqId);
    final r = _r(e);
    if (!_full) throw const AppError('NOT_ALLOWED');
    if (r['status'] == 'draft') throw AppError('INVALID_RFQ_STATE', detail: 'draft');
    if (!_pricesVisible(r)) throw const AppError('INVALID_RFQ_STATE', detail: 'sealed');
    final bids = _ranked(e, statuses: _counted);
    final lines = _lines(e);
    bool covers(Json b) => asJsonList(b['lines']).where((x) => x['can_supply'] == true).length == lines.length;
    // 每一行最便宜的那一格
    final lowest = <String, Json>{};
    final lowestBid = <String, Json>{};
    for (final l in lines) {
      for (final b in bids) {
        for (final bl in asJsonList(b['lines'])) {
          if (bl['rfq_line_id'] != l['id'] || bl['can_supply'] != true) continue;
          final cur = lowest[l['id']];
          if (cur == null ||
              asInt(bl['price_per_base_millisen']) < asInt(cur['price_per_base_millisen']) ||
              (asInt(bl['price_per_base_millisen']) == asInt(cur['price_per_base_millisen']) &&
                  asInt(bl['line_total_sen']) < asInt(cur['line_total_sen']))) {
            lowest['${l['id']}'] = bl;
            lowestBid['${l['id']}'] = b;
          }
        }
      }
    }
    final single = bids.where(covers).firstOrNull;
    final used = <String, Json>{for (final b in lowestBid.values) '${b['wholesaler_id']}': b};
    final goods = lowest.values.fold<int>(0, (s, bl) => s + asInt(bl['line_total_sen']));
    final shipping = used.values.fold<int>(0, (s, b) => s + asInt(b['shipping_fee_sen']));
    return _copy({
      'rfq': {..._row(e), 'max_counter_rounds': r['max_counter_rounds']},
      'suppliers': [
        for (final b in bids)
          () {
            final wid = '${b['wholesaler_id']}';
            final inv = _invite(e, wid);
            final open = _counters(e).where((c) => c['wholesaler_id'] == wid && _counterOpen(c)).lastOrNull;
            return {
              ..._bidJson(b, lines: false),
              'wholesaler_name': inv?['wholesaler_name'],
              'rating_avg': inv?['rating_avg'],
              'rating_count': inv?['rating_count'],
              'rank': _rank(e, wid),
              'covers_all': covers(b),
              'counters_used': _counters(e).where((c) => c['wholesaler_id'] == wid).length,
              'open_counter': open == null ? null : _counterJson(e, open),
            };
          }(),
      ],
      'lines': [
        for (final l in lines)
          {
            'rfq_line_id': l['id'],
            for (final k in const [
              'line_no',
              'description',
              'spec',
              'unit',
              'pack_qty',
              'qty',
              'target_unit_price_sen',
            ])
              k: l[k],
            'benchmark': null,
            'cells': [
              for (final b in bids)
                for (final bl in asJsonList(b['lines']))
                  if (bl['rfq_line_id'] == l['id'])
                    {
                      'wholesaler_id': b['wholesaler_id'],
                      'bid_id': b['id'],
                      'bid_line_id': bl['id'],
                      for (final k in const [
                        'can_supply', 'unit', 'pack_qty', 'unit_price_sen', 'offered_qty', 'line_total_sen',
                        'price_per_base_millisen', 'alt_description', //
                      ])
                        k: bl[k],
                      'is_lowest': bl['can_supply'] == true && lowest[l['id']]?['id'] == bl['id'],
                    },
            ],
          },
      ],
      'best_single': single == null
          ? null
          : {'wholesaler_id': single['wholesaler_id'], 'bid_id': single['id'], 'total_sen': single['total_sen']},
      'best_split': {
        'goods_total_sen': goods,
        'shipping_total_sen': shipping,
        'total_sen': goods + shipping,
        'covers_all': lowest.length == lines.length,
        'lines': [
          for (final l in lines)
            if (lowest.containsKey(l['id']))
              {
                'rfq_line_id': l['id'],
                'wholesaler_id': lowestBid[l['id']]!['wholesaler_id'],
                'bid_id': lowestBid[l['id']]!['id'],
              },
        ],
      },
    });
  }

  List<Json> suggestSuppliers(String rfqId) {
    final e = _entry(rfqId);
    return [
      for (final s in _suggestions) {...s, 'invited': _invite(e, '${s['wholesaler_id']}') != null},
    ];
  }

  // ---------------- 公司这边：改 ----------------

  Json _adminEntry(String rfqId) {
    if (!_admin) throw const AppError('NOT_ALLOWED');
    return _entry(rfqId);
  }

  static const _settingKeys = {
    'needed_by', 'quote_deadline', 'auction_starts_at', 'auction_ends_at', 'auction_rule', 'min_decrement_bp',
    'extend_minutes',
    'max_extensions',
    'show_rank',
    'show_best_price',
    'max_counter_rounds',
    'credit_days_wanted',
    'notes', //
  };

  void _setLines(Json e, List<Json> lines) {
    e['lines'] = <Json>[
      for (final (i, l) in lines.indexed)
        {
          'id': _id('line'),
          'rfq_id': _r(e)['id'],
          'line_no': i + 1,
          'spec': null,
          'pack_qty': null,
          'target_unit_price_sen': null,
          'catalog_item_id': null,
          'requisition_line_id': null,
          ...l,
        },
    ];
  }

  String createRfq({
    required String companyId,
    required String companyName,
    required String shopId,
    required String shopName,
    Object? siteArea,
    required String kind,
    required String title,
    required List<Json> lines,
    required Json settings,
  }) {
    if (!_admin) throw const AppError('NOT_ALLOWED');
    if (title.trim().isEmpty) throw const AppError('INVALID_VALUE', detail: 'title');
    final id = _id('rfq0');
    final e = <String, dynamic>{
      'rfq': <String, dynamic>{
        'id': id,
        'rfq_no': 'RFQ$_yymm-${(_all.length + 1).toString().padLeft(4, '0')}',
        'company_id': companyId,
        'company_name': companyName,
        'shop_id': shopId,
        'shop_name': shopName,
        'site_area': siteArea,
        'requisition_id': null,
        'pr_no': null,
        'title': title.trim(),
        'kind': kind,
        'status': 'draft',
        'round': 1,
        'auction_rule': 'beat_own',
        'min_decrement_bp': 50,
        'extend_minutes': 2,
        'max_extensions': 10,
        'extensions_used': 0,
        'show_rank': true,
        'show_best_price': false,
        'max_counter_rounds': 2,
        'created_by_name': userName,
        'created_at': _nowIso,
        for (final k in _settingKeys)
          if (settings.containsKey(k)) k: settings[k],
      },
      'lines': <Json>[],
      'invites': <Json>[],
      'bids': <Json>[],
      'counters': <Json>[],
      'awards': <Json>[],
      'events': <Json>[],
    };
    _setLines(e, lines);
    _all.insert(0, e);
    _event(e, 'created');
    return id;
  }

  Json updateRfq(String rfqId, Json fields, List<Json>? lines, {String? shopName, Object? siteArea}) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'draft') throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    for (final k in fields.keys) {
      if (!_settingKeys.contains(k) && !const {'title', 'kind', 'shop_id'}.contains(k)) {
        throw AppError('INVALID_FIELD', detail: k);
      }
      r[k] = fields[k];
    }
    if (fields.containsKey('shop_id') && shopName != null) {
      r
        ..['shop_name'] = shopName
        ..['site_area'] = siteArea;
    }
    if (lines != null) _setLines(e, lines);
    return getRfq(rfqId);
  }

  Json setInvites(String rfqId, List<String> wholesalerIds) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (!const ['draft', 'scheduled', 'open'].contains(r['status'])) {
      throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    }
    final invites = _invites(e);
    if (r['status'] == 'draft') invites.removeWhere((i) => !wholesalerIds.contains(i['wholesaler_id']));
    for (final id in wholesalerIds) {
      if (_invite(e, id) != null) continue;
      final s = _suggestions.firstWhere(
        (s) => s['wholesaler_id'] == id,
        orElse: () => throw const AppError('INVALID_VALUE', detail: 'wholesaler'),
      );
      invites.add({
        'rfq_id': r['id'],
        'wholesaler_id': id,
        'wholesaler_name': s['name'],
        'rating_avg': s['rating_avg'],
        'rating_count': s['rating_count'],
        'status': 'invited',
        'invited_at': _nowIso,
      });
      if (r['status'] != 'draft') _event(e, 'invited', wholesalerId: id);
    }
    invites.sort((a, b) => '${a['wholesaler_name']}'.compareTo('${b['wholesaler_name']}'));
    return getRfq(rfqId);
  }

  Json publish(String rfqId) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'draft') throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    if (_lines(e).isEmpty) throw const AppError('INVALID_VALUE', detail: 'lines');
    final n = _invites(e).length;
    if (n == 0) throw const AppError('INVALID_VALUE', detail: 'invites');
    if (r['kind'] == 'reverse_auction') {
      if (n < 2) throw const AppError('AUCTION_NEEDS_TWO');
      final s = _dt(r['auction_starts_at']), end = _dt(r['auction_ends_at']);
      if (s == null ||
          end == null ||
          !s.isAfter(_t) ||
          end.difference(s) < const Duration(minutes: 15) ||
          end.difference(s) > const Duration(days: 7)) {
        throw const AppError('INVALID_VALUE', detail: 'auction_window');
      }
      r['status'] = 'scheduled';
    } else {
      final d = _dt(r['quote_deadline']);
      if (d == null || !d.isAfter(_t)) throw const AppError('INVALID_VALUE', detail: 'quote_deadline');
      r['status'] = 'open';
    }
    r['published_at'] = _nowIso;
    _event(e, 'published', data: {'invites': n});
    return getRfq(rfqId);
  }

  Json close(String rfqId) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'open') throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    r
      ..['status'] = 'closed'
      ..['closed_at'] = _nowIso;
    _event(e, 'closed', data: {'reason': 'manual'});
    return getRfq(rfqId);
  }

  Json reopen(String rfqId, DateTime deadline) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'closed' || r['kind'] == 'reverse_auction' || _pendingAward(e)) {
      throw AppError('INVALID_RFQ_STATE', detail: r['kind'] == 'reverse_auction' ? 'auction' : '${r['status']}');
    }
    if (asInt(r['round'], 1) >= 3) throw const AppError('INVALID_RFQ_STATE', detail: 'max_rounds');
    if (!deadline.toUtc().isAfter(_t)) throw const AppError('INVALID_VALUE', detail: 'quote_deadline');
    r
      ..['status'] = 'open'
      ..['round'] = asInt(r['round'], 1) + 1
      ..['quote_deadline'] = deadline.toUtc().toIso8601String()
      ..['closed_at'] = null;
    _event(e, 'reopened', data: {'round': r['round']});
    return getRfq(rfqId);
  }

  Json cancel(String rfqId, String reason) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['status'] == 'awarded' || r['status'] == 'cancelled' || _pendingAward(e)) {
      throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    }
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    r
      ..['status'] = 'cancelled'
      ..['cancel_reason'] = reason.trim()
      ..['closed_at'] = r['closed_at'] ?? _nowIso;
    for (final b in _bids(e)) {
      if (b['status'] == 'submitted') b['status'] = 'not_awarded';
    }
    _bids(e).removeWhere((b) => b['status'] == 'draft');
    for (final c in _counters(e)) {
      if (c['status'] == 'open') c['status'] = 'expired';
    }
    _event(e, 'cancelled', data: {'reason': reason.trim()});
    return getRfq(rfqId);
  }

  Json sendCounter(String rfqId, String wholesalerId, String bidId, Map<String, int> prices, String? message) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (r['kind'] == 'reverse_auction') throw const AppError('COUNTER_NOT_ALLOWED', detail: 'auction');
    if ((r['status'] != 'open' && r['status'] != 'closed') || _pendingAward(e)) {
      throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    }
    if (!_pricesVisible(r)) throw const AppError('COUNTER_NOT_ALLOWED', detail: 'sealed');
    final bid = _bids(e).firstWhere(
      (b) => b['id'] == bidId && b['wholesaler_id'] == wholesalerId,
      orElse: () => throw const AppError('BID_NOT_FOUND'),
    );
    if (bid['status'] != 'submitted') throw AppError('INVALID_BID_STATE', detail: '${bid['status']}');
    final used = _counters(e).where((c) => c['wholesaler_id'] == wholesalerId).length;
    if (used >= asInt(r['max_counter_rounds'], 2)) {
      throw AppError('COUNTER_LIMIT_REACHED', detail: '${r['max_counter_rounds']}');
    }
    final ok =
        prices.isNotEmpty &&
        prices.entries.every(
          (p) =>
              p.value > 0 &&
              asJsonList(bid['lines']).any((bl) => bl['rfq_line_id'] == p.key && bl['can_supply'] == true),
        );
    if (!ok) throw const AppError('INVALID_VALUE', detail: 'lines');
    for (final c in _counters(e)) {
      if (c['wholesaler_id'] == wholesalerId && c['status'] == 'open') c['status'] = 'superseded';
    }
    _counters(e).add({
      'id': _id('cntr'),
      'rfq_id': rfqId,
      'wholesaler_id': wholesalerId,
      'bid_id': bidId,
      'counter_round': used + 1,
      'lines': [
        for (final p in prices.entries) {'rfq_line_id': p.key, 'unit_price_sen': p.value},
      ],
      'message': message == null || message.trim().isEmpty ? null : message.trim(),
      'status': 'open',
      'expires_at': _t.add(const Duration(hours: 48)).toIso8601String(),
      'created_at': _nowIso,
    });
    _event(e, 'counter_sent', wholesalerId: wholesalerId, data: {'counter_round': used + 1});
    return getRfq(rfqId);
  }

  /// 选中标：示范里一律走审批（中标申请单加进申请单的示范资料；别的角色批了，这里跟着变）
  Json award(String rfqId, List<Json> picks, String? note) {
    final e = _adminEntry(rfqId);
    final r = _r(e);
    if (_pendingAward(e) || !(r['status'] == 'closed' || (r['status'] == 'open' && r['kind'] == 'quotation'))) {
      throw AppError('INVALID_RFQ_STATE', detail: '${r['status']}');
    }
    if (picks.isEmpty) throw const AppError('INVALID_AWARD', detail: 'lines');
    final seen = <String>{};
    final byBid = <String, List<String>>{};
    final reqLines = <Json>[];
    for (final p in picks) {
      final lineId = '${p['rfq_line_id']}';
      final line = _lines(e).where((l) => l['id'] == lineId).firstOrNull;
      if (line == null || !seen.add(lineId)) throw const AppError('INVALID_AWARD', detail: 'rfq_line_id');
      final bid = _bids(e).where((b) => b['id'] == p['bid_id'] && b['status'] == 'submitted').firstOrNull;
      if (bid == null) throw const AppError('INVALID_AWARD', detail: 'bid_id');
      final bl = asJsonList(bid['lines'])
          .where((x) => x['rfq_line_id'] == lineId && x['can_supply'] == true)
          .firstOrNull;
      if (bl == null) throw const AppError('INVALID_AWARD', detail: 'cannot_supply');
      byBid.putIfAbsent('${bid['id']}', () => []).add(lineId);
      reqLines.add({
        'description': bl['alt_description'] ?? line['description'],
        'unit': bl['unit'] ?? line['unit'],
        'pack_qty': bl['pack_qty'] ?? line['pack_qty'] ?? 1,
        'qty': bl['offered_qty'],
        'unit_price_sen': bl['unit_price_sen'],
        'wholesaler_id': bid['wholesaler_id'],
        'wholesaler_name': _invite(e, '${bid['wholesaler_id']}')?['wholesaler_name'],
      });
    }
    if (r['status'] == 'open') {
      r
        ..['status'] = 'closed'
        ..['closed_at'] = _nowIso;
      _event(e, 'closed', data: {'reason': 'award'});
    }
    final shipping = byBid.keys.fold<int>(
      0,
      (s, id) => s + asInt(_bids(e).firstWhere((b) => b['id'] == id)['shipping_fee_sen']),
    );
    final goods = reqLines.fold<int>(0, (s, l) => s + asInt(l['unit_price_sen']) * asInt(l['qty']));
    final req = requisitions?.addAwardRequisition(
      rfqId: rfqId,
      title: '${r['rfq_no']} ${r['title']}',
      shopId: '${r['shop_id']}',
      shopName: '${r['shop_name']}',
      lines: reqLines,
      shippingSen: shipping,
      note: note,
    );
    final reqId = req?['id'] ?? _id('awrq');
    final prNo = req?['pr_no'] ?? 'PR$_yymm-${(900 + _seq).toString().padLeft(5, '0')}';
    for (final b in byBid.entries) {
      final bid = _bids(e).firstWhere((x) => x['id'] == b.key);
      _awards(e).add({
        'id': _id('awrd'),
        'rfq_id': rfqId,
        'wholesaler_id': bid['wholesaler_id'],
        'wholesaler_name': _invite(e, '${bid['wholesaler_id']}')?['wholesaler_name'],
        'bid_id': bid['id'],
        'requisition_id': reqId,
        'pr_no': prNo,
        'requisition_status': 'pending_approval',
        'total_sen': goods + shipping,
        'status': 'pending_approval',
        'rfq_line_ids': b.value,
        'created_at': _nowIso,
      });
    }
    _event(e, 'award_proposed', data: {'pr_no': prNo, 'total_sen': goods + shipping});
    return {
      'requisition_id': reqId,
      'pr_no': prNo,
      'status': 'pending_approval',
      'pre_approved': false,
      'total_sen': goods + shipping,
    };
  }

  /// 中标申请单有结果了（[DemoRequisitionStore] 叫）
  void _onAwardDecided(Json req) {
    for (final e in _all) {
      final mine = _awards(e)
          .where((a) => a['requisition_id'] == req['id'] && a['status'] == 'pending_approval')
          .toList();
      if (mine.isEmpty) continue;
      final r = _r(e);
      final approved = req['status'] == 'ordered' || req['status'] == 'approved';
      for (final a in mine) {
        a
          ..['status'] = approved ? 'approved' : 'rejected'
          ..['requisition_status'] = req['status'];
      }
      if (approved) {
        final won = {for (final a in mine) a['bid_id']};
        for (final b in _bids(e)) {
          if (b['status'] == 'submitted') b['status'] = won.contains(b['id']) ? 'awarded' : 'not_awarded';
        }
        _bids(e).removeWhere((b) => b['status'] == 'draft');
        r
          ..['status'] = 'awarded'
          ..['awarded_at'] = _nowIso;
        _event(e, 'awarded', data: {'pr_no': req['pr_no']}, system: true);
      } else {
        _event(e, 'award_rejected', data: {'pr_no': req['pr_no'], 'status': req['status']}, system: true);
      }
    }
  }

  // ---------------- 批发商这边 ----------------

  String get _wid => sellerWholesalerId ?? (throw const AppError('NOT_ALLOWED'));

  Json _sellerEntry(String rfqId) {
    final e = _entry(rfqId);
    if (_r(e)['status'] == 'draft') throw const AppError('RFQ_NOT_FOUND');
    if (_invite(e, _wid) == null) throw const AppError('NOT_INVITED');
    return e;
  }

  Json _sellerRow(Json e) {
    final r = _r(e);
    final b = _current(e, _wid);
    return {
      'rfq_id': r['id'],
      for (final k in const [
        'rfq_no', 'title', 'kind', 'status', 'company_name', 'site_area', 'quote_deadline', 'auction_starts_at',
        'auction_ends_at', //
      ])
        k: r[k],
      'ends_at': r['kind'] == 'reverse_auction' ? r['auction_ends_at'] : r['quote_deadline'],
      'line_count': _lines(e).length,
      'invite_status': _invite(e, _wid)!['status'],
      'my_bid_status': b?['status'],
      'my_total_sen': b?['total_sen'],
      'has_draft': _draft(e, _wid) != null,
      'my_rank': r['kind'] == 'reverse_auction' && r['show_rank'] == true && b?['status'] == 'submitted'
          ? _rank(e, _wid)
          : null,
      'open_counter': _counters(e).any((c) => c['wholesaler_id'] == _wid && _counterOpen(c)),
    };
  }

  List<Json> listSellerRfqs(String tab) {
    final out = <Json>[];
    for (final e in _all) {
      _sync(e);
      final r = _r(e);
      final inv = _invite(e, _wid);
      if (r['status'] == 'draft' || inv == null) continue;
      final row = _sellerRow(e);
      final st = r['status'], ist = inv['status'], bst = row['my_bid_status'];
      final counter = row['open_counter'] == true;
      final live = st == 'open' && r['kind'] == 'reverse_auction';
      final match = switch (tab) {
        'open' =>
          ((st == 'scheduled' || st == 'open') && ist != 'declined' && (bst == null || counter || live)) ||
              (st == 'closed' && counter),
        'submitted' => bst == 'submitted' && (st == 'open' || st == 'closed') && !counter && !live,
        _ =>
          st == 'awarded' ||
              st == 'cancelled' ||
              ist == 'declined' ||
              (st == 'closed' && bst == null) ||
              bst == 'not_awarded',
      };
      if (match) out.add(row);
    }
    out.sort((a, b) => '${a['ends_at'] ?? '9'}'.compareTo('${b['ends_at'] ?? '9'}'));
    return asJsonList(_copy({'v': out})['v']);
  }

  Json getSellerRfq(String rfqId) {
    final e = _sellerEntry(rfqId);
    final r = _r(e);
    final inv = _invite(e, _wid)!;
    if (inv['status'] == 'invited') {
      inv
        ..['status'] = 'viewed'
        ..['viewed_at'] = _nowIso;
    }
    final b = _current(e, _wid);
    final d = _draft(e, _wid);
    final st = '${r['status']}';
    final auction = r['kind'] == 'reverse_auction';
    final declined = inv['status'] == 'declined';
    final mine = _bids(e).where((x) => x['wholesaler_id'] == _wid && x['status'] != 'draft').toList()
      ..sort((a, b) => asInt(b['revision']).compareTo(asInt(a['revision'])));
    final counters = _counters(e).where((c) => c['wholesaler_id'] == _wid).toList()
      ..sort((a, b) => asInt(b['counter_round']).compareTo(asInt(a['counter_round'])));
    final won = _awards(e).where((a) => a['wholesaler_id'] == _wid && a['status'] == 'approved').toList();
    return _copy({
      'rfq_id': r['id'],
      for (final k in const [
        'rfq_no', 'title', 'kind', 'status', 'round', 'company_name', 'site_area', 'needed_by', 'quote_deadline',
        'auction_starts_at', 'auction_ends_at', 'notes', 'credit_days_wanted', //
      ])
        k: r[k],
      'ends_at': r['kind'] == 'reverse_auction' ? r['auction_ends_at'] : r['quote_deadline'],
      'server_now': _nowIso,
      // 没有 target_unit_price_sen：批发商永远看不到
      'lines': [
        for (final l in _lines(e))
          {
            for (final k in const ['id', 'line_no', 'description', 'spec', 'unit', 'pack_qty', 'qty']) k: l[k],
          },
      ],
      'invite': {'status': inv['status'], 'viewed_at': inv['viewed_at'], 'declined_reason': inv['declined_reason']},
      'my_bid': b == null ? null : _bidJson(b),
      'draft': d == null ? null : _bidJson(d),
      'history': [
        for (final x in mine)
          {
            'revision': x['revision'],
            'status': x['status'],
            'total_sen': x['total_sen'],
            'submitted_at': x['submitted_at'],
            'source': x['source'],
          },
      ],
      'counters': [for (final c in counters) _counterJson(e, c)],
      'auction': auction
          ? {
              'rule': r['auction_rule'],
              'min_decrement_bp': r['min_decrement_bp'],
              'extend_minutes': r['extend_minutes'],
              'max_extensions': r['max_extensions'],
              'extensions_used': r['extensions_used'],
              'show_rank': r['show_rank'],
              'show_best_price': r['show_best_price'],
              'my_rank': r['show_rank'] == true && b?['status'] == 'submitted' ? _rank(e, _wid) : null,
              'best_total_sen': r['show_best_price'] == true ? _best(e) : null,
              'my_total_sen': b?['total_sen'],
              'max_next_total_sen': b?['status'] == 'submitted'
                  ? _next(asInt(b!['total_sen']), asInt(r['min_decrement_bp']))
                  : null,
            }
          : null,
      'result': st == 'cancelled'
          ? {'status': 'cancelled'}
          : st == 'awarded' && b != null
          ? {
              'status': b['status'] == 'awarded' ? 'won' : 'lost',
              'line_nos': [
                for (final l in _lines(e))
                  if (won.any((a) => asStringList(a['rfq_line_ids']).contains(l['id']))) l['line_no'],
              ],
              'po_no': won.firstOrNull?['po_no'],
              'order_id': won.firstOrNull?['order_id'],
            }
          : null,
      'actions': {
        'can_quote': st == 'open' && !auction && !declined,
        'can_upload': st == 'open' && !auction && !declined,
        'can_withdraw': st == 'open' && !auction && b?['status'] == 'submitted',
        'can_decline': (st == 'scheduled' || st == 'open') && !declined && b == null,
        'can_bid': st == 'open' && auction && !declined,
        'can_respond_counter': counters.any(_counterOpen) && (st == 'open' || st == 'closed'),
      },
    });
  }

  Json _quotable(String rfqId) {
    final e = _sellerEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'open' || r['kind'] == 'reverse_auction') {
      throw AppError('RFQ_NOT_OPEN', detail: '${r['status']}');
    }
    if (_invite(e, _wid)!['status'] == 'declined') throw const AppError('NOT_INVITED', detail: 'declined');
    return e;
  }

  int _nextRevision(Json e) =>
      _bids(e)
          .where((b) => b['wholesaler_id'] == _wid)
          .fold<int>(0, (m, b) => asInt(b['revision']) > m ? asInt(b['revision']) : m) +
      1;

  String saveBidDraft(String rfqId, Json bid, {String? source}) {
    final e = _quotable(rfqId);
    final lines = <Json>[];
    for (final x in asJsonList(bid['lines'])) {
      final line = _lines(e).where((l) => l['id'] == x['rfq_line_id']).firstOrNull;
      if (line == null) throw const AppError('INVALID_VALUE', detail: 'rfq_line_id');
      final price = asIntOrNull(x['unit_price_sen']);
      if (price != null && price <= 0) throw const AppError('INVALID_VALUE', detail: 'bid');
      lines.add({
        'id': _id('bdln'),
        'rfq_line_id': line['id'],
        'can_supply': x['can_supply'] ?? price != null,
        'unit_price_sen': price,
        'offered_qty': asIntOrNull(x['offered_qty']) ?? line['qty'],
        'alt_description': x['alt_description'],
        'unit': x['unit'],
        'pack_qty': x['pack_qty'],
      });
    }
    var d = _draft(e, _wid);
    if (d == null) {
      d = <String, dynamic>{
        'id': _id('bid0'),
        'rfq_id': rfqId,
        'wholesaler_id': _wid,
        'revision': _nextRevision(e),
        'status': 'draft',
        'source': source ?? 'app',
        'created_at': _nowIso,
      };
      _bids(e).add(d);
    }
    d
      ..['round'] = _r(e)['round']
      ..['source'] = source ?? d['source'] ?? 'app'
      ..['shipping_fee_sen'] = asInt(bid['shipping_fee_sen'])
      ..['lead_time_days'] = bid['lead_time_days']
      ..['valid_until'] = bid['valid_until']
      ..['credit_days'] = bid['credit_days']
      ..['note'] = bid['note']
      ..['lines'] = lines;
    _recalc(e, d);
    return '${d['id']}';
  }

  Json _myBid(String bidId) {
    for (final e in _all) {
      for (final b in _bids(e)) {
        if (b['id'] == bidId && b['wholesaler_id'] == _wid) return e;
      }
    }
    throw const AppError('BID_NOT_FOUND');
  }

  Json submitBid(String bidId) {
    final e0 = _myBid(bidId);
    final rfqId = '${_r(e0)['id']}';
    final b = _bids(e0).firstWhere((x) => x['id'] == bidId);
    if (b['status'] != 'draft') throw AppError('INVALID_BID_STATE', detail: '${b['status']}');
    final e = _quotable(rfqId);
    final lines = _list(b, 'lines');
    for (final l in _lines(e)) {
      final bl = lines.where((x) => x['rfq_line_id'] == l['id']).firstOrNull;
      if (bl == null) {
        lines.add({'id': _id('bdln'), 'rfq_line_id': l['id'], 'can_supply': false});
      } else if (bl['can_supply'] == true && (bl['unit_price_sen'] == null || bl['offered_qty'] == null)) {
        throw AppError('BID_INCOMPLETE', detail: '${l['id']}');
      }
    }
    if (!lines.any((x) => x['can_supply'] == true)) throw const AppError('BID_INCOMPLETE');
    _recalc(e, b);
    for (final x in _bids(e)) {
      if (x['wholesaler_id'] == _wid && x['status'] == 'submitted') x['status'] = 'superseded';
    }
    b
      ..['status'] = 'submitted'
      ..['submitted_at'] = _nowIso;
    _invite(e, _wid)!['status'] = 'quoted';
    for (final c in _counters(e)) {
      if (c['wholesaler_id'] == _wid && c['status'] == 'open') c['status'] = 'superseded';
    }
    _event(e, 'bid_submitted', wholesalerId: _wid, data: {'revision': b['revision'], 'total_sen': b['total_sen']});
    return getSellerRfq(rfqId);
  }

  Json withdrawBid(String bidId) {
    final e = _myBid(bidId);
    final r = _r(e);
    _sync(e);
    final b = _bids(e).firstWhere((x) => x['id'] == bidId);
    if (b['status'] != 'submitted') throw AppError('INVALID_BID_STATE', detail: '${b['status']}');
    if (r['status'] != 'open' || r['kind'] == 'reverse_auction') {
      throw AppError('RFQ_NOT_OPEN', detail: '${r['status']}');
    }
    b['status'] = 'withdrawn';
    _invite(e, _wid)!['status'] = 'viewed';
    for (final c in _counters(e)) {
      if (c['wholesaler_id'] == _wid && c['status'] == 'open') c['status'] = 'superseded';
    }
    _event(e, 'bid_withdrawn', wholesalerId: _wid, data: {'revision': b['revision']});
    return getSellerRfq('${r['id']}');
  }

  Json decline(String rfqId, String? reason) {
    final e = _sellerEntry(rfqId);
    final r = _r(e);
    if (r['status'] != 'scheduled' && r['status'] != 'open') throw AppError('RFQ_NOT_OPEN', detail: '${r['status']}');
    if (_current(e, _wid) != null) throw const AppError('INVALID_BID_STATE', detail: 'submitted');
    _invite(e, _wid)!
      ..['status'] = 'declined'
      ..['declined_reason'] = reason == null || reason.trim().isEmpty ? null : reason.trim();
    _bids(e).removeWhere((b) => b['wholesaler_id'] == _wid && b['status'] == 'draft');
    _event(e, 'declined', wholesalerId: _wid);
    return getSellerRfq(rfqId);
  }

  /// 竞价出价（规则照 place_auction_bid）
  Json placeAuctionBid(String rfqId, Map<String, int> prices, int shippingSen) {
    final e = _sellerEntry(rfqId);
    final r = _r(e);
    if (r['kind'] != 'reverse_auction') throw AppError('INVALID_RFQ_STATE', detail: '${r['kind']}');
    if (_invite(e, _wid)!['status'] == 'declined') throw const AppError('NOT_INVITED', detail: 'declined');
    final t = _t;
    if (r['status'] != 'open' || t.isBefore(_dt(r['auction_starts_at'])!) || !t.isBefore(_dt(r['auction_ends_at'])!)) {
      throw const AppError('AUCTION_NOT_LIVE');
    }
    var total = shippingSen;
    for (final l in _lines(e)) {
      final p = prices[l['id']];
      if (p == null || p <= 0) throw AppError('BID_INCOMPLETE', detail: '${l['id']}');
      total += p * asInt(l['qty']);
    }
    final bp = asInt(r['min_decrement_bp']);
    final prev = _bids(e).where((b) => b['wholesaler_id'] == _wid && b['status'] == 'submitted').firstOrNull;
    if (prev != null && total > _next(asInt(prev['total_sen']), bp)) {
      throw AppError('BID_TOO_HIGH', detail: '${_next(asInt(prev['total_sen']), bp)}');
    }
    final best = _best(e);
    if (r['auction_rule'] == 'beat_best' && best != null && total >= best) {
      throw AppError('BID_NOT_LOWEST', detail: '${best - 1}');
    }
    prev?['status'] = 'superseded';
    final bid = <String, dynamic>{
      'id': _id('bid0'),
      'rfq_id': rfqId,
      'wholesaler_id': _wid,
      'revision': _nextRevision(e),
      'round': r['round'],
      'status': 'submitted',
      'shipping_fee_sen': shippingSen,
      'source': 'app',
      'submitted_at': _nowIso,
      'created_at': _nowIso,
      'lines': [
        for (final l in _lines(e))
          {
            'id': _id('bdln'),
            'rfq_line_id': l['id'],
            'can_supply': true,
            'unit_price_sen': prices[l['id']],
            'offered_qty': l['qty'],
          },
      ],
    };
    _recalc(e, bid);
    _bids(e).add(bid);
    _invite(e, _wid)!['status'] = 'quoted';
    _event(e, 'auction_bid', wholesalerId: _wid, data: {'total_sen': total});
    var extended = false;
    final end = _dt(r['auction_ends_at'])!;
    final ext = asInt(r['extend_minutes']);
    if (ext > 0 &&
        asInt(r['extensions_used']) < asInt(r['max_extensions']) &&
        end.difference(t) <= Duration(minutes: ext)) {
      r
        ..['auction_ends_at'] = end.add(Duration(minutes: ext)).toIso8601String()
        ..['extensions_used'] = asInt(r['extensions_used']) + 1;
      extended = true;
      _event(
        e,
        'auction_extended',
        data: {'ends_at': r['auction_ends_at'], 'extensions_used': r['extensions_used']},
        system: true,
      );
    }
    return {
      'bid_id': bid['id'],
      'total_sen': total,
      'ends_at': r['auction_ends_at'],
      'extended': extended,
      'extensions_used': r['extensions_used'],
      'rank': r['show_rank'] == true ? _rank(e, _wid) : null,
      'best_total_sen': r['show_best_price'] == true ? _best(e) : null,
      'max_next_total_sen': _next(total, bp),
    };
  }

  (Json, Json) _openCounter(String counterId) {
    for (final e in _all) {
      for (final c in _counters(e)) {
        if (c['id'] != counterId) continue;
        if (c['wholesaler_id'] != _wid) throw const AppError('NOT_ALLOWED');
        _sync(e);
        if (!_counterOpen(c)) {
          throw AppError('COUNTER_NOT_ALLOWED', detail: c['status'] == 'open' ? 'expired' : '${c['status']}');
        }
        final st = _r(e)['status'];
        if ((st != 'open' && st != 'closed') || _pendingAward(e)) throw AppError('INVALID_RFQ_STATE', detail: '$st');
        return (e, c);
      }
    }
    throw const AppError('COUNTER_NOT_FOUND');
  }

  Json acceptCounter(String counterId) {
    final (e, c) = _openCounter(counterId);
    final old = _bids(e).firstWhere((b) => b['id'] == c['bid_id']);
    if (old['status'] != 'submitted') throw const AppError('COUNTER_NOT_ALLOWED', detail: 'stale');
    final asked = {for (final x in asJsonList(c['lines'])) '${x['rfq_line_id']}': asInt(x['unit_price_sen'])};
    final bid = _copy(old)
      ..['id'] = _id('bid0')
      ..['revision'] = _nextRevision(e)
      ..['source'] = 'counter'
      ..['status'] = 'submitted'
      ..['submitted_at'] = _nowIso
      ..['created_at'] = _nowIso;
    for (final bl in _list(bid, 'lines')) {
      bl['id'] = _id('bdln');
      if (asked.containsKey(bl['rfq_line_id'])) bl['unit_price_sen'] = asked[bl['rfq_line_id']];
    }
    _recalc(e, bid);
    old['status'] = 'superseded';
    _bids(e).add(bid);
    c
      ..['status'] = 'accepted'
      ..['responded_at'] = _nowIso
      ..['result_bid_id'] = bid['id'];
    _event(
      e,
      'counter_accepted',
      wholesalerId: _wid,
      data: {'counter_round': c['counter_round'], 'new_total_sen': bid['total_sen']},
    );
    return getSellerRfq('${_r(e)['id']}');
  }

  Json rejectCounter(String counterId, String? reason) {
    final (e, c) = _openCounter(counterId);
    c
      ..['status'] = 'rejected'
      ..['responded_at'] = _nowIso
      ..['response_note'] = reason == null || reason.trim().isEmpty ? null : reason.trim();
    _event(e, 'counter_rejected', wholesalerId: _wid, data: {'counter_round': c['counter_round']});
    return getSellerRfq('${_r(e)['id']}');
  }

  /// 示范没有接 AI：「上传报价单」照上一版的价钱（没有就留空）预填一份草稿，画面上会写明是示范
  Json demoQuoteDocument(String rfqId) {
    final e = _quotable(rfqId);
    final prev = _current(e, _wid);
    final id = saveBidDraft(rfqId, {
      'shipping_fee_sen': prev?['shipping_fee_sen'] ?? 0,
      'lead_time_days': prev?['lead_time_days'] ?? 2,
      'lines': [
        for (final l in _lines(e))
          {
            'rfq_line_id': l['id'],
            'can_supply':
                prev == null ||
                asJsonList(prev['lines']).any((x) => x['rfq_line_id'] == l['id'] && x['can_supply'] == true),
            'unit_price_sen': asJsonList(prev?['lines'])
                .where((x) => x['rfq_line_id'] == l['id'])
                .firstOrNull?['unit_price_sen'],
          },
      ],
    }, source: 'upload_ai');
    return {'id': 'demo-quote-doc', 'kind': 'quote', 'status': 'review', 'result_ref': id, 'rfq_id': rfqId};
  }

  /// 首页「询价（N）」要的数字
  ({int rfqs, int counters, int invites}) get sellerCounts {
    if (!_seller) return (rfqs: 0, counters: 0, invites: 0);
    final open = listSellerRfqs('open');
    return (
      rfqs: open.length,
      counters: open.where((r) => r['open_counter'] == true).length,
      invites: _all.where((e) => _r(e)['status'] != 'draft' && _invite(e, _wid) != null).length,
    );
  }

  // ---------------- 客服 ----------------

  List<Json> adminListRfqs({String? status, String? search}) {
    for (final e in _all) {
      _sync(e);
    }
    final q = (search ?? '').trim().toLowerCase();
    final out = [
      for (final e in _all)
        if ((status == null || _r(e)['status'] == status) &&
            (q.isEmpty || '${_r(e)['rfq_no']} ${_r(e)['title']} ${_r(e)['company_name']}'.toLowerCase().contains(q)))
          {
            ..._row(e),
            'company_name': _r(e)['company_name'],
            'best_total_sen': _ranked(e, statuses: const {'submitted', 'awarded'}).firstOrNull?['total_sen'],
            'extensions_used': _r(e)['extensions_used'],
          },
    ]..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
    return asJsonList(_copy({'v': out})['v']);
  }

  List<Json> adminListWhatsappQuotes(String? status) => asJsonList(
    _copy({
      'v': [
        for (final q in _whatsapp)
          if (status == null || q['status'] == status) q,
      ],
    })['v'],
  );

  /// 客服确认后代送（[bidId] = 草稿的 id）：草稿变成有效的报价，文件 applied
  void adminSubmitWhatsappQuote(String bidId) {
    final q = _whatsapp.firstWhere(
      (x) => asJson(x['bid'])['id'] == bidId,
      orElse: () => throw const AppError('BID_NOT_FOUND'),
    );
    final bid = asJson(q['bid']);
    if (q['status'] != 'review' || bid['status'] != 'draft') {
      throw AppError('INVALID_BID_STATE', detail: '${bid['status']}');
    }
    final e = _entry('${q['rfq_id']}');
    if (_r(e)['status'] != 'open') throw AppError('RFQ_NOT_OPEN', detail: '${_r(e)['status']}');
    final wid = '${q['wholesaler_id']}';
    for (final x in _bids(e)) {
      if (x['wholesaler_id'] == wid && x['status'] == 'submitted') x['status'] = 'superseded';
    }
    final stored = _bids(e).where((x) => x['id'] == bid['id']).firstOrNull ?? (_copy(bid)..['lines'] = bid['lines']);
    if (!_bids(e).contains(stored)) _bids(e).add(stored);
    stored
      ..['status'] = 'submitted'
      ..['submitted_at'] = _nowIso;
    _recalc(e, stored);
    _invite(e, wid)?['status'] = 'quoted';
    _event(
      e,
      'bid_submitted',
      wholesalerId: wid,
      data: {'revision': stored['revision'], 'total_sen': stored['total_sen']},
    );
    q
      ..['status'] = 'applied'
      ..['bid'] = {...bid, 'status': 'submitted'};
  }

  /// 改派给这家另一张开着的询价（示范：草稿搬过去，行照行号对）
  void adminReassignWhatsappQuote(String documentId, String rfqId) {
    final q = _whatsapp.firstWhere(
      (x) => x['id'] == documentId,
      orElse: () => throw const AppError('DOCUMENT_NOT_FOUND'),
    );
    final other = asJsonList(q['other_rfqs']).where((o) => o['rfq_id'] == rfqId).firstOrNull;
    if (other == null) throw const AppError('NOT_INVITED');
    final from = _entry('${q['rfq_id']}');
    final to = _entry(rfqId);
    _bids(from).removeWhere((b) => b['id'] == asJson(q['bid'])['id']);
    final old = {'rfq_id': q['rfq_id'], 'rfq_no': q['rfq_no'], 'title': q['rfq_title']};
    final lines = _lines(to);
    final bid = asJson(q['bid']);
    final moved = <Json>[
      for (final bl in asJsonList(bid['lines']))
        if (asInt(bl['line_no']) <= lines.length)
          {
            ...bl,
            'rfq_line_id': lines[asInt(bl['line_no']) - 1]['id'],
            'offered_qty': lines[asInt(bl['line_no']) - 1]['qty'],
          },
    ];
    final next = <String, dynamic>{...bid, 'rfq_id': rfqId, 'lines': moved};
    _recalc(to, next);
    q
      ..['rfq_id'] = rfqId
      ..['rfq_no'] = other['rfq_no']
      ..['rfq_title'] = other['title']
      ..['rfq_status'] = _r(to)['status']
      ..['rfq_ends_at'] = _endsAt(_r(to))?.toIso8601String()
      ..['rfq_lines'] = [
        for (final l in lines)
          {
            for (final k in const ['id', 'line_no', 'description', 'unit', 'pack_qty', 'qty']) k: l[k],
          },
      ]
      ..['bid'] = next
      ..['other_rfqs'] = [
        old,
        for (final o in asJsonList(q['other_rfqs']))
          if (o['rfq_id'] != rfqId) o,
      ];
  }
}

/// 示范模式的服务器调用（询价、报价、还价、竞价、中标）：全部交给 [DemoRfqStore]。
/// 公司采购网页、手机 App（公司员工、批发商）、客服后台的示范都混进这个。
mixin DemoRfqApi on WholesaleApi {
  /// 没有样本（例如示范里新注册的公司）= null：列表都是空的
  DemoRfqStore? get rfqStore;

  /// 各个示范自己的「等一下再回」（记下叫过什么、模拟网络）
  Future<T> demoRun<T>(String name, T Function() run);

  /// 示范里建询价要的公司和分店资料（[companyId] → 名字；[shopId] → 分店名字、送货区）
  ({String companyName, String shopName, Object? siteArea}) demoRfqSite(String companyId, String shopId) =>
      (companyName: '', shopName: '', siteArea: null);

  DemoRfqStore get _q => rfqStore ?? (throw const AppError('NOT_FOUND'));

  @override
  Future<List<RfqSummary>> listRfqs(
    String companyId, {
    Set<RfqStatus> statuses = const {},
    int limit = 50,
    String? after,
  }) => demoRun(
    'listRfqs',
    () => rfqStore == null
        ? <RfqSummary>[]
        : _q.listRfqs(statuses: {for (final s in statuses) s.name}).map(RfqSummary.fromJson).toList(),
  );

  @override
  Future<Rfq> getRfq(String rfqId) => demoRun('getRfq', () => Rfq.fromJson(_q.getRfq(rfqId)));

  @override
  Future<RfqComparison> getRfqComparison(String rfqId) =>
      demoRun('getRfqComparison', () => RfqComparison.fromJson(_q.getComparison(rfqId)));

  @override
  Future<String> createRfq({
    required String companyId,
    required String shopId,
    required RfqKind kind,
    required String title,
    List<NewRfqLine> lines = const [],
    RfqSettings settings = const RfqSettings(),
  }) => demoRun('createRfq', () {
    final site = demoRfqSite(companyId, shopId);
    return _q.createRfq(
      companyId: companyId,
      companyName: site.companyName,
      shopId: shopId,
      shopName: site.shopName,
      siteArea: site.siteArea,
      kind: rfqKindCode(kind),
      title: title,
      lines: [for (final l in lines) l.toJson()],
      settings: settings.toJson(),
    );
  });

  @override
  Future<Rfq> updateRfq(
    String rfqId, {
    String? title,
    RfqKind? kind,
    String? shopId,
    RfqSettings settings = const RfqSettings(),
    List<NewRfqLine>? lines,
  }) => demoRun('updateRfq', () {
    final site = shopId == null ? null : demoRfqSite('', shopId);
    return Rfq.fromJson(
      _q.updateRfq(
        rfqId,
        {
          if (title != null) 'title': title.trim(),
          if (kind != null) 'kind': rfqKindCode(kind),
          'shop_id': ?shopId,
          ...settings.toJson(),
        },
        lines == null ? null : [for (final l in lines) l.toJson()],
        shopName: site?.shopName,
        siteArea: site?.siteArea,
      ),
    );
  });

  @override
  Future<String> createRfqFromRequisition(String requisitionId, {RfqKind kind = RfqKind.quotation}) => demoRun(
    'createRfqFromRequisition',
    () => throw const AppError('INVALID_REQUISITION_STATE', detail: 'no_sourcing_lines'),
  );

  @override
  Future<List<RfqSupplierSuggestion>> suggestRfqSuppliers(String rfqId, {int limit = 20}) =>
      demoRun('suggestRfqSuppliers', () => _q.suggestSuppliers(rfqId).map(RfqSupplierSuggestion.fromJson).toList());

  @override
  Future<Rfq> setRfqInvites(String rfqId, List<String> wholesalerIds) =>
      demoRun('setRfqInvites', () => Rfq.fromJson(_q.setInvites(rfqId, wholesalerIds)));

  @override
  Future<Rfq> publishRfq(String rfqId) => demoRun('publishRfq', () => Rfq.fromJson(_q.publish(rfqId)));

  @override
  Future<Rfq> closeRfq(String rfqId) => demoRun('closeRfq', () => Rfq.fromJson(_q.close(rfqId)));

  @override
  Future<Rfq> reopenRfq(String rfqId, DateTime deadline) =>
      demoRun('reopenRfq', () => Rfq.fromJson(_q.reopen(rfqId, deadline)));

  @override
  Future<Rfq> cancelRfq(String rfqId, String reason) =>
      demoRun('cancelRfq', () => Rfq.fromJson(_q.cancel(rfqId, reason)));

  @override
  Future<Rfq> sendCounterOffer({
    required String rfqId,
    required String wholesalerId,
    required String bidId,
    required Map<String, int> unitPriceSenByLine,
    String? message,
  }) => demoRun(
    'sendCounterOffer',
    () => Rfq.fromJson(_q.sendCounter(rfqId, wholesalerId, bidId, unitPriceSenByLine, message)),
  );

  @override
  Future<AwardResult> awardRfq(String rfqId, List<AwardLine> lines, {String? note}) =>
      demoRun('awardRfq', () => AwardResult.fromJson(_q.award(rfqId, [for (final l in lines) l.toJson()], note)));

  @override
  Future<List<SellerRfqSummary>> listSellerRfqs(String wholesalerId, {String tab = 'open'}) => demoRun(
    'listSellerRfqs $tab',
    () => rfqStore == null ? <SellerRfqSummary>[] : _q.listSellerRfqs(tab).map(SellerRfqSummary.fromJson).toList(),
  );

  @override
  Future<SellerRfq> getSellerRfq(String rfqId, String wholesalerId) =>
      demoRun('getSellerRfq', () => SellerRfq.fromJson(_q.getSellerRfq(rfqId)));

  @override
  Future<String> saveBidDraft(String rfqId, String wholesalerId, BidDraft draft) =>
      demoRun('saveBidDraft', () => _q.saveBidDraft(rfqId, draft.toJson()));

  /// 客服后台的示范（没有 sellerWholesalerId）：代送 WhatsApp 报价的草稿
  @override
  Future<SellerRfq> submitBid(String bidId) => demoRun('submitBid', () {
    if (_q.sellerWholesalerId == null) {
      _q.adminSubmitWhatsappQuote(bidId);
      return SellerRfq.fromJson(const {});
    }
    return SellerRfq.fromJson(_q.submitBid(bidId));
  });

  /// 批发商首页的数字多「询价（N）」
  @override
  Future<SellerProcurementHome> getSellerProcurementHome(String wholesalerId) async {
    final home = await super.getSellerProcurementHome(wholesalerId);
    final c = rfqStore?.sellerCounts;
    return c == null ? home : home.withRfqs(rfqs: c.rfqs, rfqCounters: c.counters, rfqInvites: c.invites);
  }

  @override
  Future<SellerRfq> withdrawBid(String bidId) =>
      demoRun('withdrawBid', () => SellerRfq.fromJson(_q.withdrawBid(bidId)));

  @override
  Future<SellerRfq> declineRfq(String rfqId, String wholesalerId, {String? reason}) =>
      demoRun('declineRfq', () => SellerRfq.fromJson(_q.decline(rfqId, reason)));

  @override
  Future<AuctionBidResult> placeAuctionBid(
    String rfqId,
    String wholesalerId,
    Map<String, int> unitPriceSenByLine, {
    int shippingFeeSen = 0,
  }) => demoRun(
    'placeAuctionBid',
    () => AuctionBidResult.fromJson(_q.placeAuctionBid(rfqId, unitPriceSenByLine, shippingFeeSen)),
  );

  @override
  Future<SellerRfq> acceptCounter(String counterId) =>
      demoRun('acceptCounter', () => SellerRfq.fromJson(_q.acceptCounter(counterId)));

  @override
  Future<SellerRfq> rejectCounter(String counterId, {String? reason}) =>
      demoRun('rejectCounter', () => SellerRfq.fromJson(_q.rejectCounter(counterId, reason)));

  @override
  Future<ProcurementDocument> readQuoteDocument({
    required String rfqId,
    required String wholesalerId,
    required Uint8List bytes,
    String? fileName,
  }) => demoRun('readQuoteDocument', () => ProcurementDocument.fromJson(_q.demoQuoteDocument(rfqId)));

  @override
  Future<List<WhatsappQuote>> adminListWhatsappQuotes({String? status = 'review'}) => demoRun(
    'adminListWhatsappQuotes',
    () =>
        rfqStore == null ? <WhatsappQuote>[] : _q.adminListWhatsappQuotes(status).map(WhatsappQuote.fromJson).toList(),
  );

  @override
  Future<ProcurementDocument> adminReassignQuoteDocument(String documentId, String rfqId) =>
      demoRun('adminReassignQuoteDocument', () {
        _q.adminReassignWhatsappQuote(documentId, rfqId);
        return ProcurementDocument.fromJson({'id': documentId, 'kind': 'quote', 'status': 'review'});
      });

  @override
  Future<List<RfqSummary>> adminListRfqs({RfqStatus? status, String? search}) => demoRun(
    'adminListRfqs',
    () => rfqStore == null
        ? <RfqSummary>[]
        : _q.adminListRfqs(status: status?.name, search: search).map(RfqSummary.fromJson).toList(),
  );
}
