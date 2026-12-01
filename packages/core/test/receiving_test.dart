// 第八步第 3 期：收货单、发票和对账、赊账、月结单、付款（本机数据库真实返回的 JSON：apps/procure_web/tool/export_fixtures.sh）、
// 送出去的请求、示范模式共用的那一份规则（DemoReceivingStore）
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';
import 'package:test/test.dart';
import 'package:wholesale_core/demo.dart';
import 'package:wholesale_core/wholesale_core.dart';

Object? fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

final anchor = DateTime.utc(2026, 12, 1, 22, 56, 18);

List<PurchaseOrder> pos() => asJsonList(fixture('procure_purchase_order_details')).map(PurchaseOrder.fromJson).toList();

PurchaseOrder poWhere(PoStatus s) => pos().firstWhere((p) => p.summary.status == s);

/// roles 空 = 批发商那一边（样本里的批发商 A）
DemoReceivingStore store({
  Set<String> roles = const {'admin', 'approver', 'finance', 'requester'},
  bool seller = false,
}) {
  final me = asJson(asJson(fixture('procure_my_context'))['profile']);
  final ctx = asJson(fixture('procure_context'));
  final company = asJson(ctx['company']);
  final reqs = DemoRequisitionStore(
    details: asJsonList(fixture('procure_requisition_details')),
    purchaseOrders: asJsonList(fixture('procure_purchase_order_details')),
    offers: asJsonList(fixture('procure_offers')),
    rules: asJsonList(asJson(fixture('procure_rules'))['rules']),
    now: clockFrom(anchor),
    userId: '${me['id']}',
    userName: '${me['full_name']}',
    roles: () => roles,
    companyId: '${company['id']}',
    companyName: '${company['name']}',
  );
  return DemoReceivingStore(
    requisitions: reqs,
    invoices: asJsonList(fixture('procure_invoice_details')),
    statements: asJsonList(fixture('procure_statement_details')),
    terms: asJsonList(fixture('procure_credit_terms')),
    payments: asJsonList(fixture('procure_payments')),
    now: clockFrom(anchor),
    userName: '${me['full_name']}',
    roles: () => roles,
    sellerWholesalerId: seller ? poWhere(PoStatus.partiallyReceived).summary.wholesalerId : null,
  );
}

void main() {
  test('采购单：收货的数字、收货单、发票、能做什么', () {
    final part = poWhere(PoStatus.partiallyReceived);
    expect((part.summary.creditDays, part.summary.acceptedValueSen, part.summary.receiptCount), (30, 30000, 1));
    expect(part.summary.isReceivable, isTrue);
    expect((part.canReceive, part.canCloseShort, part.canClose, part.canVoidReceipt), (true, true, false, true));
    final cups = part.lines.firstWhere((l) => l.rejectedQty > 0);
    expect((cups.qty, cups.acceptedQty, cups.rejectedQty, cups.remainingQty, cups.invoicedQty), (4, 3, 1, 0, 4));
    final lids = part.lines.firstWhere((l) => l.rejectedQty == 0);
    expect((lids.qty, lids.acceptedQty, lids.remainingQty), (3, 1, 2));
    final g = part.receipts.single;
    expect(g.grnNo, startsWith('GR'));
    expect((g.receivedByName, g.isAuto, g.isVoid, g.deliveryOrderNo), ('Aisyah', false, false, 'DO-20877'));
    expect((g.acceptedQty, g.rejectedQty), (4, 1));
    expect(g.lines.firstWhere((l) => l.rejectedQty > 0).rejectReason, RejectReason.damaged);
    expect(part.invoices.single.status, SupplierInvoiceStatus.exception);
    final closed = poWhere(PoStatus.closed);
    expect((closed.closeReason, closed.summary.receivedAt != null, closed.canReceive), ('INVOICED', true, false));
    final ctx = CompanyContext.fromJson(asJson(fixture('procure_context')));
    expect((ctx.toReceive, ctx.invoicesToReview, ctx.statementsDue, ctx.paymentsDisputed), (2, 2, 1, 0));
  });

  test('发票：列表、对账的每一行、能做什么', () {
    final list = asJsonList(fixture('procure_invoices')).map(SupplierInvoiceSummary.fromJson).toList();
    expect(list.map((v) => (v.invoiceNo, v.status)), [
      ('KP-10702', SupplierInvoiceStatus.exception),
      ('SP/2612/0457', SupplierInvoiceStatus.matched),
      ('KP-10611', SupplierInvoiceStatus.approved),
    ]);
    expect(list.first.exceptionCount, 1);
    expect((list.first.creditDays, list.first.dueDate!.difference(list.first.invoiceDate!).inDays), (30, 30));
    final ex = SupplierInvoice.fromJson(asJsonList(fixture('procure_invoice_details')).first);
    expect(ex.matchResult, 'exception');
    final l = ex.lines.single;
    expect(
      (l.result, l.qty, l.orderedQty, l.acceptedQty, l.unitPriceSen, l.poUnitPriceSen),
      (MatchResult.qtyVariance, 4, 4, 3, 8800, 8500),
    );
    expect((ex.canApprove, ex.canDispute, ex.canEdit, ex.canVoid), (true, true, false, false));
    expect(l.toJson(), {
      'order_item_id': l.orderItemId,
      'description': l.description,
      'qty': 4,
      'unit_price_sen': 8800,
    });
    expect(supplierInvoiceStatusCode(SupplierInvoiceStatus.voided), 'void');
    expect(supplierInvoiceStatusFrom('void'), SupplierInvoiceStatus.voided);
  });

  test('赊账条件、月结单、付款、批发商首页', () {
    final terms = asJsonList(fixture('procure_credit_terms')).map(CreditTerms.fromJson).toList();
    final a = terms.firstWhere((t) => t.status == TermsStatus.approved);
    expect(
      (a.creditDays, a.creditLimitSen, a.pendingCreditDays, a.pendingCreditLimitSen, a.hasPending),
      (30, 2000000, 45, 3000000, true),
    );
    expect(a.exposureSen, greaterThan(0));
    final c = terms.firstWhere((t) => t.status == TermsStatus.requested);
    expect((c.creditDays, c.creditLimitSen, c.pendingCreditDays), (0, null, 14));
    final st = SupplierStatement.fromJson(asJsonList(fixture('procure_statement_details')).single);
    expect(st.summary.statementNo, startsWith('ST'));
    expect(
      (st.summary.invoiceCount, st.summary.totalSen, st.summary.dueSen, st.summary.isSettled),
      (1, 26000, 26000, false),
    );
    expect((st.lines.single.invoiceNo, st.lines.single.dueSen, st.canRecordPayment), ('KP-10611', 26000, true));
    final pay = asJsonList(fixture('procure_payments')).map(SupplierPayment.fromJson).single;
    expect(
      (pay.amountSen, pay.status, pay.reference, pay.recordedByName),
      (20000, PaymentRecordStatus.recorded, 'IBG 2612-0188', 'Rajesh Kumar'),
    );
    expect(st.payments.single.id, pay.id);
    final home = SellerProcurementHome.fromJson(asJson(fixture('procure_seller_home')));
    expect(
      (home.toInvoice.length, home.statements.length, home.paymentsToConfirm.length, home.creditRequests.length),
      (1, 1, 1, 1),
    );
    expect((home.rfqs, home.rfqCounters), (3, 1));
    expect(
      (home.toInvoice.single.uninvoicedSen, home.invoiceIssues, home.isEmpty, home.todoCount),
      // 第 4 期：要做的事多了 3 张等报价 / 出价 / 回还价的询价
      (4500, 1, false, 7),
    );
    expect(home.toInvoice.single.companyName, 'Grand Hotel Johor Bahru');
    expect(SellerProcurementHome.empty.isEmpty, isTrue);
  });

  test('AI 读的文件：送货单的预填、发票草稿', () {
    final d = ProcurementDocument.fromJson({
      'id': 'd1',
      'kind': 'delivery_order',
      'status': 'review',
      'draft': {
        'do_no': 'DO-55',
        'lines': [
          {'order_item_id': 'i1', 'qty': 5, 'doc_qty': 99},
        ],
        'unmatched': [
          {'description': 'x', 'qty': 1},
        ],
      },
    });
    expect(
      (d.kind, d.status, d.isDone, d.deliveryOrderNo, d.unmatchedCount),
      (ProcDocKind.deliveryOrder, ProcDocStatus.review, true, 'DO-55', 1),
    );
    expect((d.lines.single.qty, d.lines.single.docQty), (5, 99));
    final v = ProcurementDocument.fromJson({
      'id': 'd2',
      'kind': 'invoice',
      'status': 'failed',
      'error_message': 'AI_REFUSED',
      'result_ref': null,
      'draft': null,
    });
    expect((v.kind, v.status, v.errorCode), (ProcDocKind.invoice, ProcDocStatus.failed, 'AI_REFUSED'));
    expect(v.lines, isEmpty);
    expect(procDocKindCode(ProcDocKind.deliveryOrder), 'delivery_order');
    expect(
      const NewReceiptLine(
        orderItemId: 'i1',
        receivedQty: 3,
        rejectedQty: 1,
        rejectReason: RejectReason.wrongItem,
      ).toJson(),
      {'order_item_id': 'i1', 'received_qty': 3, 'rejected_qty': 1, 'reject_reason': 'wrong_item'},
    );
  });

  test('送出去的参数', () async {
    final sent = <(String, Object?)>[];
    final api = WholesaleApi(
      SupabaseClient(
        'http://sb.test',
        'test-key',
        httpClient: MockClient((req) async {
          sent.add((req.url.path, req.body.isEmpty ? null : jsonDecode(req.body)));
          final fn = req.url.pathSegments.last;
          final Object? body = switch (fn) {
            'post_goods_receipt' || 'close_po_short' => asJsonList(fixture('procure_purchase_order_details')).first,
            'list_supplier_invoices' => fixture('procure_invoices'),
            'save_supplier_invoice' || 'create_invoice_from_po' => 'inv-1',
            'record_supplier_payment' => asJsonList(fixture('procure_payments')).first,
            'respond_credit_terms' || 'request_credit_terms' => asJsonList(fixture('procure_credit_terms')).first,
            _ => asJsonList(fixture('procure_invoice_details')).first,
          };
          return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'}, request: req);
        }),
      ),
    );
    await api.postGoodsReceipt(
      'po-1',
      const [NewReceiptLine(orderItemId: 'i1', receivedQty: 2)],
      deliveryOrderNo: ' DO-1 ',
      note: ' ',
    );
    expect(sent.last.$1, '/rest/v1/rpc/post_goods_receipt');
    expect(sent.last.$2, {
      'p_po_id': 'po-1',
      'p_lines': [
        {'order_item_id': 'i1', 'received_qty': 2, 'rejected_qty': 0},
      ],
      'p_delivery_order_no': 'DO-1',
      'p_photo_paths': <String>[],
      'p_note': null,
    });
    await api.closePoShort('po-1', '不要了');
    expect(sent.last.$2, {'p_po_id': 'po-1', 'p_reason': '不要了'});
    expect(await api.listSupplierInvoices(wholesalerId: 'w-1', statuses: {SupplierInvoiceStatus.voided}), hasLength(3));
    expect(sent.last.$2, {
      'p_company_id': null,
      'p_wholesaler_id': 'w-1',
      'p_statuses': ['void'],
      'p_limit': 50,
      'p_after': null,
    });
    expect(
      await api.saveSupplierInvoice(
        poId: 'po-1',
        invoiceNo: ' A-1 ',
        invoiceDate: DateTime(2026, 12, 3),
        shippingSen: 500,
        lines: const [
          SupplierInvoiceLine(
            lineNo: 1,
            orderItemId: 'i1',
            description: 'cup',
            qty: 2,
            unitPriceSen: 8500,
            lineTotalSen: 0,
          ),
        ],
      ),
      'inv-1',
    );
    expect(sent.last.$2, {
      'p_invoice_id': null,
      'p_po_id': 'po-1',
      'p_header': {'invoice_no': 'A-1', 'invoice_date': '2026-12-03', 'shipping_sen': 500},
      'p_lines': [
        {'order_item_id': 'i1', 'description': 'cup', 'qty': 2, 'unit_price_sen': 8500},
      ],
    });
    await api.approveSupplierInvoice('inv-1', note: ' ok ');
    expect(sent.last.$1, '/rest/v1/rpc/approve_supplier_invoice');
    expect(sent.last.$2, {'p_invoice_id': 'inv-1', 'p_note': 'ok'});
    await api.respondCreditTerms('co-1', 'w-1', approve: true, creditDays: 45);
    expect(sent.last.$2, {
      'p_company_id': 'co-1',
      'p_wholesaler_id': 'w-1',
      'p_approve': true,
      'p_credit_days': 45,
      'p_credit_limit_sen': null,
    });
    await api.recordSupplierPayment('co-1', 'w-1', amountSen: 20000, paidOn: DateTime(2026, 12, 5), reference: 'IBG 1');
    expect(sent.last.$2, {
      'p_company_id': 'co-1',
      'p_wholesaler_id': 'w-1',
      'p_amount_sen': 20000,
      'p_paid_on': '2026-12-05',
      'p_reference': 'IBG 1',
      'p_statement_id': null,
    });
  });

  group('示范模式的收货、发票、付款（DemoReceivingStore：规则照数据库函数简单做一份）', () {
    test('收货：部分收、拒收要原因、不能超过订的；收完 → received，订单已送达', () {
      final s = store(roles: {'requester'});
      final po = poWhere(PoStatus.partiallyReceived);
      final lids = po.lines.firstWhere((l) => l.remainingQty > 0);
      expect(
        () => s.postGoodsReceipt(po.summary.id, [
          {'order_item_id': lids.id, 'received_qty': 3},
        ]),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'OVER_RECEIPT')),
      );
      expect(
        () => s.postGoodsReceipt(po.summary.id, [
          {'order_item_id': lids.id, 'received_qty': 1, 'rejected_qty': 1},
        ]),
        throwsA(isA<AppError>().having((e) => e.detail, 'detail', 'reject_reason')),
      );
      final one = PurchaseOrder.fromJson(
        s.postGoodsReceipt(po.summary.id, [
          {'order_item_id': lids.id, 'received_qty': 1, 'rejected_qty': 1, 'reject_reason': 'quality'},
        ]),
      );
      expect(
        (one.summary.status, one.receipts.length, one.summary.acceptedValueSen),
        (PoStatus.partiallyReceived, 2, 30000),
      );
      final done = PurchaseOrder.fromJson(
        s.postGoodsReceipt(po.summary.id, [
          {'order_item_id': lids.id, 'received_qty': 1},
        ], deliveryOrderNo: 'DO-9'),
      );
      expect(
        (done.summary.status, done.summary.orderStatus, done.summary.acceptedValueSen, done.canReceive),
        (PoStatus.received, OrderStatus.delivered, 34500, false),
      );
      expect(done.receipts.last.deliveryOrderNo, 'DO-9');
      expect(s.toReceive, 1);
      // finance 不收货
      final fin = store(roles: {'finance'});
      expect(
        () => fin.postGoodsReceipt(po.summary.id, [
          {'order_item_id': lids.id, 'received_qty': 1},
        ]),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
    });

    test('「剩下的不要了」只有 admin；作废收货单要原因', () {
      final po = poWhere(PoStatus.partiallyReceived);
      expect(
        () => store(roles: {'requester'}).closePoShort(po.summary.id, '不要了'),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
      final s = store();
      expect(
        () => s.closePoShort(po.summary.id, ' '),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INVALID_NOTE')),
      );
      final closed = PurchaseOrder.fromJson(s.closePoShort(po.summary.id, '批发商没货'));
      expect((closed.summary.status, closed.shortCloseReason), (PoStatus.received, '批发商没货'));
      final s2 = store();
      final v = PurchaseOrder.fromJson(s2.voidGoodsReceipt(po.receipts.single.id, '数错了'));
      expect(
        (v.summary.status, v.receipts.single.isVoid, v.summary.acceptedValueSen),
        (PoStatus.acknowledged, true, 0),
      );
    });

    test('批发商：用收货数量开发票 → 送出 → 对得上；公司 finance 批准', () {
      final seller = store(seller: true);
      final home = SellerProcurementHome.fromJson(seller.sellerHome());
      expect((home.toInvoice.single.uninvoicedSen, home.creditRequests.single.pendingCreditDays), (4500, 45));
      final poId = home.toInvoice.single.po.id;
      final id = seller.createInvoiceFromPo(poId);
      var v = SupplierInvoice.fromJson(seller.getSupplierInvoice(id));
      expect(
        (v.summary.status, v.summary.totalSen, v.lines.single.qty, v.canSubmit),
        (SupplierInvoiceStatus.draft, 4500, 1, true),
      );
      expect(v.summary.invoiceNo, startsWith('INV-'));
      expect(
        () => seller.createInvoiceFromPo(poId),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOTHING_TO_INVOICE')),
      );
      expect(
        () => seller.saveSupplierInvoice(
          invoiceId: id,
          header: {'invoice_no': 'KP-10702'},
          lines: [v.lines.single.toJson()],
        ),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'DUPLICATE_INVOICE_NO')),
      );
      v = SupplierInvoice.fromJson(seller.submitSupplierInvoice(id));
      expect(
        (v.summary.status, v.matchResult, v.lines.single.result),
        (SupplierInvoiceStatus.matched, 'matched', MatchResult.matched),
      );
      expect(SellerProcurementHome.fromJson(seller.sellerHome()).toInvoice, isEmpty);
      // 批发商不能批；批发商只看到自己的发票
      expect(
        () => seller.approveSupplierInvoice(id, null),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
      expect(seller.listSupplierInvoices().every((x) => x['wholesaler_id'] == seller.sellerWholesalerId), isTrue);
    });

    test('对不上的发票：finance 要写原因才能批；有疑问 → disputed', () {
      final s = store(roles: {'finance'});
      final ex = SupplierInvoice.fromJson(asJsonList(fixture('procure_invoice_details')).first);
      expect(
        () => s.approveSupplierInvoice(ex.summary.id, ' '),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INVALID_NOTE')),
      );
      expect(
        SupplierInvoice.fromJson(s.disputeSupplierInvoice(ex.summary.id, '数量不对')).summary.status,
        SupplierInvoiceStatus.disputed,
      );
      final s2 = store(roles: {'finance'});
      final ok = SupplierInvoice.fromJson(s2.approveSupplierInvoice(ex.summary.id, '照发票付'));
      expect((ok.summary.status, ok.exceptionNote, ok.canApprove), (SupplierInvoiceStatus.approved, '照发票付', false));
      expect(s2.invoicesToReview, 1);
      expect(
        () => store(roles: {'requester'}).approveSupplierInvoice(ex.summary.id, 'x'),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
    });

    test('付款：批发商确认才算，从最早到期的发票扣；付清 → settled', () {
      final seller = store(seller: true);
      final home = SellerProcurementHome.fromJson(seller.sellerHome());
      final pay = home.paymentsToConfirm.single;
      expect(
        () => seller.disputeSupplierPayment(pay.id, ''),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INVALID_NOTE')),
      );
      expect(
        SupplierPayment.fromJson(seller.disputeSupplierPayment(pay.id, '还没进账')).status,
        PaymentRecordStatus.disputed,
      );
      expect(seller.paymentsDisputed, 1);
      expect(SupplierPayment.fromJson(seller.confirmSupplierPayment(pay.id)).status, PaymentRecordStatus.confirmed);
      var st = SupplierStatement.fromJson(seller.getSupplierStatement(home.statements.single.id));
      expect(
        (st.summary.paidSen, st.summary.dueSen, st.summary.isSettled, st.lines.single.status),
        (20000, 6000, false, SupplierInvoiceStatus.approved),
      );
      // 公司再付剩下的（多付 RM10）
      final co = store(roles: {'finance'});
      expect(
        () => store(roles: {'admin'}).recordSupplierPayment(pay.wholesalerId, 100, '2026-12-02', null, null),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
      final p2 = SupplierPayment.fromJson(
        co.recordSupplierPayment(pay.wholesalerId, 27000, '2026-12-02', 'IBG 2', st.summary.id),
      );
      expect((p2.status, p2.statementNo), (PaymentRecordStatus.recorded, st.summary.statementNo));
      expect(co.listSupplierPayments(), hasLength(2));
    });

    test('赊账：公司申请、批发商同意 / 不同意、撤销', () {
      final seller = store(seller: true);
      final req = CreditTerms.fromJson(seller.listCreditTerms().single);
      expect((req.creditDays, req.pendingCreditDays), (30, 45));
      final no = CreditTerms.fromJson(seller.respondCreditTerms(req.companyId, false));
      expect((no.status, no.creditDays, no.hasPending), (TermsStatus.approved, 30, false), reason: '不同意新的：旧条件照用');
      final seller2 = store(seller: true);
      final yes = CreditTerms.fromJson(seller2.respondCreditTerms(req.companyId, true, limitSen: 2500000));
      expect((yes.status, yes.creditDays, yes.creditLimitSen), (TermsStatus.approved, 45, 2500000));
      final co = store(roles: {'finance'});
      expect(
        () => co.requestCreditTerms(req.wholesalerId, 10, null),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INVALID_DAYS')),
      );
      expect(CreditTerms.fromJson(co.requestCreditTerms(req.wholesalerId, 60, null)).pendingCreditDays, 60);
      expect(CreditTerms.fromJson(co.revokeCreditTerms(req.wholesalerId)).status, TermsStatus.revoked);
      expect(
        () => store(roles: {'requester'}).requestCreditTerms(req.wholesalerId, 30, null),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'NOT_ALLOWED')),
      );
    });
  });
}
