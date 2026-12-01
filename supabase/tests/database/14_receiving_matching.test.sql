-- 第八步第 3 期：收货、发票、三方对账、赊账、月结单。
-- 部分收货、拒收、OVER_RECEIPT、全部收完订单变已送达、佣金按实收货价只建一次、自动收货、「剩下的不要了」；
-- 对账每一种结果和容差、累计开票、运费只算一次、异常要写原因才能批；赊账天数快照、额度挡住发单；
-- 月结单只列已批没付的、付款确认后从最早的扣、settled；AI 文件（占位、用量、草稿、失败）；两方的 RLS
begin;
\ir _helpers.psql
select plan(212);
select tests.setup_world();

insert into auth.users (id, phone, raw_user_meta_data) values
  ('aaaaaaaa-0000-4000-8000-000000000301', '60144000301', '{"full_name": "Admin Lim"}'),     -- 公司 admin
  ('aaaaaaaa-0000-4000-8000-000000000302', '60144000302', '{"full_name": "Approver One"}'),  -- approver（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000303', '60144000303', '{"full_name": "Finance Raj"}'),   -- finance
  ('aaaaaaaa-0000-4000-8000-000000000304', '60144000304', '{"full_name": "Req Aisyah"}'),    -- requester（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000305', '60144000305', '{"full_name": "Req Two"}'),       -- requester（只管分店 2）
  ('aaaaaaaa-0000-4000-8000-000000000307', '60144000307', '{"full_name": "Other Admin"}');   -- 别家公司
create function tests.pu(p text) returns uuid language sql immutable as $$
  select (case p
    when 'admin' then 'aaaaaaaa-0000-4000-8000-000000000301'
    when 'approver' then 'aaaaaaaa-0000-4000-8000-000000000302'
    when 'finance' then 'aaaaaaaa-0000-4000-8000-000000000303'
    when 'req' then 'aaaaaaaa-0000-4000-8000-000000000304'
    when 'req2' then 'aaaaaaaa-0000-4000-8000-000000000305'
    when 'other' then 'aaaaaaaa-0000-4000-8000-000000000307'
  end)::uuid;
$$;
-- 申请人开单（'P1:2,P4:1'）、送出、approver 批准（公司开着「批准后自动发采购单」）。回传申请单 id
create function tests.mk_po(p_shop uuid, p_items text) returns uuid language plpgsql as $$
declare
  v uuid;
begin
  perform tests.login_as(tests.pu('req'));
  v := public.create_requisition(p_shop);
  perform public.save_requisition_lines(v, (
    select jsonb_agg(jsonb_build_object('kind', 'catalog', 'product_id', tests.uid(split_part(x, ':', 1)),
                                        'qty', split_part(x, ':', 2)::int))
    from unnest(string_to_array(p_items, ',')) x));
  perform public.submit_requisition(v, (public.get_requisition(v) -> 'quote' ->> 'total_sen')::int);
  perform tests.login_as(tests.pu('approver'));
  perform public.approve_requisition(v, 1);
  return v;
end;
$$;
create function tests.po(p_req uuid, p_wholesaler text) returns public.purchase_orders language sql security definer as $$
  select * from public.purchase_orders po
  where po.requisition_id = p_req and po.wholesaler_id = tests.uid(p_wholesaler)
  order by po.issued_at desc, po.po_no desc limit 1;
$$;
-- 采购单里某样商品的那一行（order_items.id）
create function tests.item(p_po uuid, p_product text) returns uuid language sql security definer as $$
  select i.id from public.order_items i join public.purchase_orders po on po.order_id = i.order_id
  where po.id = p_po and i.product_id = tests.uid(p_product);
$$;
-- 收货单的行：'P1:2,P2:1:1:damaged' = P1 收 2；P2 收 1、拒收 1（原因 damaged）
create function tests.rl(p_po uuid, p_lines text) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'order_item_id', tests.item(p_po, split_part(x, ':', 1)), 'received_qty', split_part(x, ':', 2)::int,
    'rejected_qty', nullif(split_part(x, ':', 3), '')::int, 'reject_reason', nullif(split_part(x, ':', 4), ''))))
  from unnest(string_to_array(p_lines, ',')) x;
$$;
-- 发票的行：'P1:2:8500'（对到采购单的行）
create function tests.il(p_po uuid, p_lines text) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object(
    'order_item_id', tests.item(p_po, split_part(x, ':', 1)), 'qty', split_part(x, ':', 2)::int,
    'unit_price_sen', split_part(x, ':', 3)::int))
  from unnest(string_to_array(p_lines, ',')) x;
$$;
create function tests.pline(p_po uuid, p_product text) returns text language sql security definer as $$
  select l.accepted_qty || '/' || l.rejected_qty || '/' || l.billed_qty || '/' || l.approved_qty
  from public._po_lines(p_po) l where l.order_item_id = tests.item(p_po, p_product);
$$;
create function tests.pos(p_po uuid) returns public.purchase_orders language sql security definer as $$
  select * from public.purchase_orders where id = p_po;
$$;
create function tests.inv(p_id uuid) returns public.supplier_invoices language sql security definer as $$
  select * from public.supplier_invoices where id = p_id;
$$;
-- 发票每一行的对账结果，照行号用逗号接起来
create function tests.results(p_id uuid) returns text language sql security definer as $$
  select string_agg(coalesce(il.result::text, 'null'), ',' order by il.line_no) from public.supplier_invoice_lines il where il.invoice_id = p_id;
$$;
create function tests.comm(p_order uuid) returns text language sql security definer as $$
  select coalesce(string_agg(cr.base_amount_sen || ':' || cr.commission_sen, ','), 'none')
  from public.commission_records cr where cr.order_id = p_order;
$$;
create function tests.comm_month(p_order uuid) returns date language sql security definer as $$
  select cr.period_month from public.commission_records cr where cr.order_id = p_order;
$$;
create function tests.notes(p_user text, p_event text) returns int language sql security definer as $$
  select count(*)::int from public.notifications n where n.user_id = tests.pu(p_user) and n.event_type = p_event;
$$;
create function tests.wnotes(p_wholesaler text, p_event text) returns int language sql security definer as $$
  select count(*)::int from public.notifications n where n.wholesaler_id = tests.uid(p_wholesaler) and n.event_type = p_event;
$$;
create function tests.wpayload(p_wholesaler text, p_event text) returns jsonb language sql security definer as $$
  select n.payload from public.notifications n where n.wholesaler_id = tests.uid(p_wholesaler) and n.event_type = p_event
  order by n.created_at desc, n.id desc limit 1;
$$;
create function tests.upayload(p_user text, p_event text) returns jsonb language sql security definer as $$
  select n.payload from public.notifications n where n.user_id = tests.pu(p_user) and n.event_type = p_event
  order by n.created_at desc, n.id desc limit 1;
$$;
create function tests.doc(p_id uuid) returns text language sql security definer as $$
  select d.status || '/' || coalesce(d.error_message, 'null') from public.procurement_documents d where d.id = p_id;
$$;
create function tests.order_status(p_order uuid) returns text language sql security definer as $$
  select status::text from public.orders where id = p_order;
$$;
grant execute on all functions in schema tests to anon, authenticated, service_role;

-- 公司（默认：批准后自动发采购单）、两个分店、成员
select tests.login_as(tests.pu('admin'));
select public.register_company('Grand Hotel JB', 'hotel', 'bbbbbbbb-0000-4000-8000-000000000001', null, null,
  jsonb_build_object('name', '中央厨房', 'zone_id', tests.uid('Z1'))) as c1 \gset
select (select id from public.shops where company_id = :'c1') as site1 \gset
select public.add_company_site(:'c1', '宴会厅', tests.uid('Z1'), null, null, null) as site2 \gset
select public.invite_company_member(:'c1', '0144000302', '{approver}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0144000303', '{finance}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0144000304', '{requester}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0144000305', '{requester}', false, array[:'site2']::uuid[]) is not null as _ \gset
select tests.login_as(tests.pu('other'));
select public.register_company('Other Co', 'factory', 'bbbbbbbb-0000-4000-8000-000000000001') as c2 \gset

-- =============================================================================
-- 表、权限
-- =============================================================================
select ok(
  not exists (
    select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity
      and c.relname in ('goods_receipts', 'goods_receipt_lines', 'company_supplier_terms', 'supplier_invoices',
        'supplier_invoice_lines', 'supplier_statements', 'supplier_statement_lines', 'supplier_payments', 'procurement_documents')),
  '新表都开了 RLS');
select ok(
  not exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in ('post_goods_receipt', '_post_goods_receipt', 'void_goods_receipt', 'close_po_short', 'close_purchase_order',
        '_po_refresh', '_match_invoice', 'create_invoice_from_po', 'save_supplier_invoice', 'submit_supplier_invoice',
        'approve_supplier_invoice', 'dispute_supplier_invoice', 'void_supplier_invoice', 'list_supplier_invoices',
        'get_supplier_invoice', 'request_credit_terms', 'respond_credit_terms', 'revoke_credit_terms', 'list_credit_terms',
        'generate_supplier_statements', 'get_supplier_statement', 'list_supplier_statements', 'record_supplier_payment',
        'confirm_supplier_payment', 'dispute_supplier_payment', 'list_supplier_payments', 'get_seller_procurement_home',
        'create_procurement_document', 'get_procurement_document', 'mark_procurement_document_failed',
        'get_procurement_doc_context', 'apply_procurement_doc', 'fail_procurement_doc', 'fail_stuck_procurement_docs',
        'run_procurement_daily', '_credit_exposure', '_po_lines')
      and (has_function_privilege('anon', p.oid, 'execute') or not p.prosecdef
           or not coalesce(array_to_string(p.proconfig, ',') like '%search_path=%', false))),
  '新函数：security definer、固定 search_path、anon 不能叫');
select ok(
  not has_function_privilege('authenticated', 'public._post_goods_receipt(uuid, jsonb, text, text[], text, boolean)', 'execute')
  and not has_function_privilege('authenticated', 'public._po_refresh(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._match_invoice(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.run_procurement_daily()', 'execute')
  and not has_function_privilege('authenticated', 'public.apply_procurement_doc(uuid, jsonb, jsonb)', 'execute')
  and not has_function_privilege('authenticated', 'public.get_procurement_doc_context(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.fail_procurement_doc(uuid, text)', 'execute')
  and not has_function_privilege('authenticated', 'public.reserve_procurement_ai_run(text, uuid, uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._issue_purchase_orders(uuid, int, boolean)', 'execute'),
  '内部函数、只给服务器的函数 App 叫不到');
select tests.logout();
select ok(public._push_only_event('grn_posted') and public._push_only_event('supplier_payment_recorded')
  and public._push_only_event('invoice_issued') and not public._push_only_event('order_new'),
  '这一期给批发商的通知只用推送（不发 WhatsApp）；旧的照旧');

-- =============================================================================
-- 收货：部分收货、拒收、OVER_RECEIPT
-- =============================================================================
-- r1：W1（P1 × 4 = 34000、P2 × 2 = 9000，免运费）+ W3（P4 × 1 = 8200，运费 500）
select tests.mk_po(:'site1', 'P1:4,P2:2,P4:1') as r1 \gset
select (tests.po(:'r1', 'W1')).id as po1 \gset
select (tests.po(:'r1', 'W1')).order_id as o1 \gset
select (tests.po(:'r1', 'W3')).id as po3 \gset
select (tests.po(:'r1', 'W3')).order_id as o3 \gset
select is((tests.pos(:'po1')).status || '/' || (tests.pos(:'po1')).credit_days || '/' || (tests.pos(:'po3')).shipping_fee_sen,
  'issued/0/500', '批准后自动发了两张采购单（没有赊账条件 = 0 天）');

select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1'))), 'INVALID_PO_STATE:issued',
  '批发商还没确认：不能收货');
select is((public.get_purchase_order(:'po1') -> 'actions' ->> 'can_receive'), 'false', '画面也不给「收货」');
select tests.login_as(tests.uid('seller1'));
select public.confirm_order(:'o1') is not null as _ \gset
select tests.login_as(tests.uid('seller3'));
select public.confirm_order(:'o3') is not null as _ \gset

select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1'))), 'NOT_ALLOWED',
  'finance 不收货');
select tests.login_as(tests.pu('req2'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1'))), 'NOT_ALLOWED',
  '管不到这个分店的人不能收货');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1'))), 'NOT_ALLOWED',
  '别家公司不能收货');
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1'))), 'NOT_ALLOWED',
  '批发商不能帮公司收货');

select tests.login_as(tests.pu('req'));
select is((public.get_purchase_order(:'po1') -> 'actions' ->> 'can_receive') || '/'
  || (public.get_purchase_order(:'po1') -> 'actions' ->> 'can_close_short'), 'true/false', '申请人可以收货，不能「剩下的不要了」');
select is(tests.error_of(format($$select public.post_goods_receipt(%L, '[]')$$, :'po1')), 'INVALID_VALUE:lines', '至少要一行');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1:2:damaged'))),
  'INVALID_VALUE:rejected_qty', '拒收不能多过收到的');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1:1'))),
  'INVALID_VALUE:reject_reason', '拒收要选原因');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1:1:not_a_reason'))),
  'INVALID_VALUE:reject_reason', '原因只能是那几种');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:1,P1:1'))),
  'INVALID_VALUE:order_item_id', '同一行不能出现两次');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po3', 'P4:1'))),
  'INVALID_VALUE:order_item_id', '别张采购单的行不行');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:5'))),
  'OVER_RECEIPT:' || tests.item(:'po1', 'P1'), '收的不能多过订的');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L, null, %L)', :'po1', tests.rl(:'po1', 'P1:1'),
  array['company/' || :'c2' || '/delivery_order/x.jpg'])), 'INVALID_VALUE:photo_paths', '照片只能是自己公司上传的');

-- 第一次：P1 收 2；P2 收 1 但坏了（拒收）
select public.post_goods_receipt(:'po1', tests.rl(:'po1', 'P1:2,P2:1:1:damaged'), 'DO-7781',
  array['company/' || :'c1' || '/delivery_order/a.jpg'], '少送了') as g1 \gset
select is((:'g1'::jsonb ->> 'status') || '/' || (:'g1'::jsonb ->> 'accepted_value_sen') || '/' || jsonb_array_length(:'g1'::jsonb -> 'receipts'),
  'partially_received/17000/1', '部分收货 → partially_received；实收货价只算接受的');
select ok((:'g1'::jsonb -> 'receipts' -> 0 ->> 'grn_no') ~ '^GR[0-9]{4}-[0-9]{5}$'
  and (:'g1'::jsonb -> 'receipts' -> 0 ->> 'received_by_name') = 'Req Aisyah'
  and (:'g1'::jsonb -> 'receipts' -> 0 ->> 'delivery_order_no') = 'DO-7781', '收货单：编号、谁收的、送货单号');
select is(tests.pline(:'po1', 'P1') || ' ' || tests.pline(:'po1', 'P2'), '2/0/0/0 0/1/0/0', '每一行：接受 / 拒收 / 开票 / 已批');
select is((select (l ->> 'remaining_qty') from jsonb_array_elements(:'g1'::jsonb -> 'lines') l where l ->> 'id' = tests.item(:'po1', 'P2')::text),
  '1', '拒收的也算「到过了」：P2 还差 1');
select is(tests.order_status(:'o1') || '/' || tests.comm(:'o1'), 'confirmed/none', '还没收完：订单不变、还没有佣金');
select is(tests.wnotes('W1', 'grn_posted'), 1, '通知批发商：收了几样、拒收几样');
select is((tests.wpayload('W1', 'grn_posted') ->> 'accepted_lines') || '/' || (tests.wpayload('W1', 'grn_posted') ->> 'rejected_lines'),
  '1/1', '通知里有接受 / 拒收几行');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po1', tests.rl(:'po1', 'P1:3'))),
  'OVER_RECEIPT:' || tests.item(:'po1', 'P1'), '累计不能超过订的数量（已经收了 2，只剩 2）');
select is((select count(*)::int from public.goods_receipts) || '/' || (select count(*)::int from public.goods_receipt_lines), '1/2',
  '出错的那几次什么都没留下');

-- RLS：收货单
select is((select count(*)::int from public.goods_receipts), 1, '分店的成员读得到收货单');
select tests.login_as(tests.pu('req2'));
select is((select count(*)::int from public.goods_receipts) || '/' || (select count(*)::int from public.goods_receipt_lines), '0/0',
  '管不到这个分店的人读不到');
select tests.login_as(tests.uid('seller1'));
select is((select count(*)::int from public.goods_receipts) || '/' || (select count(*)::int from public.goods_receipt_lines), '1/2',
  '那家批发商读得到（看收了多少、拒收原因）');
select is(jsonb_array_length(public.get_purchase_order(:'po1') -> 'receipts'), 1, '批发商的采购单页也有收货单');
select tests.login_as(tests.uid('seller3'));
select is((select count(*)::int from public.goods_receipts), 0, '别家批发商读不到');

-- 预算：已收货看收货单，已承诺 = 还没收的
select tests.login_as(tests.pu('admin'));
select public.set_company_budgets(:'c1', public.today_myt(), '[{"amount_sen": 100000}]') -> 'budgets' -> 0 as bud \gset
select is((:'bud'::jsonb ->> 'received_sen') || '/' || (:'bud'::jsonb ->> 'committed_sen') || '/' || (:'bud'::jsonb ->> 'remaining_sen'),
  '17000/29700/53300', '预算：已收货 17000（接受的）；已承诺 = W1 还没到的 2×8500 + 1×4500，加 W3 的 8200');
select is((public.get_company_context(:'c1') -> 'counts' ->> 'to_receive'), '2', '公司首页：2 张采购单等收货');

-- =============================================================================
-- 发票：用收货数量一键开；对账
-- =============================================================================
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format('select public.create_invoice_from_po(%L)', :'po1')), 'NOT_ALLOWED', '别家批发商不能开这张的发票');
select is(tests.error_of(format('select public.create_invoice_from_po(%L)', :'po3')), 'NOTHING_TO_INVOICE', '还没收货：没有可以开的');
select tests.login_as(tests.uid('seller1'));
select is((public.get_seller_procurement_home(tests.uid('W1')) -> 'counts' ->> 'to_invoice') || '/'
  || (public.get_seller_procurement_home(tests.uid('W1')) -> 'to_invoice' -> 0 ->> 'uninvoiced_sen'), '1/17000',
  '批发商首页：「要开发票（1）」，还没开的 RM170');
select is((public.get_purchase_order(:'po1') -> 'actions' ->> 'can_invoice'), 'true', '采购单页可以开发票');
select public.create_invoice_from_po(:'po1') as inv1 \gset
select is((select status || '/' || source || '/' || goods_sen || '/' || shipping_sen || '/' || total_sen || '/' || (due_date - invoice_date)
  from tests.inv(:'inv1')), 'draft/from_grn/17000/0/17000/0', '草稿：接受的数量 × 采购单价；到期日 = 发票日期 + 赊账天数（0）');
select ok((tests.inv(:'inv1')).invoice_no ~ '^INV-[0-9]{4}-[0-9]{5}$', '先给一个发票号码（可以改）');
select is(tests.error_of(format('select public.create_invoice_from_po(%L)', :'po1')), 'NOTHING_TO_INVOICE', '草稿也算开过：不会重复开');
select tests.login_as(tests.pu('finance'));
select is(jsonb_array_length(public.list_supplier_invoices(:'c1')), 0, '批发商还没送出的草稿，公司看不到');
select is(tests.error_of(format('select public.get_supplier_invoice(%L)', :'inv1')), 'NOT_ALLOWED', '也打不开');
select is((select count(*)::int from public.supplier_invoices), 0, 'RLS：也读不到');
select is(tests.error_of(format('select public.submit_supplier_invoice(%L)', :'inv1')), 'NOT_ALLOWED', '公司不能替批发商送出');
select tests.login_as(tests.uid('seller1'));
select public.save_supplier_invoice(:'inv1', null, '{"invoice_no": "W1-0001"}', tests.il(:'po1', 'P1:2:8500')) = :'inv1' as saved \gset
select ok(:'saved', '草稿可以改（发票号码换成自己的）');
select is(tests.error_of(format($$select public.save_supplier_invoice(%L, null, '{"status": "approved"}', '[]')$$, :'inv1')),
  'INVALID_FIELD:status', '不能改别的栏位');
select public.submit_supplier_invoice(:'inv1') as sub1 \gset
select is((:'sub1'::jsonb ->> 'status') || '/' || (:'sub1'::jsonb -> 'match' ->> 'result') || '/' || tests.results(:'inv1'),
  'matched/matched/matched', '送出 → 自动对账 → matched');
select is((:'sub1'::jsonb -> 'match' -> 'lines' -> 0 ->> 'ordered_qty') || '/' || (:'sub1'::jsonb -> 'match' -> 'lines' -> 0 ->> 'accepted_qty')
  || '/' || (:'sub1'::jsonb -> 'match' -> 'lines' -> 0 ->> 'invoiced_qty'), '4/2/2', 'match 存每一行订 / 收 / 开票数量');
select is(tests.error_of(format($$select public.save_supplier_invoice(%L, null, '{}', '[]')$$, :'inv1')),
  'INVALID_SUPPLIER_INVOICE_STATE:matched', '送出后不能改');
select is(tests.notes('finance', 'invoice_submitted') || '/' || tests.notes('admin', 'invoice_submitted') || '/'
  || tests.notes('approver', 'invoice_submitted'), '1/1/0', '通知 finance（注册公司的 admin 也有 finance 角色）');
select is((tests.pos(:'po1')).invoiced_total_sen, 17000, '采购单记下开票总额');
select is(tests.pline(:'po1', 'P1'), '2/0/2/0', '开票数量 2，还没批');

-- W3 的采购单：还没收货就开发票 → not_received
select tests.login_as(tests.uid('seller3'));
select public.save_supplier_invoice(null, :'po3', '{"invoice_no": "W3-A", "shipping_sen": 500}', tests.il(:'po3', 'P4:1:8200')) as inv_a \gset
select is(public.submit_supplier_invoice(:'inv_a') ->> 'status' || '/' || tests.results(:'inv_a'), 'exception/not_received',
  '还没收货的行：not_received → exception');
select is(tests.notes('finance', 'invoice_exception'), 1, '有异常：通知 finance');
select tests.login_as(tests.pu('approver'));
select is(tests.error_of(format('select public.approve_supplier_invoice(%L, %L)', :'inv_a', 'ok')), 'NOT_ALLOWED', 'approver 不能批发票（finance 的事）');
select tests.login_as(tests.pu('finance'));
select is((public.get_company_context(:'c1') -> 'counts' ->> 'invoices_to_review'), '2', '公司首页：2 张发票等 finance 看');
select is(tests.error_of(format('select public.approve_supplier_invoice(%L)', :'inv_a')), 'INVALID_NOTE', '有异常的一定要写原因才能批');
select is(tests.error_of(format($$select public.dispute_supplier_invoice(%L, ' ')$$, :'inv_a')), 'INVALID_NOTE', '有疑问要写原因');
select is(public.dispute_supplier_invoice(:'inv_a', '货还没到') ->> 'status', 'disputed', 'finance 有疑问 → disputed');
select is(tests.wnotes('W3', 'invoice_disputed'), 1, '通知批发商');
select is(tests.error_of(format($$select public.void_supplier_invoice(%L, 'x')$$, :'inv_a')), 'NOT_ALLOWED', '公司不能作废批发商的发票');
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format('select public.void_supplier_invoice(%L)', :'inv_a')), 'INVALID_NOTE', '送出过的发票作废要写原因');
select is(public.void_supplier_invoice(:'inv_a', '重开') ->> 'status', 'void', '批发商作废');

-- 收货（W3 的 P4 × 1 全收）→ 采购单 received、订单自动变已送达、佣金按实收
select tests.login_as(tests.pu('approver'));
select public.post_goods_receipt(:'po3', tests.rl(:'po3', 'P4:1')) ->> 'status' as st3 \gset
select is(:'st3' || '/' || tests.order_status(:'o3'), 'received/delivered', '全部收完 → received；订单还没已送达就自动改成已送达');
select is(tests.comm(:'o3'), '8200:205', '佣金：实收货价 8200 × 2.5%（不含运费）');
select is((select channel || '/' || coalesce(actor_id::text, 'null') from public.order_status_events
  where order_id = :'o3' and to_status = 'delivered'), 'app/' || tests.pu('approver'), '订单时间线：是收货的人改的（app）');

-- 价钱偏高 → price_variance；容差
select tests.login_as(tests.uid('seller3'));
select public.save_supplier_invoice(null, :'po3', '{"invoice_no": "W3-A", "shipping_sen": 500}', tests.il(:'po3', 'P4:1:8300')) as inv_b \gset
select ok(:'inv_b' is not null, '作废的号码可以再用');
select is(public.submit_supplier_invoice(:'inv_b') ->> 'status' || '/' || tests.results(:'inv_b'), 'exception/price_variance',
  '发票单价高过采购单价（容差 0）→ price_variance');
select is((tests.inv(:'inv_b')).match -> 'lines' -> 0 ->> 'price_diff_sen', '100', '差多少记在 match');
select public.void_supplier_invoice(:'inv_b', '改价') is not null as _ \gset
select tests.login_as(tests.pu('admin'));
select public.update_company(:'c1', '{"match_price_tolerance_bp": 200}') is not null as _ \gset
select tests.login_as(tests.uid('seller3'));
select public.save_supplier_invoice(null, :'po3', '{"invoice_no": "W3-B", "shipping_sen": 500, "tax_sen": 0}', tests.il(:'po3', 'P4:1:8300')) as inv_b2 \gset
select is(public.submit_supplier_invoice(:'inv_b2') ->> 'status' || '/' || (tests.inv(:'inv_b2')).total_sen, 'matched/8800',
  '容差 2%：8300 ≤ 8200 × 1.02 → matched；总额 = 货 + 运费');
-- 再开一张：累计数量超过接受的、运费已经开过
select is(tests.error_of(format($$select public.save_supplier_invoice(null, %L, '{"invoice_no": "W3-B"}', %L)$$, :'po3', tests.il(:'po3', 'P4:1:8200'))),
  'DUPLICATE_INVOICE_NO:W3-B', '同一家批发商的发票号码不能重复');
select public.save_supplier_invoice(null, :'po3', '{"invoice_no": "W3-C", "shipping_sen": 500}', tests.il(:'po3', 'P4:1:8200')) as inv_c \gset
select is(public.submit_supplier_invoice(:'inv_c') ->> 'status' || '/' || tests.results(:'inv_c') || '/'
  || ((tests.inv(:'inv_c')).match -> 'shipping' ->> 'over_sen'), 'exception/qty_variance/500',
  '累计开票 2 > 接受 1 → qty_variance；运费只算一次（别张已经开了 500）');
select public.void_supplier_invoice(:'inv_c', '开错') is not null as _ \gset
-- 没订的行
select public.save_supplier_invoice(null, :'po3', '{"invoice_no": "W3-D"}',
  '[{"description": "搬运费", "qty": 1, "unit_price_sen": 2000}]') as inv_d \gset
select is(public.submit_supplier_invoice(:'inv_d') ->> 'status' || '/' || tests.results(:'inv_d'), 'exception/not_ordered',
  '对不到采购单的行 → not_ordered');
select public.void_supplier_invoice(:'inv_d', '开错') is not null as _ \gset

-- finance 批准 → 采购单已经收完、发票都批了 → closed
select tests.login_as(tests.pu('finance'));
select is(public.approve_supplier_invoice(:'inv_b2') ->> 'status', 'approved', 'matched 的不用写原因就能批');
select is((tests.pos(:'po3')).status || '/' || (tests.pos(:'po3')).close_reason, 'closed/INVOICED', '收完 + 发票都批了 → 采购单 closed');
select is(tests.wnotes('W3', 'invoice_approved'), 1, '通知批发商：发票批了');
select is(tests.comm(:'o3'), '8200:205', '佣金还是那一条（没有再算一次）');
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format($$select public.void_supplier_invoice(%L, 'x')$$, :'inv_b2')), 'INVALID_SUPPLIER_INVOICE_STATE:approved',
  '批准了的发票不能作废');
select is(tests.error_of(format('select public.create_invoice_from_po(%L)', :'po3')), 'NOTHING_TO_INVOICE', '都开过了');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.void_goods_receipt((select id from public.goods_receipts where purchase_order_id = %L), '错了')$$,
  :'po3')), 'INVALID_PO_STATE:closed', '采购单关了：收货单不能作废');

-- =============================================================================
-- 收完、佣金只建一次、作废收货单
-- =============================================================================
select tests.login_as(tests.pu('finance'));
select is(public.approve_supplier_invoice(:'inv1') ->> 'status', 'approved', 'finance 批第一张发票（P1 × 2）');
select is((tests.pos(:'po1')).status::text, 'partially_received', '还没收完：采购单不关');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.void_goods_receipt((select id from public.goods_receipts where purchase_order_id = %L), '错了')$$,
  :'po1')), 'INVALID_PO_STATE:invoiced', '批过的发票用到这张收货单：不能作废');
select tests.login_as(tests.pu('req'));
select public.post_goods_receipt(:'po1', tests.rl(:'po1', 'P1:2,P2:1')) ->> 'status' as st1 \gset
select is(:'st1' || '/' || tests.order_status(:'o1') || '/' || (tests.pos(:'po1')).accepted_value_sen, 'received/delivered/38500',
  '第二次收完 → received；实收 = 4×8500 + 1×4500（拒收的 1 箱不算）');
select is(tests.comm(:'o1'), '38500:578', '佣金按实收的 38500 × 1.5%（不是订的 43000），只有一条');
select is(tests.comm_month(:'o1'), date_trunc('month', public.today_myt())::date,
  '佣金算在收完那个月');
select tests.login_as(tests.uid('seller1'));
select public.set_order_status(:'o1', 'delivered');
select is(tests.comm(:'o1'), '38500:578', '批发商之后再按已送达：不会多一条');
select tests.logout();
select is(public._po_refresh(:'po1')::text || '/' || tests.comm(:'o1'), 'received/38500:578', '重算几次都一样');
-- 作废第二张收货单 → 回到 partially_received，还没进账单的佣金拿掉；再收完重建一条
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.void_goods_receipt((select id from public.goods_receipts where purchase_order_id = %L
  order by received_at desc, grn_no desc limit 1), '错了')$$, :'po1')), 'NOT_ALLOWED', '只有 admin 可以作废收货单');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.void_goods_receipt((select id from public.goods_receipts where purchase_order_id = %L
  order by received_at desc, grn_no desc limit 1), null)$$, :'po1')), 'INVALID_NOTE', '作废要写原因');
select public.void_goods_receipt((select id from public.goods_receipts where purchase_order_id = :'po1'
  order by received_at desc, grn_no desc limit 1), '数错了') ->> 'status' as stv \gset
select is(:'stv' || '/' || tests.comm(:'o1') || '/' || (tests.pos(:'po1')).accepted_value_sen, 'partially_received/none/17000',
  '作废 → 回到 partially_received；还没进账单的佣金拿掉');
select tests.login_as(tests.pu('req'));
select public.post_goods_receipt(:'po1', tests.rl(:'po1', 'P1:2,P2:1:1:quality')) ->> 'status' as st1b \gset
select is(:'st1b' || '/' || tests.comm(:'o1'), 'received/34000:510', '重新收（P2 又拒收）→ 佣金照新的实收 34000 重建，还是只有一条');
-- 第 2 期留下来的旧订单：已送达时已经建过佣金 → 收完不会再算一次
select tests.mk_po(:'site1', 'P4:2') as r_old \gset
select (tests.po(:'r_old', 'W3')).id as po_old \gset
select (tests.po(:'r_old', 'W3')).order_id as o_old \gset
select tests.login_as(tests.uid('seller3'));
select public.confirm_order(:'o_old') is not null as _ \gset
select tests.logout();
insert into public.commission_records (order_id, wholesaler_id, period_month, base_amount_sen, rate, rate_source, commission_sen)
values (:'o_old', tests.uid('W3'), date_trunc('month', public.today_myt())::date, 16400, 0.0250, 'override', 410);
select tests.login_as(tests.pu('req'));
select public.post_goods_receipt(:'po_old', tests.rl(:'po_old', 'P4:2')) ->> 'status' as st_old \gset
select is(:'st_old' || '/' || tests.comm(:'o_old'), 'received/16400:410', '旧订单已经有佣金：收完不再建第二条');
-- 小店照旧：已送达那一刻按货价建佣金
select tests.logout();
select tests.add_to_cart('S1', 'P1', 2);
select tests.login_as(tests.uid('buyer1'));
select public.place_order(tests.uid('S1'), 17000) is not null as _ \gset
select tests.login_as(tests.uid('seller1'));
select public.confirm_order(tests.order_of('S1', 'W1')) is not null as _ \gset
select public.set_order_status(tests.order_of('S1', 'W1'), 'delivered');
select is(tests.comm(tests.order_of('S1', 'W1')), '17000:255', '小店的订单照旧：已送达时按货价 × 1.5% 建佣金');

-- 剩下的发票 → 都批了 → closed → 申请单 closed
select tests.login_as(tests.uid('seller1'));
select public.create_invoice_from_po(:'po1') as inv2 \gset
select is((select goods_sen || '/' || (select count(*) from public.supplier_invoice_lines where invoice_id = :'inv2') from tests.inv(:'inv2')),
  '17000/1', '第二张发票只有还没开的：P1 × 2（P2 都拒收了）');
select public.save_supplier_invoice(:'inv2', null, '{"invoice_no": "W1-0002"}', tests.il(:'po1', 'P1:2:8500')) is not null as _ \gset
select is(public.submit_supplier_invoice(:'inv2') ->> 'status', 'matched', '累计开票 4 = 接受 4 → matched');
select tests.login_as(tests.pu('finance'));
select public.approve_supplier_invoice(:'inv2') is not null as _ \gset
select is((tests.pos(:'po1')).status || '/' || (select status from public.requisitions where id = :'r1'), 'closed/closed',
  '发票都批了 → 采购单 closed；申请单的采购单都关了 → closed');

-- =============================================================================
-- 「剩下的不要了」、手动关、自动收货
-- =============================================================================
select tests.mk_po(:'site2', 'P1:2') as r3 \gset
select (tests.po(:'r3', 'W1')).id as po_s \gset
select (tests.po(:'r3', 'W1')).order_id as o_s \gset
select tests.login_as(tests.uid('seller1'));
select public.confirm_order(:'o_s') is not null as _ \gset
select tests.login_as(tests.pu('req2'));
select public.post_goods_receipt(:'po_s', tests.rl(:'po_s', 'P1:1')) ->> 'status' as st_s \gset
select is(:'st_s'::text, 'partially_received', '只管分店 2 的申请人可以收分店 2 的货');
select is(tests.error_of(format($$select public.close_po_short(%L, '不要了')$$, :'po_s')), 'NOT_ALLOWED', '申请人不能「剩下的不要了」');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.close_po_short(%L, '')$$, :'po_s')), 'INVALID_NOTE', '要写原因');
select is(tests.error_of(format($$select public.close_purchase_order(%L, '不等了')$$, :'po_s')), 'INVALID_PO_STATE:partially_received',
  '还没收完不能手动关');
select is(public.close_po_short(:'po_s', '批发商说没货了') ->> 'status', 'received', '剩下的不要了 → received');
select is(tests.order_status(:'o_s') || '/' || tests.comm(:'o_s'), 'delivered/8500:128', '订单已送达；佣金只算收到的 1 箱（8500 × 1.5%）');
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po_s', tests.rl(:'po_s', 'P1:1'))), 'INVALID_PO_STATE:received',
  '之后不能再收');
select is(tests.wnotes('W1', 'po_closed_short'), 1, '通知批发商');
select tests.login_as(tests.pu('finance'));
select is(public.close_purchase_order(:'po_s', '不等发票了') ->> 'status', 'closed', 'finance 手动关（已经收完）');

-- 自动收货：批发商按了已送达超过 auto_receive_days（默认 14 天），一张收货单都没有
select tests.mk_po(:'site1', 'P4:3') as r4 \gset
select (tests.po(:'r4', 'W3')).id as po_a \gset
select (tests.po(:'r4', 'W3')).order_id as o_a \gset
select tests.mk_po(:'site1', 'P1:1') as r5 \gset
select (tests.po(:'r5', 'W1')).id as po_n \gset
select tests.login_as(tests.uid('seller3'));
select public.confirm_order(:'o_a') is not null as _ \gset
select public.set_order_status(:'o_a', 'delivered');
select is((tests.pos(:'po_a')).status || '/' || tests.comm(:'o_a'), 'acknowledged/none',
  '批发商按已送达：采购单不变、不建佣金（等公司收货）');
select tests.login_as(tests.uid('seller1'));
select public.confirm_order((tests.pos(:'po_n')).order_id) is not null as _ \gset
select public.set_order_status((tests.pos(:'po_n')).order_id, 'delivered');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of('select public.run_procurement_daily()'), 'permission denied for function run_procurement_daily', '定时任务 App 叫不到');
select tests.logout();
select is(public.run_procurement_daily() ->> 'auto_received', '0', '还没到 14 天：不自动收');
update public.purchase_orders set supplier_delivered_at = now() - interval '15 days' where id in (:'po_a', :'po_n');
update public.orders set delivered_at = now() - interval '15 days' where id in (:'o_a', (select order_id from public.purchase_orders where id = :'po_n'));
-- po_n 那家公司……同一家；改成另一张采购单已经有收货单的情况不好造，这里用「公司关掉自动收货」测不自动
select is(public.run_procurement_daily() ->> 'auto_received', '2', '超过 14 天、没有收货单 → 自动全数接受');
select is((tests.pos(:'po_a')).status || '/' || tests.comm(:'o_a'), 'received/24600:615', '自动收货 → received；佣金 3×8200 × 2.5%');
select is((select is_auto || '/' || coalesce(received_by::text, 'null') from public.goods_receipts where purchase_order_id = :'po_a'),
  'true/null', '收货单标明是系统自动的');
select is(tests.notes('req', 'po_auto_received') || '/' || tests.notes('req2', 'po_auto_received'), '2/0',
  '通知能管那个分店的成员（管不到的不通知）');
select is(public.run_procurement_daily() ->> 'auto_received', '0', '再跑一次不会重复收');
-- 公司关掉自动收货
select tests.login_as(tests.pu('admin'));
select public.update_company(:'c1', '{"auto_receive_days": null}') is not null as _ \gset
select tests.mk_po(:'site1', 'P4:1') as r6 \gset
select (tests.po(:'r6', 'W3')).id as po_m \gset
select tests.login_as(tests.uid('seller3'));
select public.confirm_order((tests.pos(:'po_m')).order_id) is not null as _ \gset
select public.set_order_status((tests.pos(:'po_m')).order_id, 'delivered');
select tests.logout();
update public.purchase_orders set supplier_delivered_at = now() - interval '40 days' where id = :'po_m';
select is((public.run_procurement_daily() ->> 'auto_received') || '/' || (tests.pos(:'po_m')).status, '0/acknowledged',
  'auto_receive_days 空：这家公司不自动收货');

-- =============================================================================
-- 赊账：申请、同意、天数快照、额度
-- =============================================================================
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.request_credit_terms(%L, %L, 30)', :'c1', tests.uid('W1'))), 'NOT_ALLOWED', '申请人不能申请赊账');
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.request_credit_terms(%L, %L, 10)', :'c1', tests.uid('W1'))), 'INVALID_DAYS', '天数只能选 7 / 14 / 30 / 45 / 60');
select public.request_credit_terms(:'c1', tests.uid('W1'), 30, 60000) as t1 \gset
select is((:'t1'::jsonb ->> 'status') || '/' || (:'t1'::jsonb ->> 'credit_days') || '/' || (:'t1'::jsonb ->> 'pending_credit_days'),
  'requested/0/30', '申请了：批发商同意以前还是 0 天');
select is(tests.wnotes('W1', 'credit_terms_requested'), 1, '通知批发商');
select tests.login_as(tests.uid('seller2'));
select is(tests.error_of(format('select public.respond_credit_terms(%L, %L, true)', :'c1', tests.uid('W1'))), 'NOT_ALLOWED', '别家批发商不能回');
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.respond_credit_terms(%L, %L, true)', :'c1', tests.uid('W1'))), 'NOT_ALLOWED', '公司不能自己同意');
select tests.login_as(tests.uid('seller1'));
select is((public.get_seller_procurement_home(tests.uid('W1')) -> 'counts' ->> 'credit_requests'), '1', '批发商首页看到 1 个赊账申请');
select is((public.list_credit_terms(null, tests.uid('W1')) -> 0 ->> 'company_name'), 'Grand Hotel JB', '看得到是哪家公司');
select public.respond_credit_terms(:'c1', tests.uid('W1'), true, 45, 70000) as t2 \gset
select is((:'t2'::jsonb ->> 'status') || '/' || (:'t2'::jsonb ->> 'credit_days') || '/' || (:'t2'::jsonb ->> 'credit_limit_sen')
  || '/' || (:'t2'::jsonb ->> 'has_pending'), 'approved/45/70000/false', '同意（可以改）：45 天、额度 RM700');
select is(tests.notes('finance', 'credit_terms_decided') || '/' || tests.notes('admin', 'credit_terms_decided'), '1/1', '通知公司 admin、finance');
select is(tests.error_of(format('select public.respond_credit_terms(%L, %L, true)', :'c1', tests.uid('W1'))), 'TERMS_NOT_FOUND', '没有等回的申请');
-- 已经有条件时再申请：旧条件照用；不同意也照旧
select tests.login_as(tests.pu('admin'));
select is(public.request_credit_terms(:'c1', tests.uid('W1'), 60, null) ->> 'status' || '/'
  || (public.list_credit_terms(:'c1') -> 0 ->> 'credit_days'), 'approved/45', '再申请 60 天：批发商回之前旧的 45 天照用');
select tests.login_as(tests.uid('seller1'));
select is(public.respond_credit_terms(:'c1', tests.uid('W1'), false) ->> 'status' || '/'
  || (public.list_credit_terms(null, tests.uid('W1')) -> 0 ->> 'credit_days'), 'approved/45', '不同意新的：原来的条件照旧');
-- 采购单快照天数；到期日
select tests.mk_po(:'site1', 'P1:2') as r7 \gset
select (tests.po(:'r7', 'W1')).id as po_c \gset
select is((tests.pos(:'po_c')).credit_days, 45, '发采购单时快照赊账天数');
select tests.login_as(tests.uid('seller1'));
select public.confirm_order((tests.pos(:'po_c')).order_id) is not null as _ \gset
select is((public.get_order((tests.pos(:'po_c')).order_id) -> 'purchase_order' ->> 'credit_days'), '45', '批发商的订单页看到赊账 45 天');
select tests.login_as(tests.pu('req'));
select public.post_goods_receipt(:'po_c', tests.rl(:'po_c', 'P1:2')) is not null as _ \gset
select tests.login_as(tests.uid('seller1'));
select public.create_invoice_from_po(:'po_c') as inv_c30 \gset
select is((select due_date - invoice_date from tests.inv(:'inv_c30')), 45, '发票到期日 = 发票日期 + 45 天');
select public.submit_supplier_invoice(:'inv_c30') is not null as _ \gset
-- 额度 RM700：已批没付的发票（17000 + 17000）+ 发出还没批发票的采购单（po_n 8500 + 运费 800、po_c 17000）= 60300，再发 17000 就超过
select tests.login_as(tests.pu('finance'));
select is((public.list_credit_terms(:'c1') -> 0 ->> 'exposure_sen'), '60300', '额度用了多少：已批没付的发票 + 发出了还没开（批）发票的采购单');
select tests.mk_po(:'site1', 'P1:2,P4:1') as r8 \gset
select is((select count(*)::int from public.purchase_orders where requisition_id = :'r8') || '/'
  || (select status from public.requisitions where id = :'r8'), '1/partially_ordered', '超过额度的那一家不发（另一家照发）');
select is(tests.upayload('admin', 'po_issue_blocked') ->> 'reason', 'CREDIT_LIMIT_EXCEEDED', '通知 admin：CREDIT_LIMIT_EXCEEDED');
-- 撤销：只影响之后的采购单
select tests.login_as(tests.pu('finance'));
select is(public.revoke_credit_terms(:'c1', tests.uid('W1')) ->> 'status', 'revoked', '公司可以撤销');
select tests.login_as(tests.pu('admin'));
select jsonb_array_length(public.issue_purchase_orders(:'r8') -> 'purchase_orders') as issued_n \gset
select is(:'issued_n' || '/' || (tests.po(:'r8', 'W1')).credit_days || '/' || (tests.pos(:'po_c')).credit_days, '1/0/45',
  '撤销后没有额度了：发得出去，0 天；已经发的照原来的 45 天');

-- =============================================================================
-- 月结单、付款
-- =============================================================================
select tests.login_as(tests.pu('finance'));
select public.approve_supplier_invoice(:'inv_c30') is not null as _ \gset
select is(tests.error_of('select public.generate_supplier_statements()'), 'NOT_ALLOWED', '月结单是定时任务开的');
select tests.logout();
select is(public.generate_supplier_statements(), 0, '上个月底以前没有已批的发票：不开');
select is(public.generate_supplier_statements(public.today_myt()), 2, '这个月：每对（公司、批发商）一张');
select is(public.generate_supplier_statements(public.today_myt()), 0, '再跑一次不会多开');
select (select id from public.supplier_statements where wholesaler_id = tests.uid('W1')) as st_w1 \gset
select is((select invoice_count || '/' || total_sen || '/' || paid_sen || '/' || due_sen || '/' || status
  from public.supplier_statements where id = :'st_w1'), '3/51000/0/51000/issued', 'W1：三张已批没付的发票');
select ok((select statement_no ~ '^ST[0-9]{4}-[0-9]{4}$' from public.supplier_statements where id = :'st_w1'), '月结单编号');
select is((select count(*)::int from public.supplier_statement_lines sl join public.supplier_invoices si on si.id = sl.invoice_id
  where si.status <> 'approved'), 0, '作废 / 有疑问 / 还没批的发票不列进去');
select is(tests.notes('finance', 'statement_issued') || '/' || tests.wnotes('W1', 'statement_issued'), '2/1', '通知 finance 和批发商');

select tests.login_as(tests.pu('admin'));
select is(jsonb_array_length(public.list_supplier_statements(:'c1')), 2, '公司 admin 看得到月结单');
select tests.login_as(tests.pu('approver'));
select is(tests.error_of(format('select public.record_supplier_payment(%L, %L, 20000, public.today_myt(), %L)', :'c1', tests.uid('W1'), 'IBG 1')),
  'NOT_ALLOWED', '记录付款是 finance 的事');
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.list_supplier_statements(%L)', :'c1')), 'NOT_ALLOWED', '申请人看不到月结单');
select is((select count(*)::int from public.supplier_statements) || '/' || (select count(*)::int from public.supplier_invoices)
  || '/' || (select count(*)::int from public.company_supplier_terms), '0/0/0', 'RLS：申请人读不到月结单、发票、赊账条件');
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.record_supplier_payment(%L, %L, 0, public.today_myt(), null)', :'c1', tests.uid('W1'))),
  'INVALID_AMOUNT', '金额要大过 0');
select public.record_supplier_payment(:'c1', tests.uid('W1'), 20000, public.today_myt(), 'IBG 8891', :'st_w1') ->> 'id' as pay1 \gset
select is((select paid_sen from public.supplier_statements where id = :'st_w1') || '/' || tests.wnotes('W1', 'supplier_payment_recorded'),
  '0/1', '记录了付款：批发商确认以前不算；通知批发商去确认');
select is(tests.error_of(format('select public.confirm_supplier_payment(%L)', :'pay1')), 'NOT_ALLOWED', '公司不能自己确认');
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format('select public.confirm_supplier_payment(%L)', :'pay1')), 'NOT_ALLOWED', '别家批发商不能确认');
select tests.login_as(tests.uid('seller1'));
select is((public.get_seller_procurement_home(tests.uid('W1')) -> 'counts' ->> 'payments_to_confirm') || '/'
  || (public.get_seller_procurement_home(tests.uid('W1')) -> 'counts' ->> 'statements'), '1/1', '批发商首页：1 笔付款等确认、1 张月结单');
select is(tests.error_of(format($$select public.dispute_supplier_payment(%L, '')$$, :'pay1')), 'INVALID_NOTE', '说没收到要写原因');
select is(public.dispute_supplier_payment(:'pay1', '还没看到进账') ->> 'status', 'disputed', '批发商说没收到');
select is(tests.notes('finance', 'supplier_payment_disputed'), 1, '通知 finance');
select is(public.confirm_supplier_payment(:'pay1') ->> 'status', 'confirmed', '之后收到了：确认');
select is((select string_agg(si.invoice_no || ':' || si.paid_sen || ':' || si.status, ',' order by si.due_date, si.invoice_no)
  from public.supplier_invoices si where si.wholesaler_id = tests.uid('W1') and si.status in ('approved', 'paid')),
  'W1-0001:17000:paid,W1-0002:3000:approved,' || (tests.inv(:'inv_c30')).invoice_no || ':0:approved',
  '从最早到期的发票开始扣：第一张付清（paid），第二张扣 3000，45 天后才到期的还没扣');
select is((select paid_sen || '/' || due_sen || '/' || status from public.supplier_statements where id = :'st_w1'), '20000/31000/issued',
  '月结单：付了 20000，还欠 31000');
select is(public.confirm_supplier_payment(:'pay1') ->> 'status' || '/' || (tests.inv(:'inv2')).paid_sen, 'confirmed/3000', '确认按两次：不会扣两次');
select is(tests.error_of(format($$select public.dispute_supplier_payment(%L, 'x')$$, :'pay1')), 'INVALID_VALUE:confirmed', '确认了就不能说没收到');
select tests.login_as(tests.pu('finance'));
select public.record_supplier_payment(:'c1', tests.uid('W1'), 32000, public.today_myt(), 'IBG 8892') ->> 'id' as pay2 \gset
select tests.login_as(tests.uid('seller1'));
select is(public.confirm_supplier_payment(:'pay2') ->> 'unallocated_sen', '1000', '多付的 RM10 记在 unallocated');
select is((select paid_sen || '/' || due_sen || '/' || status || '/' || (settled_at is not null) from public.supplier_statements where id = :'st_w1'),
  '51000/0/settled/true', '付清 → settled');
select is((select count(*)::int from public.supplier_invoices where wholesaler_id = tests.uid('W1') and status = 'paid'), 3, '三张发票都 paid');
select is(jsonb_array_length(public.get_supplier_statement(:'st_w1') -> 'lines') || '/'
  || jsonb_array_length(public.get_supplier_statement(:'st_w1') -> 'payments'), '3/2', '月结单页：发票和付款记录');
select is((select count(*)::int from public.supplier_statements) || '/' || (select count(*)::int from public.supplier_payments), '1/2',
  'RLS：批发商只读得到自己的月结单、付款');
select tests.login_as(tests.uid('seller2'));
select is(tests.error_of(format('select public.get_supplier_statement(%L)', :'st_w1')), 'NOT_ALLOWED', '别家批发商打不开');
select is(tests.error_of(format('select public.list_supplier_invoices(%L, null)', :'c1')), 'NOT_ALLOWED', '也不能列这家公司的发票');
-- Starter 也有月结单；没有 statements 功能的公司不开（这里只确认功能代码在方案里）
select ok(public.company_has_feature(:'c1', 'statements'), '公司方案有月结单功能');

-- =============================================================================
-- AI 读送货单 / 发票：文件、占位、用量、草稿
-- =============================================================================
select tests.mk_po(:'site1', 'P4:5') as r9 \gset
select (tests.po(:'r9', 'W3')).id as po_d \gset
select tests.login_as(tests.uid('seller3'));
select public.confirm_order((tests.pos(:'po_d')).order_id) is not null as _ \gset
select is(tests.error_of(format($$select public.create_procurement_document('delivery_order', %L, %L, 'image')$$, :'po_d',
  'wholesaler/' || tests.uid('W3') || '/delivery_order/a.jpg')), 'NOT_ALLOWED', '送货单是公司收货的人拍的');
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.create_procurement_document('delivery_order', %L, %L, 'image')$$, :'po_d',
  'company/' || :'c2' || '/delivery_order/a.jpg')), 'INVALID_VALUE:file_path', '档案要在自己公司的文件夹');
select is(tests.error_of(format($$select public.create_procurement_document('quote', %L, %L, 'image')$$, :'po_d',
  'company/' || :'c1' || '/quote/a.jpg')), 'INVALID_VALUE:kind', '这一期只有发票和送货单');
select public.create_procurement_document('delivery_order', :'po_d', 'company/' || :'c1' || '/delivery_order/a.jpg', 'image') as doc1 \gset
select is(public.get_procurement_document(:'doc1') ->> 'status', 'processing', '登记好了，等 AI');
select is((select count(*)::int from public.procurement_documents), 1, 'RLS：上传的那一方读得到');
select tests.login_as(tests.uid('seller3'));
select is((select count(*)::int from public.procurement_documents), 0, '对方读不到');
select tests.logout();
select is(public.reserve_procurement_ai_run('delivery_order', :'doc1', tests.pu('other'), gen_random_uuid()) ->> 'result', 'not_member',
  '占位：不是上传那一方的人');
select is(public.reserve_procurement_ai_run('invoice', :'doc1', tests.pu('req'), gen_random_uuid()) ->> 'result', 'not_found',
  '种类对不上');
select 'bbbbbbbb-1111-4000-8000-000000000001'::uuid as run1 \gset
select public.reserve_procurement_ai_run('delivery_order', :'doc1', tests.pu('req'), :'run1') as rs1 \gset
select is((:'rs1'::jsonb ->> 'result') || '/' || (:'rs1'::jsonb ->> 'file_type') || '/' || (:'rs1'::jsonb ->> 'file_path'),
  'ok/image/company/' || :'c1' || '/delivery_order/a.jpg', '占到了：回传档案在哪');
select is(public.reserve_procurement_ai_run('delivery_order', :'doc1', tests.pu('req'), gen_random_uuid()) ->> 'result', 'already_running',
  '已经有人在跑');
select is((public.get_procurement_doc_context(:'doc1') -> 'lines' -> 0 ->> 'ref') || '/'
  || (public.get_procurement_doc_context(:'doc1') -> 'lines' -> 0 ->> 'ordered_qty') || '/'
  || (public.get_procurement_doc_context(:'doc1') ->> 'supplier_name'), 'P1/5/W3 特别比例', '给 AI 的采购单行（P1…）');
select public.apply_procurement_doc(:'run1', '{"do_no": " DO-55 ", "lines": [
  {"po_line_ref": "P1", "description": "16oz cup", "qty": 99, "confidence": 0.9},
  {"po_line_ref": "P7", "description": "别的东西", "qty": 2, "confidence": 0.5}], "unreadable": []}', '{"model": "m"}') as ap1 \gset
select is((:'ap1'::jsonb ->> 'result') || '/' || (:'ap1'::jsonb -> 'document' ->> 'status') || '/'
  || (:'ap1'::jsonb -> 'document' -> 'draft' ->> 'do_no') || '/' || (:'ap1'::jsonb -> 'document' -> 'draft' -> 'lines' -> 0 ->> 'qty')
  || '/' || (:'ap1'::jsonb -> 'document' -> 'draft' -> 'lines' -> 0 ->> 'doc_qty')
  || '/' || jsonb_array_length(:'ap1'::jsonb -> 'document' -> 'draft' -> 'unmatched'), 'ok/review/DO-55/5/99/1',
  '送货单预填：数量夹在还没收的范围里（AI 读成 99，只订了 5）；对不到的行另外列');
select is((select count(*)::int from public.goods_receipts where purchase_order_id = :'po_d') || '/' || (tests.pos(:'po_d')).status,
  '0/acknowledged', 'AI 只预填：没有建收货单、状态没变');
select is(public.apply_procurement_doc(:'run1', '{"lines": []}') ->> 'result', 'stale', '同一次不能写两次');
select tests.login_as(tests.pu('req'));
select is(public.get_procurement_document(:'doc1') -> 'draft' -> 'lines' -> 0 ->> 'order_item_id', tests.item(:'po_d', 'P4')::text,
  '画面读得到预填（对到采购单的哪一行）');
select public.post_goods_receipt(:'po_d', tests.rl(:'po_d', 'P4:5')) is not null as _ \gset

-- 发票照片（批发商上传）→ 发票草稿
select tests.login_as(tests.uid('seller3'));
select public.create_procurement_document('invoice', :'po_d', 'wholesaler/' || tests.uid('W3') || '/invoice/b.pdf', 'pdf') as doc2 \gset
select tests.logout();
select 'bbbbbbbb-1111-4000-8000-000000000002'::uuid as run2 \gset
select is(public.reserve_procurement_ai_run('invoice', :'doc2', tests.uid('seller3'), :'run2') ->> 'result', 'ok', '批发商的文件：占位');
select public.apply_procurement_doc(:'run2', '{"invoice_no": "W3-B", "invoice_date": "not a date", "total_sen": 99999, "shipping_sen": 500,
  "tax_sen": -5, "lines": [
    {"po_line_ref": "P1", "description": "cup", "qty": 5, "unit_price_sen": null, "line_total_sen": 41000},
    {"po_line_ref": null, "description": "Pallet deposit", "qty": null, "unit_price_sen": 1500, "line_total_sen": null}]}') as ap2 \gset
select (:'ap2'::jsonb -> 'document' ->> 'result_ref')::uuid as inv_ai \gset
select is((select status || '/' || source || '/' || coalesce(invoice_no, 'null') || '/' || goods_sen || '/' || shipping_sen || '/' || tax_sen
  || '/' || total_sen || '/' || (invoice_date = public.today_myt()) from tests.inv(:'inv_ai')),
  'draft/seller_app/null/42500/500/0/43000/true',
  'AI 的发票只是草稿：号码用过就留空、日期看不懂用今天、负数当 0、货价和总额是这里算的（不信 AI 写的总额）');
select is((:'ap2'::jsonb -> 'document' -> 'draft' ->> 'total_mismatch') || '/' || (select string_agg(qty || 'x' || unit_price_sen, ',' order by line_no)
  from public.supplier_invoice_lines where invoice_id = :'inv_ai'), 'true/5x8200,1x1500',
  '单价没读到：用行总额 ÷ 数量；数量没读到：1；文件上的总额对不上会提醒');
select tests.login_as(tests.pu('finance'));
select is(jsonb_array_length(public.list_supplier_invoices(:'c1', null, '{draft}')), 0, '草稿公司看不到：要批发商看过送出');
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format('select public.submit_supplier_invoice(%L)', :'inv_ai')), 'INVALID_VALUE:invoice_no', '没有号码不能送出');
select public.save_supplier_invoice(:'inv_ai', null, '{"invoice_no": "W3-E", "shipping_sen": 0}', tests.il(:'po_d', 'P4:5:8200')) is not null as _ \gset
select is(public.submit_supplier_invoice(:'inv_ai') ->> 'status' || '/' || tests.doc(:'doc2'),
  'matched/applied/null', '人改好送出：照样对账；文件标成用过了（applied）');

-- 失败、卡住、用量
select tests.login_as(tests.uid('seller3'));
select public.create_procurement_document('invoice', :'po_d', 'wholesaler/' || tests.uid('W3') || '/invoice/c.jpg', 'image') as doc3 \gset
select is(tests.error_of(format($$select public.mark_procurement_document_failed(%L, 'HACK')$$, :'doc3')), 'INVALID_VALUE:code', 'App 只能写那三个代码');
select tests.logout();
select 'bbbbbbbb-1111-4000-8000-000000000003'::uuid as run3 \gset
select public.reserve_procurement_ai_run('invoice', :'doc3', tests.uid('seller3'), :'run3') is not null as _ \gset
select is(public.fail_procurement_doc(:'run3', 'AI_REFUSED') || '/' || tests.doc(:'doc3'),
  'true/failed/AI_REFUSED', 'AI 失败：文件标 failed');
select is(public.reserve_procurement_ai_run('invoice', :'doc3', tests.uid('seller3'), gen_random_uuid()) ->> 'result', 'not_processing', '失败的不能再跑');
select tests.login_as(tests.uid('seller3'));
select public.create_procurement_document('invoice', :'po_d', 'wholesaler/' || tests.uid('W3') || '/invoice/d.jpg', 'image') as doc4 \gset
select is(public.mark_procurement_document_failed(:'doc4', 'NETWORK') ->> 'status', 'failed', 'App 叫不到 AI：自己标失败');
select public.create_procurement_document('invoice', :'po_d', 'wholesaler/' || tests.uid('W3') || '/invoice/e.jpg', 'image') as doc5 \gset
select tests.logout();
alter table public.procurement_documents disable trigger procurement_documents_updated_at;
update public.procurement_documents set updated_at = now() - interval '16 minutes' where id = :'doc5';
alter table public.procurement_documents enable trigger procurement_documents_updated_at;
select is(public.fail_stuck_procurement_docs() || '/' || tests.doc(:'doc5'),
  '1/failed/START_FAILED', '卡住 15 分钟没人跑的文件 → START_FAILED');
insert into public.procurement_ai_runs (run_id, kind, wholesaler_id, ref_id)
select gen_random_uuid(), 'invoice', tests.uid('W3'), :'doc3' from generate_series(1, 8);
select tests.login_as(tests.uid('seller3'));
select public.create_procurement_document('invoice', :'po_d', 'wholesaler/' || tests.uid('W3') || '/invoice/f.jpg', 'image') as doc6 \gset
select tests.logout();
select public.reserve_procurement_ai_run('invoice', :'doc6', tests.uid('seller3'), gen_random_uuid()) as q1 \gset
select ok((:'q1'::jsonb ->> 'result') = 'quota' and (:'q1'::jsonb ->> 'window') = '10min' and (:'q1'::jsonb ->> 'retry_after_sec')::int between 1 and 600,
  '用量：每家批发商 10 分钟 10 次（告诉画面要等多久）');
select is(public.reserve_procurement_ai_run('requisition_brief', :'r9', tests.pu('approver'), gen_random_uuid()) ->> 'result', 'ok',
  '公司的审批说明用量另外算（照旧）');

-- =============================================================================
-- 客服代操作、公司停了
-- =============================================================================
select tests.login_as(tests.uid('admin'));
select is(public.get_purchase_order(:'po_d') ->> 'status', 'received', '客服看得到');
select is((public.get_purchase_order(:'po_d') -> 'actions' ->> 'can_close'), 'true', '客服可以代关');
select public.close_purchase_order(:'po_d', '客服代关') is not null as _ \gset
select is((select count(*)::int from public.audit_logs where acting_for_company_id = :'c1' and action = 'close_purchase_order'
  and actor_id = tests.uid('admin')), 1, '客服代操作写 audit_logs');
select public.admin_set_company_status(:'c1', 'suspended', '测试') is not null as _ \gset
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.post_goods_receipt(%L, %L)', :'po_m', tests.rl(:'po_m', 'P4:1'))), 'COMPANY_SUSPENDED',
  '停权的公司不能收货');
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.record_supplier_payment(%L, %L, 100, public.today_myt(), null)', :'c1', tests.uid('W1'))),
  'COMPANY_SUSPENDED', '也不能记付款');

-- =============================================================================
-- Storage
-- =============================================================================
select tests.logout();
select to_regnamespace('storage') is null as fake_storage \gset
\if :fake_storage
select is(public._setup_procurement_storage(), false, '没有 storage schema：跳过');
create schema storage;
create table storage.buckets (
  id text primary key, name text not null, public boolean not null default false,
  file_size_limit bigint, allowed_mime_types text[]
);
create table storage.objects (
  id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets (id),
  name text not null, owner uuid default auth.uid()
);
alter table storage.objects enable row level security;
create function storage.foldername(name text) returns text[] language plpgsql as $$
declare
  _parts text[];
begin
  select string_to_array(name, '/') into _parts;
  return _parts[1:array_length(_parts, 1) - 1];
end;
$$;
grant usage on schema storage to authenticated;
grant select, insert, update, delete on storage.objects to authenticated;
grant select on storage.buckets to authenticated;
select ok(public._setup_procurement_storage() and public._setup_procurement_storage(), '有 storage：建 bucket 和规则（可以重复跑）');
select is((select public || ':' || file_size_limit from storage.buckets where id = 'procurement-docs'), 'false:10485760', '私人，10 MB');
select tests.login_as(tests.pu('req'));
select lives_ok(format('insert into storage.objects (bucket_id, name) values (%L, %L)', 'procurement-docs',
  'company/' || :'c1' || '/delivery_order/a.jpg'), '公司成员上传到自己公司的文件夹');
select throws_ok(format('insert into storage.objects (bucket_id, name) values (%L, %L)', 'procurement-docs',
  'company/' || :'c2' || '/delivery_order/a.jpg'), '42501', null, '不能上传到别家公司的文件夹');
select tests.login_as(tests.uid('seller1'));
select is((select count(*)::int from storage.objects where bucket_id = 'procurement-docs'), 1,
  '那家批发商读得到收货单用到的照片（can_read_procurement_object）');
select tests.login_as(tests.uid('seller2'));
select is((select count(*)::int from storage.objects where bucket_id = 'procurement-docs'), 0, '别家批发商读不到');
\else
select ok(public._setup_procurement_storage(), '有 storage：建 bucket 和规则（可以重复跑）');
select is((select public || ':' || file_size_limit from storage.buckets where id = 'procurement-docs'), 'false:10485760', '私人，10 MB');
select skip('真的 Storage：上传 / 读取的规则要经过 Storage API，在这里不测', 5);
\endif

select * from finish();
rollback;
