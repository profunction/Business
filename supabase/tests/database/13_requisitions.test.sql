-- 第八步第 2 期：申请单、审批、审批助手、采购单。
-- 选规则（金额 / 分类 / 分店 / 预算 / 优先）、多层顺序、不能批自己、一人一层、同时按、退回再送、自动批准被 high 警告挡下；
-- 每一种警告（拆单：3 张各 RM4,845、限额 RM5,000）；发采购单拆成每家一张、价钱涨了要重新审批、看不到价钱的不能加；
-- 批发商看到的是普通订单 + 采购单号；买方不能直接取消 / 收货；AI 的资料、用量、快取；通知；权限
begin;
\ir _helpers.psql
select plan(214);
select tests.setup_world();

insert into auth.users (id, phone, raw_user_meta_data) values
  ('aaaaaaaa-0000-4000-8000-000000000201', '60133000201', '{"full_name": "Admin Lim"}'),     -- co_admin：注册公司
  ('aaaaaaaa-0000-4000-8000-000000000202', '60133000202', '{"full_name": "Approver One"}'),  -- approver（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000203', '60133000203', '{"full_name": "Finance Raj"}'),   -- finance
  ('aaaaaaaa-0000-4000-8000-000000000204', '60133000204', '{"full_name": "Req Aisyah"}'),    -- requester（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000205', '60133000205', '{"full_name": "Req Two"}'),       -- requester（只管分店 2）
  ('aaaaaaaa-0000-4000-8000-000000000206', '60133000206', '{"full_name": "Approver Two"}'),  -- approver（只管分店 2）
  ('aaaaaaaa-0000-4000-8000-000000000207', '60133000207', '{"full_name": "Other Admin"}');   -- 别家公司
create function tests.pu(p text) returns uuid language sql immutable as $$
  select (case p
    when 'admin' then 'aaaaaaaa-0000-4000-8000-000000000201'
    when 'approver' then 'aaaaaaaa-0000-4000-8000-000000000202'
    when 'finance' then 'aaaaaaaa-0000-4000-8000-000000000203'
    when 'req' then 'aaaaaaaa-0000-4000-8000-000000000204'
    when 'req2' then 'aaaaaaaa-0000-4000-8000-000000000205'
    when 'approver2' then 'aaaaaaaa-0000-4000-8000-000000000206'
    when 'other' then 'aaaaaaaa-0000-4000-8000-000000000207'
  end)::uuid;
$$;
create function tests.pid(p text) returns uuid language sql immutable as $$
  select coalesce(tests.uid(p), case p when 'P8' then 'eeeeeeee-0000-4000-8000-000000000108'::uuid end);
$$;
-- 用这个人的身份开一张草稿、放进行（[{product, qty}] 的简写：'P1:2,P4:1'）
create function tests.mk_req(p_user text, p_shop uuid, p_items text) returns uuid language plpgsql as $$
declare
  v uuid;
begin
  perform tests.login_as(tests.pu(p_user));
  v := public.create_requisition(p_shop);
  perform public.save_requisition_lines(v, (
    select jsonb_agg(jsonb_build_object('kind', 'catalog', 'product_id', tests.pid(split_part(x, ':', 1)),
                                        'qty', split_part(x, ':', 2)::int))
    from unnest(string_to_array(p_items, ',')) x));
  return v;
end;
$$;
-- 照画面上看到的总额送出；回传状态
create function tests.submit(p_id uuid) returns text language sql as $$
  select public.submit_requisition(p_id, (public.get_requisition(p_id) -> 'quote' ->> 'total_sen')::int) ->> 'status';
$$;
create function tests.req(p_id uuid) returns public.requisitions language sql stable security definer as $$
  select * from public.requisitions where id = p_id;
$$;
-- 警告：'code:severity[:line_no]'，照顺序用逗号接起来
create function tests.flags(p_id uuid) returns text language sql stable security definer as $$
  select coalesce(string_agg(f.value ->> 'code' || ':' || (f.value ->> 'severity') || coalesce(':' || (f.value ->> 'line_no'), ''),
                             ',' order by f.ord), '')
  from public.requisitions r, jsonb_array_elements(r.insights -> 'flags') with ordinality as f(value, ord)
  where r.id = p_id;
$$;
create function tests.flag(p_id uuid, p_code text) returns jsonb language sql stable security definer as $$
  select f from public.requisitions r, jsonb_array_elements(r.insights -> 'flags') f
  where r.id = p_id and f ->> 'code' = p_code limit 1;
$$;
create function tests.steps(p_id uuid) returns text language sql stable security definer as $$
  select coalesce(string_agg(a.step_no || ':' || coalesce(a.approver_role::text, 'user') || ':' || a.decision, ',' order by a.step_no), '')
  from public.requisition_approvals a where a.requisition_id = p_id;
$$;
create function tests.notes(p_user text, p_event text) returns int language sql stable security definer as $$
  select count(*)::int from public.notifications n where n.user_id = tests.pu(p_user) and n.event_type = p_event;
$$;
create function tests.po_of(p_req uuid, p_wholesaler text) returns public.purchase_orders language sql stable security definer as $$
  select * from public.purchase_orders po
  where po.requisition_id = p_req and po.wholesaler_id = tests.uid(p_wholesaler)
  order by po.issued_at desc, po.po_no desc limit 1;
$$;
create function tests.line(p_req uuid, p_product text) returns text language sql stable security definer as $$
  select status || '/' || coalesce(purchase_order_id::text, 'null') from public.requisition_lines
  where requisition_id = p_req and product_id = tests.uid(p_product);
$$;
create function tests.rule_name(p_req uuid) returns text language sql stable security definer as $$
  select coalesce((select a.name from public.approval_rules a join public.requisitions r on r.rule_id = a.id where r.id = p_req), 'default');
$$;
create function tests.bench(p_item uuid) returns jsonb language sql stable security definer as $$
  select public._benchmark_for(p_item, 'bbbbbbbb-0000-4000-8000-000000000001');
$$;
grant execute on all functions in schema tests to anon, authenticated, service_role;

-- 公司、两个分店、成员
select tests.login_as(tests.pu('admin'));
select public.register_company('Grand Hotel JB', 'hotel', 'bbbbbbbb-0000-4000-8000-000000000001', null, null,
  jsonb_build_object('name', '中央厨房', 'zone_id', tests.uid('Z1'))) as c1 \gset
select (select id from public.shops where company_id = :'c1') as site1 \gset
select public.add_company_site(:'c1', '宴会厅', tests.uid('Z1'), null, null, null) as site2 \gset
select public.invite_company_member(:'c1', '0133000202', '{approver}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0133000203', '{finance}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0133000204', '{requester}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0133000205', '{requester}', false, array[:'site2']::uuid[]) is not null as _ \gset
select public.invite_company_member(:'c1', '0133000206', '{approver}', false, array[:'site2']::uuid[]) is not null as _ \gset
select public.update_company(:'c1', '{"auto_issue_po": false}') is not null as _ \gset
select tests.login_as(tests.pu('other'));
select public.register_company('Other Co', 'factory', 'bbbbbbbb-0000-4000-8000-000000000001') as c2 \gset
select public.add_company_site(:'c2', 'Other 厂', tests.uid('Z1'), null, null, null) as site_other \gset

-- =============================================================================
-- 表、权限
-- =============================================================================
select ok(
  not exists (
    select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity
      and c.relname in ('company_budgets', 'approval_rules', 'approval_rule_steps', 'requisitions', 'requisition_lines',
        'requisition_approvals', 'requisition_events', 'purchase_orders', 'procurement_ai_runs')),
  '新表都开了 RLS');
select ok(
  not exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in ('_quote_items', '_insert_orders', 'create_requisition', 'save_requisition_lines', 'add_to_requisition',
        'get_requisition', 'list_requisitions', 'list_my_approvals', 'submit_requisition', 'approve_requisition',
        'return_requisition', 'reject_requisition', 'cancel_requisition', 'issue_purchase_orders', '_issue_purchase_orders',
        'get_purchase_order', 'list_purchase_orders', 'cancel_purchase_order', 'set_approval_rules', 'get_approval_rules',
        'set_company_budgets', 'get_budget_status', '_requisition_insights', '_benchmark_for', '_set_order_status',
        'get_requisition_ai_input', 'save_requisition_ai_summary', 'reserve_procurement_ai_run', '_start_approval')
      and (has_function_privilege('anon', p.oid, 'execute') or not p.prosecdef
           or not coalesce(array_to_string(p.proconfig, ',') like '%search_path=%', false))),
  '新函数：security definer、固定 search_path、anon 不能叫');
select ok(
  not has_function_privilege('authenticated', 'public._issue_purchase_orders(uuid, int, boolean)', 'execute')
  and not has_function_privilege('authenticated', 'public._start_approval(uuid, text, text)', 'execute')
  and not has_function_privilege('authenticated', 'public._insert_orders(uuid, public.order_source, public.event_channel, jsonb, text, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._quote_items(uuid, jsonb)', 'execute')
  and not has_function_privilege('authenticated', 'public._set_order_status(uuid, public.order_status, text, public.event_channel, boolean)', 'execute')
  and not has_function_privilege('authenticated', 'public.get_requisition_ai_input(uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.save_requisition_ai_summary(uuid, text, jsonb)', 'execute')
  and not has_function_privilege('authenticated', 'public.reserve_procurement_ai_run(text, uuid, uuid, uuid)', 'execute'),
  '内部函数、只给服务器的函数 App 叫不到');

-- _quote_items 跟购物车报价一模一样（小店）
select tests.logout();
select tests.add_to_cart('S1', 'P1', 2);
select tests.add_to_cart('S1', 'P3', 1);
select is(
  public._quote_items(tests.uid('S1'), jsonb_build_array(
    jsonb_build_object('product_id', tests.uid('P1'), 'qty', 2), jsonb_build_object('product_id', tests.uid('P3'), 'qty', 1))),
  public._quote_cart(tests.uid('S1')), '_quote_items 跟 _quote_cart 的结果一样（包括起订量的问题）');
delete from public.cart_items where shop_id = tests.uid('S1');

-- =============================================================================
-- 草稿：开、改行、加入申请单
-- =============================================================================
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.create_requisition(%L)', :'site1')), 'NOT_ALLOWED', 'finance 不能开申请单');
select tests.login_as(tests.pu('req2'));
select is(tests.error_of(format('select public.create_requisition(%L)', :'site1')), 'NOT_ALLOWED', '不能帮自己管不到的分店开');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format('select public.create_requisition(%L)', :'site1')), 'NOT_ALLOWED', '别家公司的人不能开');
select tests.login_as(tests.uid('buyer1'));
select is(tests.error_of(format('select public.create_requisition(%L)', tests.uid('S1'))), 'SHOP_NOT_FOUND', '小店没有申请单');

select tests.login_as(tests.pu('req'));
select public.create_requisition(:'site1', '厨房补货', public.today_myt() + 3, '早上送') as r1 \gset
select ok((select pr_no ~ '^PR[0-9]{4}-[0-9]{5}$' and status = 'draft' and requested_by = tests.pu('req') from tests.req(:'r1')),
  '草稿：有 PR 编号');
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[{"kind": "catalog", "product_id": "%s", "qty": 0}]')$$,
  :'r1', tests.uid('P1'))), 'INVALID_VALUE:qty', '数量要大过 0');
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[{"kind": "catalog", "product_id": "%s", "qty": 1}]')$$,
  :'r1', tests.uid('P6'))), 'PRODUCT_NOT_FOUND:' || tests.uid('P6'), '没上架的商品不能加');
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[{"kind": "quoted", "description": "x", "qty": 1}]')$$,
  :'r1')), 'INVALID_VALUE:kind', '中标行不能自己加');
select is(tests.error_of(format(
  $$select public.save_requisition_lines(%L, '[{"kind": "catalog", "product_id": "%s", "qty": 1}, {"kind": "catalog", "product_id": "%s", "qty": 2}]')$$,
  :'r1', tests.uid('P1'), tests.uid('P1'))), 'INVALID_VALUE:duplicate_product', '同一样商品只能一行');
select public.save_requisition_lines(:'r1', format(
  '[{"kind": "catalog", "product_id": "%s", "qty": 2, "cost_center": "CC-1"}, {"kind": "catalog", "product_id": "%s", "qty": 1},
    {"kind": "free_text", "description": "不锈钢汤桶 40L", "qty": 3, "unit_price_sen": 12000}]',
  tests.uid('P1'), tests.uid('P3'))::jsonb, '{"title": "厨房补货（改）"}') as g1 \gset
select is((:'g1'::jsonb -> 'lines' -> 0 ->> 'unit_price_sen') || '/' || (:'g1'::jsonb -> 'lines' -> 0 ->> 'wholesaler_name')
  || '/' || (:'g1'::jsonb ->> 'title'), '8500/W1 创始批发商/厨房补货（改）', 'catalog 行的价钱、批发商从商品带；表头可以一起改');
select is((:'g1'::jsonb -> 'quote' ->> 'can_submit') || '/' || (:'g1'::jsonb -> 'quote' ->> 'total_sen') || '/'
  || (:'g1'::jsonb -> 'quote' ->> 'estimate_total_sen'), 'false/54000/36000',
  '报价：W1 17000（免运费）+ W2 的行不到起订量（不算钱，运费 1000）+ 估价 36000；有问题不能送出');
select is(tests.error_of(format('select public.submit_requisition(%L, 54000)', :'r1')) like 'REQUISITION_HAS_PROBLEMS:{%', true,
  '有问题的不能送出（detail = 报价）');
select public.add_to_requisition(:'site1', tests.uid('P3'), 4) = :'r1' as same_draft \gset
select ok(:'same_draft', '加入申请单：加进这个分店我最近的草稿');
select is((select qty from public.requisition_lines where requisition_id = :'r1' and product_id = tests.uid('P3')), 5,
  '已经有这样商品：加数量');
select public.add_to_requisition(:'site2', tests.uid('P2'), 2) as r_site2 \gset
select ok(:'r_site2' <> :'r1' and (select shop_id = :'site2' and status = 'draft' from tests.req(:'r_site2')),
  '另一个分店没有草稿：新建一张');
select is(public.cancel_requisition(:'r_site2', '不要了') ->> 'status', 'cancelled', '申请人可以取消自己的草稿');
select is(tests.error_of(format('select public.add_to_requisition(%L, %L, 1)', :'site_other', tests.uid('P1'))), 'NOT_ALLOWED',
  '别家公司的分店不能加');
select tests.login_as(tests.pu('req2'));
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[]')$$, :'r1')), 'NOT_ALLOWED', '别人的草稿不能改');
select is(tests.error_of(format('select public.get_requisition(%L)', :'r1')), 'NOT_ALLOWED', '别的申请人看不到');
select is(jsonb_array_length(public.list_requisitions(:'c1')), 0, '列表也看不到别人的');

-- =============================================================================
-- 送出：默认一层 approver；批准；发采购单（每家批发商一张）
-- =============================================================================
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.submit_requisition(%L, 1)', :'r1')) like 'PRICE_CHANGED:{%', true,
  '总额对不上 → PRICE_CHANGED（detail = 报价）');
select is(tests.submit(:'r1'), 'pending_approval', '送出 → 等审批');
select is((select total_sen || '/' || goods_total_sen || '/' || shipping_total_sen || '/' || current_step from tests.req(:'r1')),
  '56400/55400/1000/1', '总额 = W1 17000 + W2 2400 + 运费 1000 + 估价 36000');
select is(tests.steps(:'r1'), '1:approver:pending', '没有规则：默认一层 approver');
select is(tests.flags(:'r1'),
  'cheaper_offer_available:medium:2,price_above_benchmark:medium:2,new_supplier:low,new_supplier:low',
  '警告：W2 的杯比基准贵、别家更便宜；两家都是新批发商');
select is((tests.flag(:'r1', 'cheaper_offer_available') -> 'data' ->> 'best_wholesaler_name') || '/'
  || (tests.flag(:'r1', 'cheaper_offer_available') -> 'data' ->> 'best_millisen') || '/'
  || (tests.flag(:'r1', 'cheaper_offer_available') -> 'data' ->> 'chosen_millisen'), 'W3 特别比例/8200/9600',
  '更便宜的那一家和每个基本单位的价钱（millisen）');
select is((tests.bench('bbbbbbbb-0000-4000-8000-000000000041') ->> 'median_millisen') || '/'
  || (tests.bench('bbbbbbbb-0000-4000-8000-000000000041') ->> 'listing_count') || '/'
  || coalesce(tests.bench('bbbbbbbb-0000-4000-8000-000000000042') ->> 'median_millisen', 'null'), '8500/3/null',
  '基准：3 家的中位数；不到 3 家没有基准（待审核的批发商、草稿不算）');
select is(tests.notes('approver', 'pr_submitted') || '/' || tests.notes('admin', 'pr_submitted') || '/'
  || tests.notes('approver2', 'pr_submitted') || '/' || tests.notes('req', 'pr_submitted') || '/' || tests.notes('finance', 'pr_submitted'),
  '1/1/0/0/0', '通知这一层能批的每个人（approver、admin）；管不到这个分店的 approver、申请人、finance 不通知');
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[]')$$, :'r1')), 'INVALID_REQUISITION_STATE:pending_approval',
  '送出后不能改行');
select is((public.get_requisition(:'r1') -> 'actions')::text,
  '{"can_edit": false, "can_issue": false, "can_cancel": true, "can_reject": false, "can_return": false, "can_submit": false, "can_approve": false}',
  '申请人：只能取消');
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r1')), 'CANNOT_APPROVE_OWN', '申请人不能批自己的');

select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r1')), 'NOT_ALLOWED', 'finance 不是这一层的人');
select tests.login_as(tests.pu('approver2'));
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r1')), 'NOT_ALLOWED', '管不到这个分店的 approver 不能批');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r1')), 'NOT_ALLOWED', '别家公司的人不能批');
select tests.login_as(tests.pu('approver'));
select is(jsonb_array_length(public.list_my_approvals()), 1, '轮到我批的：1 张');
select is((public.get_company_context(:'c1') ->> 'pending_approvals')::int, 1, '公司首页的「待我审批」');
select is(tests.error_of(format('select public.approve_requisition(%L, 2)', :'r1')), 'STEP_ALREADY_DECIDED', '层数不对');
select is(tests.error_of(format($$select public.return_requisition(%L, 1, ' ')$$, :'r1')), 'INVALID_NOTE', '退回要写原因');
select is(tests.error_of(format($$select public.reject_requisition(%L, 1, null)$$, :'r1')), 'INVALID_NOTE', '不批要写原因');
select is(public.approve_requisition(:'r1', 1, '可以') ->> 'status', 'approved', '批准 → approved');
select is((select approved_total_sen || '/' || (approved_at is not null) from tests.req(:'r1')), '56400/true', '记下批准的总额');
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r1')), 'STEP_ALREADY_DECIDED', '同一层按第二次（同时按）');
select is(tests.notes('req', 'pr_approved'), 1, '通知申请人：批准了');
select is((select count(*)::int from public.purchase_orders where requisition_id = :'r1'), 0, 'auto_issue_po 关掉：先不发采购单');
select is(tests.error_of(format('select public.issue_purchase_orders(%L)', :'r1')), 'NOT_ALLOWED', 'approver 不能发采购单');

select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format('select public.issue_purchase_orders(%L, 1)', :'r1')) like 'PRICE_CHANGED:{%', true,
  '画面上的总额对不上 → PRICE_CHANGED');
select public.issue_purchase_orders(:'r1', 20400) as iss1 \gset
select is(jsonb_array_length(:'iss1'::jsonb -> 'purchase_orders') || '/' || jsonb_array_length(:'iss1'::jsonb -> 'skipped') || '/'
  || (:'iss1'::jsonb ->> 'status'), '2/0/partially_ordered', '每家批发商一张采购单；free_text 行还在询价 → partially_ordered');
select ok((select po_no ~ '^PO[0-9]{4}-[0-9]{5}$' and status = 'issued' and credit_days = 0 and goods_total_sen = 17000
  and shipping_fee_sen = 0 and issued_by = tests.pu('admin') from tests.po_of(:'r1', 'W1')), '采购单：编号、金额快照、货到付款');
select (tests.po_of(:'r1', 'W1')).order_id as o1 \gset
select (tests.po_of(:'r1', 'W1')).id as po1 \gset
select (tests.po_of(:'r1', 'W2')).id as po2 \gset
select is((select source || '/' || status || '/' || total_sen || '/' || shop_id from public.orders where id = :'o1'),
  'procurement/pending/17000/' || :'site1', '采购单 = 一张普通订单（source = procurement）');
select is((select count(*)::int from public.order_items i join public.requisition_lines l on l.id = i.requisition_line_id
  where i.order_id = :'o1' and l.requisition_id = :'r1' and l.status = 'ordered' and l.purchase_order_id = :'po1'), 1,
  '订单明细连回申请单的行；行变 ordered');
select is((select string_agg(kind || ':' || status, ',' order by line_no) from public.requisition_lines where requisition_id = :'r1'),
  'catalog:ordered,catalog:ordered,free_text:sourcing', 'free_text 行变 sourcing');
select is(tests.notes('req', 'po_issued'), 1, '通知申请人：采购单发出了');
select tests.logout();
select is((select count(*)::int from public.notifications where wholesaler_id = tests.uid('W1') and event_type = 'order_new'
  and payload ->> 'order_id' = :'o1'), 1, '批发商照旧收到新订单通知');
select is((public._notification_order_details(:'o1', 'zh') ->> 'po_no') || '/' || (public._notification_order_details(:'o1', 'zh') ->> 'credit_days'),
  (tests.po_of(:'r1', 'W1')).po_no || '/0', '通知的订单资料多采购单号、赊账天数');
select ok(not (public._notification_order_details(tests.order_of('S1', 'W1'), 'zh') ? 'po_no') or tests.order_of('S1', 'W1') is null,
  '小店的订单没有这两栏');

-- 批发商看到的是普通订单 + 采购单号
select tests.login_as(tests.uid('seller1'));
select is(public.get_order(:'o1') -> 'purchase_order' ->> 'po_no', (tests.po_of(:'r1', 'W1')).po_no, '订单详情有采购单号');
select is(public.get_order(:'o1') -> 'purchase_order' ->> 'company_name', 'Grand Hotel JB', '也看到是哪家公司');
select is((select x -> 'purchase_order' ->> 'po_no' from jsonb_array_elements(public.list_seller_orders(tests.uid('W1'))) x
  where x ->> 'id' = :'o1'), (tests.po_of(:'r1', 'W1')).po_no, '订单列表也有');
select is(public.get_purchase_order(:'po1') ->> 'order_status', 'pending', '批发商可以读自己的采购单');
select is(tests.error_of(format('select public.get_purchase_order(%L)', :'po2')), 'NOT_ALLOWED', '别家批发商的采购单不能读');
select is(tests.error_of(format('select public.get_requisition(%L)', :'r1')), 'NOT_ALLOWED', '批发商看不到申请单');
select is((select count(*)::int from public.requisitions) || '/' || (select count(*)::int from public.purchase_orders), '0/1',
  'RLS：批发商读不到申请单，只读得到自己的采购单');

-- 买方不能直接取消 / 收货；批发商照旧
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.set_order_status(%L, 'cancelled')$$, :'o1')), 'USE_PURCHASE_ORDER',
  '买方不能直接取消有采购单的订单');
select is((public.get_order(:'o1') -> 'actions' ->> 'can_cancel') || '/' || (public.get_order(:'o1') -> 'actions' ->> 'can_mark_received'),
  'false/false', '订单页不给买方「取消」「收到了」');
select is(tests.error_of(format('select public.cancel_purchase_order(%L)', :'po1')), 'NOT_ALLOWED', '申请人不能取消采购单');
select tests.login_as(tests.uid('seller1'));
select is(public.confirm_order(:'o1')::text, 'confirmed', '批发商照旧按确认');
select is((tests.po_of(:'r1', 'W1')).status::text, 'acknowledged', '订单确认 → 采购单 acknowledged');
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.set_order_status(%L, 'delivered')$$, :'o1')), 'USE_GOODS_RECEIPT',
  '买方不能直接按「收到了」（第 3 期开收货单）');
select tests.login_as(tests.uid('seller1'));
select public.set_order_status(:'o1', 'delivering');
select public.set_order_status(:'o1', 'delivered');
select ok((tests.po_of(:'r1', 'W1')).supplier_delivered_at is not null and (tests.po_of(:'r1', 'W1')).status = 'acknowledged',
  '批发商按已送达：只记 supplier_delivered_at');
-- 第 3 期改了：有采购单的订单在已送达时不建佣金，收货完成时才按实收的货建（14_receiving_matching.test.sql）
select is((select count(*)::int from public.commission_records where order_id = :'o1'), 0,
  '有采购单的订单：已送达时还不建佣金（收货完成才建）');
-- 批发商缺货 → 采购单取消、行回到 open
select tests.login_as(tests.uid('seller2'));
select public.set_order_status((select order_id from public.purchase_orders where id = :'po2'), 'out_of_stock');
select is((tests.po_of(:'r1', 'W2')).status::text || '/' || (tests.po_of(:'r1', 'W2')).close_reason, 'cancelled/OUT_OF_STOCK',
  '批发商缺货 → 采购单 cancelled');
select is(tests.line(:'r1', 'P3'), 'open/null', '那几行回到 open，可以重新发');
select is(tests.notes('admin', 'po_issue_blocked'), 1, '通知公司 admin：缺货');
-- admin 重新发（W2 那一家），再取消
select tests.login_as(tests.pu('admin'));
select is((public.get_requisition(:'r1') -> 'actions' ->> 'can_issue'), 'true', '有 open 的行：可以再发');
select jsonb_array_length(public.issue_purchase_orders(:'r1') -> 'purchase_orders') = 1 as _ \gset
select (tests.po_of(:'r1', 'W2')).id as po2b \gset
select ok(:'po2b' <> :'po2' and (tests.po_of(:'r1', 'W2')).status = 'issued', '重新发：新的一张采购单');
select is(tests.error_of(format('select public.cancel_requisition(%L)', :'r1')), 'INVALID_REQUISITION_STATE:partially_ordered',
  '已经有采购单：申请单不能取消');
select is(public.cancel_purchase_order(:'po2b', '改跟别家买') ->> 'status', 'cancelled', 'admin 取消采购单');
select is((select status || '/' || cancel_reason from public.orders where id = (select order_id from public.purchase_orders where id = :'po2b')),
  'cancelled/改跟别家买', '订单也取消（批发商收到取消通知）');
select is(tests.error_of(format('select public.cancel_purchase_order(%L)', :'po2b')), 'INVALID_PO_STATE:cancelled', '已经取消的不能再取消');
select is(tests.error_of(format('select public.cancel_purchase_order(%L)', :'po1')), 'INVALID_PO_STATE:acknowledged',
  '已经送达的不能取消');
select is(jsonb_array_length(public.list_purchase_orders(:'c1')) || '/'
  || jsonb_array_length(public.list_purchase_orders(:'c1', '{cancelled}')) || '/'
  || jsonb_array_length(public.list_purchase_orders(:'c1', null, null, tests.uid('W1'))), '3/2/1', '采购单列表：状态、批发商筛选');
select is(jsonb_array_length(public.list_purchase_orders(:'c1', null, null, null, 2)) || '/'
  || jsonb_array_length(public.list_purchase_orders(:'c1', null, null, null, 2,
       public.list_purchase_orders(:'c1', null, null, null, 2) -> 1 ->> 'cursor')), '2/1', '游标分页');
select is(tests.error_of(format($$select public.list_purchase_orders(%L, null, null, null, 2, 'x')$$, :'c1')), 'INVALID_CURSOR', '游标不对');
select tests.login_as(tests.pu('req2'));
select is(jsonb_array_length(public.list_purchase_orders(:'c1')), 0, '只管分店 2 的人看不到分店 1 的采购单');
select is(tests.error_of(format('select public.get_purchase_order(%L)', :'po1')), 'NOT_ALLOWED', '也读不到');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format('select public.list_purchase_orders(%L)', :'c1')), 'NOT_ALLOWED', '别家公司不能列');
select is((select count(*)::int from public.requisitions) + (select count(*)::int from public.purchase_orders)
  + (select count(*)::int from public.requisition_lines), 0, 'RLS：别家公司什么都读不到');

-- =============================================================================
-- 审批规则：金额、分店、分类、优先；多层；一人一层
-- =============================================================================
select tests.login_as(tests.pu('approver'));
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[]')$$, :'c1')), 'NOT_ALLOWED', '只有 admin 能改规则');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "x", "steps": []}]')$$, :'c1')), 'INVALID_RULES:steps',
  '不是自动批准的规则至少一层');
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "x", "steps": [{"approver_role": "requester"}]}]')$$, :'c1')),
  'INVALID_RULES:step 1', '层的角色不合法');
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "x", "steps": [{"approver_user_id": "%s"}]}]')$$, :'c1',
  tests.pu('other'))), 'INVALID_RULES:step 1 approver', '指定的人要是这家公司的有效成员');
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "x", "min_total_sen": 9, "max_total_sen": 1, "steps": [{"approver_role": "approver"}]}]')$$,
  :'c1')), 'INVALID_RULES:amount', '金额范围不对');
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "x", "shop_ids": ["%s"], "steps": [{"approver_role": "approver"}]}]')$$,
  :'c1', :'site_other')), 'INVALID_RULES:shop_ids', '分店要是自己公司的');
select jsonb_array_length(public.set_approval_rules(:'c1', format('[
  {"name": "宴会厅", "priority": 5, "shop_ids": ["%s"], "steps": [{"approver_user_id": "%s"}]},
  {"name": "RM5,000 以下", "priority": 10, "max_total_sen": 500000, "steps": [{"approver_role": "approver"}]},
  {"name": "大额", "priority": 20, "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]}
]', :'site2', tests.pu('approver2'))::jsonb) -> 'rules') = 3 as _ \gset
select is((select string_agg(name || ':' || (select count(*) from public.approval_rule_steps s where s.rule_id = a.id), ',' order by priority)
  from public.approval_rules a where company_id = :'c1'), '宴会厅:1,RM5,000 以下:1,大额:2', '规则和层存好了');

-- 分店规则优先（priority 小的先比）：指定的人
select tests.mk_req('req2', :'site2', 'P1:2') as r2 \gset
select is(tests.submit(:'r2'), 'pending_approval', '分店 2 的单');
select is(tests.rule_name(:'r2') || '/' || tests.steps(:'r2'),
  '宴会厅/1:user:pending', '选到分店规则（优先 5），一层、指定 approver2');
select tests.login_as(tests.pu('approver'));
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r2')), 'NOT_ALLOWED', '指定了人：别的 approver 不能批');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r2')), 'NOT_ALLOWED', '指定了人：admin 也不能代批');
select tests.login_as(tests.pu('approver2'));
select is(public.reject_requisition(:'r2', 1, '这个月不买') ->> 'status', 'rejected', '指定的人不批 → rejected');
select is(tests.notes('req2', 'pr_rejected'), 1, '通知申请人：不批');
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r2')), 'STEP_ALREADY_DECIDED', '已经决定了');

-- 大额：两层（approver → finance），顺序、一人一层
select tests.mk_req('req', :'site1', 'P1:60') as r3 \gset
select is(tests.submit(:'r3'), 'pending_approval', '大额的单');
select is(tests.rule_name(:'r3') || '/' || tests.steps(:'r3')
  || '/' || ((tests.req(:'r3')).insights -> 'rule' ->> 'steps'), '大额/1:approver:pending,2:finance:pending/2',
  'RM5,100 > RM5,000：选到「大额」，两层');
select tests.login_as(tests.pu('finance'));
select is(jsonb_array_length(public.list_my_approvals(:'c1')), 0, '第 2 层的人还没轮到');
select is(tests.error_of(format('select public.approve_requisition(%L, 2)', :'r3')), 'STEP_ALREADY_DECIDED', '不能跳层');
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r3')), 'NOT_ALLOWED', 'finance 不能批第 1 层');
select tests.login_as(tests.pu('admin'));
select is(public.approve_requisition(:'r3', 1) ->> 'current_step', '2', 'admin 可以批「角色」层 → 轮到第 2 层');
select is(tests.error_of(format('select public.approve_requisition(%L, 1)', :'r3')), 'STEP_ALREADY_DECIDED', '第 1 层已经批了');
select is(tests.error_of(format('select public.approve_requisition(%L, 2)', :'r3')), 'ALREADY_APPROVED_STEP', '同一个人在一张单只能批一层');
select is((public.get_requisition(:'r3') -> 'actions' ->> 'can_approve'), 'false', '画面也不给他批第 2 层');
select is(tests.notes('finance', 'pr_submitted'), 1, '轮到第 2 层：通知 finance（批过第 1 层的 admin 不再通知）');
select tests.login_as(tests.pu('finance'));
select is(jsonb_array_length(public.list_my_approvals(:'c1')), 1, '轮到 finance 了');
select is(public.return_requisition(:'r3', 2, '数量太多，请减') ->> 'status', 'returned', '退回修改');
select is(tests.steps(:'r3') || '/' || coalesce((tests.req(:'r3')).current_step::text, 'null'), '/null', '审批记录清掉重来');
select is(tests.notes('req', 'pr_returned'), 1, '通知申请人：退回');
-- 退回再送
select tests.login_as(tests.pu('req'));
select is((public.get_requisition(:'r3') -> 'actions' ->> 'can_edit'), 'true', '退回的可以改');
select public.save_requisition_lines(:'r3', format('[{"kind": "catalog", "product_id": "%s", "qty": 57}]', tests.uid('P1'))::jsonb) is not null as _ \gset
select is(tests.submit(:'r3'), 'pending_approval', '改好再送出');
select is(tests.rule_name(:'r3') || '/' || tests.steps(:'r3')
  || '/' || (tests.req(:'r3')).total_sen, 'RM5,000 以下/1:approver:pending/484500', '减到 RM4,845：重新选规则，只要一层');
select is(tests.flags(:'r3'), 'split_suspected:high',
  '跟 72 小时内同一个人、同一家批发商的 r1 加起来超过 RM5,000 → 拆单（high）');
select is((tests.flag(:'r3', 'split_suspected') -> 'data' ->> 'combined_total_sen') || '/'
  || (tests.flag(:'r3', 'split_suspected') -> 'data' ->> 'limit_sen') || '/'
  || (tests.flag(:'r3', 'split_suspected') -> 'data' -> 'related' -> 0 ->> 'pr_no'), '540900/500000/' || (tests.req(:'r1')).pr_no,
  '拆单：列出那几张和加起来的总额、限额');
select tests.login_as(tests.pu('approver'));
select is(public.approve_requisition(:'r3', 1) ->> 'status', 'approved', '有 high 警告也可以批（人决定）');

-- 找不到能批的人
select tests.login_as(tests.pu('admin'));
select public.set_approval_rules(:'c1', format('[
  {"name": "找不到人", "priority": 1, "shop_ids": ["%s"], "max_total_sen": 20000, "steps": [{"approver_user_id": "%s"}]},
  {"name": "同一个人两层", "priority": 2, "shop_ids": ["%s"], "steps": [{"approver_user_id": "%s"}, {"approver_user_id": "%s"}]}
]', :'site2', tests.pu('req2'), :'site2', tests.pu('approver2'), tests.pu('approver2'))::jsonb) is not null as _ \gset
select tests.mk_req('req2', :'site2', 'P1:2') as r4 \gset
select is(tests.error_of(format('select public.submit_requisition(%L)', :'r4')), 'NO_ELIGIBLE_APPROVER:1',
  '指定的审批人就是申请人自己 → 送不出去');
select public.save_requisition_lines(:'r4', format('[{"kind": "catalog", "product_id": "%s", "qty": 3}]', tests.uid('P1'))::jsonb) is not null as _ \gset
select is(tests.error_of(format('select public.submit_requisition(%L)', :'r4')), 'NO_ELIGIBLE_APPROVER:2',
  '两层都只有同一个人能批（一人一层）→ 第 2 层找不到人');
select is((tests.req(:'r4')).status::text, 'draft', '送不出去：还是草稿');

-- =============================================================================
-- 拆单：3 张各 RM4,845、限额 RM5,000（同一个申请人、同一个分店、同一家批发商）
-- =============================================================================
select tests.login_as(tests.pu('admin'));
select public.set_approval_rules(:'c1', '[
  {"name": "RM5,000 以下", "priority": 10, "max_total_sen": 500000, "steps": [{"approver_role": "approver"}]},
  {"name": "大额", "priority": 20, "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]}
]'::jsonb) is not null as _ \gset
select public.save_requisition_lines(:'r4', format('[{"kind": "catalog", "product_id": "%s", "qty": 57}]', tests.uid('P1'))::jsonb) is not null as _ \gset
select tests.login_as(tests.pu('req2'));
select tests.submit(:'r4') as st \gset
select is(:'st' || '/' || tests.flags(:'r4'), 'pending_approval/', '第 1 张 RM4,845：没有警告');
select tests.mk_req('req2', :'site2', 'P1:57') as r5 \gset
select tests.submit(:'r5') as st \gset
select is(:'st' || '/' || tests.flags(:'r5'), 'pending_approval/split_suspected:high', '第 2 张：加起来 RM9,690 > RM5,000');
select tests.mk_req('req2', :'site2', 'P1:57') as r6 \gset
select tests.submit(:'r6') as st \gset
select is(:'st' || '/' || tests.flags(:'r6'), 'pending_approval/split_suspected:high', '第 3 张：也查到');
select is(jsonb_array_length(tests.flag(:'r6', 'split_suspected') -> 'data' -> 'related') || '/'
  || (tests.flag(:'r6', 'split_suspected') -> 'data' ->> 'combined_total_sen') || '/'
  || (tests.flag(:'r6', 'split_suspected') -> 'data' ->> 'limit_sen'), '2/1453500/500000',
  '列出另外 2 张；3 张加起来 RM14,535、限额 RM5,000');
select is((select string_agg(x ->> 'high_flag_count', ',' order by x ->> 'pr_no')
  from jsonb_array_elements(public.list_requisitions(:'c1', '{pending_approval}', :'site2', true)) x), '0,1,1',
  '列表（只看我的、等审批的、分店 2）也看得到每张有几个 high 警告');
select tests.login_as(tests.pu('approver2'));
select is(jsonb_array_length(public.list_my_approvals()), 3, '只管分店 2 的 approver：3 张等他批');
select is(jsonb_array_length(public.list_requisitions(:'c1')), 5, 'approver 看得到自己能管的分店的申请单（不含分店 1 的）');
select is(public.approve_requisition(:'r4', 1) ->> 'status', 'approved', '批第 1 张');
select is(public.reject_requisition(:'r6', 1, '拆单') ->> 'status', 'rejected', '不批第 3 张');

-- =============================================================================
-- 预算：已收货 + 已承诺 + 这张 > 预算；over_budget_only 的规则；分类（含上层）的规则
-- =============================================================================
select tests.logout();
insert into public.categories (id, industry_id, code, name) values
  ('bbbbbbbb-0000-4000-8000-000000000032', 'bbbbbbbb-0000-4000-8000-000000000021', 'test_packaging', '{"zh": "包装", "en": "Packaging", "ms": "Pembungkusan"}');
insert into public.categories (id, industry_id, parent_id, code, name) values
  ('bbbbbbbb-0000-4000-8000-000000000033', 'bbbbbbbb-0000-4000-8000-000000000021', 'bbbbbbbb-0000-4000-8000-000000000032',
   'test_bags', '{"zh": "袋", "en": "Bags", "ms": "Beg"}');
insert into public.products (id, wholesaler_id, category_id, name, unit, pack_qty, price_sen, min_order_qty, stock_status, status) values
  (tests.pid('P8'), tests.uid('W1'), 'bbbbbbbb-0000-4000-8000-000000000033', 'W1 背心袋', 'pack', 100, 6000, 1, 'in_stock', 'active');
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.set_company_budgets(%L, public.today_myt(), '[]')$$, :'c1')), 'NOT_ALLOWED',
  'requester 不能改预算');
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format($$select public.set_company_budgets(%L, public.today_myt(), '[{"amount_sen": 0}]')$$, :'c1')),
  'INVALID_VALUE:amount_sen', '预算金额要大过 0');
select is(tests.error_of(format($$select public.set_company_budgets(%L, public.today_myt(), '[{"shop_id": "%s", "amount_sen": 5}]')$$, :'c1',
  :'site_other')), 'INVALID_VALUE:shop_id', '分店要是自己公司的');
select is(tests.error_of(format($$select public.set_company_budgets(%L, public.today_myt(), '[{"amount_sen": 5}, {"amount_sen": 6}]')$$, :'c1')),
  'INVALID_VALUE:duplicate', '同一个分店 + 分类只能一条');
select public.set_company_budgets(:'c1', public.today_myt(), format('[{"shop_id": "%s", "amount_sen": 600000},
  {"category_id": "bbbbbbbb-0000-4000-8000-000000000032", "amount_sen": 10000}]', :'site2')::jsonb) as bud \gset
select is((select string_agg((b ->> 'amount_sen') || ':' || (b ->> 'committed_sen') || ':' || (b ->> 'remaining_sen'), ',')
  from jsonb_array_elements(:'bud'::jsonb -> 'budgets') b), '10000:0:10000,600000:484500:115500',
  '预算：已批还没下单的 RM4,845 算已承诺（等审批的不算）');
select is((select period_month from public.company_budgets where company_id = :'c1' limit 1), date_trunc('month', public.today_myt())::date,
  '月份存成每月 1 号');
select tests.login_as(tests.pu('admin'));
select public.set_approval_rules(:'c1', '[
  {"name": "超预算", "priority": 1, "over_budget_only": true, "steps": [{"approver_role": "finance"}]},
  {"name": "包装类", "priority": 2, "category_ids": ["bbbbbbbb-0000-4000-8000-000000000032"], "steps": [{"approver_role": "admin"}]},
  {"name": "RM5,000 以下", "priority": 10, "max_total_sen": 500000, "steps": [{"approver_role": "approver"}]},
  {"name": "大额", "priority": 20, "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]}
]'::jsonb) is not null as _ \gset
-- 预算够
select tests.mk_req('req2', :'site2', 'P2:10') as r7 \gset
select tests.submit(:'r7') as st \gset
select is(:'st' || '/' || tests.rule_name(:'r7'), 'pending_approval/RM5,000 以下',
  '预算够：不走「超预算」规则');
select is((tests.req(:'r7')).insights -> 'budget' ->> 'after_sen', '70500', '审批页看得到预算剩多少（600000 − 484500 − 45000）');
select ok(tests.flag(:'r7', 'over_budget') is null, '没有超预算的警告');
-- 超一点（不到 10%）= medium；走「超预算」规则
select tests.mk_req('req2', :'site2', 'P2:30') as r8 \gset
select tests.submit(:'r8') as st \gset
select is(:'st' || '/' || tests.rule_name(:'r8') || '/' || tests.steps(:'r8'),
  'pending_approval/超预算/1:finance:pending', '超预算：选到 over_budget_only 的规则（finance 批）');
select is((tests.flag(:'r8', 'over_budget') ->> 'severity') || '/' || (tests.flag(:'r8', 'over_budget') -> 'data' ->> 'after_sen'), 'medium/-19500',
  '超 RM195（不到预算的 10%）= medium');
-- 超过 10% = high
select tests.mk_req('req2', :'site2', 'P2:50') as r9 \gset
select tests.submit(:'r9') as st \gset
select is(:'st' || '/' || (tests.flag(:'r9', 'over_budget') ->> 'severity') || '/' || (tests.flag(:'r9', 'over_budget') -> 'data' ->> 'after_sen'),
  'pending_approval/high/-109500', '超过预算的 10% = high');
-- 分类规则（上层分类也算）+ 分类预算
select tests.mk_req('req', :'site1', 'P8:1') as r10 \gset
select tests.submit(:'r10') as st \gset
select is(:'st' || '/' || tests.rule_name(:'r10') || '/' || tests.steps(:'r10'),
  'pending_approval/包装类/1:admin:pending', '袋（包装底下的分类）：选到「包装类」规则');
select ok(tests.flag(:'r10', 'over_budget') is null and ((tests.req(:'r10')).insights -> 'budget' ->> 'amount_sen') = '10000',
  '分类预算 RM100：这张 RM60 没超（运费不算）');
select tests.mk_req('req', :'site1', 'P8:2,P1:1') as r11 \gset
select tests.submit(:'r11') as st \gset
select is(:'st' || '/' || tests.rule_name(:'r11') || '/'
  || (tests.flag(:'r11', 'over_budget') -> 'data' ->> 'this_sen') || '/' || (tests.flag(:'r11', 'over_budget') ->> 'severity'),
  'pending_approval/超预算/12000/high', '分类预算只算那个分类的行（RM120 > RM100，超 20%）');
select tests.login_as(tests.pu('approver'));
select is(public.get_budget_status(:'c1') -> 'budgets' -> 1 ->> 'remaining_sen', '115500', '成员可以看预算');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format('select public.get_budget_status(%L)', :'c1')), 'NOT_ALLOWED', '别家公司不能看');

-- =============================================================================
-- 自动批准；有 high 警告就挡下；批准那一刻自动发采购单
-- =============================================================================
select tests.login_as(tests.pu('admin'));
select public.set_approval_rules(:'c1', '[
  {"name": "小额自动", "priority": 1, "max_total_sen": 20000, "auto_approve": true},
  {"name": "RM5,000 以下", "priority": 10, "max_total_sen": 500000, "steps": [{"approver_role": "approver"}]}
]'::jsonb) is not null as _ \gset
select public.set_company_budgets(:'c1', public.today_myt(), '[]') is not null as _ \gset
select public.cancel_requisition(:'r10', '测试') is not null as _ \gset
select public.cancel_requisition(:'r11', '测试') is not null as _ \gset
select tests.mk_req('req', :'site1', 'P2:2') as r12 \gset
select is(tests.submit(:'r12'), 'approved', 'RM98 ≤ RM200、没有 high 警告：送出直接批准');
select is((select is_auto::text || '/' || decision || '/' || comment from public.requisition_approvals where requisition_id = :'r12'),
  'true/approved/AUTO_APPROVED', '审批记录写明是自动的');
select is(tests.notes('req', 'pr_approved'), 3, '照样通知申请人');
select tests.login_as(tests.pu('admin'));
select public.update_company(:'c1', '{"auto_issue_po": true}') is not null as _ \gset
select tests.mk_req('req', :'site1', 'P2:2') as r13 \gset
select is(tests.submit(:'r13'), 'ordered', 'auto_issue_po：自动批准后马上发采购单 → ordered');
select ok((select issued_by is null and status = 'issued' from tests.po_of(:'r13', 'W1')), '系统发的采购单（issued_by 空）');
select is((select channel::text from public.order_status_events where order_id = (tests.po_of(:'r13', 'W1')).order_id), 'system',
  '订单的第一条记录：系统');
select tests.mk_req('req', :'site1', 'P2:2') as r14 \gset
select tests.submit(:'r14') as st \gset
select is(:'st' || '/' || tests.steps(:'r14') || '/' || ((tests.req(:'r14')).insights -> 'rule' ->> 'auto_approve_blocked'),
  'pending_approval/1:approver:pending/true', '第 3 张小额单：加起来超过自动批准的金额（拆单 high）→ 改成默认一层');
select is(tests.flag(:'r14', 'split_suspected') -> 'data' ->> 'limit_sen', '20000', '拆单的限额 = 自动批准的金额');
select tests.login_as(tests.pu('approver'));
select is(public.approve_requisition(:'r14', 1) ->> 'status', 'ordered', '人批准 → auto_issue_po 马上发采购单');
select is(tests.notes('req', 'po_issued'), 4, '通知申请人');
select tests.login_as(tests.pu('admin'));

-- =============================================================================
-- 发采购单：价钱涨了要重新审批（容许范围内不用）；哪一家有问题那一家不发
-- =============================================================================
select public.update_company(:'c1', '{"auto_issue_po": false}') is not null as _ \gset
select public.set_approval_rules(:'c1', '[]'::jsonb) is not null as _ \gset
select tests.mk_req('req', :'site1', 'P4:2') as r15 \gset
select is(tests.submit(:'r15'), 'pending_approval', 'W3 的杯 2 箱（RM164 + 运费 RM5）');
select tests.login_as(tests.pu('approver'));
select is((public.approve_requisition(:'r15', 1) ->> 'approved_total_sen')::int, 16900, '批准：RM169');
select tests.logout();
update public.products set price_sen = 9000 where id = tests.uid('P4');
select tests.login_as(tests.pu('admin'));
select public.issue_purchase_orders(:'r15') as iss15 \gset
select is((:'iss15'::jsonb ->> 'blocked') || '/' || (:'iss15'::jsonb ->> 'status') || '/' || jsonb_array_length(:'iss15'::jsonb -> 'purchase_orders'),
  'REAPPROVAL_REQUIRED/pending_approval/0', '价钱涨了（RM185 > RM169）：不发，回到审批');
select is((select total_sen || '/' || current_step || '/' || coalesce(approved_total_sen::text, 'null') from tests.req(:'r15')) || '/' || tests.steps(:'r15'),
  '18500/1/null/1:approver:pending', '回到第 1 层，总额、警告照新价钱重算');
select is((select unit_price_sen from public.requisition_lines where requisition_id = :'r15'), 9000, '行的价钱改成新的');
select ok(tests.flag(:'r15', 'cheaper_offer_available') is not null, '新价钱比 W1 贵 5% 以上：警告也重算了');
select is(tests.notes('admin', 'po_issue_blocked'), 2, '通知 admin：要重新审批');
select is(tests.notes('approver', 'pr_submitted') >= 2, true, '通知审批人再批一次');
select tests.login_as(tests.pu('approver'));
select is((public.approve_requisition(:'r15', 1) ->> 'approved_total_sen')::int, 18500, '再批一次：RM185');
select tests.logout();
update public.products set price_sen = 9900 where id = tests.uid('P4');
select tests.login_as(tests.pu('admin'));
select public.update_company(:'c1', '{"reissue_tolerance_bp": 1000}') is not null as _ \gset
select public.issue_purchase_orders(:'r15') as iss15b \gset
select is(coalesce(:'iss15b'::jsonb ->> 'blocked', 'null') || '/' || (:'iss15b'::jsonb ->> 'status') || '/'
  || (:'iss15b'::jsonb -> 'purchase_orders' -> 0 ->> 'total_sen'), 'null/ordered/20300',
  '又涨了，但在容许 10% 以内（RM203 ≤ RM185 × 1.1）：照新价钱发');
select is((select i.unit_price_sen from public.order_items i where i.order_id = (tests.po_of(:'r15', 'W3')).order_id), 9900,
  '订单明细存发出时的价钱');
select public.update_company(:'c1', '{"reissue_tolerance_bp": 0}') is not null as _ \gset
-- 一家缺货：那家不发，其他照发
select tests.mk_req('req', :'site1', 'P1:2,P4:1') as r16 \gset
select tests.submit(:'r16') = 'pending_approval' as _ \gset
select tests.login_as(tests.pu('approver'));
select public.approve_requisition(:'r16', 1) is not null as _ \gset
select tests.logout();
update public.products set stock_status = 'out_of_stock' where id = tests.uid('P4');
select tests.login_as(tests.pu('admin'));
select public.issue_purchase_orders(:'r16') as iss16 \gset
select is(jsonb_array_length(:'iss16'::jsonb -> 'purchase_orders') || '/' || (:'iss16'::jsonb -> 'skipped' -> 0 ->> 'reason') || '/'
  || (:'iss16'::jsonb -> 'skipped' -> 0 ->> 'wholesaler_name') || '/' || (:'iss16'::jsonb ->> 'status'),
  '1/OUT_OF_STOCK/W3 特别比例/partially_ordered', 'W3 缺货：只发 W1 那一张，W3 的行留着 open');
select is(tests.notes('admin', 'po_issue_blocked'), 3, '通知 admin：有一家没发成');
select is((public.get_requisition(:'r16') -> 'actions' ->> 'can_issue') || '/'
  || jsonb_array_length(public.get_requisition(:'r16') -> 'purchase_orders'), 'true/1', '之后可以再发');
select tests.logout();
update public.products set stock_status = 'in_stock', price_sen = 8200 where id = tests.uid('P4');

-- =============================================================================
-- 其他警告：比上次贵、数量异常、新批发商、没价钱的行
-- =============================================================================
-- 分店 1 以前买过 3 次 W1 背心袋，每次 2 包、RM50
select count(*) as _ from (select public._insert_orders(:'site1', 'procurement', 'system', jsonb_build_array(jsonb_build_object(
  'wholesaler_id', tests.uid('W1'), 'goods_subtotal_sen', 10000, 'shipping_fee_sen', 800, 'expected_delivery_date', public.today_myt(),
  'items', jsonb_build_array(jsonb_build_object('product_id', tests.pid('P8'), 'catalog_item_id', null,
    'name', 'W1 背心袋', 'unit', 'pack', 'pack_qty', 100, 'unit_price_sen', 5000, 'qty', 2)))), null, null)
from generate_series(1, 3)) x \gset
select tests.login_as(tests.pu('req'));
select public.create_requisition(:'site1') as r17 \gset
select public.save_requisition_lines(:'r17', format(
  '[{"kind": "catalog", "product_id": "%s", "qty": 10}, {"kind": "catalog", "product_id": "%s", "qty": 1},
    {"kind": "free_text", "description": "定制纸巾（印 logo）", "qty": 20, "unit": "box"}]', tests.pid('P8'), tests.uid('P4'))::jsonb) is not null as _ \gset
select is(tests.submit(:'r17'), 'pending_approval', '送出');
select is((tests.flag(:'r17', 'price_above_last_paid') ->> 'line_no') || '/' || (tests.flag(:'r17', 'price_above_last_paid') -> 'data' ->> 'last_millisen')
  || '/' || (tests.flag(:'r17', 'price_above_last_paid') -> 'data' ->> 'line_millisen'), '1/50000/60000', '比上次的价钱高超过 5%（每个基本单位，millisen）');
select is((tests.flag(:'r17', 'unusual_qty') ->> 'line_no') || '/' || (tests.flag(:'r17', 'unusual_qty') -> 'data' ->> 'median_base_qty')
  || '/' || (tests.flag(:'r17', 'unusual_qty') -> 'data' ->> 'base_qty'), '1/200/1000', '数量是平常（中位数）的 3 倍以上');
select is((tests.flag(:'r17', 'free_text_lines') -> 'data' ->> 'count') || '/' || (tests.flag(:'r17', 'free_text_lines') ->> 'severity'), '1/low',
  '有没价钱的行：要先询价');
select ok(tests.flag(:'r17', 'new_supplier') is null, 'W3 已经买过：不是新批发商');
select is((tests.req(:'r17')).total_sen, 68700, '没价钱的行不算进总额（W1 60000 免运费 + W3 8200 + 500）');

-- =============================================================================
-- AI（procurement-insights 用的函数；只给服务器）
-- =============================================================================
select tests.logout();
select public.get_requisition_ai_input(:'r17', tests.pu('approver')) as ai \gset
select is((:'ai'::jsonb ->> 'result') || '/' || jsonb_array_length(:'ai'::jsonb -> 'input' -> 'lines') || '/'
  || (:'ai'::jsonb ->> 'flag_count' = jsonb_array_length(:'ai'::jsonb -> 'input' -> 'insights' -> 'flags')::text) || '/'
  || coalesce(:'ai'::jsonb ->> 'cached', 'null'), 'ok/3/true/null', '给 AI 的资料：行、警告；还没有说明');
select is(public.get_requisition_ai_input(:'r17', tests.pu('other')) ->> 'result', 'not_allowed', '看不到这张单的人不能叫 AI');
select is(public.get_requisition_ai_input(:'r17', tests.pu('req2')) ->> 'result', 'not_allowed', '别的申请人也不行');
select is(public.get_requisition_ai_input(gen_random_uuid()) ->> 'result', 'not_found', '没有这张单');
select is(public.reserve_procurement_ai_run('requisition_brief', :'r17', tests.pu('other'), gen_random_uuid()) ->> 'result', 'not_member',
  '用量：不是成员');
select is((select string_agg(public.reserve_procurement_ai_run('requisition_brief', :'r17', tests.pu('approver'), gen_random_uuid()) ->> 'result', ',')
  from generate_series(1, 4)), 'ok,ok,ok,quota', '每张申请单 1 小时 3 次');
select ok((public.reserve_procurement_ai_run('requisition_brief', :'r17', tests.pu('approver'), gen_random_uuid()) ->> 'retry_after_sec')::int
  between 3500 and 3600, '告诉画面要等多久');
select is(public.save_requisition_ai_summary(:'r17', 'wrong', '{"recommendation": "review"}'), false, 'hash 对不上（中间重新送出过）：不存');
select is(public.save_requisition_ai_summary(:'r17', :'ai'::jsonb ->> 'hash', '{"recommendation": "review", "points": []}'), true, '存说明');
select is(public.get_requisition_ai_input(:'r17') -> 'cached' ->> 'recommendation', 'review', '同一份警告：下次直接回快取');
select is((tests.req(:'r17')).status::text, 'pending_approval', 'AI 只写说明，不改状态');
select tests.login_as(tests.pu('approver'));
select is(public.get_requisition(:'r17') -> 'ai_summary' ->> 'recommendation', 'review', '审批页读得到说明');
select is(public.return_requisition(:'r17', 1, '请先问价') ->> 'status', 'returned', '退回');
select tests.login_as(tests.pu('req'));
select is(tests.submit(:'r17'), 'pending_approval', '再送出');
select is(coalesce(public.get_requisition(:'r17') ->> 'ai_summary', 'null'), 'null', '重新送出：警告重算，旧的说明不再显示');

-- =============================================================================
-- 方案功能、公司停了、客服代操作、封存分店
-- =============================================================================
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format('select public.archive_company_site(%L)', :'site1')), 'SITE_HAS_OPEN_DOCUMENTS',
  '有没完成的申请单 / 采购单：分店不能封存');
select tests.login_as(tests.uid('admin'));
select is(public.get_requisition(:'r17') ->> 'pr_no', (tests.req(:'r17')).pr_no, '客服看得到');
select is(public.cancel_requisition(:'r9', '客服代取消') ->> 'status', 'cancelled', '客服可以代公司取消');
select is((select count(*)::int from public.audit_logs where acting_for_company_id = :'c1' and action = 'cancel_requisition'
  and actor_id = tests.uid('admin')), 1, '客服代操作写 audit_logs');
-- Starter：没有多层、预算、AI
select tests.logout();
update public.company_subscriptions set status = 'active', plan_code = 'co_starter', current_period_end = now() + interval '30 days'
where company_id = :'c1';
select is(public.get_requisition_ai_input(:'r17') ->> 'result', 'no_feature', 'Starter 没有 AI 审批助手');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.set_approval_rules(%L, '[{"name": "两层", "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]}]')$$,
  :'c1')), 'PLAN_FEATURE_REQUIRED:multi_tier', 'Starter：规则不能超过 1 层');
select is(tests.error_of(format('select public.get_budget_status(%L)', :'c1')), 'PLAN_FEATURE_REQUIRED:budgets', 'Starter：没有预算');
-- 试用过期：看不到价钱的不能加，也不能开新的申请单
select tests.login_as(tests.pu('req'));
select public.create_requisition(:'site2') as r18 \gset
select tests.logout();
update public.company_subscriptions set status = 'trialing', plan_code = 'co_trial', trial_ends_at = now() - interval '1 day'
where company_id = :'c1';
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format('select public.add_to_requisition(%L, %L, 1)', :'site2', tests.uid('P1'))), 'WHOLESALER_LOCKED',
  '公司方案停了：看不到价钱的不能加');
select is(tests.error_of(format($$select public.save_requisition_lines(%L, '[{"kind": "catalog", "product_id": "%s", "qty": 1}]')$$,
  :'r18', tests.uid('P1'))), 'WHOLESALER_LOCKED', '改行也一样');
select is(tests.error_of(format('select public.create_requisition(%L)', :'site1')), 'COMPANY_PLAN_INACTIVE', '也不能开新的申请单');
select is(tests.error_of(format('select public.submit_requisition(%L)', :'r18')), 'COMPANY_PLAN_INACTIVE', '也不能送出');

-- 小店照旧：place_order 还是原来的样子
select tests.logout();
select tests.add_to_cart('S1', 'P1', 2);
select tests.login_as(tests.uid('buyer1'));
select public.place_order(tests.uid('S1'), 17000) as co \gset
select is((select o.source || '/' || o.total_sen || '/' || (select count(*) from public.order_items i where i.order_id = o.id and i.requisition_line_id is null)
  from public.orders o where o.checkout_id = :'co'), 'app/17000/1', '小店下单照旧（没有采购单、明细不连申请单）');
select is(public.get_order((select id from public.orders where checkout_id = :'co')) ->> 'purchase_order', null, '小店的订单 purchase_order 是 null');
select is(public.get_order((select id from public.orders where checkout_id = :'co')) -> 'actions' ->> 'can_cancel', 'true', '小店照旧可以取消');
select lives_ok(format($$select public.set_order_status(%L, 'cancelled')$$, (select id from public.orders where checkout_id = :'co')),
  '小店取消订单照旧');

select * from finish();
rollback;
