part of 'api.dart';

/// 读采购文件（发票、送货单、报价单）共用的那一段：[ReceivingApi] 做，[RfqApi] 也要用
abstract interface class _ProcDocRunner {
  Future<ProcurementDocument> _awaitProcurementDoc(String id);
}

/// 收货、发票和对账、赊账、月结单、付款的服务器调用（第八步第 3 期）。公司员工（手机 App、公司采购网页）和
/// 批发商（手机 App 的批发商端）都用，所以放在 [WholesaleApi] 上。
/// 函数在 supabase/migrations/20261204000100_receiving_matching.sql，里面再检查角色、分店权限、是不是那家批发商。
/// 平台不经手货款：付款只是记录。AI（parse-procurement-doc）只出草稿，一定要人按送出。
mixin ReceivingApi implements _ProcDocRunner {
  SupabaseClient get client;
  Future<T> _call<T>(Future<T> Function() run);
  Future<Json> _rpcJson(String fn, [Map<String, dynamic>? params]);
  Future<List<Json>> _rpcList(String fn, [Map<String, dynamic>? params]);

  static String? _d(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String? _s(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  // ---------------- 收货 ----------------

  /// 开收货单（可以分几次收；rejectedQty > 0 要有原因）。收的超过订的 → OVER_RECEIPT；批发商还没确认 → INVALID_PO_STATE
  Future<PurchaseOrder> postGoodsReceipt(
    String poId,
    List<NewReceiptLine> lines, {
    String? deliveryOrderNo,
    List<String> photoPaths = const [],
    String? note,
  }) async => PurchaseOrder.fromJson(
    await _rpcJson('post_goods_receipt', {
      'p_po_id': poId,
      'p_lines': [for (final l in lines) l.toJson()],
      'p_delivery_order_no': _s(deliveryOrderNo),
      'p_photo_paths': photoPaths,
      'p_note': _s(note),
    }),
  );

  /// admin 作废收货单（要写原因）。批过的发票用到它 → INVALID_PO_STATE（detail = invoiced）
  Future<PurchaseOrder> voidGoodsReceipt(String grnId, String reason) async =>
      PurchaseOrder.fromJson(await _rpcJson('void_goods_receipt', {'p_grn_id': grnId, 'p_reason': reason}));

  /// admin：「剩下的不要了」（要写原因）
  Future<PurchaseOrder> closePoShort(String poId, String reason) async =>
      PurchaseOrder.fromJson(await _rpcJson('close_po_short', {'p_po_id': poId, 'p_reason': reason}));

  /// admin / finance：已经收完的采购单手动关掉（要写原因）
  Future<PurchaseOrder> closePurchaseOrder(String poId, String reason) async =>
      PurchaseOrder.fromJson(await _rpcJson('close_purchase_order', {'p_po_id': poId, 'p_reason': reason}));

  // ---------------- 发票 ----------------

  /// 公司（admin / finance）给 companyId；批发商给 wholesalerId。新到旧
  Future<List<SupplierInvoiceSummary>> listSupplierInvoices({
    String? companyId,
    String? wholesalerId,
    Set<SupplierInvoiceStatus> statuses = const {},
    int limit = 50,
    String? after,
  }) async => (await _rpcList('list_supplier_invoices', {
    'p_company_id': companyId,
    'p_wholesaler_id': wholesalerId,
    'p_statuses': statuses.isEmpty ? null : statuses.map(supplierInvoiceStatusCode).toList(),
    'p_limit': limit,
    'p_after': after,
  })).map(SupplierInvoiceSummary.fromJson).toList();

  Future<SupplierInvoice> getSupplierInvoice(String invoiceId) async =>
      SupplierInvoice.fromJson(await _rpcJson('get_supplier_invoice', {'p_invoice_id': invoiceId}));

  /// 批发商：用已经收货、还没开发票的数量建发票草稿。没有可以开的 → NOTHING_TO_INVOICE。回传发票 id
  Future<String> createInvoiceFromPo(String poId) =>
      _call(() async => (await client.rpc<dynamic>('create_invoice_from_po', params: {'p_po_id': poId})) as String);

  /// 存草稿（invoiceId 空 = 新的，要给 poId）。号码重复 → DUPLICATE_INVOICE_NO。回传发票 id
  Future<String> saveSupplierInvoice({
    String? invoiceId,
    String? poId,
    String? invoiceNo,
    DateTime? invoiceDate,
    int? shippingSen,
    int? taxSen,
    String? filePath,
    required List<SupplierInvoiceLine> lines,
  }) => _call(
    () async => (await client.rpc<dynamic>(
      'save_supplier_invoice',
      params: {
        'p_invoice_id': invoiceId,
        'p_po_id': poId,
        'p_header': {
          'invoice_no': ?_s(invoiceNo),
          'invoice_date': ?_d(invoiceDate),
          'shipping_sen': ?shippingSen,
          'tax_sen': ?taxSen,
          'file_path': ?filePath,
        },
        'p_lines': [for (final l in lines) l.toJson()],
      },
    )) as String,
  );

  /// 送出 → 自动跟采购单、收货单对账（matched / exception）
  Future<SupplierInvoice> submitSupplierInvoice(String invoiceId) async =>
      SupplierInvoice.fromJson(await _rpcJson('submit_supplier_invoice', {'p_invoice_id': invoiceId}));

  /// finance 批准。对不上的（exception）一定要写原因 → INVALID_NOTE
  Future<SupplierInvoice> approveSupplierInvoice(String invoiceId, {String? note}) async => SupplierInvoice.fromJson(
    await _rpcJson('approve_supplier_invoice', {'p_invoice_id': invoiceId, 'p_note': _s(note)}),
  );

  /// finance 有疑问（要写原因）：批发商要作废重开
  Future<SupplierInvoice> disputeSupplierInvoice(String invoiceId, String reason) async => SupplierInvoice.fromJson(
    await _rpcJson('dispute_supplier_invoice', {'p_invoice_id': invoiceId, 'p_reason': reason}),
  );

  /// 建的那一方作废（还没批准的；送出过的要写原因）
  Future<SupplierInvoice> voidSupplierInvoice(String invoiceId, {String? reason}) async => SupplierInvoice.fromJson(
    await _rpcJson('void_supplier_invoice', {'p_invoice_id': invoiceId, 'p_reason': _s(reason)}),
  );

  // ---------------- 赊账条件 ----------------

  /// 公司（admin / finance）给 companyId；批发商给 wholesalerId
  Future<List<CreditTerms>> listCreditTerms({String? companyId, String? wholesalerId}) async => (await _rpcList(
    'list_credit_terms',
    {'p_company_id': companyId, 'p_wholesaler_id': wholesalerId},
  )).map(CreditTerms.fromJson).toList();

  /// 公司申请（批发商同意了才生效）。creditLimitSen 空 = 不限
  Future<CreditTerms> requestCreditTerms(
    String companyId,
    String wholesalerId, {
    required int creditDays,
    int? creditLimitSen,
  }) async => CreditTerms.fromJson(
    await _rpcJson('request_credit_terms', {
      'p_company_id': companyId,
      'p_wholesaler_id': wholesalerId,
      'p_credit_days': creditDays,
      'p_credit_limit_sen': creditLimitSen,
    }),
  );

  /// 批发商回：同意（可以改天数、额度）或不同意
  Future<CreditTerms> respondCreditTerms(
    String companyId,
    String wholesalerId, {
    required bool approve,
    int? creditDays,
    int? creditLimitSen,
  }) async => CreditTerms.fromJson(
    await _rpcJson('respond_credit_terms', {
      'p_company_id': companyId,
      'p_wholesaler_id': wholesalerId,
      'p_approve': approve,
      'p_credit_days': creditDays,
      'p_credit_limit_sen': creditLimitSen,
    }),
  );

  /// 撤销（两边都可以）：只影响之后发的采购单
  Future<CreditTerms> revokeCreditTerms(String companyId, String wholesalerId) async => CreditTerms.fromJson(
    await _rpcJson('revoke_credit_terms', {'p_company_id': companyId, 'p_wholesaler_id': wholesalerId}),
  );

  // ---------------- 月结单、付款 ----------------

  Future<List<SupplierStatementSummary>> listSupplierStatements({String? companyId, String? wholesalerId}) async =>
      (await _rpcList('list_supplier_statements', {
        'p_company_id': companyId,
        'p_wholesaler_id': wholesalerId,
      })).map(SupplierStatementSummary.fromJson).toList();

  Future<SupplierStatement> getSupplierStatement(String statementId) async =>
      SupplierStatement.fromJson(await _rpcJson('get_supplier_statement', {'p_statement_id': statementId}));

  Future<List<SupplierPayment>> listSupplierPayments({String? companyId, String? wholesalerId}) async =>
      (await _rpcList('list_supplier_payments', {
        'p_company_id': companyId,
        'p_wholesaler_id': wholesalerId,
      })).map(SupplierPayment.fromJson).toList();

  /// finance 记录「我们付了」（钱是公司自己转的）。批发商确认收到才算
  Future<SupplierPayment> recordSupplierPayment(
    String companyId,
    String wholesalerId, {
    required int amountSen,
    required DateTime paidOn,
    String? reference,
    String? statementId,
  }) async => SupplierPayment.fromJson(
    await _rpcJson('record_supplier_payment', {
      'p_company_id': companyId,
      'p_wholesaler_id': wholesalerId,
      'p_amount_sen': amountSen,
      'p_paid_on': _d(paidOn),
      'p_reference': _s(reference),
      'p_statement_id': statementId,
    }),
  );

  /// 批发商：确认收到（从最早到期的发票开始扣）
  Future<SupplierPayment> confirmSupplierPayment(String paymentId) async =>
      SupplierPayment.fromJson(await _rpcJson('confirm_supplier_payment', {'p_payment_id': paymentId}));

  /// 批发商：没收到（要写原因）
  Future<SupplierPayment> disputeSupplierPayment(String paymentId, String reason) async => SupplierPayment.fromJson(
    await _rpcJson('dispute_supplier_payment', {'p_payment_id': paymentId, 'p_reason': reason}),
  );

  // ---------------- 批发商的「公司采购」 ----------------

  Future<SellerProcurementHome> getSellerProcurementHome(String wholesalerId) async =>
      SellerProcurementHome.fromJson(await _rpcJson('get_seller_procurement_home', {'p_wholesaler_id': wholesalerId}));

  // ---------------- AI 读送货单 / 发票 ----------------

  /// 多久查一次、最多等多久（[readProcurementDocument]）
  Duration get procurementDocPollInterval => const Duration(seconds: 3);
  Duration get procurementDocPollTimeout => const Duration(minutes: 3);

  /// 拍的送货单 / 发票交给 AI 读：判断格式 → 上传到 Storage `procurement-docs` → 登记 → 叫 Edge Function
  /// parse-procurement-doc → 等结果。回传的文件 status = review 时：送货单有每行的预填，发票有草稿的 id。
  /// [ownerFolder] = 'company/<公司 id>' 或 'wholesaler/<批发商 id>'（上传的那一方）。
  /// AI 只出草稿：这里不会收货、不会送出发票。
  /// 只收照片和 PDF（其他 → UNSUPPORTED_FILE）；没设定 AI → AI_NOT_CONFIGURED；用量满 → TOO_MANY_AI_RUNS
  Future<ProcurementDocument> readProcurementDocument({
    required ProcDocKind kind,
    required String poId,
    required String ownerFolder,
    required Uint8List bytes,
    String? fileName,
  }) async {
    final file = sniffFileType(bytes, fileName: fileName);
    final type = file.importType;
    if (type == null || type == ImportFileType.excel) throw const AppError('UNSUPPORTED_FILE');
    if (bytes.length > 10 * 1024 * 1024) throw const AppError('FILE_TOO_LARGE');
    final path = '$ownerFolder/${procDocKindCode(kind)}/${newUuidV4()}.${file.ext}';
    final id = await _call(() async {
      await client.storage
          .from('procurement-docs')
          .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: file.contentType));
      return (await client.rpc<dynamic>(
        'create_procurement_document',
        params: {'p_kind': procDocKindCode(kind), 'p_po_id': poId, 'p_file_path': path, 'p_file_type': type.name},
      )) as String;
    });
    return _awaitProcurementDoc(id);
  }

  /// 叫 parse-procurement-doc 读一份登记好的文件，等到有结果（review）。失败 → 丢出错误代码
  @override
  Future<ProcurementDocument> _awaitProcurementDoc(String id) async {
    try {
      final res = await _call(() => client.functions.invoke('parse-procurement-doc', body: {'document_id': id}));
      final body = asJson(res.data);
      final doc = asJsonOrNull(body['document']);
      if (body['status'] == 'review' && doc != null) return ProcurementDocument.fromJson(doc);
    } on AppError catch (e) {
      // 没开始（没设定、用量满、叫不到）：标成失败，不留一份一直「处理中」的文件
      if (e.code != 'ALREADY_RUNNING') {
        try {
          await _rpcJson('mark_procurement_document_failed', {
            'p_doc_id': id,
            'p_code': e.code == 'NETWORK' ? 'NETWORK' : (e.code == 'AUTH' ? 'AUTH' : 'START_FAILED'),
          });
        } on AppError catch (_) {}
        rethrow;
      }
    }
    // 202（还在读）：等一下再查
    final deadline = DateTime.now().add(procurementDocPollTimeout);
    while (true) {
      final doc = await getProcurementDocument(id);
      if (doc.isDone) {
        if (doc.status == ProcDocStatus.failed) throw AppError(doc.errorCode ?? 'AI_FAILED');
        return doc;
      }
      if (DateTime.now().isAfter(deadline)) throw const AppError('AI_TIMEOUT');
      await Future<void>.delayed(procurementDocPollInterval);
    }
  }

  Future<ProcurementDocument> getProcurementDocument(String documentId) async =>
      ProcurementDocument.fromJson(await _rpcJson('get_procurement_document', {'p_doc_id': documentId}));
}
