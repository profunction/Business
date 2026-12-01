import 'dart:convert';
import 'dart:typed_data';

import '../api.dart';
import '../clock.dart';
import '../json.dart';
import '../models/receiving.dart';
import '../models/requisitions.dart';
import 'requisition_demo.dart';

/// 示范模式用的收货、发票和对账、赊账、月结单、付款（手机 App 两边和公司采购网页的示范共用）。
/// 资料来自本机数据库导出的真实样本（procure_purchase_order_details、procure_invoice_details、procure_statement_details、
/// procure_credit_terms、procure_payments），按了按钮会跟着变：规则照数据库函数
/// （supabase/migrations/20261204000100_receiving_matching.sql）简单做一份，只放在记忆体里。
/// [sellerWholesalerId] 有给 = 批发商那一边在看（只看到自己那一家的）。
class DemoReceivingStore {
  DemoReceivingStore({
    required this.requisitions,
    required List<Json> invoices,
    required List<Json> statements,
    required List<Json> terms,
    required List<Json> payments,
    required this.now,
    required this.userName,
    required this.roles,
    this.sellerWholesalerId,
    this.priceToleranceBp = 0,
    this.qtyToleranceBp = 0,
  }) : _invoices = [for (final v in invoices) _copy(v)],
       _statements = [for (final v in statements) _copy(v)],
       _terms = [for (final v in terms) _copy(v)],
       _payments = [for (final v in payments) _copy(v)];

  /// 采购单在这里面（两个示范共用同一份）
  final DemoRequisitionStore requisitions;
  final Clock now;
  final String userName;
  final Set<String> Function() roles;
  final String? sellerWholesalerId;
  final int priceToleranceBp;
  final int qtyToleranceBp;

  final List<Json> _invoices;
  final List<Json> _statements;
  final List<Json> _terms;
  final List<Json> _payments;
  int _seq = 0;

  static Json _copy(Json j) => jsonDecode(jsonEncode(j)) as Json;

  bool get _seller => sellerWholesalerId != null;
  bool get _admin => !_seller && roles().contains('admin');
  bool get _finance => !_seller && (roles().contains('finance') || roles().contains('admin'));
  bool get _receiver => !_seller && roles().any(const {'admin', 'approver', 'requester'}.contains);

  String get _nowIso => now().toUtc().toIso8601String();

  /// 马来西亚时间的今天（YYYY-MM-DD）
  String get _today => now().toUtc().add(const Duration(hours: 8)).toIso8601String().substring(0, 10);

  String get _yymm => '${_today.substring(2, 4)}${_today.substring(5, 7)}';

  String _id(String kind) =>
      '00000000-0000-4000-e100-${kind.padRight(4, '0').substring(0, 4)}${(++_seq).toString().padLeft(8, '0')}';

  List<Json> get _pos => requisitions.purchaseOrderData;

  Json _po(String id) => _pos.firstWhere((p) => p['id'] == id, orElse: () => throw const AppError('PO_NOT_FOUND'));

  Json _invoice(String id) =>
      _invoices.firstWhere((v) => v['id'] == id, orElse: () => throw const AppError('INVOICE_NOT_FOUND'));

  List<Json> _list(Json j, String key) {
    final v = j[key];
    if (v is List<Json>) return v;
    final list = asJsonList(v);
    j[key] = list;
    return list;
  }

  bool _mine(Json j) => !_seller || j['wholesaler_id'] == sellerWholesalerId;

  static bool _sellerSide(Json v) => v['source'] != 'company_upload';

  // ---------------- 采购单：每一行的数量、状态、能做什么 ----------------

  /// 这张采购单某一行在发票里的数量：[all] = 没作废的都算（包括草稿）；不然只算已送出的；approved = 只算已批 / 已付
  int _invoicedQty(Json po, String itemId, {bool all = false, bool approved = false, String? except}) {
    var n = 0;
    for (final v in _invoices.where((v) => v['purchase_order_id'] == po['id'] && v['id'] != except)) {
      final st = v['status'];
      if (st == 'void') continue;
      if (approved ? !(st == 'approved' || st == 'paid') : (!all && st == 'draft')) continue;
      for (final l in asJsonList(v['lines'])) {
        if (l['order_item_id'] == itemId) n += asInt(l['qty']);
      }
    }
    return n;
  }

  void _refreshPo(Json po) {
    final lines = _list(po, 'lines');
    final receipts = asJsonList(po['receipts']).where((g) => g['status'] != 'void').toList();
    var value = 0;
    var done = true;
    var allApproved = true;
    for (final l in lines) {
      var acc = 0, rej = 0;
      for (final g in receipts) {
        for (final gl in asJsonList(g['lines'])) {
          if (gl['order_item_id'] == l['id']) {
            acc += asInt(gl['accepted_qty']);
            rej += asInt(gl['rejected_qty']);
          }
        }
      }
      final oos = l['is_out_of_stock'] == true;
      final remaining = oos ? 0 : asInt(l['qty']) - acc - rej;
      l
        ..['accepted_qty'] = acc
        ..['rejected_qty'] = rej
        ..['invoiced_qty'] = _invoicedQty(po, '${l['id']}')
        ..['remaining_qty'] = remaining < 0 ? 0 : remaining;
      value += acc * asInt(l['unit_price_sen']);
      if (!oos && remaining > 0) done = false;
      if (_invoicedQty(po, '${l['id']}', approved: true) < acc) allApproved = false;
    }
    var invoiced = 0;
    for (final v in _invoices.where((v) => v['purchase_order_id'] == po['id'])) {
      if (const ['matched', 'exception', 'approved', 'disputed', 'paid'].contains(v['status'])) {
        invoiced += asInt(v['total_sen']);
      }
    }
    po
      ..['accepted_value_sen'] = value
      ..['invoiced_total_sen'] = invoiced
      ..['receipt_count'] = receipts.length;
    final st = po['status'];
    if (st == 'cancelled' || st == 'closed' || st == 'issued') return;
    final received = po['short_closed_at'] != null || (lines.isNotEmpty && done);
    po['status'] = received ? 'received' : (receipts.isNotEmpty ? 'partially_received' : 'acknowledged');
    if (received) {
      po['received_at'] ??= _nowIso;
      if (po['order_status'] != 'delivered') {
        po
          ..['events'] = [
            ...asJsonList(po['events']),
            {'from_status': po['order_status'], 'to_status': 'delivered', 'channel': 'app', 'created_at': _nowIso},
          ]
          ..['order_status'] = 'delivered';
      }
      if (allApproved) {
        po
          ..['status'] = 'closed'
          ..['closed_at'] = _nowIso
          ..['close_reason'] ??= 'INVOICED';
      }
    } else {
      po['received_at'] = null;
    }
  }

  bool _receivable(Json po) =>
      const ['acknowledged', 'partially_received'].contains(po['status']) &&
      const ['confirmed', 'delivering', 'delivered'].contains(po['order_status']);

  bool _canInvoice(Json po) =>
      po['status'] != 'cancelled' &&
      asJsonList(po['lines']).any((l) => asInt(l['accepted_qty']) > _invoicedQty(po, '${l['id']}', all: true));

  Json _poView(Json po) {
    // 示范里新发的采购单还没有收货的数字：先算一次
    if (asJsonList(po['lines']).any((l) => l['remaining_qty'] == null)) _refreshPo(po);
    final out = requisitions.getPurchaseOrder('${po['id']}');
    final receivable = _receivable(po);
    out['invoices'] = [
      for (final v in _invoices.where((v) => v['purchase_order_id'] == po['id'] && v['status'] != 'void'))
        if (v['status'] != 'draft' || _sellerSide(v) == _seller) _copy(v)..remove('lines'),
    ];
    out['actions'] = {
      'can_cancel': !_seller && asJson(out['actions'])['can_cancel'] == true,
      'can_receive': _receiver && receivable,
      'can_close_short': _admin && receivable,
      'can_close': _finance && po['status'] == 'received',
      'can_void_receipt': _admin && const ['partially_received', 'received'].contains(po['status']),
      'can_invoice': _seller && _canInvoice(po),
    };
    return out;
  }

  Json getPurchaseOrder(String id) {
    final po = _po(id);
    if (!_mine(po)) throw const AppError('NOT_ALLOWED');
    return _poView(po);
  }

  /// 可以收货的采购单有几张（公司首页、App 的「收货」）
  int get toReceive => _pos.where(_receivable).length;

  // ---------------- 收货 ----------------

  Json postGoodsReceipt(String poId, List<Json> lines, {String? deliveryOrderNo, String? note}) {
    if (!_receiver) throw const AppError('NOT_ALLOWED');
    final po = _po(poId);
    if (!_receivable(po)) throw AppError('INVALID_PO_STATE', detail: '${po['status']}');
    final out = <Json>[];
    for (final x in lines) {
      final recv = asInt(x['received_qty']);
      final rej = asInt(x['rejected_qty']);
      final l = asJsonList(po['lines']).firstWhere(
        (l) => l['id'] == x['order_item_id'] && l['is_out_of_stock'] != true,
        orElse: () => throw const AppError('INVALID_VALUE', detail: 'order_item_id'),
      );
      if (rej > recv) throw const AppError('INVALID_VALUE', detail: 'rejected_qty');
      if (recv == 0) continue;
      if (asInt(l['accepted_qty']) + asInt(l['rejected_qty']) + recv > asInt(l['qty'])) {
        throw AppError('OVER_RECEIPT', detail: '${l['id']}');
      }
      if (rej > 0 && x['reject_reason'] == null) throw const AppError('INVALID_VALUE', detail: 'reject_reason');
      out.add({
        'order_item_id': l['id'],
        'name': l['name'],
        'received_qty': recv,
        'accepted_qty': recv - rej,
        'rejected_qty': rej,
        'reject_reason': rej > 0 ? x['reject_reason'] : null,
        'note': x['note'],
      });
    }
    if (out.isEmpty) throw const AppError('INVALID_VALUE', detail: 'lines');
    po['receipts'] = [
      ...asJsonList(po['receipts']),
      {
        'id': _id('grn'),
        'grn_no': 'GR$_yymm-${(900 + _seq).toString().padLeft(5, '0')}',
        'status': 'posted',
        'received_at': _nowIso,
        'received_by_name': userName,
        'is_auto': false,
        'delivery_order_no': deliveryOrderNo == null || deliveryOrderNo.trim().isEmpty ? null : deliveryOrderNo.trim(),
        'note': note == null || note.trim().isEmpty ? null : note.trim(),
        'photo_paths': <String>[],
        'lines': out,
      },
    ];
    _refreshPo(po);
    _rematch(po);
    return _poView(po);
  }

  Json voidGoodsReceipt(String grnId, String reason) {
    if (!_admin) throw const AppError('NOT_ALLOWED');
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    for (final po in _pos) {
      final receipts = _list(po, 'receipts');
      final g = receipts.where((g) => g['id'] == grnId).firstOrNull;
      if (g == null) continue;
      if (g['status'] != 'posted' || const ['closed', 'cancelled'].contains(po['status'])) {
        throw AppError('INVALID_PO_STATE', detail: '${po['status']}');
      }
      g['status'] = 'void';
      _refreshPo(po);
      final over = asJsonList(po['lines'])
          .any((l) => _invoicedQty(po, '${l['id']}', approved: true) > asInt(l['accepted_qty']));
      if (over) {
        g['status'] = 'posted';
        _refreshPo(po);
        throw const AppError('INVALID_PO_STATE', detail: 'invoiced');
      }
      g['void_reason'] = reason.trim();
      _rematch(po);
      return _poView(po);
    }
    throw const AppError('GRN_NOT_FOUND');
  }

  Json closePoShort(String poId, String reason) {
    if (!_admin) throw const AppError('NOT_ALLOWED');
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    final po = _po(poId);
    if (!_receivable(po)) throw AppError('INVALID_PO_STATE', detail: '${po['status']}');
    po
      ..['short_closed_at'] = _nowIso
      ..['short_close_reason'] = reason.trim();
    _refreshPo(po);
    return _poView(po);
  }

  Json closePurchaseOrder(String poId, String reason) {
    if (!_finance) throw const AppError('NOT_ALLOWED');
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    final po = _po(poId);
    if (po['status'] != 'received') throw AppError('INVALID_PO_STATE', detail: '${po['status']}');
    po
      ..['status'] = 'closed'
      ..['closed_at'] = _nowIso
      ..['close_reason'] = reason.trim();
    return _poView(po);
  }

  // ---------------- 发票、对账 ----------------

  bool _canEdit(Json v) => _sellerSide(v) ? _seller : _finance;

  bool _canView(Json v) => _mine(v) && (v['status'] != 'draft' || _sellerSide(v) == _seller);

  Json _invoiceView(Json v) => _copy({
    ...v,
    'line_count': asJsonList(v['lines']).length,
    'exception_count': asJsonList(v['lines']).where((l) => l['result'] != null && l['result'] != 'matched').length,
    'match_result': asJson(v['match'])['result'],
    'actions': {
      'can_edit': v['status'] == 'draft' && _canEdit(v),
      'can_submit': v['status'] == 'draft' && _canEdit(v),
      'can_approve': _finance && const ['matched', 'exception'].contains(v['status']),
      'can_dispute': _finance && const ['matched', 'exception'].contains(v['status']),
      'can_void': const ['draft', 'submitted', 'matched', 'exception', 'disputed'].contains(v['status']) && _canEdit(v),
    },
  });

  Json getSupplierInvoice(String id) {
    final v = _invoice(id);
    if (!_canView(v)) throw const AppError('NOT_ALLOWED');
    return _invoiceView(v);
  }

  List<Json> listSupplierInvoices({Set<String> statuses = const {}}) =>
      _invoices
          .where(_canView)
          .where((v) => statuses.isEmpty || statuses.contains(v['status']))
          .map((v) => _invoiceView(v)..remove('lines'))
          .toList()
        ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));

  /// 对账（照 _match_invoice）
  void _match(Json v) {
    final po = _po('${v['purchase_order_id']}');
    final rows = <Json>[];
    var all = true;
    final seen = <String, int>{};
    for (final l in _list(v, 'lines')) {
      final item = asJsonList(po['lines']).where((p) => p['id'] == l['order_item_id']).firstOrNull;
      final itemId = '${l['order_item_id']}';
      final other = item == null ? 0 : _invoicedQty(po, itemId, except: '${v['id']}') + (seen[itemId] ?? 0);
      final qty = asInt(l['qty']);
      seen[itemId] = (seen[itemId] ?? 0) + qty;
      final accepted = asInt(item?['accepted_qty']);
      final poPrice = asInt(item?['unit_price_sen']);
      final result = item == null || item['is_out_of_stock'] == true
          ? 'not_ordered'
          : accepted == 0
          ? 'not_received'
          : (other + qty) * 10000 > accepted * (10000 + qtyToleranceBp)
          ? 'qty_variance'
          : asInt(l['unit_price_sen']) * 10000 > poPrice * (10000 + priceToleranceBp)
          ? 'price_variance'
          : 'matched';
      l['result'] = result;
      all = all && result == 'matched';
      rows.add({
        'line_no': l['line_no'],
        'order_item_id': item?['id'],
        'description': l['description'],
        'result': result,
        'ordered_qty': item?['qty'],
        'accepted_qty': item == null ? null : accepted,
        'rejected_qty': item?['rejected_qty'],
        'invoiced_qty': qty,
        'other_invoiced_qty': other,
        'po_unit_price_sen': item == null ? null : poPrice,
        'unit_price_sen': l['unit_price_sen'],
        'line_total_sen': l['line_total_sen'],
      });
    }
    var otherShipping = 0;
    for (final x in _invoices.where((x) => x['purchase_order_id'] == po['id'] && x['id'] != v['id'])) {
      if (x['status'] != 'void' && x['status'] != 'draft') otherShipping += asInt(x['shipping_sen']);
    }
    final left = asInt(po['shipping_fee_sen']) - otherShipping;
    final allowed = left < 0 ? 0 : left;
    final over = asInt(v['shipping_sen']) - allowed;
    final ok = all && rows.isNotEmpty && over <= 0;
    v['match'] = {
      'version': 1,
      'result': ok ? 'matched' : 'exception',
      'lines': rows,
      'shipping': {
        'po_shipping_sen': po['shipping_fee_sen'],
        'other_invoiced_sen': otherShipping,
        'allowed_sen': allowed,
        'invoiced_sen': v['shipping_sen'],
        'over_sen': over < 0 ? 0 : over,
      },
    };
    if (const ['submitted', 'matched', 'exception'].contains(v['status'])) v['status'] = ok ? 'matched' : 'exception';
  }

  void _rematch(Json po) {
    for (final v in _invoices.where((v) => v['purchase_order_id'] == po['id'])) {
      if (const ['matched', 'exception'].contains(v['status'])) _match(v);
    }
    _refreshPo(po);
  }

  void _totals(Json v) {
    var goods = 0;
    var no = 0;
    for (final l in _list(v, 'lines')) {
      l
        ..['line_no'] = ++no
        ..['line_total_sen'] = asInt(l['qty']) * asInt(l['unit_price_sen']);
      goods += asInt(l['line_total_sen']);
    }
    v
      ..['goods_sen'] = goods
      ..['total_sen'] = goods + asInt(v['shipping_sen']) + asInt(v['tax_sen']);
  }

  String _addDays(String date, int days) =>
      DateTime.parse('${date}T00:00:00Z').add(Duration(days: days)).toIso8601String().substring(0, 10);

  Json _newInvoice(Json po, String source) => {
    'id': _id('inv'),
    'invoice_no': null,
    'status': 'draft',
    'source': source,
    'company_id': po['company_id'],
    'company_name': po['company_name'],
    'wholesaler_id': po['wholesaler_id'],
    'wholesaler_name': po['wholesaler_name'],
    'purchase_order_id': po['id'],
    'po_no': po['po_no'],
    'shop_name': po['shop_name'],
    'invoice_date': _today,
    'due_date': _addDays(_today, asInt(po['credit_days'])),
    'credit_days': po['credit_days'],
    'goods_sen': 0,
    'shipping_sen': 0,
    'tax_sen': 0,
    'total_sen': 0,
    'paid_sen': 0,
    'lines': <Json>[],
    'created_at': _nowIso,
  };

  /// 「用收货数量开发票」
  String createInvoiceFromPo(String poId) {
    final po = _po(poId);
    if (!_seller || !_mine(po)) throw const AppError('NOT_ALLOWED');
    if (!_canInvoice(po)) throw const AppError('NOTHING_TO_INVOICE');
    var usedShipping = 0;
    var count = 0;
    for (final x in _invoices.where((x) => x['purchase_order_id'] == poId && x['status'] != 'void')) {
      usedShipping += asInt(x['shipping_sen']);
      count++;
    }
    final shipping = asInt(po['shipping_fee_sen']) - usedShipping;
    final v = _newInvoice(po, 'from_grn')
      ..['invoice_no'] = 'INV-${'${po['po_no']}'.substring(2)}${count > 0 ? '-${count + 1}' : ''}'
      ..['shipping_sen'] = shipping < 0 ? 0 : shipping
      ..['lines'] = [
        for (final l in asJsonList(po['lines']))
          if (asInt(l['accepted_qty']) > _invoicedQty(po, '${l['id']}', all: true))
            {
              'order_item_id': l['id'],
              'description': l['name'],
              'qty': asInt(l['accepted_qty']) - _invoicedQty(po, '${l['id']}', all: true),
              'unit_price_sen': l['unit_price_sen'],
            },
      ];
    _totals(v);
    _invoices.add(v);
    return '${v['id']}';
  }

  String saveSupplierInvoice({String? invoiceId, String? poId, required Json header, required List<Json> lines}) {
    final Json v;
    if (invoiceId != null) {
      v = _invoice(invoiceId);
      if (!_canEdit(v)) throw const AppError('NOT_ALLOWED');
      if (v['status'] != 'draft') throw AppError('INVALID_SUPPLIER_INVOICE_STATE', detail: '${v['status']}');
    } else {
      final po = _po(poId ?? '');
      v = _newInvoice(po, _seller ? 'seller_app' : 'company_upload');
      _invoices.add(v);
    }
    final no = asStringOrNull(header['invoice_no']);
    if (no != null && _invoices.any((x) => x['id'] != v['id'] && x['invoice_no'] == no && x['status'] != 'void')) {
      throw AppError('DUPLICATE_INVOICE_NO', detail: no);
    }
    if (header.containsKey('invoice_no')) v['invoice_no'] = no;
    if (header['invoice_date'] != null) {
      v
        ..['invoice_date'] = header['invoice_date']
        ..['due_date'] = _addDays('${header['invoice_date']}', asInt(v['credit_days']));
    }
    if (header['shipping_sen'] != null) v['shipping_sen'] = asInt(header['shipping_sen']);
    if (header['tax_sen'] != null) v['tax_sen'] = asInt(header['tax_sen']);
    v['lines'] = [
      for (final l in lines)
        {
          'order_item_id': l['order_item_id'],
          'description': l['description'],
          'qty': asInt(l['qty']),
          'unit_price_sen': asInt(l['unit_price_sen']),
        },
    ];
    _totals(v);
    return '${v['id']}';
  }

  Json submitSupplierInvoice(String id) {
    final v = _invoice(id);
    if (!_canEdit(v)) throw const AppError('NOT_ALLOWED');
    if (v['status'] != 'draft') throw AppError('INVALID_SUPPLIER_INVOICE_STATE', detail: '${v['status']}');
    if (asStringOrNull(v['invoice_no']) == null) throw const AppError('INVALID_VALUE', detail: 'invoice_no');
    if (asJsonList(v['lines']).isEmpty) throw const AppError('INVALID_VALUE', detail: 'lines');
    v
      ..['status'] = 'submitted'
      ..['submitted_at'] = _nowIso;
    _match(v);
    _refreshPo(_po('${v['purchase_order_id']}'));
    return _invoiceView(v);
  }

  Json approveSupplierInvoice(String id, String? note) {
    final v = _invoice(id);
    if (!roles().contains('finance') || _seller) throw const AppError('NOT_ALLOWED');
    if (!const ['matched', 'exception'].contains(v['status'])) {
      throw AppError('INVALID_SUPPLIER_INVOICE_STATE', detail: '${v['status']}');
    }
    if (v['status'] == 'exception' && (note == null || note.trim().isEmpty)) throw const AppError('INVALID_NOTE');
    v
      ..['status'] = 'approved'
      ..['approved_by_name'] = userName
      ..['approved_at'] = _nowIso
      ..['exception_note'] = note == null || note.trim().isEmpty ? null : note.trim();
    _refreshPo(_po('${v['purchase_order_id']}'));
    return _invoiceView(v);
  }

  Json disputeSupplierInvoice(String id, String reason) {
    final v = _invoice(id);
    if (!roles().contains('finance') || _seller) throw const AppError('NOT_ALLOWED');
    if (!const ['matched', 'exception'].contains(v['status'])) {
      throw AppError('INVALID_SUPPLIER_INVOICE_STATE', detail: '${v['status']}');
    }
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    v
      ..['status'] = 'disputed'
      ..['dispute_reason'] = reason.trim();
    _refreshPo(_po('${v['purchase_order_id']}'));
    return _invoiceView(v);
  }

  Json voidSupplierInvoice(String id, String? reason) {
    final v = _invoice(id);
    if (!_canEdit(v)) throw const AppError('NOT_ALLOWED');
    if (!const ['draft', 'submitted', 'matched', 'exception', 'disputed'].contains(v['status'])) {
      throw AppError('INVALID_SUPPLIER_INVOICE_STATE', detail: '${v['status']}');
    }
    if (v['status'] != 'draft' && (reason == null || reason.trim().isEmpty)) throw const AppError('INVALID_NOTE');
    v
      ..['status'] = 'void'
      ..['void_reason'] = reason?.trim();
    _rematch(_po('${v['purchase_order_id']}'));
    return _invoiceView(v);
  }

  // ---------------- 赊账条件 ----------------

  List<Json> listCreditTerms() => [
    for (final t in _terms)
      if (_mine(t) && (!_seller || t['status'] != null)) _copy(t),
  ];

  Json _term(String wholesalerId) => _terms.firstWhere(
    (t) => t['wholesaler_id'] == wholesalerId,
    orElse: () => throw const AppError('TERMS_NOT_FOUND'),
  );

  Json requestCreditTerms(String wholesalerId, int days, int? limitSen) {
    if (!_finance) throw const AppError('NOT_ALLOWED');
    if (!const [7, 14, 30, 45, 60].contains(days)) throw const AppError('INVALID_DAYS');
    if (limitSen != null && limitSen <= 0) throw const AppError('INVALID_AMOUNT');
    final t = _term(wholesalerId);
    t
      ..['status'] = t['status'] == 'approved' ? 'approved' : 'requested'
      ..['pending_credit_days'] = days
      ..['pending_credit_limit_sen'] = limitSen
      ..['has_pending'] = true
      ..['requested_by_name'] = userName
      ..['requested_at'] = _nowIso;
    return _copy(t);
  }

  Json respondCreditTerms(String companyId, bool approve, {int? days, int? limitSen}) {
    if (!_seller) throw const AppError('NOT_ALLOWED');
    final t = _terms.where((t) => t['company_id'] == companyId && t['wholesaler_id'] == sellerWholesalerId).firstOrNull;
    if (t == null || t['pending_credit_days'] == null) throw const AppError('TERMS_NOT_FOUND');
    if (approve) {
      t
        ..['status'] = 'approved'
        ..['credit_days'] = days ?? t['pending_credit_days']
        ..['credit_limit_sen'] = limitSen ?? t['pending_credit_limit_sen'];
    } else if (t['status'] != 'approved') {
      t['status'] = 'declined';
    }
    t
      ..['pending_credit_days'] = null
      ..['pending_credit_limit_sen'] = null
      ..['has_pending'] = false
      ..['decided_at'] = _nowIso;
    return _copy(t);
  }

  Json revokeCreditTerms(String wholesalerId) {
    if (!_finance && !_seller) throw const AppError('NOT_ALLOWED');
    final t = _term(wholesalerId);
    if (t['status'] == null) throw const AppError('TERMS_NOT_FOUND');
    t
      ..['status'] = 'revoked'
      ..['credit_days'] = 0
      ..['credit_limit_sen'] = null
      ..['pending_credit_days'] = null
      ..['pending_credit_limit_sen'] = null
      ..['has_pending'] = false;
    return _copy(t);
  }

  // ---------------- 月结单、付款 ----------------

  void _refreshStatements() {
    for (final st in _statements) {
      var total = 0, paid = 0;
      for (final l in _list(st, 'lines')) {
        final v = _invoices.where((v) => v['id'] == l['invoice_id']).firstOrNull;
        if (v != null) {
          l
            ..['paid_sen'] = v['paid_sen']
            ..['due_sen'] = asInt(v['total_sen']) - asInt(v['paid_sen'])
            ..['status'] = v['status'];
        }
        total += asInt(l['total_sen']);
        paid += asInt(l['paid_sen']);
      }
      st
        ..['total_sen'] = total
        ..['paid_sen'] = paid
        ..['due_sen'] = total - paid
        ..['status'] = total - paid <= 0 ? 'settled' : 'issued';
    }
  }

  Json _statementView(Json st) => _copy({
    ...st,
    'payments': [
      for (final p in _payments.reversed)
        if (p['wholesaler_id'] == st['wholesaler_id'] && (p['statement_id'] == st['id'] || p['statement_id'] == null))
          p,
    ],
    'actions': {'can_record_payment': !_seller && roles().contains('finance') && st['status'] == 'issued'},
  });

  List<Json> listSupplierStatements() => [
    for (final st in _statements)
      if (_mine(st))
        _copy(st)
          ..remove('lines')
          ..remove('payments'),
  ];

  Json getSupplierStatement(String id) {
    final st = _statements.firstWhere((s) => s['id'] == id, orElse: () => throw const AppError('STATEMENT_NOT_FOUND'));
    if (!_mine(st)) throw const AppError('NOT_ALLOWED');
    return _statementView(st);
  }

  List<Json> listSupplierPayments() => [
    for (final p in _payments.reversed)
      if (_mine(p)) _copy(p),
  ];

  Json recordSupplierPayment(
    String wholesalerId,
    int amountSen,
    String paidOn,
    String? reference,
    String? statementId,
  ) {
    if (_seller || !roles().contains('finance')) throw const AppError('NOT_ALLOWED');
    if (amountSen <= 0) throw const AppError('INVALID_AMOUNT');
    final st = _statements.where((s) => s['id'] == statementId).firstOrNull;
    final t = _terms.where((t) => t['wholesaler_id'] == wholesalerId).firstOrNull;
    final p = <String, dynamic>{
      'id': _id('pay'),
      'company_id': st?['company_id'] ?? t?['company_id'],
      'company_name': st?['company_name'] ?? t?['company_name'] ?? '',
      'wholesaler_id': wholesalerId,
      'wholesaler_name': st?['wholesaler_name'] ?? t?['wholesaler_name'] ?? '',
      'statement_id': statementId,
      'statement_no': st?['statement_no'],
      'amount_sen': amountSen,
      'paid_on': paidOn,
      'reference': reference == null || reference.trim().isEmpty ? null : reference.trim(),
      'recorded_by_name': userName,
      'status': 'recorded',
      'unallocated_sen': 0,
      'created_at': _nowIso,
    };
    _payments.add(p);
    return _copy(p);
  }

  Json _payment(String id) {
    final p = _payments.firstWhere(
      (p) => p['id'] == id,
      orElse: () => throw const AppError('SUPPLIER_PAYMENT_NOT_FOUND'),
    );
    if (!_seller || !_mine(p)) throw const AppError('NOT_ALLOWED');
    return p;
  }

  /// 确认收到：从最早到期的已批发票开始扣
  Json confirmSupplierPayment(String id) {
    final p = _payment(id);
    if (p['status'] == 'confirmed') return _copy(p);
    var left = asInt(p['amount_sen']);
    final open = _invoices.where((v) => v['wholesaler_id'] == p['wholesaler_id'] && v['status'] == 'approved').toList()
      ..sort((a, b) => '${a['due_date']}${a['invoice_no']}'.compareTo('${b['due_date']}${b['invoice_no']}'));
    for (final v in open) {
      if (left <= 0) break;
      final due = asInt(v['total_sen']) - asInt(v['paid_sen']);
      final take = left < due ? left : due;
      v['paid_sen'] = asInt(v['paid_sen']) + take;
      if (asInt(v['paid_sen']) >= asInt(v['total_sen'])) v['status'] = 'paid';
      left -= take;
    }
    p
      ..['status'] = 'confirmed'
      ..['confirmed_at'] = _nowIso
      ..['disputed_at'] = null
      ..['dispute_reason'] = null
      ..['unallocated_sen'] = left;
    _refreshStatements();
    return _copy(p);
  }

  Json disputeSupplierPayment(String id, String reason) {
    final p = _payment(id);
    if (p['status'] == 'confirmed') throw const AppError('INVALID_VALUE', detail: 'confirmed');
    if (reason.trim().isEmpty) throw const AppError('INVALID_NOTE');
    p
      ..['status'] = 'disputed'
      ..['disputed_at'] = _nowIso
      ..['dispute_reason'] = reason.trim();
    return _copy(p);
  }

  // ---------------- 首页的数字 ----------------

  int get invoicesToReview => _invoices.where((v) => const ['matched', 'exception'].contains(v['status'])).length;

  int get statementsDue => _statements.where((s) => s['status'] == 'issued').length;

  int get paymentsDisputed => _payments.where((p) => p['status'] == 'disputed').length;

  /// 批发商的「公司采购」首页（照 get_seller_procurement_home）
  Json sellerHome() {
    final mine = _pos.where(_mine).toList();
    for (final po in mine) {
      _refreshPo(po);
    }
    final toInvoice = [
      for (final po in mine)
        if (const ['partially_received', 'received', 'closed'].contains(po['status']) && _canInvoice(po))
          {
            ...requisitions.getPurchaseOrder('${po['id']}'),
            'uninvoiced_sen': asJsonList(po['lines']).fold<int>(0, (a, l) {
              final n = asInt(l['accepted_qty']) - _invoicedQty(po, '${l['id']}', all: true);
              return n > 0 ? a + n * asInt(l['unit_price_sen']) : a;
            }),
          },
    ];
    final statements = [
      for (final s in listSupplierStatements())
        if (s['status'] == 'issued') s,
    ];
    final payments = [
      for (final p in listSupplierPayments())
        if (p['status'] == 'recorded') p,
    ];
    final credit = [
      for (final t in listCreditTerms())
        if (t['pending_credit_days'] != null) t,
    ];
    final invoices = _invoices.where(_mine);
    return {
      'to_invoice': toInvoice,
      'statements': statements,
      'payments_to_confirm': payments,
      'credit_requests': credit,
      'counts': {
        'to_invoice': toInvoice.length,
        'invoice_drafts': invoices.where((v) => v['status'] == 'draft' && _sellerSide(v)).length,
        'invoice_issues': invoices.where((v) => const ['exception', 'disputed'].contains(v['status'])).length,
        'statements': statements.length,
        'payments_to_confirm': payments.length,
        'credit_requests': credit.length,
      },
    };
  }

  /// 示范的「拍送货单」：没有真的 AI，照还没到的数量预填（画面上会写明是示范）
  Json demoDeliveryOrderDraft(String poId) => {
    'id': _id('doc'),
    'kind': 'delivery_order',
    'status': 'review',
    'draft': {
      'do_no': 'DO-${(1000 + _seq).toString()}',
      'lines': [
        for (final l in asJsonList(_po(poId)['lines']))
          if (asInt(l['remaining_qty']) > 0)
            {'order_item_id': l['id'], 'qty': l['remaining_qty'], 'doc_qty': l['remaining_qty']},
      ],
      'unmatched': <Json>[],
    },
  };
}

/// 示范模式的服务器调用（收货、发票、赊账、月结单、付款）：全部交给 [DemoReceivingStore]。
/// 手机 App 的示范（公司员工、批发商）和公司采购网页的示范都混进这个。
mixin DemoReceivingApi on WholesaleApi {
  /// 没有样本（例如示范里新注册的公司）= null：列表都是空的
  DemoReceivingStore? get receivingStore;

  /// 各个示范自己的「等一下再回」（记下叫过什么、模拟网络）
  Future<T> demoRun<T>(String name, T Function() run);

  DemoReceivingStore get _r => receivingStore ?? (throw const AppError('NOT_FOUND'));

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<PurchaseOrder> postGoodsReceipt(
    String poId,
    List<NewReceiptLine> lines, {
    String? deliveryOrderNo,
    List<String> photoPaths = const [],
    String? note,
  }) => demoRun(
    'postGoodsReceipt',
    () => PurchaseOrder.fromJson(
      _r.postGoodsReceipt(poId, [for (final l in lines) l.toJson()], deliveryOrderNo: deliveryOrderNo, note: note),
    ),
  );

  @override
  Future<PurchaseOrder> voidGoodsReceipt(String grnId, String reason) =>
      demoRun('voidGoodsReceipt', () => PurchaseOrder.fromJson(_r.voidGoodsReceipt(grnId, reason)));

  @override
  Future<PurchaseOrder> closePoShort(String poId, String reason) =>
      demoRun('closePoShort', () => PurchaseOrder.fromJson(_r.closePoShort(poId, reason)));

  @override
  Future<PurchaseOrder> closePurchaseOrder(String poId, String reason) =>
      demoRun('closePurchaseOrder', () => PurchaseOrder.fromJson(_r.closePurchaseOrder(poId, reason)));

  @override
  Future<List<SupplierInvoiceSummary>> listSupplierInvoices({
    String? companyId,
    String? wholesalerId,
    Set<SupplierInvoiceStatus> statuses = const {},
    int limit = 50,
    String? after,
  }) => demoRun(
    'listSupplierInvoices',
    () => [
      for (final v
          in receivingStore?.listSupplierInvoices(statuses: statuses.map(supplierInvoiceStatusCode).toSet()) ??
              const <Json>[])
        SupplierInvoiceSummary.fromJson(v),
    ],
  );

  @override
  Future<SupplierInvoice> getSupplierInvoice(String invoiceId) =>
      demoRun('getSupplierInvoice', () => SupplierInvoice.fromJson(_r.getSupplierInvoice(invoiceId)));

  @override
  Future<String> createInvoiceFromPo(String poId) => demoRun('createInvoiceFromPo', () => _r.createInvoiceFromPo(poId));

  @override
  Future<String> saveSupplierInvoice({
    String? invoiceId,
    String? poId,
    String? invoiceNo,
    DateTime? invoiceDate,
    int? shippingSen,
    int? taxSen,
    String? filePath,
    required List<SupplierInvoiceLine> lines,
  }) => demoRun(
    'saveSupplierInvoice',
    () => _r.saveSupplierInvoice(
      invoiceId: invoiceId,
      poId: poId,
      header: {
        'invoice_no': invoiceNo == null || invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
        'invoice_date': invoiceDate == null ? null : _day(invoiceDate),
        'shipping_sen': shippingSen,
        'tax_sen': taxSen,
      },
      lines: [for (final l in lines) l.toJson()],
    ),
  );

  @override
  Future<SupplierInvoice> submitSupplierInvoice(String invoiceId) =>
      demoRun('submitSupplierInvoice', () => SupplierInvoice.fromJson(_r.submitSupplierInvoice(invoiceId)));

  @override
  Future<SupplierInvoice> approveSupplierInvoice(String invoiceId, {String? note}) =>
      demoRun('approveSupplierInvoice', () => SupplierInvoice.fromJson(_r.approveSupplierInvoice(invoiceId, note)));

  @override
  Future<SupplierInvoice> disputeSupplierInvoice(String invoiceId, String reason) =>
      demoRun('disputeSupplierInvoice', () => SupplierInvoice.fromJson(_r.disputeSupplierInvoice(invoiceId, reason)));

  @override
  Future<SupplierInvoice> voidSupplierInvoice(String invoiceId, {String? reason}) =>
      demoRun('voidSupplierInvoice', () => SupplierInvoice.fromJson(_r.voidSupplierInvoice(invoiceId, reason)));

  @override
  Future<List<CreditTerms>> listCreditTerms({String? companyId, String? wholesalerId}) => demoRun(
    'listCreditTerms',
    () => [for (final t in receivingStore?.listCreditTerms() ?? const <Json>[]) CreditTerms.fromJson(t)],
  );

  @override
  Future<CreditTerms> requestCreditTerms(
    String companyId,
    String wholesalerId, {
    required int creditDays,
    int? creditLimitSen,
  }) => demoRun(
    'requestCreditTerms',
    () => CreditTerms.fromJson(_r.requestCreditTerms(wholesalerId, creditDays, creditLimitSen)),
  );

  @override
  Future<CreditTerms> respondCreditTerms(
    String companyId,
    String wholesalerId, {
    required bool approve,
    int? creditDays,
    int? creditLimitSen,
  }) => demoRun(
    'respondCreditTerms $approve',
    () => CreditTerms.fromJson(_r.respondCreditTerms(companyId, approve, days: creditDays, limitSen: creditLimitSen)),
  );

  @override
  Future<CreditTerms> revokeCreditTerms(String companyId, String wholesalerId) =>
      demoRun('revokeCreditTerms', () => CreditTerms.fromJson(_r.revokeCreditTerms(wholesalerId)));

  @override
  Future<List<SupplierStatementSummary>> listSupplierStatements({String? companyId, String? wholesalerId}) => demoRun(
    'listSupplierStatements',
    () => [
      for (final s in receivingStore?.listSupplierStatements() ?? const <Json>[]) SupplierStatementSummary.fromJson(s),
    ],
  );

  @override
  Future<SupplierStatement> getSupplierStatement(String statementId) =>
      demoRun('getSupplierStatement', () => SupplierStatement.fromJson(_r.getSupplierStatement(statementId)));

  @override
  Future<List<SupplierPayment>> listSupplierPayments({String? companyId, String? wholesalerId}) => demoRun(
    'listSupplierPayments',
    () => [for (final p in receivingStore?.listSupplierPayments() ?? const <Json>[]) SupplierPayment.fromJson(p)],
  );

  @override
  Future<SupplierPayment> recordSupplierPayment(
    String companyId,
    String wholesalerId, {
    required int amountSen,
    required DateTime paidOn,
    String? reference,
    String? statementId,
  }) => demoRun(
    'recordSupplierPayment',
    () => SupplierPayment.fromJson(
      _r.recordSupplierPayment(wholesalerId, amountSen, _day(paidOn), reference, statementId),
    ),
  );

  @override
  Future<SupplierPayment> confirmSupplierPayment(String paymentId) =>
      demoRun('confirmSupplierPayment', () => SupplierPayment.fromJson(_r.confirmSupplierPayment(paymentId)));

  @override
  Future<SupplierPayment> disputeSupplierPayment(String paymentId, String reason) =>
      demoRun('disputeSupplierPayment', () => SupplierPayment.fromJson(_r.disputeSupplierPayment(paymentId, reason)));

  @override
  Future<SellerProcurementHome> getSellerProcurementHome(String wholesalerId) => demoRun(
    'getSellerProcurementHome',
    () => receivingStore == null ? SellerProcurementHome.empty : SellerProcurementHome.fromJson(_r.sellerHome()),
  );

  /// 示范没有接 AI：送货单照还没到的数量预填；发票照收货数量开一张草稿（画面上会写明是示范）
  @override
  Future<ProcurementDocument> readProcurementDocument({
    required ProcDocKind kind,
    required String poId,
    required String ownerFolder,
    required Uint8List bytes,
    String? fileName,
  }) => demoRun(
    'readProcurementDocument ${procDocKindCode(kind)}',
    () => ProcurementDocument.fromJson(
      kind == ProcDocKind.deliveryOrder
          ? _r.demoDeliveryOrderDraft(poId)
          : {'id': 'demo-doc', 'kind': 'invoice', 'status': 'review', 'result_ref': _r.createInvoiceFromPo(poId)},
    ),
  );
}
