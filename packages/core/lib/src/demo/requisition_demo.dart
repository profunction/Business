import 'dart:convert';

import '../api.dart';
import '../clock.dart';
import '../json.dart';

/// 示范模式用的申请单 / 审批 / 采购单（手机 App 和公司采购网页的示范共用）。
/// 资料来自本机数据库导出的真实样本（procure_requisition_details、procure_purchase_order_details、procure_offers……），
/// 按了按钮会跟着变：规则照数据库函数（supabase/migrations/20261203000100_requisitions.sql）简单做一份，只放在记忆体里。
/// 示范没有真的规则引擎：新送出的申请单不会算警告（警告是数据库的固定规则查的）。
class DemoRequisitionStore {
  DemoRequisitionStore({
    required List<Json> details,
    required List<Json> purchaseOrders,
    required List<Json> offers,
    required List<Json> rules,
    required this.now,
    required this.userId,
    required this.userName,
    required this.roles,
    required this.companyId,
    required this.companyName,
    this.autoIssuePo = true,
  }) : _reqs = [for (final d in details) _copy(d)],
       _pos = [for (final p in purchaseOrders) _copy(p)],
       // 参数的名字要是 offers（不是 _offers）
       // ignore: prefer_initializing_formals
       _offers = offers,
       rules = [for (final r in rules) _copy(r)];

  final Clock now;

  /// 我是谁（示范里换角色看的时候会换）
  final String userId;
  final String userName;
  final Set<String> Function() roles;
  final String companyId;
  final String companyName;
  bool autoIssuePo;

  final List<Json> _reqs;
  final List<Json> _pos;
  final List<Json> _offers;

  /// get_approval_rules().rules（送出时照金额选规则）
  List<Json> rules;
  int _seq = 0;

  static Json _copy(Json j) => jsonDecode(jsonEncode(j)) as Json;

  String get _now => now().toUtc().toIso8601String();

  String get _yymm {
    final t = now().toUtc().add(const Duration(hours: 8));
    return '${(t.year % 100).toString().padLeft(2, '0')}${t.month.toString().padLeft(2, '0')}';
  }

  String _id(String kind) =>
      '00000000-0000-4000-e000-${kind.padRight(4, '0').substring(0, 4)}${(++_seq).toString().padLeft(8, '0')}';

  bool get _isAdmin => roles().contains('admin');

  Json _req(String id) =>
      _reqs.firstWhere((r) => r['id'] == id, orElse: () => throw const AppError('REQUISITION_NOT_FOUND'));

  Json _po(String id) => _pos.firstWhere((p) => p['id'] == id, orElse: () => throw const AppError('PO_NOT_FOUND'));

  Json? _offer(String? productId) {
    for (final o in _offers) {
      if (o['product_id'] == productId) return o;
    }
    return null;
  }

  /// 这张单的行 / 审批层（就是存着的那一份：改了就是改了）
  List<Json> _list(Json r, String key) {
    final v = r[key];
    if (v is List<Json>) return v;
    final list = asJsonList(v);
    r[key] = list;
    return list;
  }

  List<Json> _lines(Json r) => _list(r, 'lines');

  List<Json> _approvals(Json r) => _list(r, 'approvals');

  void _event(Json r, String action, String? from, String? to, [String? note, bool system = false]) {
    r['events'] = [
      ...asJsonList(r['events']),
      {
        'action': action,
        'actor_name': system ? null : userName,
        'from_status': from,
        'to_status': to,
        'note': note == null || note.trim().isEmpty ? null : note.trim(),
        'created_at': _now,
      },
    ];
  }

  // ---------------- 报价（照 _quote_items：起订量、缺货、最低消费、运费） ----------------

  Json _quote(Json r) {
    final groups = <String, Json>{};
    var estimate = 0, freeText = 0, unpriced = 0, count = 0, catalog = 0;
    for (final l in _lines(r)) {
      if (l['status'] == 'cancelled') continue;
      count++;
      if (l['kind'] != 'catalog') {
        freeText++;
        final price = asIntOrNull(l['unit_price_sen']);
        if (price == null) {
          unpriced++;
        } else {
          estimate += price * asInt(l['qty']);
        }
        continue;
      }
      catalog++;
      final o = _offer(asStringOrNull(l['product_id']));
      final wid = asStringOrNull(l['wholesaler_id']) ?? '';
      final qty = asInt(l['qty']);
      final price = asInt(o?['price_sen'] ?? l['unit_price_sen']);
      final minQty = asInt(o?['min_order_qty'], 1);
      final problem = o == null
          ? 'PRODUCT_UNAVAILABLE'
          : o['stock_status'] == 'out_of_stock'
          ? 'OUT_OF_STOCK'
          : qty < minQty
          ? 'BELOW_MIN_QTY'
          : null;
      final g = groups.putIfAbsent(
        wid,
        () => {
          'wholesaler_id': wid,
          'wholesaler_name': l['wholesaler_name'] ?? o?['wholesaler_name'] ?? '',
          'goods_subtotal_sen': 0,
          'offer': o,
          'lines': <Json>[],
        },
      );
      if (problem == null) g['goods_subtotal_sen'] = asInt(g['goods_subtotal_sen']) + price * qty;
      (g['lines'] as List<Json>).add({
        'product_id': l['product_id'],
        'product_name': l['description'],
        'unit': l['unit'],
        'pack_qty': l['pack_qty'],
        'qty': qty,
        'min_order_qty': minQty,
        'unit_price_sen': price,
        'line_total_sen': price * qty,
        'problem': problem,
      });
    }
    var goods = 0, shipping = 0;
    var canPlace = groups.isNotEmpty;
    final out = <Json>[];
    for (final g in groups.values) {
      final o = asJsonOrNull(g.remove('offer'));
      final sub = asInt(g['goods_subtotal_sen']);
      final freeMin = asIntOrNull(o?['free_shipping_min_sen']);
      final fee = o == null ? null : (freeMin != null && sub >= freeMin ? 0 : asInt(o['shipping_fee_sen']));
      final minOrder = asIntOrNull(o?['min_order_sen']);
      final short = (minOrder ?? 0) - sub > 0 ? (minOrder ?? 0) - sub : 0;
      final lineProblem = (g['lines'] as List<Json>).any((l) => l['problem'] != null);
      if (lineProblem || short > 0 || fee == null) canPlace = false;
      goods += sub;
      shipping += fee ?? 0;
      out.add({
        ...g,
        'shipping_fee_sen': fee,
        'free_shipping_min_sen': freeMin,
        'min_order_sen': minOrder,
        'short_by_sen': short,
        'expected_delivery_date': null,
        'problem': fee == null
            ? 'NOT_DELIVERING'
            : short > 0
            ? 'BELOW_MIN_ORDER'
            : null,
      });
    }
    out.sort((a, b) => '${a['wholesaler_name']}'.compareTo('${b['wholesaler_name']}'));
    return {
      'catalog': {
        'shop_id': r['shop_id'],
        'can_place': canPlace,
        'goods_total_sen': goods,
        'shipping_total_sen': shipping,
        'total_sen': goods + shipping,
        'groups': out,
      },
      'estimate_total_sen': estimate,
      'quoted_total_sen': 0,
      'goods_total_sen': goods + estimate,
      'shipping_total_sen': shipping,
      'total_sen': goods + shipping + estimate,
      'line_count': count,
      'free_text_count': freeText,
      'unpriced_count': unpriced,
      'can_submit': count > 0 && (catalog == 0 || canPlace),
    };
  }

  // ---------------- 我可以按哪些按钮（照 get_requisition / _decide_block） ----------------

  bool _canDecide(Json r) {
    if (r['status'] != 'pending_approval' || r['requested_by'] == userId) return false;
    final step = _approvals(r).where((a) => a['step_no'] == r['current_step'] && a['decision'] == 'pending');
    if (step.isEmpty) return false;
    final a = step.first;
    final ok = a['approver_user_id'] != null
        ? a['approver_user_id'] == userId
        : _isAdmin || roles().contains(a['approver_role']);
    final already = _approvals(r)
        .any((o) => o['step_no'] != a['step_no'] && o['decided_by'] == userId && o['decision'] == 'approved');
    return ok && !already;
  }

  bool _canSee(Json r) =>
      _isAdmin ||
      roles().contains('finance') ||
      roles().contains('approver') ||
      r['requested_by'] == userId ||
      _approvals(r).any((a) => a['approver_user_id'] == userId);

  Json _view(Json r) {
    final editable = (r['status'] == 'draft' || r['status'] == 'returned') && (r['requested_by'] == userId || _isAdmin);
    final owner = r['requested_by'] == userId;
    final pos = _pos.where((p) => p['requisition_id'] == r['id']).toList();
    final hasPo = pos.any((p) => p['status'] != 'cancelled');
    final decide = _canDecide(r);
    final status = '${r['status']}';
    final quote = status == 'draft' || status == 'returned' ? _quote(r) : r['quote'];
    final flags = asJsonList(asJson(r['insights'])['flags']);
    return _copy({
      ...r,
      'quote': quote,
      if (status == 'draft' || status == 'returned') 'total_sen': asJson(quote)['total_sen'],
      'line_count': _lines(r).where((l) => l['status'] != 'cancelled').length,
      'step_count': _approvals(r).length,
      'flag_count': flags.length,
      'high_flag_count': flags.where((f) => f['severity'] == 'high').length,
      'po_count': pos.where((p) => p['status'] != 'cancelled').length,
      'approvals': [
        for (final a in _approvals(r))
          {...a, 'is_current': status == 'pending_approval' && a['step_no'] == r['current_step']},
      ],
      'purchase_orders': [for (final p in pos) _poRow(p)],
      'actions': {
        'can_edit': editable,
        'can_submit': editable,
        'can_approve': decide,
        'can_return': decide,
        'can_reject': decide,
        'can_cancel':
            (owner && const ['draft', 'pending_approval', 'returned'].contains(status)) ||
            (_isAdmin &&
                !hasPo &&
                const ['draft', 'pending_approval', 'returned', 'approved', 'partially_ordered'].contains(status)),
        'can_issue':
            _isAdmin &&
            const ['approved', 'partially_ordered'].contains(status) &&
            _lines(r).any((l) => l['kind'] == 'catalog' && l['status'] == 'open'),
      },
    });
  }

  // ---------------- 读 ----------------

  Json getRequisition(String id) {
    final r = _req(id);
    if (!_canSee(r)) throw const AppError('NOT_ALLOWED');
    return _view(r);
  }

  List<Json> listRequisitions({Set<String> statuses = const {}, String? shopId, bool mine = false}) {
    final out =
        _reqs
            .where(_canSee)
            .where((r) => statuses.isEmpty || statuses.contains(r['status']))
            .where((r) => shopId == null || r['shop_id'] == shopId)
            .where((r) => !mine || r['requested_by'] == userId)
            .map(_view)
            .toList()
          ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
    return out;
  }

  List<Json> listMyApprovals() =>
      _reqs.where(_canDecide).map((r) => {..._view(r), 'company_name': companyName}).toList()
        ..sort((a, b) => '${a['submitted_at']}'.compareTo('${b['submitted_at']}'));

  int get pendingApprovals => _reqs.where(_canDecide).length;

  int get myOpenRequisitions => _reqs
      .where(
        (r) => r['requested_by'] == userId && const ['draft', 'returned', 'pending_approval'].contains(r['status']),
      )
      .length;

  int get openPurchaseOrders => _pos
      .where(
        (p) =>
            const ['issued', 'acknowledged'].contains(p['status']) &&
            const ['pending', 'confirmed', 'delivering'].contains(p['order_status']),
      )
      .length;

  // ---------------- 草稿 ----------------

  String create(String shopId, String shopName, {String? title, String? neededBy, String? note}) {
    if (!roles().any(const {'requester', 'admin'}.contains)) throw const AppError('NOT_ALLOWED');
    final id = _id('preq');
    final r = <String, dynamic>{
      'id': id,
      'pr_no': 'PR$_yymm-9${_seq.toString().padLeft(4, '0')}',
      'company_id': companyId,
      'title': title == null || title.trim().isEmpty ? null : title.trim(),
      'status': 'draft',
      'source': 'manual',
      'shop_id': shopId,
      'shop_name': shopName,
      'requested_by': userId,
      'requester_name': userName,
      'needed_by': neededBy,
      'note': note == null || note.trim().isEmpty ? null : note.trim(),
      'total_sen': 0,
      'goods_total_sen': 0,
      'shipping_total_sen': 0,
      'current_step': null,
      'submitted_at': null,
      'created_at': _now,
      'lines': <Json>[],
      'approvals': <Json>[],
      'events': <Json>[],
      'insights': null,
      'ai_summary': null,
    };
    _event(r, 'create', null, 'draft');
    _reqs.add(r);
    return id;
  }

  Json _editable(String id) {
    final r = _req(id);
    if (!(r['requested_by'] == userId || _isAdmin)) throw const AppError('NOT_ALLOWED');
    if (r['status'] != 'draft' && r['status'] != 'returned') {
      throw AppError('INVALID_REQUISITION_STATE', detail: '${r['status']}');
    }
    return r;
  }

  Json _catalogLine(int no, String productId, int qty, [Json? extra]) {
    final o = _offer(productId);
    if (o == null) throw AppError('PRODUCT_NOT_FOUND', detail: productId);
    if (o['price_visible'] != true) throw const AppError('WHOLESALER_LOCKED');
    return {
      'id': _id('line'),
      'line_no': no,
      'kind': 'catalog',
      'product_id': productId,
      'wholesaler_id': o['wholesaler_id'],
      'wholesaler_name': o['wholesaler_name'],
      'catalog_item_id': o['catalog_item_id'],
      'category_id': o['category_id'],
      'description': o['product_name'],
      'unit': o['unit'],
      'pack_qty': o['pack_qty'],
      'qty': qty,
      'unit_price_sen': o['price_sen'],
      'line_total_sen': asInt(o['price_sen']) * qty,
      'min_order_qty': o['min_order_qty'],
      'cost_center': extra?['cost_center'],
      'note': extra?['note'],
      'status': 'open',
      'purchase_order_id': null,
      'po_no': null,
    };
  }

  Json saveLines(String id, List<Json> lines, {Json? header}) {
    final r = _editable(id);
    if (header != null) {
      String? t(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v'.trim();
      if (header.containsKey('title')) r['title'] = t(header['title']);
      if (header.containsKey('needed_by')) r['needed_by'] = header['needed_by'];
      if (header.containsKey('note')) r['note'] = t(header['note']);
    }
    final out = <Json>[];
    for (final (i, l) in lines.indexed) {
      final qty = asInt(l['qty']);
      if (qty < 1 || qty > 100000) throw const AppError('INVALID_VALUE', detail: 'qty');
      if (l['kind'] == 'catalog') {
        if (out.any((x) => x['product_id'] == l['product_id'])) {
          throw const AppError('INVALID_VALUE', detail: 'duplicate_product');
        }
        out.add(_catalogLine(i + 1, '${l['product_id']}', qty, l));
      } else {
        final desc = '${l['description'] ?? ''}'.trim();
        if (desc.isEmpty) throw const AppError('INVALID_VALUE', detail: 'description');
        final price = asIntOrNull(l['unit_price_sen']);
        out.add({
          'id': _id('line'),
          'line_no': i + 1,
          'kind': 'free_text',
          'description': desc,
          'unit': l['unit'] ?? 'piece',
          'pack_qty': l['pack_qty'] ?? 1,
          'qty': qty,
          'unit_price_sen': price,
          'line_total_sen': price == null ? null : price * qty,
          'category_id': l['category_id'],
          'cost_center': l['cost_center'],
          'note': l['note'],
          'status': 'open',
        });
      }
    }
    r['lines'] = out;
    return _view(r);
  }

  /// 「加入申请单」：加进这个分店我最近的草稿，没有就新建
  String addTo(String shopId, String shopName, String productId, int qty) {
    if (qty < 1) throw const AppError('INVALID_VALUE', detail: 'qty');
    final drafts = _reqs.where((r) => r['shop_id'] == shopId && r['requested_by'] == userId && r['status'] == 'draft');
    final r = drafts.isEmpty ? _req(create(shopId, shopName)) : drafts.last;
    final lines = _lines(r);
    final same = lines.where((l) => l['product_id'] == productId);
    if (same.isNotEmpty) {
      same.first['qty'] = asInt(same.first['qty']) + qty;
      same.first['line_total_sen'] = asInt(same.first['unit_price_sen']) * asInt(same.first['qty']);
      r['lines'] = lines;
    } else {
      r['lines'] = [...lines, _catalogLine(lines.length + 1, productId, qty)];
    }
    return '${r['id']}';
  }

  // ---------------- 送出、审批 ----------------

  Json submit(String id, int? expectedTotalSen) {
    final r = _editable(id);
    final q = _quote(r);
    if (asInt(q['line_count']) == 0) throw const AppError('REQUISITION_EMPTY');
    if (q['can_submit'] != true) throw AppError('REQUISITION_HAS_PROBLEMS', detail: jsonEncode(q));
    if (expectedTotalSen != null && expectedTotalSen != asInt(q['total_sen'])) {
      throw AppError('PRICE_CHANGED', detail: jsonEncode(q));
    }
    final from = '${r['status']}';
    final total = asInt(q['total_sen']);
    r
      ..['quote'] = q
      ..['total_sen'] = total
      ..['goods_total_sen'] = q['goods_total_sen']
      ..['shipping_total_sen'] = q['shipping_total_sen']
      ..['submitted_at'] = _now
      ..['ai_summary'] = null;
    for (final l in _lines(r)) {
      final o = _offer(asStringOrNull(l['product_id']));
      if (o != null) {
        l['unit_price_sen'] = o['price_sen'];
        l['line_total_sen'] = asInt(o['price_sen']) * asInt(l['qty']);
      }
    }
    // 选规则：只看金额（示范没有预算、分类、分店的条件）
    Json? rule;
    for (final x in [...rules]..sort((a, b) => asInt(a['priority']).compareTo(asInt(b['priority'])))) {
      final min = asIntOrNull(x['min_total_sen']), max = asIntOrNull(x['max_total_sen']);
      if (x['is_active'] == false || x['over_budget_only'] == true) continue;
      if (asStringList(x['shop_ids']).isNotEmpty && !asStringList(x['shop_ids']).contains(r['shop_id'])) continue;
      if (asStringList(x['category_ids']).isNotEmpty) continue;
      if ((min == null || total >= min) && (max == null || total <= max)) {
        rule = x;
        break;
      }
    }
    final auto = rule?['auto_approve'] == true;
    final steps = rule == null || auto
        ? [
            {'approver_role': 'approver'},
          ]
        : asJsonList(rule['steps']);
    r['rule'] = rule == null ? null : {'id': rule['id'], 'name': rule['name']};
    r['insights'] = {
      'version': 1,
      'computed_at': _now,
      'rule': {'id': rule?['id'], 'name': rule?['name'], 'steps': steps.length, 'auto_approve': auto},
      'flags': <Json>[],
      'budget': null,
      'best_deal': <Json>[],
    };
    if (auto) {
      r['approvals'] = [
        {'step_no': 1, 'decision': 'approved', 'decided_at': _now, 'comment': 'AUTO_APPROVED', 'is_auto': true},
      ];
      r['current_step'] = 1;
      _event(r, 'submit', from, 'approved', 'AUTO_APPROVED');
      _approved(r);
    } else {
      r['approvals'] = [
        for (final (i, s) in steps.indexed)
          {
            'step_no': i + 1,
            'approver_user_id': s['approver_user_id'],
            'approver_name': s['approver_name'],
            'approver_role': s['approver_role'],
            'decision': 'pending',
            'is_auto': false,
          },
      ];
      r['status'] = 'pending_approval';
      r['current_step'] = 1;
      _event(r, 'submit', from, 'pending_approval');
    }
    return {
      'id': r['id'],
      'pr_no': r['pr_no'],
      'status': r['status'],
      'steps': _approvals(r).length,
      'insights': r['insights'],
    };
  }

  void _approved(Json r) {
    r
      ..['status'] = 'approved'
      ..['approved_total_sen'] = r['total_sen']
      ..['approved_at'] = _now;
    if (r['source'] == 'rfq_award') {
      // 中标申请单：批准后照报价直接下单（示范不另外建采购单，只把状态走完）
      for (final l in _lines(r)) {
        l['status'] = 'ordered';
      }
      r['status'] = 'ordered';
      _event(r, 'status', 'approved', 'ordered', null, true);
      onAwardDecided?.call(r);
      return;
    }
    if (autoIssuePo) _issue(r, system: true);
  }

  /// 询价的中标申请单有结果了（批准 / 不批 / 退回 / 取消）：示范的询价资料跟着变（[DemoRfqStore] 设这个）
  void Function(Json requisition)? onAwardDecided;

  /// 把一张申请单（get_requisition 的样子）放进这份资料：示范里换一个角色来看时，把刚才加的中标申请单带过去
  void adoptForTest(Json requisition) {
    _reqs.removeWhere((r) => r['id'] == requisition['id']);
    _reqs.insert(0, _copy(requisition)..remove('actions'));
  }

  /// 询价选了中标：加一张中标申请单（source = rfq_award，行是报价的价钱），等审批。回传这张单（列表的一行）
  Json addAwardRequisition({
    required String rfqId,
    required String title,
    required String shopId,
    required String shopName,
    required List<Json> lines,
    required int shippingSen,
    String? note,
  }) {
    final goods = lines.fold<int>(0, (s, l) => s + asInt(l['unit_price_sen']) * asInt(l['qty']));
    final id = _id('awrd');
    final r = <String, dynamic>{
      'id': id,
      'pr_no': 'PR$_yymm-${(900 + _seq).toString().padLeft(5, '0')}',
      'company_id': companyId,
      'company_name': companyName,
      'title': title,
      'note': note,
      'status': 'pending_approval',
      'source': 'rfq_award',
      'rfq_id': rfqId,
      'shop_id': shopId,
      'shop_name': shopName,
      'requested_by': userId,
      'requester_name': userName,
      'needed_by': null,
      'goods_total_sen': goods,
      'shipping_total_sen': shippingSen,
      'total_sen': goods + shippingSen,
      'current_step': 1,
      'lines': [
        for (final (i, l) in lines.indexed)
          {
            'id': _id('awln'),
            'line_no': i + 1,
            'kind': 'quoted',
            'status': 'open',
            'pack_qty': 1,
            ...l,
            'line_total_sen': asInt(l['unit_price_sen']) * asInt(l['qty']),
          },
      ],
      'approvals': [
        {'step_no': 1, 'approver_role': 'approver', 'decision': 'pending', 'is_auto': false, 'is_current': true},
      ],
      'insights': {'version': 1, 'flags': <Json>[], 'best_deal': <Json>[], 'computed_at': _now},
      'quote': {
        'catalog': {'groups': <Json>[], 'shop_id': shopId, 'can_place': false, 'total_sen': 0},
        'goods_total_sen': goods,
        'quoted_total_sen': goods,
        'estimate_total_sen': 0,
        'shipping_total_sen': shippingSen,
        'total_sen': goods + shippingSen,
        'line_count': lines.length,
        'free_text_count': 0,
        'unpriced_count': 0,
        'can_submit': true,
      },
      'events': <Json>[],
      'purchase_orders': <Json>[],
      'created_at': _now,
      'submitted_at': _now,
    };
    _event(r, 'submit', 'draft', 'pending_approval');
    _reqs.insert(0, r);
    return _copy(r);
  }

  Json _decidable(String id, int stepNo) {
    final r = _req(id);
    if (r['status'] != 'pending_approval' || r['current_step'] != stepNo) {
      throw const AppError('STEP_ALREADY_DECIDED');
    }
    if (r['requested_by'] == userId) throw const AppError('CANNOT_APPROVE_OWN');
    if (!_canDecide(r)) throw const AppError('NOT_ALLOWED');
    return r;
  }

  void _decide(Json r, int stepNo, String decision, String? comment) {
    for (final a in _approvals(r)) {
      if (a['step_no'] == stepNo) {
        a
          ..['decision'] = decision
          ..['decided_by'] = userId
          ..['decided_by_name'] = userName
          ..['decided_at'] = _now
          ..['comment'] = comment == null || comment.trim().isEmpty ? null : comment.trim();
      } else if (decision == 'rejected' && a['decision'] == 'pending') {
        a['decision'] = 'skipped';
      }
    }
  }

  Json approve(String id, int stepNo, String? comment) {
    final r = _decidable(id, stepNo);
    final all = _approvals(r);
    _decide(r, stepNo, 'approved', comment);
    r['approvals'] = all;
    if (all.any((a) => asInt(a['step_no']) > stepNo)) {
      r['current_step'] = stepNo + 1;
      _event(r, 'approve', 'pending_approval', 'pending_approval', comment ?? 'STEP $stepNo');
    } else {
      _event(r, 'approve', 'pending_approval', 'approved', comment);
      _approved(r);
    }
    return _view(r);
  }

  Json returnForChanges(String id, int stepNo, String reason) {
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    final r = _decidable(id, stepNo);
    r
      ..['approvals'] = <Json>[]
      ..['status'] = 'returned'
      ..['current_step'] = null;
    _event(r, 'return', 'pending_approval', 'returned', reason);
    if (r['source'] == 'rfq_award') {
      // 中标申请单没东西可以改：退回 = 作废
      r['status'] = 'cancelled';
      _event(r, 'cancel', 'returned', 'cancelled', 'AWARD_RETURNED', true);
      onAwardDecided?.call(r);
    }
    return _view(r);
  }

  Json reject(String id, int stepNo, String reason) {
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    final r = _decidable(id, stepNo);
    final all = _approvals(r);
    _decide(r, stepNo, 'rejected', reason);
    r
      ..['approvals'] = all
      ..['status'] = 'rejected';
    _event(r, 'reject', 'pending_approval', 'rejected', reason);
    if (r['source'] == 'rfq_award') onAwardDecided?.call(r);
    return _view(r);
  }

  Json cancel(String id, String? reason) {
    final r = _req(id);
    if (_view(r)['actions']['can_cancel'] != true) {
      throw AppError('INVALID_REQUISITION_STATE', detail: '${r['status']}');
    }
    final from = '${r['status']}';
    for (final l in _lines(r)) {
      if (l['status'] != 'ordered') l['status'] = 'cancelled';
    }
    r['status'] = 'cancelled';
    _event(r, 'cancel', from, 'cancelled', reason);
    if (r['source'] == 'rfq_award') onAwardDecided?.call(r);
    return _view(r);
  }

  // ---------------- 采购单 ----------------

  Json _poRow(Json p) => {
    for (final k in const [
      'id',
      'po_no',
      'status',
      'company_id',
      'shop_id',
      'shop_name',
      'wholesaler_id',
      'wholesaler_name',
      'order_id',
      'order_no',
      'order_status',
      'requisition_id',
      'pr_no',
      'credit_days',
      'goods_total_sen',
      'shipping_fee_sen',
      'total_sen',
      'item_count',
      'expected_delivery_date',
      'issued_at',
      'accepted_value_sen',
      'invoiced_total_sen',
      'received_at',
      'supplier_delivered_at',
      'receipt_count',
    ])
      k: p[k],
  };

  /// 采购单的资料（就是存着的那一份）：收货、发票的示范（DemoReceivingStore）直接改这里
  List<Json> get purchaseOrderData => _pos;

  void _refreshStatus(Json r) {
    if (!const ['approved', 'partially_ordered', 'ordered'].contains(r['status'])) return;
    final lines = _lines(r);
    final open = lines.where((l) => l['status'] == 'open').length;
    final sourcing = lines.where((l) => l['status'] == 'sourcing').length;
    final ordered = lines.where((l) => l['status'] == 'ordered').length;
    r['status'] = open == 0 && sourcing == 0 && ordered > 0
        ? 'ordered'
        : ordered > 0 || sourcing > 0
        ? 'partially_ordered'
        : 'approved';
  }

  Json _issue(Json r, {bool system = false}) {
    final q = _quote({
      ...r,
      'lines': [
        for (final l in _lines(r))
          if (l['kind'] != 'catalog' || l['status'] == 'open') l,
      ],
    });
    final lines = _lines(r);
    final issued = <Json>[];
    final skipped = <Json>[];
    for (final g in asJsonList(asJson(q['catalog'])['groups'])) {
      final gl = asJsonList(g['lines']);
      if (gl.isEmpty) continue;
      final problem = gl.map((l) => l['problem']).firstWhere((p) => p != null, orElse: () => g['problem']);
      if (problem != null) {
        skipped.add({'wholesaler_id': g['wholesaler_id'], 'wholesaler_name': g['wholesaler_name'], 'reason': problem});
        continue;
      }
      final n = _pos.length + 1;
      final id = _id('pord');
      final po = <String, dynamic>{
        'id': id,
        'po_no': 'PO$_yymm-9${n.toString().padLeft(4, '0')}',
        'status': 'issued',
        'company_id': companyId,
        'company_name': companyName,
        'shop_id': r['shop_id'],
        'shop_name': r['shop_name'],
        'shop': r['shop'],
        'wholesaler_id': g['wholesaler_id'],
        'wholesaler_name': g['wholesaler_name'],
        'order_id': _id('ordr'),
        'order_no': 'JHB$_yymm-9${n.toString().padLeft(4, '0')}',
        'order_status': 'pending',
        'requisition_id': r['id'],
        'pr_no': r['pr_no'],
        'credit_days': 0,
        'goods_total_sen': g['goods_subtotal_sen'],
        'shipping_fee_sen': g['shipping_fee_sen'],
        'total_sen': asInt(g['goods_subtotal_sen']) + asInt(g['shipping_fee_sen']),
        'item_count': gl.length,
        'expected_delivery_date': null,
        'issued_at': _now,
        'issued_by_name': system ? null : userName,
        'note': r['note'],
        'lines': [
          for (final l in gl)
            {
              'id': _id('item'),
              'product_id': l['product_id'],
              'name': l['product_name'],
              'unit': l['unit'],
              'pack_qty': l['pack_qty'],
              'unit_price_sen': l['unit_price_sen'],
              'qty': l['qty'],
              'line_total_sen': l['line_total_sen'],
              'is_out_of_stock': false,
              'accepted_qty': 0,
              'rejected_qty': 0,
              'invoiced_qty': 0,
            },
        ],
        'events': [
          {'from_status': null, 'to_status': 'pending', 'channel': system ? 'system' : 'app', 'created_at': _now},
        ],
      };
      _pos.add(po);
      issued.add(po);
      for (final l in lines) {
        if (l['kind'] == 'catalog' && l['status'] == 'open' && l['wholesaler_id'] == g['wholesaler_id']) {
          l
            ..['status'] = 'ordered'
            ..['purchase_order_id'] = id
            ..['po_no'] = po['po_no'];
        }
      }
    }
    for (final l in lines) {
      if (l['kind'] == 'free_text' && l['status'] == 'open') l['status'] = 'sourcing';
    }
    r['lines'] = lines;
    final from = '${r['status']}';
    _refreshStatus(r);
    if (issued.isNotEmpty) {
      _event(r, 'issue_po', from, '${r['status']}', issued.map((p) => p['po_no']).join(', '), system);
    }
    return {
      'requisition_id': r['id'],
      'status': r['status'],
      'blocked': null,
      'purchase_orders': [for (final p in issued) _poRow(p)],
      'skipped': skipped,
    };
  }

  Json issue(String id) {
    if (!_isAdmin) throw const AppError('NOT_ALLOWED');
    final r = _req(id);
    if (r['status'] != 'approved' && r['status'] != 'partially_ordered') {
      throw AppError('INVALID_REQUISITION_STATE', detail: '${r['status']}');
    }
    return _copy(_issue(r));
  }

  Json _poView(Json p) => _copy({
    ...p,
    'actions': {
      'can_cancel':
          _isAdmin &&
          const ['issued', 'acknowledged'].contains(p['status']) &&
          const ['pending', 'confirmed'].contains(p['order_status']),
    },
  });

  Json getPurchaseOrder(String id) => _poView(_po(id));

  List<Json> listPurchaseOrders({Set<String> statuses = const {}, String? shopId}) =>
      _pos
          .where((p) => statuses.isEmpty || statuses.contains(p['status']))
          .where((p) => shopId == null || p['shop_id'] == shopId)
          .map(_poRow)
          .map(_copy)
          .toList()
        ..sort((a, b) => '${b['issued_at']}'.compareTo('${a['issued_at']}'));

  Json cancelPurchaseOrder(String id, String? reason) {
    if (!_isAdmin) throw const AppError('NOT_ALLOWED');
    final p = _po(id);
    if (_poView(p)['actions']['can_cancel'] != true) throw AppError('INVALID_PO_STATE', detail: '${p['status']}');
    final from = p['order_status'];
    p
      ..['status'] = 'cancelled'
      ..['order_status'] = 'cancelled'
      ..['closed_at'] = _now
      ..['close_reason'] = reason == null || reason.trim().isEmpty ? 'CANCELLED' : reason.trim()
      ..['events'] = [
        ...asJsonList(p['events']),
        {'from_status': from, 'to_status': 'cancelled', 'channel': 'app', 'note': reason, 'created_at': _now},
      ];
    for (final r in _reqs.where((r) => r['id'] == p['requisition_id'])) {
      for (final l in _lines(r)) {
        if (l['purchase_order_id'] == id) {
          l
            // 询价中标的行（价钱是报价）不能重新发：取消；一般的行回到 open 可以再发
            ..['status'] = l['kind'] == 'quoted' ? 'cancelled' : 'open'
            ..['purchase_order_id'] = null
            ..['po_no'] = null;
        }
      }
      _refreshStatus(r);
    }
    return _poView(p);
  }

  // ---------------- AI 说明 ----------------

  /// 样本里已经有说明的直接回（当作快取）；没有警告 → none；其他：示范模式没有接 AI
  Json brief(String id) {
    final r = _req(id);
    final ai = asJsonOrNull(r['ai_summary']);
    if (ai != null) return {'status': 'ready', 'summary': ai, 'cached': true};
    if (asJsonList(asJson(r['insights'])['flags']).isEmpty) return {'status': 'none', 'summary': null};
    throw const AppError('AI_NOT_CONFIGURED');
  }
}
