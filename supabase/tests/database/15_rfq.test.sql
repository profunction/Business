-- 第八步第 4 期：询价、报价、还价、反向竞价、中标。
-- 批发商看不到 target 价、别家价钱和名字；sealed 截止前公司一个价钱都读不到；报价新版取代旧版；
-- 还价接受变新版、轮数上限、过期；竞价：没开始 / 结束了不能出、要比自己低 decrement、beat_best、最后几分钟延长和上限、
-- 同价先到先赢、两个连线同时出价排队；中标拆成每家一张采购单、已批申请单在容差内自动批准、被拒回到 closed；
-- AI 报价草稿（上传、WhatsApp、公司代传）、WhatsApp 按钮、定时任务
begin;
\ir _helpers.psql
select plan(249);
select tests.setup_world();

insert into auth.users (id, phone, raw_user_meta_data) values
  ('aaaaaaaa-0000-4000-8000-000000000301', '60144000301', '{"full_name": "Admin Lim"}'),     -- 公司 admin
  ('aaaaaaaa-0000-4000-8000-000000000302', '60144000302', '{"full_name": "Approver One"}'),  -- approver（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000303', '60144000303', '{"full_name": "Finance Raj"}'),   -- finance
  ('aaaaaaaa-0000-4000-8000-000000000304', '60144000304', '{"full_name": "Req Aisyah"}'),    -- requester（全部分店）
  ('aaaaaaaa-0000-4000-8000-000000000307', '60144000307', '{"full_name": "Other Admin"}');   -- 别家公司
create function tests.pu(p text) returns uuid language sql immutable as $$
  select (case p
    when 'admin' then 'aaaaaaaa-0000-4000-8000-000000000301'
    when 'approver' then 'aaaaaaaa-0000-4000-8000-000000000302'
    when 'finance' then 'aaaaaaaa-0000-4000-8000-000000000303'
    when 'req' then 'aaaaaaaa-0000-4000-8000-000000000304'
    when 'other' then 'aaaaaaaa-0000-4000-8000-000000000307'
  end)::uuid;
$$;
create function tests.rfq(p_id uuid) returns public.rfqs language sql security definer as $$
  select * from public.rfqs where id = p_id;
$$;
-- 改时间（模拟「时间过了」：测试在一个交易里，now() 不会动）：tests.shift(id, 'quote_deadline', '-1 minute')
create function tests.shift(p_id uuid, p_col text, p_delta text) returns void language plpgsql security definer as $$
begin
  execute format('update public.rfqs set %I = now() + %L::interval where id = %L', p_col, p_delta, p_id);
end;
$$;
create function tests.line(p_rfq uuid, p_no int) returns uuid language sql security definer as $$
  select id from public.rfq_lines where rfq_id = p_rfq and line_no = p_no;
$$;
-- 报价：'8300,-' = 第 1 行 RM83.00、第 2 行不能供；'x' = 说能供但没写价钱
create function tests.bid(p_rfq uuid, p_prices text, p_shipping int default 0) returns jsonb language sql security definer as $$
  select jsonb_build_object('shipping_fee_sen', p_shipping, 'lines', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'rfq_line_id', tests.line(p_rfq, x.ord::int),
    'can_supply', x.v <> '-',
    'unit_price_sen', case when x.v not in ('-', 'x') then x.v::int end)) order by x.ord))
  from unnest(string_to_array(p_prices, ',')) with ordinality as x(v, ord);
$$;
-- 竞价出价的行
create function tests.alines(p_rfq uuid, p_prices text) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('rfq_line_id', tests.line(p_rfq, x.ord::int), 'unit_price_sen', x.v::int) order by x.ord)
  from unnest(string_to_array(p_prices, ',')) with ordinality as x(v, ord) where x.v <> '-';
$$;
-- 这家现在有效的那一版
create function tests.cur(p_rfq uuid, p_wholesaler text) returns public.rfq_bids language sql security definer as $$
  select * from public.rfq_bids where rfq_id = p_rfq and wholesaler_id = tests.uid(p_wholesaler) and status = 'submitted';
$$;
-- 每一版的状态：'1:superseded,2:submitted'
create function tests.revs(p_rfq uuid, p_wholesaler text) returns text language sql security definer as $$
  select coalesce(string_agg(revision || ':' || status, ',' order by revision), '') from public.rfq_bids
  where rfq_id = p_rfq and wholesaler_id = tests.uid(p_wholesaler);
$$;
-- 中标的行：'W1,W2' = 第 1 行给 W1、第 2 行给 W2（'-' = 这一行不选）
create function tests.aw(p_rfq uuid, p_who text) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('rfq_line_id', tests.line(p_rfq, x.ord::int), 'bid_id', (tests.cur(p_rfq, x.v)).id) order by x.ord)
  from unnest(string_to_array(p_who, ',')) with ordinality as x(v, ord) where x.v <> '-';
$$;
create function tests.invite(p_rfq uuid, p_wholesaler text) returns public.rfq_invites language sql security definer as $$
  select * from public.rfq_invites where rfq_id = p_rfq and wholesaler_id = tests.uid(p_wholesaler);
$$;
create function tests.counter(p_rfq uuid, p_wholesaler text) returns public.rfq_counters language sql security definer as $$
  select * from public.rfq_counters where rfq_id = p_rfq and wholesaler_id = tests.uid(p_wholesaler)
  order by counter_round desc limit 1;
$$;
create function tests.req(p_id uuid) returns public.requisitions language sql security definer as $$
  select * from public.requisitions where id = p_id;
$$;
create function tests.req_lines(p_id uuid) returns text language sql security definer as $$
  select string_agg(l.kind || ':' || l.status, ',' order by l.line_no) from public.requisition_lines l where l.requisition_id = p_id;
$$;
create function tests.awards(p_rfq uuid) returns text language sql security definer as $$
  select coalesce(string_agg(w.name || ':' || a.status, ',' order by w.name, a.status), '')
  from public.rfq_awards a join public.wholesalers w on w.id = a.wholesaler_id where a.rfq_id = p_rfq;
$$;
create function tests.pos(p_req uuid) returns text language sql security definer as $$
  select coalesce(string_agg(w.name || ':' || po.goods_total_sen || '+' || po.shipping_fee_sen || ':' || po.status, ',' order by w.name), '')
  from public.purchase_orders po join public.wholesalers w on w.id = po.wholesaler_id where po.requisition_id = p_req;
$$;
create function tests.live(p_rfq uuid) returns text language sql security definer as $$
  select s.status || '/' || s.bid_count || '/' || coalesce(s.best_total_sen::text, 'null') from public.rfq_live_status s where s.rfq_id = p_rfq;
$$;
create function tests.notes(p_user text, p_event text) returns int language sql security definer as $$
  select count(*)::int from public.notifications n where n.user_id = tests.pu(p_user) and n.event_type = p_event;
$$;
create function tests.wnotes(p_wholesaler text, p_event text) returns int language sql security definer as $$
  select count(*)::int from public.notifications n where n.wholesaler_id = tests.uid(p_wholesaler) and n.event_type = p_event;
$$;
-- 这家 / 这个人收到的某一种通知（p_rfq：哪一张询价的；p_like：内容里有这段字）。同一个交易里时间都一样，所以要筛到只剩一条
create function tests.wpayload(p_wholesaler text, p_event text, p_rfq uuid default null, p_like text default '%') returns jsonb
language sql security definer as $$
  select n.payload from public.notifications n where n.wholesaler_id = tests.uid(p_wholesaler) and n.event_type = p_event
    and (p_rfq is null or n.payload ->> 'rfq_id' = p_rfq::text) and n.payload::text like p_like
  order by n.created_at desc limit 1;
$$;
create function tests.upayload(p_user text, p_event text, p_rfq uuid default null, p_like text default '%') returns jsonb
language sql security definer as $$
  select n.payload from public.notifications n where n.user_id = tests.pu(p_user) and n.event_type = p_event
    and (p_rfq is null or n.payload ->> 'rfq_id' = p_rfq::text) and n.payload::text like p_like
  order by n.created_at desc limit 1;
$$;
create function tests.doc(p_id uuid) returns public.procurement_documents language sql security definer as $$
  select * from public.procurement_documents where id = p_id;
$$;
-- 建一张询价并发出：两行（16oz 杯 10 箱 target RM80、平盖 5 箱 target RM40），邀请 p_who（'W1,W2'）
create function tests.mk_rfq(p_company uuid, p_shop uuid, p_kind text, p_who text, p_settings jsonb) returns uuid
language plpgsql as $$
declare
  v uuid;
begin
  perform tests.login_as(tests.pu('admin'));
  v := public.create_rfq(p_company, p_shop, p_kind::public.rfq_kind, '杯子和盖（' || p_kind || '）',
    '[{"description": "16oz PP 杯", "unit": "carton", "pack_qty": 1000, "qty": 10, "target_unit_price_sen": 8000,
       "catalog_item_id": "bbbbbbbb-0000-4000-8000-000000000041"},
      {"description": "95 平盖", "unit": "carton", "pack_qty": 1000, "qty": 5, "target_unit_price_sen": 4000}]', p_settings);
  perform public.set_rfq_invites(v, (select array_agg(tests.uid(x)) from unnest(string_to_array(p_who, ',')) x));
  perform public.publish_rfq(v);
  return v;
end;
$$;
grant execute on all functions in schema tests to anon, authenticated, service_role;

-- 公司（试用 = Pro 全部功能）、分店、成员
select tests.login_as(tests.pu('admin'));
select public.register_company('Grand Hotel JB', 'hotel', 'bbbbbbbb-0000-4000-8000-000000000001', null, null,
  jsonb_build_object('name', '中央厨房', 'zone_id', tests.uid('Z1'))) as c1 \gset
select (select id from public.shops where company_id = :'c1') as site1 \gset
select public.invite_company_member(:'c1', '0144000302', '{approver}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0144000303', '{finance}', true, null) is not null as _ \gset
select public.invite_company_member(:'c1', '0144000304', '{requester}', true, null) is not null as _ \gset
select tests.login_as(tests.pu('other'));
select public.register_company('Other Co', 'factory', 'bbbbbbbb-0000-4000-8000-000000000001', null, null,
  jsonb_build_object('name', 'Other site', 'zone_id', tests.uid('Z1'))) as c2 \gset
select (select id from public.shops where company_id = :'c2') as site_o \gset
select now() + interval '2 days' as dl \gset

-- =============================================================================
-- 表、权限
-- =============================================================================
select ok(
  not exists (
    select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity
      and c.relname in ('rfqs', 'rfq_lines', 'rfq_invites', 'rfq_bids', 'rfq_bid_lines', 'rfq_counters', 'rfq_awards',
        'rfq_award_lines', 'rfq_live_status', 'rfq_events')),
  '新表都开了 RLS');
select ok(
  not exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in ('create_rfq', 'update_rfq', 'create_rfq_from_requisition', 'suggest_rfq_suppliers', 'set_rfq_invites',
        'publish_rfq', 'close_rfq', 'reopen_rfq', 'cancel_rfq', 'get_rfq', 'get_rfq_comparison', 'list_rfqs',
        'list_seller_rfqs', 'get_seller_rfq', 'save_bid_draft', 'submit_bid', 'withdraw_bid', 'decline_rfq',
        'place_auction_bid', 'send_counter_offer', 'accept_counter', 'reject_counter', 'award_rfq', 'create_quote_document',
        'record_buyer_uploaded_bid', 'reserve_whatsapp_quote', 'admin_list_whatsapp_quotes', 'admin_reassign_quote_document',
        'admin_list_rfqs', 'run_procurement_minutely', '_rfq_sync', '_submit_bid', '_save_bid_draft', '_issue_award_orders',
        '_apply_quote_doc', '_handle_rfq_button', 'handle_whatsapp_button', '_after_final_approval')
      and (has_function_privilege('anon', p.oid, 'execute') or not p.prosecdef
           or not coalesce(array_to_string(p.proconfig, ',') like '%search_path=%', false))),
  '新函数：security definer、固定 search_path、anon 不能叫');
select ok(
  not has_function_privilege('authenticated', 'public._submit_bid(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._save_bid_draft(uuid, uuid, jsonb, text, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._issue_award_orders(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._rfq_sync(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public._rfq_rank(uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.reserve_whatsapp_quote(uuid, uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.run_procurement_minutely()', 'execute')
  and not has_function_privilege('authenticated', 'public._apply_quote_doc(uuid, jsonb, jsonb)', 'execute')
  and not has_function_privilege('authenticated', 'public.handle_whatsapp_button(text, text, text, text, text, jsonb)', 'execute'),
  '内部函数、只给服务器的函数 App 叫不到');
select tests.logout();
select ok(public._push_only_event('rfq_counter') and public._push_only_event('auction_outbid')
  and public._push_only_event('auction_extended') and public._push_only_event('grn_posted')
  and not public._push_only_event('rfq_invite') and not public._push_only_event('rfq_result'),
  '还价、竞价的通知只用推送；邀请和结果没装 App 的走 WhatsApp 模板');

-- =============================================================================
-- 建询价、邀请、发出
-- =============================================================================
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.create_rfq(%L, %L, 'quotation', 'x')$$, :'c1', :'site1')), 'NOT_ALLOWED',
  '只有 admin 能开询价');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.create_rfq(%L, %L, 'quotation', 'x')$$, :'c1', :'site_o')), 'INVALID_VALUE:shop_id',
  '分店要是这家公司的');
select is(tests.error_of(format($$select public.create_rfq(%L, %L, 'quotation', 'x', '[]', '{"status": "open"}')$$, :'c1', :'site1')),
  'INVALID_FIELD:status', '不认识的设定不收');
select public.create_rfq(:'c1', :'site1', 'quotation', '杯子和盖',
  '[{"description": "16oz PP 杯", "unit": "carton", "pack_qty": 1000, "qty": 10, "target_unit_price_sen": 8000,
     "catalog_item_id": "bbbbbbbb-0000-4000-8000-000000000041"},
    {"description": "95 平盖", "unit": "carton", "pack_qty": 1000, "qty": 4, "target_unit_price_sen": 4000}]',
  jsonb_build_object('notes', '送到后门')) as q1 \gset
select ok((tests.rfq(:'q1')).rfq_no ~ '^RFQ\d{4}-\d{4}$' and (tests.rfq(:'q1')).status = 'draft', '草稿，编号 RFQyymm-0001');
select is(public.update_rfq(:'q1', jsonb_build_object('quote_deadline', :'dl'::timestamptz, 'needed_by', public.today_myt() + 7),
  '[{"description": "16oz PP 杯", "unit": "carton", "pack_qty": 1000, "qty": 10, "target_unit_price_sen": 8000,
     "catalog_item_id": "bbbbbbbb-0000-4000-8000-000000000041"},
    {"description": "95 平盖", "unit": "carton", "pack_qty": 1000, "qty": 5, "target_unit_price_sen": 4000}]')
  -> 'lines' -> 1 ->> 'qty', '5', '草稿可以改（行整份取代）');
select is(tests.error_of(format($$select public.publish_rfq(%L)$$, :'q1')), 'INVALID_VALUE:invites', '没邀请人不能发出');
select is(tests.error_of(format($$select public.set_rfq_invites(%L, array[%L]::uuid[])$$, :'q1', tests.uid('W4'))),
  'INVALID_VALUE:wholesaler', '只能邀请 active 的批发商');
select is(jsonb_array_length(public.set_rfq_invites(:'q1', array[tests.uid('W1'), tests.uid('W2')]) -> 'invites'), 2, '邀请 W1、W2');
select is(jsonb_array_length(public.set_rfq_invites(:'q1', array[tests.uid('W1'), tests.uid('W2'), tests.uid('W3')]) -> 'invites'), 3,
  '草稿时整份取代：W1、W2、W3');
select is((select string_agg((x ->> 'name') || ':' || (x ->> 'matched_lines') || ':' || (x ->> 'invited'), ',' order by x ->> 'name')
           from jsonb_array_elements(public.suggest_rfq_suppliers(:'q1')) x),
  'W1 创始批发商:1:true,W2 普通批发商:1:true,W3 特别比例:1:true', '建议批发商：active、送这一区、有卖同一样标准商品（W4 待审核不出现）');
select tests.shift(:'q1', 'quote_deadline', '-1 minute');
select is(tests.error_of(format($$select public.publish_rfq(%L)$$, :'q1')), 'INVALID_VALUE:quote_deadline', '截止时间要在将来');
select tests.shift(:'q1', 'quote_deadline', '2 days');
select is(tests.wnotes('W1', 'rfq_invite'), 0, '草稿不通知');
select is(public.publish_rfq(:'q1') ->> 'status', 'open', '发出 → open');
select is(tests.wnotes('W1', 'rfq_invite') + tests.wnotes('W2', 'rfq_invite') + tests.wnotes('W3', 'rfq_invite'), 3, '通知三家被邀请的');
select ok(tests.wpayload('W1', 'rfq_invite') ->> 'company_name' = 'Grand Hotel JB'
  and tests.wpayload('W1', 'rfq_invite') ->> 'items' like '16oz PP 杯 x10%'
  and tests.wpayload('W1', 'rfq_invite') ->> 'site_area' is not null
  and tests.wpayload('W1', 'rfq_invite')::text not like '%: 8000%',
  '邀请通知有公司名字、货品、送货区；没有 target 价钱');
select is(tests.error_of(format($$select public.update_rfq(%L, '{"title": "改"}')$$, :'q1')), 'INVALID_RFQ_STATE:open', '发出后不能改');
select is(tests.live(:'q1'), 'open/0/null', '实时状态：open、0 份报价');

-- =============================================================================
-- 批发商看到的：没有 target、没有别家；只能用函数读
-- =============================================================================
select tests.login_as(tests.uid('seller1'));
select public.get_seller_rfq(:'q1', tests.uid('W1')) as sv1 \gset
select ok(:'sv1' not like '%target%' and :'sv1' not like '%W2%' and :'sv1' not like '%W3%' and :'sv1' not like '%: 8000%',
  '批发商看到的询价没有 target 价钱、没有别家的名字');
select is(:'sv1'::jsonb ->> 'company_name', 'Grand Hotel JB', '看得到是哪家公司');
select is((tests.invite(:'q1', 'W1')).status::text, 'viewed', '第一次看 → viewed');
select is((select count(*)::int from public.rfqs) + (select count(*)::int from public.rfq_lines)
  + (select count(*)::int from public.rfq_invites), 0, '批发商不能直接读询价、行、邀请（RLS）');
select is(tests.error_of(format($$select public.get_seller_rfq(%L, %L)$$, :'q1', tests.uid('W2'))), 'NOT_ALLOWED', '不是那家批发商的人');
select is(jsonb_array_length(public.list_seller_rfqs(tests.uid('W1'), 'open')), 1, '等我报价的列表');
select is(public.get_seller_procurement_home(tests.uid('W1')) -> 'counts' ->> 'rfqs', '1', '首页「询价（1）」');

-- =============================================================================
-- 报价：草稿、送出、新版取代旧版、撤回、不报价
-- =============================================================================
select public.save_bid_draft(:'q1', tests.uid('W1'), tests.bid(:'q1', '8300,x', 800)) as b1 \gset
select is(tests.error_of(format($$select public.submit_bid(%L)$$, :'b1')), 'BID_INCOMPLETE:' || tests.line(:'q1', 2),
  '说能供的行没价钱 → BID_INCOMPLETE（detail = 那一行）');
select is(public.save_bid_draft(:'q1', tests.uid('W1'), tests.bid(:'q1', '8300,-', 800)), :'b1'::uuid, '一家只有一份草稿（整份取代）');
select is(public.submit_bid(:'b1') -> 'my_bid' ->> 'total_sen', '83800', '送出：10 × RM83 + 运费 RM8 = RM838（数据库算）');
select is(tests.revs(:'q1', 'W1'), '1:submitted', '第 1 版');
select is((tests.invite(:'q1', 'W1')).status::text, 'quoted', '邀请 → quoted');
select is(tests.upayload('admin', 'rfq_bid_received') ->> 'total_sen', '83800', 'quotation：通知公司 admin，有总价');
select public.save_bid_draft(:'q1', tests.uid('W1'), tests.bid(:'q1', '7900,4200', 0)) as b1b \gset
select is(public.submit_bid(:'b1b') -> 'my_bid' ->> 'total_sen', '100000', '再报一次：79000 + 21000');
select is(tests.revs(:'q1', 'W1'), '1:superseded,2:submitted', '新版取代旧版');
select is((select price_per_base_millisen from public.rfq_bid_lines where bid_id = :'b1b' and rfq_line_id = tests.line(:'q1', 1)), 7900,
  '每个基本单位价钱（millisen）= 7900 × 1000 ÷ 1000');
select is(tests.error_of(format($$select public.submit_bid(%L)$$, :'b1b')), 'INVALID_BID_STATE:submitted', '送过的不能再送');

select tests.login_as(tests.uid('seller2'));
select public.save_bid_draft(:'q1', tests.uid('W2'), tests.bid(:'q1', '8000,3900', 1000)
  || '{"lead_time_days": 2, "credit_days": 30}') as b2 \gset
select is(public.submit_bid(:'b2') -> 'my_bid' ->> 'total_sen', '100500', 'W2：80000 + 19500 + 运费 1000');
select is((select count(*)::int from public.rfq_bids), 1, '批发商只读得到自己的报价（RLS）');
select is((select count(*)::int from public.rfq_bid_lines), 2, '……和自己的报价行');
select ok(public.get_seller_rfq(:'q1', tests.uid('W2'))::text not like '%: 100000%', 'W2 看不到 W1 的总价');
select is(tests.error_of(format($$select public.save_bid_draft(%L, %L, '{}')$$, :'q1', tests.uid('W1'))), 'NOT_ALLOWED', '不能替别家存报价');

select tests.login_as(tests.uid('seller3'));
select public.save_bid_draft(:'q1', tests.uid('W3'), tests.bid(:'q1', '8200,-', 500)) as b3 \gset
select is(public.submit_bid(:'b3') -> 'my_bid' ->> 'status', 'submitted', 'W3 报价');
select is(tests.error_of(format($$select public.decline_rfq(%L, %L)$$, :'q1', tests.uid('W3'))), 'INVALID_BID_STATE:submitted',
  '报了价要先撤回才能说不报');
select is(public.withdraw_bid(:'b3') -> 'my_bid', 'null'::jsonb, '撤回');
select is(tests.revs(:'q1', 'W3') || '/' || (tests.invite(:'q1', 'W3')).status, '1:withdrawn/viewed', '撤回 → withdrawn，邀请回到 viewed');
select is(public.decline_rfq(:'q1', tests.uid('W3'), '没货') -> 'invite' ->> 'status', 'declined', '不报价');
select is(tests.error_of(format($$select public.save_bid_draft(%L, %L, '{}')$$, :'q1', tests.uid('W3'))), 'NOT_INVITED:declined',
  '说了不报就不能再存');
select is(jsonb_array_length(public.list_seller_rfqs(tests.uid('W3'), 'closed')), 1, '不报的在「结束」那一栏');
select tests.logout();
select is(tests.live(:'q1'), 'open/2/null', '实时状态：2 份有效报价；不是竞价不给最低价');

-- =============================================================================
-- 公司看报价、比较表
-- =============================================================================
select tests.login_as(tests.pu('admin'));
select public.get_rfq(:'q1') as g1 \gset
select is((select string_agg((x ->> 'wholesaler_name') || ':' || (x ->> 'status') || ':' || coalesce(x -> 'bid' ->> 'total_sen', '-'), ','
                             order by x ->> 'wholesaler_name')
           from jsonb_array_elements(:'g1'::jsonb -> 'invites') x),
  'W1 创始批发商:quoted:100000,W2 普通批发商:quoted:100500,W3 特别比例:declined:-', 'quotation：报价一进来公司就看得到');
select is((select count(*)::int from public.rfq_bids) + (select count(*)::int from public.rfq_bid_lines)
  + (select count(*)::int from public.rfq_counters), 0, '公司成员不能直接读报价表（只能用函数）');
select public.get_rfq_comparison(:'q1') as cmp \gset
select is(jsonb_array_length(:'cmp'::jsonb -> 'suppliers'), 2, '比较表：两家');
select is((select string_agg((c ->> 'unit_price_sen') || case when (c ->> 'is_lowest')::boolean then '*' else '' end, ',' order by c ->> 'unit_price_sen')
           from jsonb_array_elements(:'cmp'::jsonb -> 'lines' -> 0 -> 'cells') c), '7900*,8000', '第 1 行最低的是 W1');
select is((select string_agg((c ->> 'unit_price_sen') || case when (c ->> 'is_lowest')::boolean then '*' else '' end, ',' order by c ->> 'unit_price_sen')
           from jsonb_array_elements(:'cmp'::jsonb -> 'lines' -> 1 -> 'cells') c), '3900*,4200', '第 2 行最低的是 W2');
select is(:'cmp'::jsonb -> 'best_single' ->> 'total_sen', '100000', '一家全包最便宜：W1 RM1,000');
select is(:'cmp'::jsonb -> 'best_split' ->> 'total_sen', '99500', '每行选最便宜：79000 + 19500 + 两家运费 1000');
select is(:'cmp'::jsonb -> 'lines' -> 0 ->> 'target_unit_price_sen', '8000', '公司自己看得到 target');
select tests.login_as(tests.pu('finance'));
select is(jsonb_array_length(public.get_rfq_comparison(:'q1') -> 'lines'), 2, 'finance 也看得到比较表');
select is(public.get_rfq(:'q1') -> 'actions' ->> 'can_award', 'false', 'finance 不能选中标');
select tests.login_as(tests.pu('approver'));
select is(tests.error_of(format($$select public.get_rfq_comparison(%L)$$, :'q1')), 'NOT_ALLOWED', 'approver 看不到比较表');
select public.get_rfq(:'q1') as g1a \gset
select ok(:'g1a'::jsonb ->> 'access' = 'basic' and :'g1a' not like '%: 100500%' and :'g1a' not like '%: 100000%' and :'g1a'::jsonb -> 'lines' -> 0 ->> 'target_unit_price_sen' is null
  and :'g1a'::jsonb ->> 'bid_count' = '2', '能管那个分店的成员：只看进度（几家报了），没有价钱、target');
select is((select count(*)::int from public.rfqs), 0, 'approver 不能直接读询价表');
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format($$select public.get_rfq(%L)$$, :'q1')), 'NOT_ALLOWED', '别家公司看不到');
select is(tests.error_of(format($$select public.list_rfqs(%L)$$, :'c1')), 'NOT_ALLOWED', '别家公司不能列');

-- =============================================================================
-- 还价：接受变新版、不接受、轮数上限、自己再报一版、过期
-- =============================================================================
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, %L)$$, :'q1', tests.uid('W2'), :'b2',
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'unit_price_sen', 7800)))), 'NOT_ALLOWED', '只有 admin 能还价');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, %L)$$, :'q1', tests.uid('W1'), :'b1',
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'unit_price_sen', 7800)))), 'INVALID_BID_STATE:superseded',
  '只能对现在有效的那一版还价');
select is(public.send_counter_offer(:'q1', tests.uid('W2'), :'b2',
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'unit_price_sen', 7800)), '量大，再便宜一点') ->> 'status',
  'open', '对 W2 还价：第 1 行 RM78');
select is(tests.wnotes('W2', 'rfq_counter'), 1, '通知 W2');
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.accept_counter(%L)$$, (tests.counter(:'q1', 'W2')).id)), 'NOT_ALLOWED', '别家不能回');
select tests.login_as(tests.uid('seller2'));
select is(public.get_seller_rfq(:'q1', tests.uid('W2')) -> 'counters' -> 0 ->> 'new_total_sen', '98500', '批发商看到还价后的总额 78000 + 19500 + 1000');
select is(jsonb_array_length(public.list_seller_rfqs(tests.uid('W2'), 'open')), 1, '有等我回的还价 → 在「要处理」那一栏');
select is(public.accept_counter((tests.counter(:'q1', 'W2')).id) -> 'my_bid' ->> 'total_sen', '98500', '接受 → 自动建新的一版');
select is(tests.revs(:'q1', 'W2') || '/' || (tests.cur(:'q1', 'W2')).source || '/' || (tests.cur(:'q1', 'W2')).credit_days,
  '1:superseded,2:submitted/counter/30', '新版 source = counter，其他条件照原来那一版');
select is((tests.counter(:'q1', 'W2')).status::text, 'accepted', '还价 accepted');
select is(tests.error_of(format($$select public.accept_counter(%L)$$, (tests.counter(:'q1', 'W2')).id)), 'COUNTER_NOT_ALLOWED:accepted', '回过了');
select tests.login_as(tests.pu('admin'));
select is(tests.upayload('admin', 'rfq_bid_received', :'q1', '%"counter": "accepted"%') ->> 'total_sen', '98500', '通知公司：对方接受了');
select public.send_counter_offer(:'q1', tests.uid('W2'), (tests.cur(:'q1', 'W2')).id,
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 2), 'unit_price_sen', 3500))) is not null as _ \gset
select tests.login_as(tests.uid('seller2'));
select is(public.reject_counter((tests.counter(:'q1', 'W2')).id, '已经是底价') -> 'my_bid' ->> 'total_sen', '98500', '不接受：原来的报价照旧');
select is((tests.counter(:'q1', 'W2')).status::text, 'rejected', '还价 rejected');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, %L)$$, :'q1', tests.uid('W2'), (tests.cur(:'q1', 'W2')).id,
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 2), 'unit_price_sen', 3400)))), 'COUNTER_LIMIT_REACHED:2',
  '每家最多 2 轮');
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, %L)$$, :'q1', tests.uid('W1'), (tests.cur(:'q1', 'W1')).id,
  '[{"rfq_line_id": "00000000-0000-4000-8000-000000000000", "unit_price_sen": 1}]')), 'INVALID_VALUE:lines', '还价的行要是那一版能供的行');
select public.send_counter_offer(:'q1', tests.uid('W1'), (tests.cur(:'q1', 'W1')).id,
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'unit_price_sen', 7700))) is not null as _ \gset
select tests.login_as(tests.uid('seller1'));
select public.save_bid_draft(:'q1', tests.uid('W1'), tests.bid(:'q1', '7850,4200', 0)) as b1c \gset
select is(public.submit_bid(:'b1c') -> 'my_bid' ->> 'total_sen', '99500', 'W1 不回还价，自己再报一版');
select is((tests.counter(:'q1', 'W1')).status::text, 'superseded', '还价 → superseded');
select tests.login_as(tests.pu('admin'));
select public.send_counter_offer(:'q1', tests.uid('W1'), (tests.cur(:'q1', 'W1')).id,
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'unit_price_sen', 7700))) is not null as _ \gset
select tests.logout();
update public.rfq_counters set expires_at = now() - interval '1 minute' where id = (tests.counter(:'q1', 'W1')).id;
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.accept_counter(%L)$$, (tests.counter(:'q1', 'W1')).id)), 'COUNTER_NOT_ALLOWED:expired',
  '过了 48 小时不能再接受');
select tests.logout();
select is(public.run_procurement_minutely() ->> 'counters_expired', '1', '定时任务把过期的还价标成 expired');
select is((tests.counter(:'q1', 'W1')).status::text, 'expired', '还价 expired');

-- =============================================================================
-- 中标：中标申请单走审批；被拒回到 closed；再选、拆成每家一张采购单
-- =============================================================================
select tests.login_as(tests.pu('finance'));
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'q1', tests.aw(:'q1', 'W1,W1'))), 'NOT_ALLOWED', '只有 admin 能选中标');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'q1',
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 1), 'bid_id', :'b1')))), 'INVALID_AWARD:bid_id',
  '被取代的旧版不能中标');
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'q1',
  tests.aw(:'q1', 'W1') || tests.aw(:'q1', 'W2'))), 'INVALID_AWARD:rfq_line_id', '一行只能给一家');
select is(tests.error_of(format($$select public.award_rfq(%L, '[]')$$, :'q1')), 'INVALID_AWARD:lines', '至少选一行');
select public.award_rfq(:'q1', tests.aw(:'q1', 'W1,W1'), '全部给 W1') as aw1 \gset
select is(:'aw1'::jsonb ->> 'status' || '/' || (:'aw1'::jsonb ->> 'pre_approved') || '/' || (:'aw1'::jsonb ->> 'total_sen'),
  'pending_approval/false/99500', '不是从已批申请单来的 → 中标申请单要审批');
select (:'aw1'::jsonb ->> 'requisition_id')::uuid as ar1 \gset
select is((tests.req(:'ar1')).source || '/' || tests.req_lines(:'ar1') || '/' || (tests.req(:'ar1')).shipping_total_sen,
  'rfq_award/quoted:open,quoted:open/0', '中标申请单：source = rfq_award，行是 quoted，价钱和运费照报价');
select is((tests.rfq(:'q1')).status::text || '/' || tests.awards(:'q1'), 'closed/W1 创始批发商:pending_approval',
  '开着的 quotation 选中标 → 先截止；中标等审批');
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'q1', tests.aw(:'q1', 'W2,W2'))), 'INVALID_RFQ_STATE:closed',
  '有等审批的中标时不能再选');
select is(tests.error_of(format($$select public.cancel_rfq(%L, 'x')$$, :'q1')), 'INVALID_RFQ_STATE:closed', '……也不能取消询价');
select is(tests.error_of(format($$select public.approve_requisition(%L, 1)$$, :'ar1')), 'CANNOT_APPROVE_OWN', '选中标的人不能自己批');
select is(public.get_rfq(:'q1') -> 'award' ->> 'status', 'pending_approval', '询价上看得到中标申请单');
select tests.login_as(tests.pu('approver'));
select is(public.reject_requisition(:'ar1', 1, '太贵，再谈') ->> 'status', 'rejected', 'approver 不批');
select is((tests.rfq(:'q1')).status::text || '/' || tests.awards(:'q1') || '/' || (tests.cur(:'q1', 'W1')).status,
  'closed/W1 创始批发商:rejected/submitted', '被拒：中标作废、询价回到 closed、报价照旧是 submitted');
select is((select count(*)::int from public.purchase_orders where rfq_id = :'q1'), 0, '没有采购单');
select tests.login_as(tests.pu('admin'));
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'q1',
  jsonb_build_array(jsonb_build_object('rfq_line_id', tests.line(:'q1', 2), 'bid_id', :'b3')))), 'INVALID_AWARD:bid_id', '撤回的报价不能中标');
select public.award_rfq(:'q1', tests.aw(:'q1', 'W1,W2')) as aw2 \gset
select (:'aw2'::jsonb ->> 'requisition_id')::uuid as ar2 \gset
select is(:'aw2'::jsonb ->> 'total_sen', '99000', '重选：第 1 行 W1（78500）、第 2 行 W2（19500）+ W2 运费 1000');
select tests.login_as(tests.pu('approver'));
select is(public.approve_requisition(:'ar2', 1) ->> 'status', 'ordered', 'approver 批准 → 马上照报价发采购单');
select is(tests.pos(:'ar2'), 'W1 创始批发商:78500+0:issued,W2 普通批发商:19500+1000:issued',
  '每家一张采购单；价钱、运费照报价（不重新报价：W2 的运费是报价的 1000，不是平常的）');
select is((select string_agg(i.name_snapshot || ':' || i.unit_price_sen || 'x' || i.qty, ',' order by i.name_snapshot)
           from public.purchase_orders po join public.order_items i on i.order_id = po.order_id where po.rfq_id = :'q1'),
  '16oz PP 杯:7850x10,95 平盖:3900x5', '订单明细 = 中标价');
select is((select string_agg(po.credit_days::text, ',' order by w.name) from public.purchase_orders po
           join public.wholesalers w on w.id = po.wholesaler_id where po.rfq_id = :'q1'), '0,30', '采购单的记账天数照报价');
select is((tests.rfq(:'q1')).status::text || '/' || tests.awards(:'q1'),
  'awarded/W1 创始批发商:approved,W1 创始批发商:rejected,W2 普通批发商:approved', '询价 awarded');
select is(tests.revs(:'q1', 'W1') || ' ' || tests.revs(:'q1', 'W2'),
  '1:superseded,2:superseded,3:awarded 1:superseded,2:awarded', '报价 awarded');
select is(tests.wpayload('W1', 'rfq_result') ->> 'result', 'won', '通知中标的');
select is(tests.wnotes('W1', 'order_new') + tests.wnotes('W2', 'order_new'), 2, '批发商照旧收到新订单通知');
select tests.login_as(tests.uid('seller2'));
select ok(public.get_seller_rfq(:'q1', tests.uid('W2')) -> 'result' ->> 'status' = 'won'
  and public.get_seller_rfq(:'q1', tests.uid('W2')) -> 'result' ->> 'po_no' like 'PO%'
  and public.get_seller_rfq(:'q1', tests.uid('W2')) -> 'result' -> 'line_nos' = '[2]', '批发商看到结果：中了第 2 行、采购单号');
select is(public.confirm_order((select order_id from public.purchase_orders where rfq_id = :'q1' and wholesaler_id = tests.uid('W2')), '{}')::text,
  'confirmed', '批发商照平常确认订单');
select is((select status::text from public.purchase_orders where rfq_id = :'q1' and wholesaler_id = tests.uid('W2')), 'acknowledged',
  '采购单 → acknowledged');
select is(tests.error_of(format($$select public.save_bid_draft(%L, %L, '{}')$$, :'q1', tests.uid('W2'))), 'RFQ_NOT_OPEN:awarded', '有结果了不能再报');

-- =============================================================================
-- sealed：截止之前公司一个价钱都读不到
-- =============================================================================
select tests.mk_rfq(:'c1', :'site1', 'sealed', 'W1,W2,W3', jsonb_build_object('quote_deadline', :'dl'::timestamptz)) as s1 \gset
select tests.login_as(tests.uid('seller1'));
select public.save_bid_draft(:'s1', tests.uid('W1'), tests.bid(:'s1', '8111,4111', 333)) as sb1 \gset
select public.submit_bid(:'sb1') is not null as _ \gset
select tests.login_as(tests.uid('seller2'));
select public.save_bid_draft(:'s1', tests.uid('W2'), tests.bid(:'s1', '7999,4222', 0)) as sb2 \gset
select public.submit_bid(:'sb2') is not null as _ \gset
select public.save_bid_draft(:'s1', tests.uid('W2'), tests.bid(:'s1', '7888,4222', 0)) as sb2b \gset
select is(public.submit_bid(:'sb2b') -> 'my_bid' ->> 'revision', '2', 'sealed 截止前批发商可以改（新的一版）');
select tests.login_as(tests.pu('admin'));
select public.get_rfq(:'s1') as gs \gset
select ok(:'gs'::jsonb ->> 'prices_visible' = 'false' and :'gs'::jsonb ->> 'bid_count' = '2'
  and :'gs' not like '%"total_sen"%' and :'gs' not like '%"unit_price_sen"%' and :'gs' not like '%: 99990%' and :'gs' not like '%: 101998%'
  and :'gs'::jsonb -> 'live' ->> 'best_total_sen' is null,
  'sealed 截止前 get_rfq：只知道几家报了，没有任何金额');
select is((select string_agg((x ->> 'has_bid') || ':' || (x -> 'bid')::text, ',' order by x ->> 'wholesaler_name')
           from jsonb_array_elements(:'gs'::jsonb -> 'invites') x), 'true:null,true:null,false:null', '每家只有「报了没有」');
select is(tests.error_of(format($$select public.get_rfq_comparison(%L)$$, :'s1')), 'INVALID_RFQ_STATE:sealed', '比较表打不开');
select is((select count(*)::int from public.rfq_bids) + (select count(*)::int from public.rfq_bid_lines), 0,
  '直接读报价表也读不到（没有给公司成员的 RLS 规则）');
select ok(tests.upayload('admin', 'rfq_bid_received', :'s1') ->> 'kind' = 'sealed'
  and (select count(*) from public.notifications n where n.payload ->> 'rfq_id' = :'s1' and n.payload ? 'total_sen') = 0,
  'sealed 的「收到报价」通知不说价钱');
select is((select count(*)::int from public.rfq_live_status where rfq_id = :'s1' and best_total_sen is null and bid_count = 2), 1,
  '实时状态（公司读得到）没有最低价');
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, '[]')$$, :'s1', tests.uid('W1'), :'sb1')),
  'COUNTER_NOT_ALLOWED:sealed', '截止前不能还价');
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'s1', tests.aw(:'s1', 'W1,W1'))), 'INVALID_RFQ_STATE:open',
  'sealed 截止前不能选中标');
select tests.login_as(tests.pu('finance'));
select ok(public.get_rfq(:'s1')::text not like '%: 99990%' and public.get_rfq(:'s1') ->> 'prices_visible' = 'false' and (select count(*) from public.rfq_bids) = 0, 'finance 也一样看不到');
select tests.login_as(tests.pu('admin'));
-- 时间到了（定时任务还没跑）
select tests.shift(:'s1', 'quote_deadline', '-1 second');
select public.get_rfq(:'s1') as gs2 \gset
select ok(:'gs2'::jsonb ->> 'status' = 'closed' and :'gs2'::jsonb ->> 'prices_visible' = 'true' and :'gs2' like '%: 99990%',
  '过了截止时间（不等定时任务）：状态 closed、价钱一起打开');
select is((tests.rfq(:'s1')).status::text, 'closed', '状态写进去了');
select is(tests.upayload('admin', 'rfq_closed', :'s1') ->> 'bid_count', '2', '通知公司 admin：截止了，2 份报价');
select is(public.get_rfq_comparison(:'s1') -> 'best_single' ->> 'total_sen', '99990', '比较表打开了：W2 78880 + 21110');
select tests.login_as(tests.uid('seller1'));
select public.get_seller_rfq(:'s1', tests.uid('W1')) -> 'draft' is not null as _ \gset
select is(tests.error_of(format($$select public.save_bid_draft(%L, %L, '{}')$$, :'s1', tests.uid('W1'))), 'RFQ_NOT_OPEN:closed', '截止后不能再报');
select is(tests.error_of(format($$select public.withdraw_bid(%L)$$, :'sb1')), 'RFQ_NOT_OPEN:closed', '……也不能撤回');
select tests.login_as(tests.pu('admin'));
select is(public.reopen_rfq(:'s1', now() + interval '1 day') ->> 'status' || '/' || (tests.rfq(:'s1')).round, 'open/2', '重开一轮');
select is(public.get_rfq(:'s1') ->> 'prices_visible', 'false', '重开的 sealed 又盖起来');
select tests.shift(:'s1', 'quote_deadline', '-1 second');
select public.reopen_rfq(:'s1', now() + interval '1 day') is not null as _ \gset
select tests.shift(:'s1', 'quote_deadline', '-1 second');
select is(tests.error_of(format($$select public.reopen_rfq(%L, now() + interval '1 day')$$, :'s1')), 'INVALID_RFQ_STATE:max_rounds', '最多 3 轮');
select is(tests.error_of(format($$select public.cancel_rfq(%L, ' ')$$, :'s1')), 'INVALID_NOTE', '取消要写原因');
select is(public.cancel_rfq(:'s1', '不买了') ->> 'status', 'cancelled', '取消');
select is(tests.wpayload('W2', 'rfq_result', :'s1') ->> 'result', 'cancelled', '报过价的批发商收到「取消了」');

-- =============================================================================
-- 从已批的申请单来：在容差内自动批准；超过要审批；采购单取消回到找货
-- =============================================================================
select tests.login_as(tests.pu('req'));
select public.create_requisition(:'site1', '厨房用品') as pr1 \gset
select public.save_requisition_lines(:'pr1',
  '[{"kind": "free_text", "description": "不锈钢汤桶 40L", "qty": 3, "unit_price_sen": 12000},
    {"kind": "free_text", "description": "定制围裙", "qty": 10, "unit_price_sen": 2000}]') is not null as _ \gset
select public.submit_requisition(:'pr1') is not null as _ \gset
select tests.login_as(tests.pu('approver'));
select public.approve_requisition(:'pr1', 1) is not null as _ \gset
select is((tests.req(:'pr1')).status::text || '/' || tests.req_lines(:'pr1'), 'partially_ordered/free_text:sourcing,free_text:sourcing',
  '已批的申请单：没上架的行在找货');
select tests.login_as(tests.pu('req'));
select is(tests.error_of(format($$select public.create_rfq_from_requisition(%L)$$, :'pr1')), 'NOT_ALLOWED', 'requester 不能开询价');
select tests.login_as(tests.pu('admin'));
select public.create_rfq_from_requisition(:'pr1') as q2 \gset
select is((select string_agg(l.description || ':' || l.qty || ':' || l.target_unit_price_sen || ':' || (l.requisition_line_id is not null), ',' order by l.line_no)
           from public.rfq_lines l where l.rfq_id = :'q2'), '不锈钢汤桶 40L:3:12000:true,定制围裙:10:2000:true',
  '找货的行变成询价行（估价当 target）');
select is(tests.error_of(format($$select public.create_rfq_from_requisition(%L)$$, :'pr1')), 'INVALID_REQUISITION_STATE:no_sourcing_lines',
  '已经在一张询价里的行不会再开一次');
select public.update_rfq(:'q2', jsonb_build_object('quote_deadline', :'dl'::timestamptz)) is not null as _ \gset
select public.set_rfq_invites(:'q2', array[tests.uid('W1'), tests.uid('W3')]) is not null as _ \gset
select public.publish_rfq(:'q2') is not null as _ \gset
select tests.login_as(tests.pu('req'));
select ok(public.get_rfq(:'q2') ->> 'access' = 'basic' and (select count(*) from public.rfqs) = 1
  and jsonb_array_length(public.list_rfqs(:'c1')) >= 1, '申请人看得到从自己申请单来的询价（进度）');
select tests.login_as(tests.uid('seller3'));
select public.save_bid_draft(:'q2', tests.uid('W3'), tests.bid(:'q2', '11000,2100', 500)) as pb3 \gset
select public.submit_bid(:'pb3') is not null as _ \gset
select tests.login_as(tests.uid('seller1'));
select public.save_bid_draft(:'q2', tests.uid('W1'), tests.bid(:'q2', '13500,1900', 0)) as pb1 \gset
select public.submit_bid(:'pb1') is not null as _ \gset
select tests.login_as(tests.pu('admin'));
-- 第 1 行给 W3：33000 + 运费 500 = 33500 ≤ 批准的估价 36000 → 自动批准
select public.award_rfq(:'q2', tests.aw(:'q2', 'W3,-')) as aw3 \gset
select (:'aw3'::jsonb ->> 'requisition_id')::uuid as ar3 \gset
select is(:'aw3'::jsonb ->> 'status' || '/' || (:'aw3'::jsonb ->> 'pre_approved') || '/' || jsonb_array_length(:'aw3'::jsonb -> 'purchase_orders'),
  'ordered/true/1', '从已批申请单来、总额在批准的估价内 → 自动批准，马上有采购单');
select is((select a.comment || '/' || a.is_auto from public.requisition_approvals a where a.requisition_id = :'ar3'), 'PRE_APPROVED/true',
  '审批记录：PRE_APPROVED（系统）');
select is(tests.pos(:'ar3'), 'W3 特别比例:33000+500:issued', '采购单照中标价');
select is((tests.req(:'ar3')).parent_requisition_id, :'pr1'::uuid, '中标申请单记得是从哪张申请单来的');
select is((tests.req(:'pr1')).status::text || '/' || tests.req_lines(:'pr1'), 'partially_ordered/free_text:ordered,free_text:sourcing',
  '原申请单：中标的那一行 ordered，另一行还在找货');
select is((tests.rfq(:'q2')).status::text || '/' || tests.revs(:'q2', 'W3') || '/' || tests.revs(:'q2', 'W1'),
  'awarded/1:awarded/1:not_awarded', '询价 awarded；没中的 not_awarded');
select is(tests.wpayload('W1', 'rfq_result', :'q2') ->> 'result', 'lost', '通知没中的');
-- 剩下那一行再开一张：报价 2200 × 10 = 22000 > 估价 20000 → 要审批
select public.create_rfq_from_requisition(:'pr1') as q3 \gset
select is((select count(*)::int from public.rfq_lines where rfq_id = :'q3'), 1, '剩下的一行可以再开一张询价');
select public.update_rfq(:'q3', jsonb_build_object('quote_deadline', :'dl'::timestamptz)) is not null as _ \gset
select public.set_rfq_invites(:'q3', array[tests.uid('W1')]) is not null as _ \gset
select public.publish_rfq(:'q3') is not null as _ \gset
select tests.login_as(tests.uid('seller1'));
select public.save_bid_draft(:'q3', tests.uid('W1'), tests.bid(:'q3', '2200', 0)) as pb4 \gset
select public.submit_bid(:'pb4') is not null as _ \gset
select tests.login_as(tests.pu('admin'));
select public.award_rfq(:'q3', tests.aw(:'q3', 'W1')) as aw4 \gset
select is(:'aw4'::jsonb ->> 'status' || '/' || (:'aw4'::jsonb ->> 'pre_approved'), 'pending_approval/false',
  '超过批准的估价（22000 > 20000）→ 要审批');
select tests.logout();
update public.companies set reissue_tolerance_bp = 1000 where id = :'c1';
select tests.login_as(tests.pu('approver'));
select public.return_requisition((:'aw4'::jsonb ->> 'requisition_id')::uuid, 1, '再问一家') is not null as _ \gset
select is((tests.req((:'aw4'::jsonb ->> 'requisition_id')::uuid)).status::text || '/' || (tests.rfq(:'q3')).status || '/' || tests.awards(:'q3'),
  'cancelled/closed/W1 创始批发商:rejected', '中标申请单被退回 = 作废（没东西可改），询价回到 closed');
select tests.login_as(tests.pu('admin'));
select is(public.award_rfq(:'q3', tests.aw(:'q3', 'W1')) ->> 'pre_approved', 'true', '公司容差调到 10%：22000 ≤ 20000 × 1.1 → 自动批准');
select is((tests.req(:'pr1')).status::text || '/' || tests.req_lines(:'pr1'), 'ordered/free_text:ordered,free_text:ordered', '原申请单全部下单了');
-- 批发商说缺货 → 采购单取消 → 原申请单那一行回到找货
select tests.login_as(tests.uid('seller1'));
select public.set_order_status((select order_id from public.purchase_orders where rfq_id = :'q3'), 'out_of_stock') is not null as _ \gset
select is((select status::text from public.purchase_orders where rfq_id = :'q3'), 'cancelled', '批发商缺货 → 采购单取消');
select is((tests.req(:'pr1')).status::text || '/' || tests.req_lines(:'pr1'), 'partially_ordered/free_text:ordered,free_text:sourcing',
  '原申请单那一行回到找货，可以再开询价');
select tests.login_as(tests.pu('admin'));
select ok(public.create_rfq_from_requisition(:'pr1') is not null, '可以再开一张询价');

-- =============================================================================
-- 反向竞价
-- =============================================================================
select tests.login_as(tests.pu('admin'));
select public.create_rfq(:'c1', :'site1', 'reverse_auction', '杯子竞价',
  '[{"description": "16oz PP 杯", "unit": "carton", "pack_qty": 1000, "qty": 10, "target_unit_price_sen": 7500},
    {"description": "95 平盖", "unit": "carton", "pack_qty": 1000, "qty": 5}]',
  jsonb_build_object('auction_starts_at', now() + interval '1 hour', 'auction_ends_at', now() + interval '70 minutes')) as a1 \gset
select public.set_rfq_invites(:'a1', array[tests.uid('W1')]) is not null as _ \gset
select is(tests.error_of(format($$select public.publish_rfq(%L)$$, :'a1')), 'AUCTION_NEEDS_TWO', '竞价至少邀请两家');
select public.set_rfq_invites(:'a1', array[tests.uid('W1'), tests.uid('W2'), tests.uid('W3')]) is not null as _ \gset
select is(tests.error_of(format($$select public.publish_rfq(%L)$$, :'a1')), 'INVALID_VALUE:auction_window', '竞价时间至少 15 分钟');
select public.update_rfq(:'a1', jsonb_build_object('auction_ends_at', now() + interval '2 hours')) is not null as _ \gset
select is(public.publish_rfq(:'a1') ->> 'status', 'scheduled', '发出 → scheduled（还没开始）');
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a1', tests.uid('W1'), tests.alines(:'a1', '8000,4000'))),
  'AUCTION_NOT_LIVE', '还没开始不能出价');
select is(tests.error_of(format($$select public.save_bid_draft(%L, %L, '{}')$$, :'a1', tests.uid('W1'))), 'RFQ_NOT_OPEN:scheduled',
  '竞价不用一般的报价');
select tests.logout();
select is(public.run_procurement_minutely() ->> 'auction_starting', '0', '离开始还有 1 小时：不通知');
select tests.shift(:'a1', 'auction_starts_at', '10 minutes');
select is(public.run_procurement_minutely() ->> 'auction_starting', '1', '开始前 15 分钟通知被邀请的');
select is(tests.wnotes('W1', 'auction_starting') + tests.wnotes('W2', 'auction_starting'), 2, 'W1、W2 都收到');
select is(public.run_procurement_minutely() ->> 'auction_starting', '0', '只通知一次');
-- 开始了（定时任务还没跑：状态还是 scheduled）
select tests.shift(:'a1', 'auction_starts_at', '-10 minutes');
select tests.shift(:'a1', 'auction_ends_at', '30 minutes');
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a1', tests.uid('W1'), tests.alines(:'a1', '8000,-'))),
  'BID_INCOMPLETE:' || tests.line(:'a1', 2), '竞价每一行都要报');
select public.place_auction_bid(:'a1', tests.uid('W1'), tests.alines(:'a1', '8000,4000')) as ab1 \gset
select is(:'ab1'::jsonb ->> 'rank' || '/' || (:'ab1'::jsonb ->> 'total_sen') || '/' || (:'ab1'::jsonb ->> 'extended') || '/' || (:'ab1'::jsonb ->> 'max_next_total_sen'),
  '1/100000/false/99500', 'W1 出 RM1,000：第 1 名；下次最多 RM995（至少降 0.5%）');
select ok(not (:'ab1'::jsonb ? 'best_total_sen') or :'ab1'::jsonb ->> 'best_total_sen' is null, '没开 show_best_price：不给最低价');
select is((tests.rfq(:'a1')).status::text, 'open', '时间到了：出价时状态自己变 open（不等定时任务）');
select tests.login_as(tests.uid('seller2'));
select is(public.place_auction_bid(:'a1', tests.uid('W2'), tests.alines(:'a1', '8000,4000')) ->> 'rank', '2', '同价：先到的 W1 排前面');
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a1', tests.uid('W2'), tests.alines(:'a1', '7960,4000'))),
  'BID_TOO_HIGH:99500', '降不到 0.5%（99600 > 99500）→ BID_TOO_HIGH，detail = 最高可以出多少');
select is(tests.wnotes('W1', 'auction_outbid'), 0, 'W1 名次没掉，不通知');
select is(public.place_auction_bid(:'a1', tests.uid('W2'), tests.alines(:'a1', '7950,4000')) ->> 'rank', '1', 'W2 出 99500 → 第 1 名');
select is(tests.wnotes('W1', 'auction_outbid') || '/' || (tests.wpayload('W1', 'auction_outbid') ->> 'rank'), '1/2', 'W1 名次掉了：通知（第 2 名）');
select is(tests.revs(:'a1', 'W2'), '1:superseded,2:submitted', '每次出价是新的一版');
select public.get_seller_rfq(:'a1', tests.uid('W2')) as av2 \gset
select ok(:'av2' not like '%W1%' and :'av2' not like '%: 7500%' and :'av2' not like '%target%'
  and :'av2'::jsonb -> 'auction' ->> 'my_rank' = '1' and :'av2'::jsonb -> 'auction' ->> 'best_total_sen' is null,
  '竞价页：只有自己的名次；没有别家名字、别家价钱、target、最低价');
select is(jsonb_array_length(public.list_seller_rfqs(tests.uid('W2'), 'open')), 1, '进行中的竞价留在「要处理」那一栏');
select tests.login_as(tests.uid('seller1'));
select is(public.get_seller_rfq(:'a1', tests.uid('W1')) -> 'auction' ->> 'my_rank', '2', 'W1 看到自己第 2 名');
select is((select count(*)::int from public.rfq_live_status where rfq_id = :'a1' and bid_count = 2 and best_total_sen is null), 1,
  '被邀请的批发商读得到实时状态（没有最低价）');
select is((tests.rfq(:'a1')).extensions_used, 0, '离结束还久：不延长');
-- 最后 2 分钟内出价 → 延长
select tests.shift(:'a1', 'auction_ends_at', '1 minute');
select (tests.rfq(:'a1')).auction_ends_at as end0 \gset
select public.place_auction_bid(:'a1', tests.uid('W1'), tests.alines(:'a1', '7800,4000')) as ab2 \gset
select is(:'ab2'::jsonb ->> 'extended' || '/' || (:'ab2'::jsonb ->> 'rank'), 'true/1', '最后 2 分钟内出价 → 延长；W1 回到第 1 名');
select is((tests.rfq(:'a1')).auction_ends_at - :'end0'::timestamptz || '/' || (tests.rfq(:'a1')).extensions_used, '00:02:00/1',
  '结束时间往后 2 分钟，用了 1 次');
select is(tests.wnotes('W2', 'auction_extended') + tests.wnotes('W1', 'auction_extended'), 2, '通知大家延长了');
select is(tests.wnotes('W2', 'auction_outbid'), 1, 'W2 名次掉了：通知');
select tests.logout();
update public.rfqs set max_extensions = 1 where id = :'a1';
select tests.shift(:'a1', 'auction_ends_at', '1 minute');
select tests.login_as(tests.uid('seller2'));
select is(public.place_auction_bid(:'a1', tests.uid('W2'), tests.alines(:'a1', '7700,4000')) ->> 'extended', 'false', '延长次数用完了：不再延长');
select is(tests.wnotes('W1', 'auction_outbid'), 1, '5 分钟内同一家只通知一次名次掉了');
select tests.login_as(tests.pu('admin'));
select public.get_rfq(:'a1') as ga \gset
select is(jsonb_array_length(:'ga'::jsonb -> 'bid_history'), 5, '公司的竞价看板：5 次出价');
select is(:'ga'::jsonb -> 'live' ->> 'best_total_sen', '97000', '看板上的最低价');
select is(tests.error_of(format($$select public.award_rfq(%L, %L)$$, :'a1', tests.aw(:'a1', 'W2,W2'))), 'INVALID_RFQ_STATE:open',
  '竞价进行中不能选中标');
select is(tests.error_of(format($$select public.send_counter_offer(%L, %L, %L, '[]')$$, :'a1', tests.uid('W2'), (tests.cur(:'a1', 'W2')).id)),
  'COUNTER_NOT_ALLOWED:auction', '竞价不能还价');
select tests.login_as(tests.uid('seller2'));
select is(tests.error_of(format($$select public.withdraw_bid(%L)$$, (tests.cur(:'a1', 'W2')).id)), 'RFQ_NOT_OPEN:open', '竞价不能撤回');
-- 结束了
select tests.shift(:'a1', 'auction_ends_at', '-1 second');
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a1', tests.uid('W2'), tests.alines(:'a1', '7000,4000'))),
  'AUCTION_NOT_LIVE', '时间过了（定时任务还没跑）不能再出');
select tests.logout();
select is(public.run_procurement_minutely() ->> 'synced', '1', '定时任务：竞价结束 → closed');
select is((tests.rfq(:'a1')).status::text || '/' || tests.live(:'a1'), 'closed/closed/2/null', '状态 closed');
select tests.login_as(tests.pu('admin'));
select is(public.award_rfq(:'a1', tests.aw(:'a1', 'W2,W2')) ->> 'status', 'pending_approval', '结束后选最低的 W2 → 走审批');

-- beat_best + show_best_price
select tests.mk_rfq(:'c1', :'site1', 'reverse_auction', 'W1,W2', jsonb_build_object(
  'auction_starts_at', now() + interval '1 hour', 'auction_ends_at', now() + interval '3 hours',
  'auction_rule', 'beat_best', 'show_best_price', true, 'min_decrement_bp', 50)) as a2 \gset
select tests.shift(:'a2', 'auction_starts_at', '-1 minute');
select tests.login_as(tests.uid('seller1'));
select is(public.place_auction_bid(:'a2', tests.uid('W1'), tests.alines(:'a2', '8000,4000')) ->> 'best_total_sen', '100000', 'W1 先出 100000');
select tests.login_as(tests.uid('seller2'));
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a2', tests.uid('W2'), tests.alines(:'a2', '8000,4000'))),
  'BID_NOT_LOWEST:99999', 'beat_best：一定要比现在最低的低');
select is(public.place_auction_bid(:'a2', tests.uid('W2'), tests.alines(:'a2', '8000,3999'), 4) ->> 'best_total_sen', '99999',
  'W2 出 99999（含运费 4 仙）→ 最低');
select tests.login_as(tests.uid('seller1'));
select public.get_seller_rfq(:'a2', tests.uid('W1')) as av1 \gset
select ok(:'av1'::jsonb -> 'auction' ->> 'best_total_sen' = '99999' and :'av1'::jsonb -> 'auction' ->> 'my_rank' = '2' and :'av1' not like '%W2%',
  '开了 show_best_price：看到匿名的最低总价，还是没有名字');
select is((select best_total_sen from public.rfq_live_status where rfq_id = :'a2'), 99999, '实时状态有最低价');
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a2', tests.uid('W1'), tests.alines(:'a2', '7960,4000'))),
  'BID_TOO_HIGH:99500', 'beat_best 也要比自己上一次低 0.5%');
select tests.login_as(tests.uid('seller3'));
select is(tests.error_of(format($$select public.place_auction_bid(%L, %L, %L)$$, :'a2', tests.uid('W3'), tests.alines(:'a2', '1,1'))),
  'NOT_INVITED', '没被邀请的不能出价');

-- 方案：Starter 没有反向竞价
select tests.logout();
update public.company_subscriptions set plan_code = 'co_starter', status = 'active', current_period_end = now() + interval '20 days'
where company_id = :'c2';
select tests.login_as(tests.pu('other'));
select is(tests.error_of(format($$select public.create_rfq(%L, %L, 'reverse_auction', 'x')$$, :'c2', :'site_o')),
  'PLAN_FEATURE_REQUIRED:reverse_auction', 'Starter 方案不能开反向竞价');
select ok(public.create_rfq(:'c2', :'site_o', 'sealed', 'x') is not null, 'Starter 可以开一般询价');

-- =============================================================================
-- AI 报价草稿：批发商上传、WhatsApp、公司代传；WhatsApp 按钮
-- =============================================================================
select tests.mk_rfq(:'c1', :'site1', 'quotation', 'W1,W2,W3', jsonb_build_object('quote_deadline', :'dl'::timestamptz)) as q5 \gset
select tests.mk_rfq(:'c1', :'site1', 'quotation', 'W1,W2', jsonb_build_object('quote_deadline', :'dl'::timestamptz)) as q6 \gset
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.create_quote_document(%L, %L, %L, 'pdf')$$, :'q5', tests.uid('W1'),
  'wholesaler/' || tests.uid('W2') || '/quote/a.pdf')), 'INVALID_VALUE:file_path', '档案要放在自己的文件夹');
select public.create_quote_document(:'q5', tests.uid('W1'), 'wholesaler/' || tests.uid('W1') || '/quote/a.pdf', 'pdf') as qd1 \gset
select tests.logout();
select 'bbbbbbbb-2222-4000-8000-000000000001'::uuid as qr1 \gset
select is(public.reserve_procurement_ai_run('quote', :'qd1', tests.uid('seller2'), gen_random_uuid()) ->> 'result', 'not_member', '别家不能跑这份文件');
select is(public.reserve_procurement_ai_run('quote', :'qd1', tests.uid('seller1'), :'qr1') ->> 'result', 'ok', '占位');
select public.get_procurement_doc_context(:'qd1') as qctx \gset
select ok(:'qctx'::jsonb -> 'lines' -> 0 ->> 'ref' = 'L1' and :'qctx'::jsonb -> 'lines' -> 1 ->> 'ref' = 'L2'
  and :'qctx' not like '%target%' and :'qctx' not like '%: 8000%', '给 AI 的行（L1、L2），没有 target 价钱');
select public.apply_procurement_doc(:'qr1', '{"supplier_name": "W1", "shipping_fee_sen": 500, "lead_time_days": 2, "valid_until": "1999-01-01",
  "lines": [{"rfq_line_ref": "L1", "description": "16oz PP cup (clear)", "unit": "CARTON", "pack_qty": 1000, "qty": null, "unit_price_sen": 7000},
            {"rfq_line_ref": "L2", "description": "95 平盖", "unit": "xx", "qty": 99, "unit_price_sen": -5},
            {"rfq_line_ref": "L9", "description": "吸管", "qty": 2, "unit_price_sen": 900},
            {"rfq_line_ref": "L1", "description": "重复", "qty": 1, "unit_price_sen": 1}], "unreadable": []}', '{"model": "m"}') as qap \gset
select (:'qap'::jsonb -> 'document' ->> 'result_ref')::uuid as qb1 \gset
select is(:'qap'::jsonb -> 'document' ->> 'status', 'review', '文件 → review');
select is((select b.status || '/' || b.source || '/' || b.total_sen || '/' || coalesce(b.valid_until::text, 'null')
           from public.rfq_bids b where b.id = :'qb1'), 'draft/upload_ai/70500/null',
  'AI 的结果只建草稿；总额数据库算（7000 × 10 + 500）；过去的有效期不收');
select is((select string_agg(l.line_no || ':' || bl.can_supply || ':' || coalesce(bl.unit_price_sen::text, '-') || ':' || bl.offered_qty, ',' order by l.line_no)
           from public.rfq_bid_lines bl join public.rfq_lines l on l.id = bl.rfq_line_id where bl.bid_id = :'qb1'),
  '1:true:7000:10,2:false:-:5', '价钱不是正整数 → 当成没报；数量不超过询价的数量；对不到的行、重复的行不进草稿');
select is(jsonb_array_length(:'qap'::jsonb -> 'document' -> 'draft' -> 'unmatched'), 2, '对不到的行列出来给人看');
select tests.login_as(tests.uid('seller1'));
select is(public.get_seller_rfq(:'q5', tests.uid('W1')) -> 'draft' ->> 'source', 'upload_ai', '批发商看到 AI 预填的草稿');
select is(public.save_bid_draft(:'q5', tests.uid('W1'), tests.bid(:'q5', '7000,3950', 500)), :'qb1'::uuid, '批发商改草稿');
select is(public.submit_bid(:'qb1') -> 'my_bid' ->> 'source', 'upload_ai', '批发商按送出才算数（来源记着是 AI 读的）');
select is((tests.doc(:'qd1')).status::text, 'applied', '文件 → applied');

-- WhatsApp
select tests.logout();
update public.wholesalers set phone = '60125550002', whatsapp_phone = '60125550002' where id = tests.uid('W2');
update public.wholesalers set phone = '60125550003', whatsapp_phone = '60125550003' where id = tests.uid('W3');
select is(public.handle_whatsapp_button('60199999999', null, null, 'RFQQ:' || :'q5', 'wamid.rq0') ->> 'result', 'not_authorized',
  '不认识的号码按「我会报价」');
select is(public.handle_whatsapp_button('60125550002', null, null, 'RFQQ:' || :'q5', 'wamid.rq1') ->> 'result', 'rfq_quote_requested',
  'W2 按「我会报价」');
select ok((tests.invite(:'q5', 'W2')).quote_requested_at is not null and (tests.invite(:'q5', 'W2')).status = 'viewed', '记下来了');
select is(public.handle_whatsapp_button('60125550002', null, null, 'RFQQ:' || :'q5', 'wamid.rq1') ->> 'result', 'duplicate', 'Meta 重送不会做两次');
select is(public.handle_whatsapp_button('60125550003', null, null, 'RFQD:' || :'q5', 'wamid.rq2') ->> 'result', 'rfq_declined', 'W3 按「不报价」');
select is((tests.invite(:'q5', 'W3')).status::text, 'declined', '邀请 → declined');
select is(public.handle_whatsapp_button('60125550002', null, null, 'CONFIRM:' || gen_random_uuid(), 'wamid.rq3') ->> 'result', 'order_not_found',
  '订单的按钮照旧');
select (public.record_whatsapp_message('60125550002', 'text', 'L1 RM68/ctn, L2 RM39/ctn, delivery free', null, 'wamid.q1', '{}') ->> 'id')::uuid as wm1 \gset
select 'bbbbbbbb-2222-4000-8000-000000000002'::uuid as qr2 \gset
select public.reserve_whatsapp_quote(:'wm1', :'qr2') as wq1 \gset
select is(:'wq1'::jsonb ->> 'result' || '/' || (:'wq1'::jsonb ->> 'rfq_no'), 'queued/' || (tests.rfq(:'q5')).rfq_no,
  'W2 发来的文字：两张开着的询价里选 24 小时内按过「我会报价」的那张');
select is(public.reserve_whatsapp_quote(:'wm1', gen_random_uuid()) ->> 'result', 'duplicate', '同一条消息只做一次');
select is(public.get_procurement_doc_context((:'wq1'::jsonb ->> 'document_id')::uuid) -> 'message' ->> 'body',
  'L1 RM68/ctn, L2 RM39/ctn, delivery free', '给 AI 的资料里有消息原文');
select (public.apply_procurement_doc(:'qr2', '{"lines": [{"rfq_line_ref": "L1", "description": "16oz PP 杯", "unit_price_sen": 6800},
  {"rfq_line_ref": "l2", "description": "95 平盖", "unit_price_sen": 3900}], "shipping_fee_sen": null}') -> 'document' ->> 'result_ref')::uuid as qb2 \gset
select is((select b.status || '/' || b.source || '/' || b.total_sen from public.rfq_bids b where b.id = :'qb2'), 'draft/whatsapp_ai/87500',
  'WhatsApp 报价 → 草稿（68000 + 19500）');
select (public.record_whatsapp_message('60125550003', 'text', 'RM70 一箱', null, 'wamid.q2', '{}') ->> 'id')::uuid as wm2 \gset
select is(public.reserve_whatsapp_quote(:'wm2', gen_random_uuid()) ->> 'result', 'no_open_rfq', '没有开着的邀请（说了不报）：照原来的做法');
select (public.record_whatsapp_message('60111000001', 'text', '我要 2 箱杯', null, 'wamid.q3', '{}') ->> 'id')::uuid as wm3 \gset
select is(public.reserve_whatsapp_quote(:'wm3', gen_random_uuid()) ->> 'result', 'not_wholesaler', '小店发来的不是报价');
select tests.login_as(tests.uid('admin'));
select public.admin_list_whatsapp_quotes('review') as wl \gset
select is(jsonb_array_length(:'wl'::jsonb) || '/' || (:'wl'::jsonb -> 0 -> 'bid' ->> 'total_sen') || '/' || jsonb_array_length(:'wl'::jsonb -> 0 -> 'other_rfqs'),
  '1/87500/1', '客服看到 WhatsApp 报价的 AI 草稿，可以改派给这家另一张开着的询价');
select is(public.submit_bid(:'qb2') -> 'my_bid' ->> 'source', 'whatsapp_ai', '客服打电话确认后代送');
select is((select count(*)::int from public.audit_logs where action = 'submit_bid' and acting_for_wholesaler_id = tests.uid('W2')), 1, '写 audit');
select is(jsonb_array_length(public.admin_list_rfqs('open', 'Grand')) >= 2, true, '客服的询价监看');
-- 改派
select tests.logout();
select (public.record_whatsapp_message('60125550002', 'text', 'update: L1 RM67', null, 'wamid.q4', '{}') ->> 'id')::uuid as wm4 \gset
select 'bbbbbbbb-2222-4000-8000-000000000003'::uuid as qr3 \gset
select (public.reserve_whatsapp_quote(:'wm4', :'qr3') ->> 'document_id')::uuid as qd3 \gset
select public.apply_procurement_doc(:'qr3', '{"lines": [{"rfq_line_ref": "L1", "description": "x", "unit_price_sen": 6700}]}') is not null as _ \gset
select tests.login_as(tests.uid('admin'));
select is(public.admin_reassign_quote_document(:'qd3', :'q6') ->> 'status', 'processing', '改派：文件回到 processing 等再读一次');
select ok((tests.doc(:'qd3')).rfq_id = :'q6' and (tests.doc(:'qd3')).result_ref is null
  and not exists (select 1 from public.rfq_bids where rfq_id = :'q5' and wholesaler_id = tests.uid('W2') and status = 'draft'),
  '文件换到另一张询价，旧草稿删掉');
-- 公司代传
select tests.login_as(tests.pu('admin'));
select public.create_quote_document(:'q6', tests.uid('W1'), 'company/' || :'c1' || '/quote/w1.pdf', 'pdf', true) as qd4 \gset
select tests.logout();
select 'bbbbbbbb-2222-4000-8000-000000000004'::uuid as qr4 \gset
select is(public.reserve_procurement_ai_run('quote', :'qd4', tests.pu('req'), gen_random_uuid()) ->> 'result', 'not_member', 'requester 不能跑代传的报价');
select is(public.reserve_procurement_ai_run('quote', :'qd4', tests.pu('admin'), :'qr4') ->> 'result', 'ok', '公司 admin 可以');
select (public.apply_procurement_doc(:'qr4', '{"lines": [{"rfq_line_ref": "L1", "description": "16oz PP 杯", "unit_price_sen": 7100},
  {"rfq_line_ref": "L2", "description": "95 平盖", "unit_price_sen": 4000}]}') -> 'document' ->> 'result_ref')::uuid as qb4 \gset
select tests.login_as(tests.uid('seller1'));
select is(tests.error_of(format($$select public.submit_bid(%L)$$, :'qb4')), 'NOT_ALLOWED', '公司代传的草稿只有公司能确认');
select tests.login_as(tests.pu('admin'));
select is((select x -> 'bid' ->> 'source' from jsonb_array_elements(public.record_buyer_uploaded_bid(:'q6', tests.uid('W1'), :'qd4') -> 'invites') x
           where x ->> 'wholesaler_name' like 'W1%'), 'buyer_upload', '公司确认 → 有效的报价，标「买方录入」');

-- 列表
select is(jsonb_array_length(public.list_rfqs(:'c1', '{awarded}')), 3, 'list_rfqs 按状态筛');
select is(jsonb_array_length(public.list_rfqs(:'c1', null, 2)), 2, '分页');
select is(jsonb_array_length(public.list_rfqs(:'c1', null, 50, public.list_rfqs(:'c1', null, 2) -> 1 ->> 'cursor')),
  jsonb_array_length(public.list_rfqs(:'c1')) - 2, '游标接下去');

-- =============================================================================
-- 两个连线同时出价：在询价那一行排队（只在本机跑，要 dblink；真的 Supabase 跳过）
-- =============================================================================
select tests.logout();
select exists (select 1 from pg_available_extensions where name = 'dblink')
       and coalesce((select r.rolsuper from pg_roles r where r.rolname = current_user), false) as can_conc \gset
\if :can_conc
create extension if not exists dblink with schema extensions;
select format('host=%s port=%s dbname=%s user=%s options=''-c lock_timeout=10s -c statement_timeout=30s''',
              coalesce(nullif(trim(split_part(current_setting('unix_socket_directories'), ',', 1)), ''), 'localhost'),
              current_setting('port'), current_database(), current_user) as conninfo \gset
select dblink_connect('conc', :'conninfo') as _ \gset
select dblink_connect('c1', :'conninfo') as _ \gset
select dblink_connect('c2', :'conninfo') as _ \gset
create function tests.remote(p_conn text, p_sql text) returns text language sql as $$
  select t.v from dblink(p_conn, p_sql) as t(v text);
$$;
create function tests.remote_error(p_conn text) returns text language plpgsql set client_min_messages = warning as $$
declare
  v text;
begin
  perform 1 from dblink_get_result(p_conn, false) as t(v text);
  v := dblink_error_message(p_conn);
  perform 1 from dblink_get_result(p_conn, false) as t(v text);
  return v;
end;
$$;
create function tests.wait_remote(p_conn text, p_pid int, p_holder int) returns text language plpgsql as $$
begin
  for i in 1..200 loop
    if p_holder = any (pg_catalog.pg_blocking_pids(p_pid)) then
      return 'waiting';
    end if;
    if dblink_is_busy(p_conn) = 0 then
      return 'done';
    end if;
    perform pg_sleep(0.05);
  end loop;
  return 'timeout';
end;
$$;
-- 测试资料要先提交（conc 连线建；固定的 id，开始和最后都删掉）
create function tests.conc_reset() returns text language sql as $$
  select dblink_exec('conc', $q$
    delete from public.rfqs where id = '99999999-0000-4000-8000-0000000000f1';
    delete from public.shops where id = 'dddddddd-0000-4000-8000-0000000000f1';
    delete from public.companies where id = '77777777-0000-4000-8000-0000000000f1';
    delete from public.wholesalers where id::text like 'cccccccc-0000-4000-8000-0000000000f%';
    delete from auth.users where id::text like 'aaaaaaaa-0000-4000-8000-0000000000f%';
    delete from public.delivery_zones where id = 'bbbbbbbb-0000-4000-8000-0000000000f3';
    delete from public.regions where id = 'bbbbbbbb-0000-4000-8000-0000000000f1';
    delete from public.industries where id = 'bbbbbbbb-0000-4000-8000-0000000000f2';
  $q$);
$$;
select tests.conc_reset() as _ \gset
select dblink_exec('conc', $q$
  insert into public.regions (id, code, name) values ('bbbbbbbb-0000-4000-8000-0000000000f1', 'rfq_conc', '{"zh": "并发", "en": "Conc", "ms": "Conc"}');
  insert into public.delivery_zones (id, region_id, code, name)
  values ('bbbbbbbb-0000-4000-8000-0000000000f3', 'bbbbbbbb-0000-4000-8000-0000000000f1', 'rfq_conc', '{"zh": "并发", "en": "Conc", "ms": "Conc"}');
  insert into public.industries (id, code, name, default_commission_rate, founding_commission_rate)
  values ('bbbbbbbb-0000-4000-8000-0000000000f2', 'rfq_conc', '{"zh": "并发", "en": "Conc", "ms": "Conc"}', 0.03, 0.015);
  insert into auth.users (id, phone) values
    ('aaaaaaaa-0000-4000-8000-0000000000f1', '60111000791'), ('aaaaaaaa-0000-4000-8000-0000000000f2', '60111000792');
  update public.profiles set role = 'seller' where id::text like 'aaaaaaaa-0000-4000-8000-0000000000f%';
  insert into public.wholesalers (id, name, industry_id, region_id, status) values
    ('cccccccc-0000-4000-8000-0000000000f1', 'FA', 'bbbbbbbb-0000-4000-8000-0000000000f2', 'bbbbbbbb-0000-4000-8000-0000000000f1', 'active'),
    ('cccccccc-0000-4000-8000-0000000000f2', 'FB', 'bbbbbbbb-0000-4000-8000-0000000000f2', 'bbbbbbbb-0000-4000-8000-0000000000f1', 'active');
  insert into public.wholesaler_members (wholesaler_id, user_id) values
    ('cccccccc-0000-4000-8000-0000000000f1', 'aaaaaaaa-0000-4000-8000-0000000000f1'),
    ('cccccccc-0000-4000-8000-0000000000f2', 'aaaaaaaa-0000-4000-8000-0000000000f2');
  insert into public.companies (id, name, company_type, region_id)
  values ('77777777-0000-4000-8000-0000000000f1', 'Conc Co', 'other', 'bbbbbbbb-0000-4000-8000-0000000000f1');
  insert into public.shops (id, name, zone_id, company_id)
  values ('dddddddd-0000-4000-8000-0000000000f1', 'Conc site', 'bbbbbbbb-0000-4000-8000-0000000000f3', '77777777-0000-4000-8000-0000000000f1');
  insert into public.rfqs (id, rfq_no, company_id, shop_id, title, kind, status, auction_starts_at, auction_ends_at, auction_rule, published_at)
  values ('99999999-0000-4000-8000-0000000000f1', 'RFQCONC-0001', '77777777-0000-4000-8000-0000000000f1',
          'dddddddd-0000-4000-8000-0000000000f1', 'conc', 'reverse_auction', 'open', now() - interval '1 minute',
          now() + interval '1 hour', 'beat_best', now());
  insert into public.rfq_lines (id, rfq_id, line_no, description, qty)
  values ('99999999-0000-4000-8000-0000000000f2', '99999999-0000-4000-8000-0000000000f1', 1, 'x', 10);
  insert into public.rfq_invites (rfq_id, wholesaler_id) values
    ('99999999-0000-4000-8000-0000000000f1', 'cccccccc-0000-4000-8000-0000000000f1'),
    ('99999999-0000-4000-8000-0000000000f1', 'cccccccc-0000-4000-8000-0000000000f2');
$q$) as _ \gset
select tests.remote('c1', 'select pg_backend_pid()::text') as c1_pid \gset
select tests.remote('c2', 'select pg_backend_pid()::text') as c2_pid \gset
-- 那个连线登录成某个批发商的人
create function tests.as_sql(p_user text) returns text language sql as $$
  select format($f$select set_config('request.jwt.claims', '{"sub": "aaaaaaaa-0000-4000-8000-0000000000%s", "role": "authenticated"}', false)
    || set_config('role', 'authenticated', false)$f$, p_user);
$$;
create function tests.bid_sql(p_wholesaler text, p_price int) returns text language sql as $$
  select format($f$select public.place_auction_bid('99999999-0000-4000-8000-0000000000f1', 'cccccccc-0000-4000-8000-0000000000%s',
      '[{"rfq_line_id": "99999999-0000-4000-8000-0000000000f2", "unit_price_sen": %s}]')::text$f$, p_wholesaler, p_price);
$$;
select tests.remote('c1', tests.as_sql('f1')) as _ \gset
select tests.remote('c2', tests.as_sql('f2')) as _ \gset
select dblink_exec('c1', 'begin') as _ \gset
select is((select t.v::jsonb ->> 'rank' from dblink('c1', tests.bid_sql('f1', 1000)) as t(v text)), '1',
  '同时出价：c1（FA）出 RM100，还没提交（锁着询价那一行）');
select dblink_send_query('c2', tests.bid_sql('f2', 1000)) as _ \gset
select is(tests.wait_remote('c2', :c2_pid, :c1_pid), 'waiting', 'c2（FB）出同样的价钱：在等 c1');
select dblink_exec('c1', 'commit') as _ \gset
select ok(tests.remote_error('c2') like '%BID_NOT_LOWEST%', 'c1 提交之后 c2 才比：已经有人出这个价了 → BID_NOT_LOWEST（不会两家都以为自己最低）');
select is((select count(*)::int from dblink('conc', $q$select id::text from public.rfq_bids where rfq_id = '99999999-0000-4000-8000-0000000000f1' and status = 'submitted'$q$) as t(v text)),
  1, '只有一份有效的出价');
select dblink_exec('c2', 'reset role') as _ \gset
select dblink_exec('c1', 'reset role') as _ \gset
select tests.conc_reset() as _ \gset
select dblink_disconnect('conc') as _ \gset
select dblink_disconnect('c1') as _ \gset
select dblink_disconnect('c2') as _ \gset
\else
select skip('没有 dblink / 不是超级用户：同时出价排队在这里不测', 4);
\endif

-- =============================================================================
-- 定时任务、Realtime
-- =============================================================================
select to_regnamespace('cron') is null as fake_cron \gset
\if :fake_cron
select ok(not public._schedule_procurement_jobs(), '没有 pg_cron：跳过定时任务（不报错）');
\else
select ok(public._schedule_procurement_jobs() and exists (
  select 1 from cron.job where jobname = 'procurement-minutely' and schedule = '* * * * *'
    and command = 'select public.run_procurement_minutely()'), '每分钟跑 run_procurement_minutely');
\endif
select tests.login_as(tests.pu('admin'));
select is(tests.error_of('select public.run_procurement_minutely()') like '%', true, 'App 叫不到定时任务的函数');

select * from finish();
rollback;
