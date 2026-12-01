-- =============================================================================
-- 第八步第 2 期：申请单、审批、审批助手、采购单（docs/08-procurement-spec.md 第 3.3、3.4、4.1、4.2、5、7.2、8 节）
--
--   A. 新表：预算、审批规则和层、申请单、行、审批记录、时间线、采购单、AI 用量；order_items.requisition_line_id
--   B. 从 _quote_cart / place_order 抽出 _quote_items / _insert_orders（行为不变，第 3、6 步的测试原样通过）
--   C. 小工具：权限、游标、分类上层、通知
--   D. 预算（set_company_budgets / get_budget_status）和审批规则（set_approval_rules / get_approval_rules）
--   E. 审批助手：_benchmark_for、_requisition_budget、_requisition_insights（SQL 规则，每次结果一样）
--   F. 申请单：建、改行、加入申请单、送出、批准 / 退回 / 不批、取消、读、列表、待我审批
--   G. 采购单：issue_purchase_orders、订单 → 采购单（trigger）、读、列表、取消
--   H. 扩充旧函数：set_order_status（买方限制）、get_order / list_seller_orders / get_delivery_summary /
--      通知的订单资料（多回传采购单号）、get_company_context（待我审批）、archive_company_site
--   I. AI（procurement-insights）：get_requisition_ai_input、reserve_procurement_ai_run、save_requisition_ai_summary
--   J. RLS
--   K. 函数权限
--
-- 规则：
--   * 查出问题的是 SQL（拆单、超预算、价钱偏高、数量异常……），AI 只把结果写成说明；批准一定要人按。
--   * 采购单 = 一张普通订单（source = 'procurement'）+ purchase_orders 一行（1 对 1）。批发商照旧接单。
--   * 这一期采购单状态只到 acknowledged / cancelled；佣金照旧在订单 delivered 时建（第 3 期才改）。
--   * 这一期还没有赊账（company_supplier_terms 第 3 期）：credit_days 一律 0。
-- =============================================================================

-- =============================================================================
-- A. 表
-- =============================================================================

-- 预算：每月一个数字；shop_id 空 = 全部分店，category_id 空 = 全部分类
create table public.company_budgets (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  shop_id uuid references public.shops (id) on delete cascade,
  category_id uuid references public.categories (id),
  period_month date not null check (extract(day from period_month) = 1),
  amount_sen int not null check (amount_sen > 0),
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique nulls not distinct (company_id, shop_id, category_id, period_month)
);

-- 审批规则：priority 小的先比，第一条全部条件都符合的就用它。条件空 = 不限
create table public.approval_rules (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 80),
  priority int not null default 100,
  is_active boolean not null default true,
  min_total_sen int check (min_total_sen >= 0),
  max_total_sen int check (max_total_sen >= 0),
  category_ids uuid[],
  shop_ids uuid[],
  over_budget_only boolean not null default false,
  auto_approve boolean not null default false,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (min_total_sen is null or max_total_sen is null or min_total_sen <= max_total_sen)
);
create index approval_rules_company_idx on public.approval_rules (company_id, priority);

-- 规则的层：指定一个人，或一个角色（二选一）
create table public.approval_rule_steps (
  id uuid primary key default gen_random_uuid(),
  rule_id uuid not null references public.approval_rules (id) on delete cascade,
  step_no int not null check (step_no between 1 and 5),
  approver_user_id uuid references public.profiles (id) on delete cascade,
  approver_role public.company_role,
  unique (rule_id, step_no),
  check ((approver_user_id is null) <> (approver_role is null)),
  check (approver_role is null or approver_role in ('admin', 'approver', 'finance'))
);

create table public.requisitions (
  id uuid primary key default gen_random_uuid(),
  pr_no text not null unique,                      -- 例：PR2612-00012
  company_id uuid not null references public.companies (id),
  shop_id uuid not null references public.shops (id),
  requested_by uuid references public.profiles (id) on delete set null,
  title text check (length(title) <= 120),
  needed_by date,
  note text check (length(note) <= 500),
  status public.requisition_status not null default 'draft',
  source text not null default 'manual' check (source in ('manual', 'rfq_award')),
  rfq_id uuid,                                     -- 第 4 期才有 rfqs 表，到时候加外键
  parent_requisition_id uuid references public.requisitions (id) on delete set null,
  rule_id uuid references public.approval_rules (id) on delete set null,
  current_step int,
  quote jsonb,                                     -- 送出时的报价快照
  goods_total_sen int not null default 0,
  shipping_total_sen int not null default 0,
  total_sen int not null default 0,
  approved_total_sen int,
  insights jsonb,                                  -- 审批助手（送出时算好）
  ai_summary jsonb,                                -- AI 写的说明
  ai_summary_hash text,
  submitted_at timestamptz,
  approved_at timestamptz,
  decided_at timestamptz,
  cancelled_at timestamptz,
  cancel_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index requisitions_company_idx on public.requisitions (company_id, created_at desc, id desc);
create index requisitions_shop_idx on public.requisitions (shop_id, status);
create index requisitions_requester_idx on public.requisitions (requested_by, created_at desc);
create index requisitions_pending_idx on public.requisitions (company_id) where status = 'pending_approval';

create table public.requisition_lines (
  id uuid primary key default gen_random_uuid(),
  requisition_id uuid not null references public.requisitions (id) on delete cascade,
  line_no int not null,
  kind public.requisition_line_kind not null,
  product_id uuid references public.products (id) on delete set null,
  wholesaler_id uuid references public.wholesalers (id) on delete set null,
  catalog_item_id uuid references public.catalog_items (id) on delete set null,
  category_id uuid references public.categories (id) on delete set null,
  description text not null check (length(trim(description)) between 1 and 300),
  unit public.sell_unit not null default 'piece',
  pack_qty int not null default 1 check (pack_qty > 0),
  qty int not null check (qty > 0 and qty <= 100000),
  -- catalog = 送出时的价钱；free_text = 估价（可空）；quoted = 中标价
  unit_price_sen int check (unit_price_sen >= 0),
  line_total_sen int generated always as (unit_price_sen * qty) stored,
  cost_center text check (length(cost_center) <= 60),
  note text check (length(note) <= 300),
  rfq_line_id uuid,                                -- 第 4 期
  bid_line_id uuid,                                -- 第 4 期
  purchase_order_id uuid,                          -- 下面建了 purchase_orders 再加外键
  status text not null default 'open' check (status in ('open', 'sourcing', 'ordered', 'cancelled')),
  created_at timestamptz not null default now(),
  unique (requisition_id, line_no)
);
create index requisition_lines_product_idx on public.requisition_lines (product_id);
create index requisition_lines_wholesaler_idx on public.requisition_lines (wholesaler_id);

-- 审批记录：一层一行。自动批准的那一行 is_auto = true（没有审批人）
create table public.requisition_approvals (
  id uuid primary key default gen_random_uuid(),
  requisition_id uuid not null references public.requisitions (id) on delete cascade,
  step_no int not null,
  approver_user_id uuid references public.profiles (id) on delete set null,
  approver_role public.company_role,
  decision public.approval_decision not null default 'pending',
  decided_by uuid references public.profiles (id) on delete set null,
  decided_at timestamptz,
  comment text check (length(comment) <= 500),
  is_auto boolean not null default false,
  created_at timestamptz not null default now(),
  unique (requisition_id, step_no)
);
create index requisition_approvals_user_idx on public.requisition_approvals (approver_user_id)
  where approver_user_id is not null;

-- 时间线
create table public.requisition_events (
  id bigint generated always as identity primary key,
  requisition_id uuid not null references public.requisitions (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  action text not null,
  from_status public.requisition_status,
  to_status public.requisition_status,
  note text,
  created_at timestamptz not null default now()
);
create index requisition_events_req_idx on public.requisition_events (requisition_id, created_at);

-- 采购单：一张订单的表头（1 对 1）
create table public.purchase_orders (
  id uuid primary key default gen_random_uuid(),
  po_no text not null unique,                      -- 例：PO2612-00012
  company_id uuid not null references public.companies (id),
  shop_id uuid not null references public.shops (id),
  wholesaler_id uuid not null references public.wholesalers (id),
  order_id uuid not null unique references public.orders (id),
  requisition_id uuid references public.requisitions (id) on delete set null,
  rfq_id uuid,                                     -- 第 4 期
  status public.po_status not null default 'issued',
  credit_days int not null default 0 check (credit_days >= 0),
  goods_total_sen int not null check (goods_total_sen >= 0),
  shipping_fee_sen int not null check (shipping_fee_sen >= 0),
  accepted_value_sen int not null default 0,
  invoiced_total_sen int not null default 0,
  issued_by uuid references public.profiles (id) on delete set null,
  issued_at timestamptz not null default now(),
  received_at timestamptz,
  closed_at timestamptz,
  close_reason text,
  supplier_delivered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index purchase_orders_company_idx on public.purchase_orders (company_id, issued_at desc, id desc);
create index purchase_orders_shop_idx on public.purchase_orders (shop_id, status);
create index purchase_orders_wholesaler_idx on public.purchase_orders (wholesaler_id, issued_at desc);
create index purchase_orders_requisition_idx on public.purchase_orders (requisition_id);

alter table public.requisition_lines
  add constraint requisition_lines_purchase_order_fk
  foreign key (purchase_order_id) references public.purchase_orders (id) on delete set null;

alter table public.order_items
  add column requisition_line_id uuid references public.requisition_lines (id) on delete set null;
create index order_items_requisition_line_idx on public.order_items (requisition_line_id)
  where requisition_line_id is not null;

-- AI 用量（只给服务器）。第 3 期的 parse-procurement-doc 也用这张表
create table public.procurement_ai_runs (
  id bigint generated always as identity primary key,
  run_id uuid not null unique,
  kind text not null,
  company_id uuid references public.companies (id) on delete cascade,
  wholesaler_id uuid references public.wholesalers (id) on delete cascade,
  user_id uuid references public.profiles (id) on delete set null,
  ref_id uuid,                                     -- 哪一张申请单 / 哪一份文件
  created_at timestamptz not null default now()
);
create index procurement_ai_runs_company_idx on public.procurement_ai_runs (company_id, created_at desc);
create index procurement_ai_runs_ref_idx on public.procurement_ai_runs (ref_id, created_at desc);

create trigger company_budgets_updated_at before update on public.company_budgets
  for each row execute function public.set_updated_at();
create trigger approval_rules_updated_at before update on public.approval_rules
  for each row execute function public.set_updated_at();
create trigger requisitions_updated_at before update on public.requisitions
  for each row execute function public.set_updated_at();
create trigger purchase_orders_updated_at before update on public.purchase_orders
  for each row execute function public.set_updated_at();

-- =============================================================================
-- B. 抽出 _quote_items / _insert_orders（行为不变）
-- =============================================================================

-- 报价：p_items = [{product_id, qty}]。按批发商分组，算货价、运费、最低消费，标出每一行的问题。
-- 跟第二步的 _quote_cart 一模一样，只是商品从参数来，不是从购物车来。看不到价钱的批发商，价钱返回空值。
create or replace function public._quote_items(p_shop_id uuid, p_items jsonb)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with shop as (
    select s.id, s.zone_id, public.has_full_access(s.id) as full_access
    from public.shops s
    where s.id = p_shop_id
  ),
  lines as (
    select
      c.product_id,
      p.wholesaler_id,
      w.name as wholesaler_name,
      w.order_cutoff_time,
      p.name as product_name,
      p.unit,
      p.pack_qty,
      c.qty,
      p.min_order_qty,
      p.price_sen,
      p.price_sen * c.qty as line_total_sen,
      coalesce(p.lead_time_days_override, dz.lead_time_days) as lead_time_days,
      case
        when p.status <> 'active' or w.status <> 'active' then 'PRODUCT_UNAVAILABLE'
        when dz.wholesaler_id is null then 'NOT_DELIVERING'
        when not (shop.full_access or exists (
          select 1 from public.unlocked_wholesalers u
          where u.shop_id = shop.id and u.wholesaler_id = p.wholesaler_id
        )) then 'WHOLESALER_LOCKED'
        when p.stock_status = 'out_of_stock' then 'OUT_OF_STOCK'
        when c.qty < p.min_order_qty then 'BELOW_MIN_QTY'
      end as problem
    from jsonb_to_recordset(coalesce(p_items, '[]'::jsonb)) as c(product_id uuid, qty int)
    cross join shop
    join public.products p on p.id = c.product_id
    join public.wholesalers w on w.id = p.wholesaler_id
    left join public.wholesaler_delivery_zones dz
      on dz.wholesaler_id = p.wholesaler_id and dz.zone_id = shop.zone_id and dz.is_active
  ),
  groups as (
    select
      l.wholesaler_id,
      min(l.wholesaler_name) as wholesaler_name,
      min(l.order_cutoff_time) as order_cutoff_time,
      coalesce(sum(l.line_total_sen) filter (where l.problem is null), 0)::int as goods_subtotal_sen,
      bool_or(l.problem is not null) as has_line_problem,
      max(l.lead_time_days) as lead_time_days,
      jsonb_agg(jsonb_build_object(
        'product_id', l.product_id,
        'product_name', l.product_name,
        'unit', l.unit,
        'pack_qty', l.pack_qty,
        'qty', l.qty,
        'min_order_qty', l.min_order_qty,
        'unit_price_sen', case when l.problem = 'WHOLESALER_LOCKED' then null else l.price_sen end,
        'line_total_sen', case when l.problem = 'WHOLESALER_LOCKED' then null else l.line_total_sen end,
        'problem', l.problem
      ) order by l.product_name) as lines
    from lines l
    group by l.wholesaler_id
  ),
  priced as (
    select
      g.*,
      dz.free_shipping_min_sen,
      dz.min_order_sen,
      case
        when dz.wholesaler_id is null then null
        when dz.free_shipping_min_sen is not null and g.goods_subtotal_sen >= dz.free_shipping_min_sen then 0
        else dz.shipping_fee_sen
      end as shipping_fee_sen,
      greatest(coalesce(dz.min_order_sen, 0) - g.goods_subtotal_sen, 0) as short_by_sen,
      case when dz.wholesaler_id is not null
        then public.next_delivery_date(g.lead_time_days, dz.delivery_weekdays, g.order_cutoff_time)
      end as expected_delivery_date
    from groups g
    cross join shop
    left join public.wholesaler_delivery_zones dz
      on dz.wholesaler_id = g.wholesaler_id and dz.zone_id = shop.zone_id and dz.is_active
  )
  select jsonb_build_object(
    'shop_id', p_shop_id,
    'can_place', coalesce(bool_and(
      not p.has_line_problem and p.short_by_sen = 0 and p.shipping_fee_sen is not null
    ), false),
    'goods_total_sen', coalesce(sum(p.goods_subtotal_sen), 0),
    'shipping_total_sen', coalesce(sum(p.shipping_fee_sen), 0),
    'total_sen', coalesce(sum(p.goods_subtotal_sen + coalesce(p.shipping_fee_sen, 0)), 0),
    'groups', coalesce(jsonb_agg(jsonb_build_object(
      'wholesaler_id', p.wholesaler_id,
      'wholesaler_name', p.wholesaler_name,
      'goods_subtotal_sen', p.goods_subtotal_sen,
      'shipping_fee_sen', p.shipping_fee_sen,
      'free_shipping_min_sen', p.free_shipping_min_sen,
      'min_order_sen', p.min_order_sen,
      'short_by_sen', p.short_by_sen,
      'expected_delivery_date', p.expected_delivery_date,
      'problem', case
        when p.shipping_fee_sen is null then 'NOT_DELIVERING'
        when p.short_by_sen > 0 then 'BELOW_MIN_ORDER'
      end,
      'lines', p.lines
    ) order by p.wholesaler_name), '[]'::jsonb)
  )
  from priced p;
$$;

-- 购物车报价 = 把购物车转成 items 再叫 _quote_items
create or replace function public._quote_cart(p_shop_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public._quote_items(p_shop_id, coalesce((
    select jsonb_agg(jsonb_build_object('product_id', c.product_id, 'qty', c.qty))
    from public.cart_items c
    where c.shop_id = p_shop_id
  ), '[]'::jsonb));
$$;

-- 建订单：一次结账（checkouts）+ 每家批发商一张订单 + 明细 + 第一条状态记录。回传 checkout_id。
-- p_groups = [{wholesaler_id, goods_subtotal_sen, shipping_fee_sen, expected_delivery_date,
--              items: [{product_id, catalog_item_id, name, unit, pack_qty, unit_price_sen, qty, requisition_line_id}]}]
-- 钱已经由叫它的函数算好（place_order 用 _quote_cart，issue_purchase_orders 用 _quote_items），这里只管写
create or replace function public._insert_orders(
  p_shop_id uuid,
  p_source public.order_source,
  p_channel public.event_channel,
  p_groups jsonb,
  p_note text,
  p_actor uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_zone uuid;
  v_region_code text;
  v_checkout_id uuid;
  v_order_id uuid;
  g jsonb;
begin
  select s.zone_id, r.code into v_zone, v_region_code
  from public.shops s
  join public.delivery_zones z on z.id = s.zone_id
  join public.regions r on r.id = z.region_id
  where s.id = p_shop_id;

  insert into public.checkouts (shop_id, source, goods_total_sen, shipping_total_sen, created_by)
  select p_shop_id, p_source,
         coalesce(sum((x ->> 'goods_subtotal_sen')::int), 0), coalesce(sum((x ->> 'shipping_fee_sen')::int), 0), p_actor
  from jsonb_array_elements(p_groups) x
  returning id into v_checkout_id;

  for g in select * from jsonb_array_elements(p_groups) loop
    insert into public.orders (
      order_no, checkout_id, shop_id, wholesaler_id, zone_id,
      goods_subtotal_sen, shipping_fee_sen, expected_delivery_date, note, source, created_by
    )
    values (
      public._next_order_no(v_region_code), v_checkout_id, p_shop_id, (g ->> 'wholesaler_id')::uuid, v_zone,
      (g ->> 'goods_subtotal_sen')::int, (g ->> 'shipping_fee_sen')::int,
      (g ->> 'expected_delivery_date')::date, nullif(trim(p_note), ''), p_source, p_actor
    )
    returning id into v_order_id;

    insert into public.order_items (
      order_id, product_id, catalog_item_id, name_snapshot, unit_snapshot, pack_qty_snapshot, unit_price_sen, qty,
      requisition_line_id
    )
    select v_order_id, (i ->> 'product_id')::uuid, (i ->> 'catalog_item_id')::uuid, i ->> 'name',
           (i ->> 'unit')::public.sell_unit, (i ->> 'pack_qty')::int, (i ->> 'unit_price_sen')::int, (i ->> 'qty')::int,
           (i ->> 'requisition_line_id')::uuid
    from jsonb_array_elements(g -> 'items') i;

    insert into public.order_status_events (order_id, from_status, to_status, actor_id, channel)
    values (v_order_id, null, 'pending', p_actor, p_channel);
  end loop;
  return v_checkout_id;
end;
$$;

-- 下单 = _quote_cart + _insert_orders（照 20261202000200 的最新定义：权限、USE_REQUISITION、锁、三个检查都一样）
create or replace function public.place_order(
  p_shop_id uuid,
  p_expected_total_sen int default null,
  p_note text default null,
  p_source public.order_source default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_is_admin boolean := public.is_admin();
  v_is_service boolean := public.is_service_call();
  v_source public.order_source;
  v_channel public.event_channel;
  v_quote jsonb;
  v_groups jsonb;
  v_checkout_id uuid;
begin
  if not (public.is_shop_member(p_shop_id) or v_is_admin or v_is_service) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  perform public._guard_not_company_shop(p_shop_id);

  if v_is_admin or v_is_service then
    v_source := coalesce(p_source, 'admin');
    v_channel := case when v_is_admin then 'admin' else 'system' end;
  else
    v_source := coalesce(p_source, 'app');
    v_channel := 'app';
    if v_source not in ('app', 'voice', 'reorder') then
      raise exception 'INVALID_SOURCE' using errcode = 'P0001';
    end if;
  end if;

  -- 锁住购物车和商品，避免算钱的时候刚好有人改价
  perform 1 from public.cart_items c where c.shop_id = p_shop_id for update;
  perform 1 from public.products p
  where p.id in (select c.product_id from public.cart_items c where c.shop_id = p_shop_id)
  for share;

  v_quote := public._quote_cart(p_shop_id);
  if jsonb_array_length(v_quote -> 'groups') = 0 then
    raise exception 'CART_EMPTY' using errcode = 'P0001';
  end if;
  if not (v_quote ->> 'can_place')::boolean then
    raise exception 'CART_HAS_PROBLEMS' using errcode = 'P0001', detail = v_quote::text;
  end if;
  if p_expected_total_sen is not null and p_expected_total_sen <> (v_quote ->> 'total_sen')::int then
    raise exception 'PRICE_CHANGED' using errcode = 'P0001', detail = v_quote::text;
  end if;

  -- 每家批发商一组：钱照报价，明细照购物车和商品现在的资料（下单快照）
  select jsonb_agg(jsonb_build_object(
           'wholesaler_id', g.value -> 'wholesaler_id',
           'goods_subtotal_sen', g.value -> 'goods_subtotal_sen',
           'shipping_fee_sen', g.value -> 'shipping_fee_sen',
           'expected_delivery_date', g.value -> 'expected_delivery_date',
           'items', (
             select jsonb_agg(jsonb_build_object(
               'product_id', p.id, 'catalog_item_id', p.catalog_item_id, 'name', p.name, 'unit', p.unit,
               'pack_qty', p.pack_qty, 'unit_price_sen', p.price_sen, 'qty', c.qty))
             from public.cart_items c
             join public.products p on p.id = c.product_id
             where c.shop_id = p_shop_id and p.wholesaler_id = (g.value ->> 'wholesaler_id')::uuid)
         ) order by g.ord)
  into v_groups
  from jsonb_array_elements(v_quote -> 'groups') with ordinality as g(value, ord);

  v_checkout_id := public._insert_orders(p_shop_id, v_source, v_channel, v_groups, p_note, v_uid);
  delete from public.cart_items c where c.shop_id = p_shop_id;
  return v_checkout_id;
end;
$$;

-- =============================================================================
-- C. 小工具
-- =============================================================================

-- p_category 是不是 p_root 自己或它底下的分类
create or replace function public._category_under(p_category uuid, p_root uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with recursive up as (
    select c.id, c.parent_id, 1 as depth from public.categories c where c.id = p_category
    union all
    select c.id, c.parent_id, up.depth + 1 from public.categories c join up on c.id = up.parent_id where up.depth < 10
  )
  select p_category is not null and p_root is not null and exists (select 1 from up where up.id = p_root);
$$;

-- 列表的游标：'时间|id'（新到旧）
create or replace function public._doc_cursor(p_ts timestamptz, p_id uuid)
returns text
language sql
immutable
set search_path = ''
as $$
  select pg_catalog.to_char(p_ts at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || p_id::text;
$$;

create or replace function public._doc_cursor_check(p_after text)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if nullif(p_after, '') is not null
     and p_after !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{6}Z\|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' then
    raise exception 'INVALID_CURSOR' using errcode = 'P0001';
  end if;
end;
$$;

-- 人名（没填名字就用电话）
create or replace function public._person_name(p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(nullif(trim(p.full_name), ''), p.phone) from public.profiles p where p.id = p_user_id;
$$;

-- 给几个人各排一条通知（payload 多 company_id、company_name；公司员工只用推送 + 网页收件箱）
create or replace function public._notify_users(
  p_user_ids uuid[],
  p_company_id uuid,
  p_event_type text,
  p_payload jsonb
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  insert into public.notifications (user_id, event_type, payload)
  select u.id, p_event_type,
         coalesce(p_payload, '{}'::jsonb) || jsonb_build_object('company_id', c.id, 'company_name', c.name)
  from (select distinct x as id from unnest(p_user_ids) x where x is not null) u
  join public.profiles p on p.id = u.id
  cross join public.companies c
  where c.id = p_company_id;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- 这个人能不能管这个分店（跟 can_access_site 一样，只是不看 auth.uid()）
create or replace function public._user_can_access_site(p_user_id uuid, p_shop_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_shop_id in (select public._company_site_ids(p_user_id));
$$;

-- 这个人能不能看这张申请单：公司 admin / finance；申请人自己；能管那个分店的 approver；指定的审批人
create or replace function public._user_can_view_requisition(p_user_id uuid, p_requisition_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.requisitions r
    join public.company_members m on m.company_id = r.company_id and m.user_id = p_user_id and m.is_active
    where r.id = p_requisition_id
      and (m.roles && '{admin,finance}'::public.company_role[]
           or r.requested_by = p_user_id
           or ('approver' = any (m.roles) and public._user_can_access_site(p_user_id, r.shop_id))
           or exists (select 1 from public.requisition_approvals a
                      where a.requisition_id = r.id and a.approver_user_id = p_user_id))
  );
$$;

create or replace function public.can_view_requisition(p_requisition_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin() or public._user_can_view_requisition(auth.uid(), p_requisition_id);
$$;

-- 申请单的时间线
create or replace function public._requisition_event(
  p_requisition_id uuid,
  p_action text,
  p_from public.requisition_status,
  p_to public.requisition_status,
  p_note text default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.requisition_events (requisition_id, actor_id, action, from_status, to_status, note)
  values (p_requisition_id, auth.uid(), p_action, p_from, p_to, nullif(trim(p_note), ''));
$$;

-- =============================================================================
-- D. 预算和审批规则
-- =============================================================================

-- 预算用了多少（货价，不含运费）：
--   received  = 那个月已送达的订单（这一期还没有收货单；第 3 期改成看收货）
--   committed = 已批还没下单的申请单行（那个月批的）+ 那个月发出、还没送完的订单
-- p_exclude_requisition：算「这张单以外」的
create or replace function public._budget_usage(
  p_company_id uuid,
  p_shop_id uuid,
  p_category_id uuid,
  p_month date,
  p_exclude_requisition uuid default null,
  out received_sen bigint,
  out committed_sen bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  with items as (
    select o.status, i.line_total_sen::bigint as amount,
           (date_trunc('month', coalesce(o.delivered_at, o.created_at) at time zone 'Asia/Kuala_Lumpur'))::date as month
    from public.orders o
    join public.shops s on s.id = o.shop_id and s.company_id = p_company_id
    join public.order_items i on i.order_id = o.id and not i.is_out_of_stock
    left join public.products p on p.id = i.product_id
    left join public.catalog_items ci on ci.id = i.catalog_item_id
    where (p_shop_id is null or o.shop_id = p_shop_id)
      and o.status in ('pending', 'confirmed', 'delivering', 'delivered')
      and (p_category_id is null or public._category_under(coalesce(p.category_id, ci.category_id), p_category_id))
  ),
  approved as (
    select coalesce(sum(l.line_total_sen::bigint), 0) as amount
    from public.requisitions r
    join public.requisition_lines l on l.requisition_id = r.id and l.status in ('open', 'sourcing')
    where r.company_id = p_company_id
      and r.status in ('approved', 'partially_ordered')
      and (p_exclude_requisition is null or r.id <> p_exclude_requisition)
      and (p_shop_id is null or r.shop_id = p_shop_id)
      and (date_trunc('month', r.approved_at at time zone 'Asia/Kuala_Lumpur'))::date = p_month
      and (p_category_id is null or public._category_under(l.category_id, p_category_id))
  )
  select
    coalesce((select sum(amount) from items where status = 'delivered' and month = p_month), 0)::bigint,
    (coalesce((select sum(amount) from items where status <> 'delivered' and month = p_month), 0)
      + (select amount from approved))::bigint;
$$;

create or replace function public._budgets_json(p_company_id uuid, p_month date, p_shop_id uuid default null)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'period_month', p_month,
    'budgets', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', b.id, 'shop_id', b.shop_id, 'shop_name', s.name, 'category_id', b.category_id, 'category_name', c.name,
        'amount_sen', b.amount_sen, 'received_sen', u.received_sen, 'committed_sen', u.committed_sen,
        'remaining_sen', b.amount_sen - u.received_sen - u.committed_sen
      ) order by (b.shop_id is not null), s.name, (b.category_id is not null), c.sort_order, b.id)
      from public.company_budgets b
      left join public.shops s on s.id = b.shop_id
      left join public.categories c on c.id = b.category_id
      cross join lateral public._budget_usage(b.company_id, b.shop_id, b.category_id, b.period_month) u
      where b.company_id = p_company_id and b.period_month = p_month
        and (p_shop_id is null or b.shop_id is null or b.shop_id = p_shop_id)
    ), '[]'::jsonb)
  );
$$;

-- 每个预算：金额、已收货、已承诺、剩下。成员都可以看（首页、审批页要用）；要有 budgets 功能
create or replace function public.get_budget_status(p_company_id uuid, p_period_month date default null, p_shop_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', coalesce(p_period_month, public.today_myt()))::date;
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  perform public._require_company_feature(p_company_id, 'budgets');
  return public._budgets_json(p_company_id, v_month, p_shop_id);
end;
$$;

-- 整个月的预算整份取代：p_budgets = [{shop_id?, category_id?, amount_sen}]
create or replace function public.set_company_budgets(p_company_id uuid, p_period_month date, p_budgets jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', p_period_month)::date;
  v_before jsonb;
  b jsonb;
  v_shop uuid;
  v_cat uuid;
  v_amount bigint;
begin
  perform public._require_company_role(p_company_id, '{admin,finance}');
  perform public._require_company_active(p_company_id);
  perform public._require_company_feature(p_company_id, 'budgets');
  if p_period_month is null or jsonb_typeof(coalesce(p_budgets, 'null'::jsonb)) <> 'array' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'budgets';
  end if;
  v_before := public._budgets_json(p_company_id, v_month);
  delete from public.company_budgets where company_id = p_company_id and period_month = v_month;
  for b in select * from jsonb_array_elements(p_budgets) loop
    v_shop := public._uuid_or_null(b ->> 'shop_id');
    v_cat := public._uuid_or_null(b ->> 'category_id');
    v_amount := case when (b ->> 'amount_sen') ~ '^\d{1,10}$' then (b ->> 'amount_sen')::bigint end;
    if v_amount is null or v_amount <= 0 or v_amount > 2000000000 then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'amount_sen';
    end if;
    if (b ->> 'shop_id') is not null
       and not exists (select 1 from public.shops s where s.id = v_shop and s.company_id = p_company_id) then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'shop_id';
    end if;
    if (b ->> 'category_id') is not null and not exists (select 1 from public.categories c where c.id = v_cat) then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'category_id';
    end if;
    begin
      insert into public.company_budgets (company_id, shop_id, category_id, period_month, amount_sen, created_by)
      values (p_company_id, v_shop, v_cat, v_month, v_amount::int, auth.uid());
    exception when unique_violation then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'duplicate';
    end;
  end loop;
  perform public._company_audit('set_company_budgets', 'company_budgets', v_month::text, p_company_id,
    v_before, public._budgets_json(p_company_id, v_month));
  return public._budgets_json(p_company_id, v_month);
end;
$$;

create or replace function public._approval_rules_json(p_company_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', a.id, 'name', a.name, 'priority', a.priority, 'is_active', a.is_active,
    'min_total_sen', a.min_total_sen, 'max_total_sen', a.max_total_sen,
    'category_ids', coalesce(to_jsonb(a.category_ids), '[]'::jsonb),
    'shop_ids', coalesce(to_jsonb(a.shop_ids), '[]'::jsonb),
    'over_budget_only', a.over_budget_only, 'auto_approve', a.auto_approve,
    'steps', coalesce((
      select jsonb_agg(jsonb_build_object(
        'step_no', s.step_no, 'approver_user_id', s.approver_user_id,
        'approver_name', public._person_name(s.approver_user_id), 'approver_role', s.approver_role
      ) order by s.step_no)
      from public.approval_rule_steps s where s.rule_id = a.id
    ), '[]'::jsonb)
  ) order by a.priority, a.created_at, a.id), '[]'::jsonb)
  from public.approval_rules a
  where a.company_id = p_company_id;
$$;

-- 规则（成员都可以看：申请人想知道谁会批）。categories = 可以选的分类
create or replace function public.get_approval_rules(p_company_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  return jsonb_build_object(
    'rules', public._approval_rules_json(p_company_id),
    'multi_tier', public.company_has_feature(p_company_id, 'multi_tier'),
    'budgets', public.company_has_feature(p_company_id, 'budgets'),
    'categories', coalesce((
      select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name, 'parent_id', c.parent_id)
                       order by c.sort_order, c.code)
      from public.categories c where c.is_active
    ), '[]'::jsonb)
  );
end;
$$;

-- 规则整份取代：p_rules = [{name, priority?, is_active?, min_total_sen?, max_total_sen?, category_ids?, shop_ids?,
--   over_budget_only?, auto_approve?, steps: [{approver_user_id? | approver_role?}]}]（层照顺序 1、2、3…）
-- 不合法 → INVALID_RULES（detail 说哪里）；没有 multi_tier 功能不能超过 1 层 → PLAN_FEATURE_REQUIRED
-- 旧规则删掉重建：进行中的申请单已经有自己的审批层（requisition_approvals），不受影响
create or replace function public.set_approval_rules(p_company_id uuid, p_rules jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before jsonb;
  v_multi boolean;
  r jsonb;
  s jsonb;
  v_rule uuid;
  v_idx int := 0;
  v_step int;
  v_steps jsonb;
  v_auto boolean;
  v_min bigint;
  v_max bigint;
  v_cats uuid[];
  v_shops uuid[];
  v_user uuid;
  v_role text;
begin
  perform public._require_company_role(p_company_id, '{admin}');
  perform public._require_company_active(p_company_id);
  perform public._require_company_feature(p_company_id, 'requisitions');
  if jsonb_typeof(coalesce(p_rules, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_rules) > 30 then
    raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'rules';
  end if;
  v_multi := public.company_has_feature(p_company_id, 'multi_tier');
  v_before := public._approval_rules_json(p_company_id);
  delete from public.approval_rules where company_id = p_company_id;

  for r in select * from jsonb_array_elements(p_rules) loop
    v_idx := v_idx + 1;
    if nullif(trim(r ->> 'name'), '') is null or length(trim(r ->> 'name')) > 80 then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'name';
    end if;
    if coalesce(r ->> 'min_total_sen', '0') !~ '^\d{1,10}$' or coalesce(r ->> 'max_total_sen', '0') !~ '^\d{1,10}$' then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'amount';
    end if;
    v_min := (r ->> 'min_total_sen')::bigint;
    v_max := (r ->> 'max_total_sen')::bigint;
    if v_min > 2000000000 or v_max > 2000000000 or v_min > v_max then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'amount';
    end if;
    begin
      select array_agg(x::uuid) into v_cats from jsonb_array_elements_text(coalesce(r -> 'category_ids', '[]'::jsonb)) x;
      select array_agg(x::uuid) into v_shops from jsonb_array_elements_text(coalesce(r -> 'shop_ids', '[]'::jsonb)) x;
    exception when others then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'ids';
    end;
    if exists (select 1 from unnest(v_cats) x where not exists (select 1 from public.categories c where c.id = x)) then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'category_ids';
    end if;
    if exists (select 1 from unnest(v_shops) x
               where not exists (select 1 from public.shops sh where sh.id = x and sh.company_id = p_company_id)) then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'shop_ids';
    end if;
    v_auto := coalesce((r ->> 'auto_approve')::boolean, false);
    v_steps := case when v_auto then '[]'::jsonb else coalesce(r -> 'steps', '[]'::jsonb) end;
    if jsonb_typeof(v_steps) <> 'array' or (not v_auto and jsonb_array_length(v_steps) = 0)
       or jsonb_array_length(v_steps) > 5 then
      raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'steps';
    end if;
    if jsonb_array_length(v_steps) > 1 and not v_multi then
      raise exception 'PLAN_FEATURE_REQUIRED' using errcode = 'P0001', detail = 'multi_tier';
    end if;

    insert into public.approval_rules (
      company_id, name, priority, is_active, min_total_sen, max_total_sen, category_ids, shop_ids,
      over_budget_only, auto_approve, created_by)
    values (
      p_company_id, trim(r ->> 'name'),
      case when (r ->> 'priority') ~ '^\d{1,6}$' then (r ->> 'priority')::int else v_idx * 10 end,
      coalesce((r ->> 'is_active')::boolean, true), v_min::int, v_max::int, v_cats, v_shops,
      coalesce((r ->> 'over_budget_only')::boolean, false), v_auto, auth.uid())
    returning id into v_rule;

    v_step := 0;
    for s in select * from jsonb_array_elements(v_steps) loop
      v_step := v_step + 1;
      v_user := public._uuid_or_null(s ->> 'approver_user_id');
      v_role := nullif(s ->> 'approver_role', '');
      if (v_user is null) = (v_role is null) or (v_role is not null and v_role not in ('admin', 'approver', 'finance')) then
        raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'step ' || v_step;
      end if;
      if v_user is not null and not exists (
        select 1 from public.company_members m where m.company_id = p_company_id and m.user_id = v_user and m.is_active) then
        raise exception 'INVALID_RULES' using errcode = 'P0001', detail = 'step ' || v_step || ' approver';
      end if;
      insert into public.approval_rule_steps (rule_id, step_no, approver_user_id, approver_role)
      values (v_rule, v_step, v_user, v_role::public.company_role);
    end loop;
  end loop;

  perform public._company_audit('set_approval_rules', 'approval_rules', p_company_id::text, p_company_id,
    v_before, public._approval_rules_json(p_company_id));
  return public.get_approval_rules(p_company_id);
end;
$$;

-- =============================================================================
-- E. 审批助手（SQL 规则；AI 只把结果写成说明）
-- =============================================================================

-- 比价基准：这个标准商品在这个地区现在上架的价钱（每个基本单位，millisen）。至少 3 家批发商才给中位数。
-- 第 5 期改成读 price_benchmarks（签名不变）
create or replace function public._benchmark_for(p_catalog_item_id uuid, p_region_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'median_millisen', case when count(distinct x.wholesaler_id) >= 3
      then round(percentile_cont(0.5) within group (order by x.m))::int end,
    'p25_millisen', case when count(distinct x.wholesaler_id) >= 3
      then round(percentile_cont(0.25) within group (order by x.m))::int end,
    'listing_count', count(*)::int,
    'purchase_median_millisen', null,
    'source', 'listings')
  from (
    select p.wholesaler_id, round(p.price_sen * 1000.0 / p.pack_qty) as m
    from public.products p
    join public.wholesalers w on w.id = p.wholesaler_id and w.status = 'active' and w.region_id = p_region_id
    where p.catalog_item_id = p_catalog_item_id and p.status = 'active'
  ) x;
$$;

-- 这张申请单碰到的预算（这个月；分店 + 分类，空的是「全部」）里最紧的那一个：
-- {budget_id, shop_id, category_id, period_month, amount_sen, used_sen（这张以外：已收货 + 已承诺）, this_sen, after_sen}
-- 没有预算 / 没有 budgets 功能 → null
create or replace function public._requisition_budget(p_requisition_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_month date := date_trunc('month', public.today_myt())::date;
  b record;
  u record;
  v_this bigint;
  v_after bigint;
  v_best jsonb;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  if not found or not public.company_has_feature(r.company_id, 'budgets') then
    return null;
  end if;
  for b in
    select * from public.company_budgets x
    where x.company_id = r.company_id and x.period_month = v_month and (x.shop_id is null or x.shop_id = r.shop_id)
    order by x.id
  loop
    select coalesce(sum(l.line_total_sen::bigint), 0) into v_this
    from public.requisition_lines l
    where l.requisition_id = r.id and l.status <> 'cancelled'
      and (b.category_id is null or public._category_under(l.category_id, b.category_id));
    continue when b.category_id is not null and v_this = 0;
    select * into u from public._budget_usage(r.company_id, b.shop_id, b.category_id, v_month, r.id);
    v_after := b.amount_sen - u.received_sen - u.committed_sen - v_this;
    if v_best is null or v_after < (v_best ->> 'after_sen')::bigint then
      v_best := jsonb_build_object(
        'budget_id', b.id, 'shop_id', b.shop_id, 'category_id', b.category_id, 'period_month', v_month,
        'amount_sen', b.amount_sen, 'used_sen', u.received_sen + u.committed_sen, 'this_sen', v_this,
        'after_sen', v_after);
    end if;
  end loop;
  return v_best;
end;
$$;

-- 选规则：priority 由小到大，第一条全部条件都符合的。都不符合 → null（默认一层 approver）
create or replace function public._select_approval_rule(p_requisition_id uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_over boolean;
  v_id uuid;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  v_over := coalesce((public._requisition_budget(p_requisition_id) ->> 'after_sen')::bigint < 0, false);
  select a.id into v_id
  from public.approval_rules a
  where a.company_id = r.company_id and a.is_active
    and (a.min_total_sen is null or r.total_sen >= a.min_total_sen)
    and (a.max_total_sen is null or r.total_sen <= a.max_total_sen)
    and (coalesce(cardinality(a.shop_ids), 0) = 0 or r.shop_id = any (a.shop_ids))
    and (coalesce(cardinality(a.category_ids), 0) = 0 or exists (
          select 1 from public.requisition_lines l, unnest(a.category_ids) c
          where l.requisition_id = r.id and l.status <> 'cancelled' and public._category_under(l.category_id, c)))
    and (not a.over_budget_only or v_over)
  order by a.priority, a.created_at, a.id
  limit 1;
  return v_id;
end;
$$;

-- 审批助手：照固定规则查这张申请单（rule_id 要先定好：拆单看那条规则的金额上限）。
-- 回传 {version, computed_at, rule, flags: [{code, severity, line_no, data}], budget, best_deal}
create or replace function public._requisition_insights(p_requisition_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  c public.companies%rowtype;
  v_rule public.approval_rules%rowtype;
  v_zone uuid;
  v_region uuid;
  v_flags jsonb := '[]'::jsonb;
  v_best jsonb := '[]'::jsonb;
  v_budget jsonb;
  v_limit bigint;
  v_related jsonb;
  v_combined bigint;
  v_steps int := 1;
  v_median numeric;
  v_n int;
  v_med numeric;
  l record;
  x record;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  if not found then
    return null;
  end if;
  select * into c from public.companies where id = r.company_id;
  select s.zone_id, z.region_id into v_zone, v_region
  from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id;
  if r.rule_id is not null then
    select * into v_rule from public.approval_rules where id = r.rule_id;
    select greatest(count(*), 1) into v_steps from public.approval_rule_steps s where s.rule_id = r.rule_id;
  end if;

  -- 拆单：72 小时内同一个申请人或同一个分店、同一家批发商或同一个分类的其他申请单，每张都在限额以下、加起来超过
  v_limit := coalesce(v_rule.max_total_sen, (
    select max(a.max_total_sen) from public.approval_rules a
    where a.company_id = r.company_id and a.is_active and a.auto_approve));
  if v_limit is not null and r.total_sen <= v_limit then
    select jsonb_agg(jsonb_build_object('id', o.id, 'pr_no', o.pr_no, 'total_sen', o.total_sen)
                     order by o.submitted_at, o.pr_no),
           coalesce(sum(o.total_sen::bigint), 0)
    into v_related, v_combined
    from public.requisitions o
    where o.company_id = r.company_id and o.id <> r.id
      and o.status in ('pending_approval', 'approved', 'partially_ordered', 'ordered')
      and o.submitted_at > now() - interval '72 hours'
      and o.total_sen <= v_limit
      and (o.requested_by = r.requested_by or o.shop_id = r.shop_id)
      and exists (
        select 1 from public.requisition_lines a
        join public.requisition_lines b on (a.wholesaler_id = b.wholesaler_id or a.category_id = b.category_id)
        where a.requisition_id = r.id and b.requisition_id = o.id and a.status <> 'cancelled' and b.status <> 'cancelled');
    if v_related is not null and v_combined + r.total_sen > v_limit then
      v_flags := v_flags || jsonb_build_object('code', 'split_suspected', 'severity', 'high', 'line_no', null,
        'data', jsonb_build_object('related', v_related, 'combined_total_sen', v_combined + r.total_sen,
                                   'limit_sen', v_limit));
    end if;
  end if;

  -- 超预算（超过 10% = high）
  v_budget := public._requisition_budget(r.id);
  if (v_budget ->> 'after_sen')::bigint < 0 then
    v_flags := v_flags || jsonb_build_object('code', 'over_budget',
      'severity', case when -(v_budget ->> 'after_sen')::bigint * 10 > (v_budget ->> 'amount_sen')::bigint
                       then 'high' else 'medium' end,
      'line_no', null, 'data', v_budget);
  end if;

  -- 每一行有价钱的（catalog / quoted）
  for l in
    select rl.*, round(rl.unit_price_sen * 1000.0 / rl.pack_qty) as millisen
    from public.requisition_lines rl
    where rl.requisition_id = r.id and rl.status <> 'cancelled' and rl.kind in ('catalog', 'quoted')
      and rl.unit_price_sen is not null
    order by rl.line_no
  loop
    if l.catalog_item_id is not null then
      -- 比基准的中位数高超过容许（> 25% = high）
      v_median := (public._benchmark_for(l.catalog_item_id, v_region) ->> 'median_millisen')::numeric;
      if v_median > 0 and l.millisen > v_median * (1 + c.benchmark_tolerance_bp / 10000.0) then
        v_flags := v_flags || jsonb_build_object('code', 'price_above_benchmark',
          'severity', case when l.millisen > v_median * 1.25 then 'high' else 'medium' end,
          'line_no', l.line_no,
          'data', jsonb_build_object('line_millisen', l.millisen, 'median_millisen', v_median,
                                     'pct_above', round((l.millisen / v_median - 1) * 100, 1)));
      end if;

      -- 别家送这一区、现在能买、每个基本单位更便宜（便宜 ≥ 10% = medium，≥ 5% = low）
      select p.id, p.name, w.id as wholesaler_id, w.name as wholesaler_name,
             round(p.price_sen * 1000.0 / p.pack_qty) as millisen
      into x
      from public.products p
      join public.wholesalers w on w.id = p.wholesaler_id and w.status = 'active'
      join public.wholesaler_delivery_zones dz on dz.wholesaler_id = w.id and dz.zone_id = v_zone and dz.is_active
      where p.catalog_item_id = l.catalog_item_id and p.status = 'active' and p.stock_status <> 'out_of_stock'
        and p.wholesaler_id is distinct from l.wholesaler_id
      order by p.price_sen::numeric / p.pack_qty, p.id
      limit 1;
      if found and x.millisen <= l.millisen * 0.95 then
        v_flags := v_flags || jsonb_build_object('code', 'cheaper_offer_available',
          'severity', case when x.millisen <= l.millisen * 0.90 then 'medium' else 'low' end,
          'line_no', l.line_no,
          'data', jsonb_build_object('chosen_millisen', l.millisen, 'best_millisen', x.millisen,
            'best_wholesaler_id', x.wholesaler_id, 'best_wholesaler_name', x.wholesaler_name,
            'best_product_id', x.id, 'best_product_name', x.name,
            'pct_cheaper', round((1 - x.millisen / l.millisen) * 100, 1)));
        v_best := v_best || jsonb_build_object('line_no', l.line_no, 'chosen_millisen', l.millisen,
          'best_millisen', x.millisen, 'best_wholesaler_name', x.wholesaler_name);
      end if;
    end if;

    -- 比这家公司 180 天内同一样最后一次的价钱高超过 5%
    select round(i.unit_price_sen * 1000.0 / i.pack_qty_snapshot) as millisen, o.order_no, o.created_at
    into x
    from public.order_items i
    join public.orders o on o.id = i.order_id
    join public.shops s on s.id = o.shop_id and s.company_id = r.company_id
    where o.status not in ('cancelled', 'out_of_stock') and not i.is_out_of_stock
      and o.created_at > now() - interval '180 days'
      and (i.product_id = l.product_id or (l.catalog_item_id is not null and i.catalog_item_id = l.catalog_item_id))
    order by o.created_at desc, i.id
    limit 1;
    if found and l.millisen > x.millisen * 1.05 then
      v_flags := v_flags || jsonb_build_object('code', 'price_above_last_paid', 'severity', 'medium',
        'line_no', l.line_no,
        'data', jsonb_build_object('line_millisen', l.millisen, 'last_millisen', x.millisen,
          'last_order_no', x.order_no, 'last_date', (x.created_at at time zone 'Asia/Kuala_Lumpur')::date,
          'pct_above', round((l.millisen / x.millisen - 1) * 100, 1)));
    end if;

    -- 数量 > 这个分店 180 天这一样每次数量中位数的 3 倍（至少 3 次记录）
    select count(*), percentile_cont(0.5) within group (order by i.qty * i.pack_qty_snapshot)
    into v_n, v_med
    from public.order_items i
    join public.orders o on o.id = i.order_id
    where o.shop_id = r.shop_id and o.status not in ('cancelled', 'out_of_stock') and not i.is_out_of_stock
      and o.created_at > now() - interval '180 days'
      and (i.product_id = l.product_id or (l.catalog_item_id is not null and i.catalog_item_id = l.catalog_item_id));
    if v_n >= 3 and l.qty * l.pack_qty > 3 * v_med then
      v_flags := v_flags || jsonb_build_object('code', 'unusual_qty', 'severity', 'medium', 'line_no', l.line_no,
        'data', jsonb_build_object('base_qty', l.qty * l.pack_qty, 'median_base_qty', round(v_med),
                                   'history_count', v_n));
    end if;
  end loop;

  -- 公司没跟这家批发商买过
  for x in
    select distinct w.id, w.name
    from public.requisition_lines rl
    join public.wholesalers w on w.id = rl.wholesaler_id
    where rl.requisition_id = r.id and rl.status <> 'cancelled'
      and not exists (
        select 1 from public.orders o join public.shops s on s.id = o.shop_id
        where s.company_id = r.company_id and o.wholesaler_id = w.id and o.status not in ('cancelled', 'out_of_stock'))
    order by w.name, w.id
  loop
    v_flags := v_flags || jsonb_build_object('code', 'new_supplier', 'severity', 'low', 'line_no', null,
      'data', jsonb_build_object('wholesaler_id', x.id, 'wholesaler_name', x.name));
  end loop;

  -- 没价钱的行：要先询价
  select count(*) into v_n from public.requisition_lines rl
  where rl.requisition_id = r.id and rl.status <> 'cancelled' and rl.kind = 'free_text' and rl.unit_price_sen is null;
  if v_n > 0 then
    v_flags := v_flags || jsonb_build_object('code', 'free_text_lines', 'severity', 'low', 'line_no', null,
      'data', jsonb_build_object('count', v_n));
  end if;

  return jsonb_build_object(
    'version', 1,
    'computed_at', now(),
    'rule', jsonb_build_object('id', v_rule.id, 'name', v_rule.name, 'steps', v_steps,
                               'auto_approve', coalesce(v_rule.auto_approve, false)),
    'flags', coalesce((
      select jsonb_agg(f.value order by case f.value ->> 'severity' when 'high' then 1 when 'medium' then 2 else 3 end,
                                        f.value ->> 'code', (f.value ->> 'line_no')::int nulls first, f.ord)
      from jsonb_array_elements(v_flags) with ordinality as f(value, ord)
    ), '[]'::jsonb),
    'budget', case when v_budget is not null then jsonb_build_object(
      'period_month', v_budget -> 'period_month', 'amount_sen', v_budget -> 'amount_sen',
      'used_sen', v_budget -> 'used_sen', 'after_sen', v_budget -> 'after_sen') end,
    'best_deal', v_best
  );
end;
$$;

-- =============================================================================
-- F. 申请单
-- =============================================================================

-- 申请单现在的报价：catalog 行用 _quote_items（规则跟购物车一样），free_text 行用估价，quoted 行用中标价。
-- {catalog: <跟 quote_cart 一样的格式>, estimate_total_sen, quoted_total_sen, goods_total_sen, shipping_total_sen,
--  total_sen, line_count, free_text_count, unpriced_count, can_submit}
-- p_open_only：只算还没下单的行（发采购单时用）
create or replace function public._requisition_quote(p_requisition_id uuid, p_open_only boolean default false)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_catalog jsonb;
  v_est bigint;
  v_quoted bigint;
  v_lines int;
  v_free int;
  v_unpriced int;
  v_catalog_lines int;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  v_catalog := public._quote_items(r.shop_id, coalesce((
    select jsonb_agg(jsonb_build_object('product_id', l.product_id, 'qty', l.qty) order by l.line_no)
    from public.requisition_lines l
    where l.requisition_id = r.id and l.kind = 'catalog' and l.product_id is not null
      and case when p_open_only then l.status = 'open' else l.status <> 'cancelled' end
  ), '[]'::jsonb));
  select
    coalesce(sum(l.line_total_sen::bigint) filter (where l.kind = 'free_text'), 0),
    coalesce(sum(l.line_total_sen::bigint) filter (where l.kind = 'quoted'), 0),
    count(*),
    count(*) filter (where l.kind = 'free_text'),
    count(*) filter (where l.kind = 'free_text' and l.unit_price_sen is null),
    count(*) filter (where l.kind = 'catalog')
  into v_est, v_quoted, v_lines, v_free, v_unpriced, v_catalog_lines
  from public.requisition_lines l
  where l.requisition_id = r.id
    and case when p_open_only then l.status in ('open', 'sourcing') else l.status <> 'cancelled' end;
  return jsonb_build_object(
    'catalog', v_catalog,
    'estimate_total_sen', v_est,
    'quoted_total_sen', v_quoted,
    'goods_total_sen', (v_catalog ->> 'goods_total_sen')::bigint + v_est + v_quoted,
    'shipping_total_sen', (v_catalog ->> 'shipping_total_sen')::bigint,
    'total_sen', (v_catalog ->> 'total_sen')::bigint + v_est + v_quoted,
    'line_count', v_lines,
    'free_text_count', v_free,
    'unpriced_count', v_unpriced,
    -- catalog 行的商品被删掉了（product_id 空）也算有问题
    'can_submit', v_lines > 0 and (v_catalog_lines = 0 or (
      (v_catalog ->> 'can_place')::boolean
      and not exists (select 1 from public.requisition_lines l
                      where l.requisition_id = r.id and l.kind = 'catalog' and l.status <> 'cancelled'
                        and l.product_id is null)))
  );
end;
$$;

-- 这一层谁能批：指定的人（要是有效成员），或有那个角色、能管这个分店的有效成员；admin 可以批任何「角色」层。
-- 不包括申请人，也不包括在这张单已经批过别层的人
create or replace function public._eligible_approvers(p_requisition_id uuid, p_step_no int)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select m.user_id
  from public.requisitions r
  join public.requisition_approvals a on a.requisition_id = r.id and a.step_no = p_step_no and not a.is_auto
  join public.company_members m on m.company_id = r.company_id and m.is_active
  where r.id = p_requisition_id
    and m.user_id is distinct from r.requested_by
    and case
          when a.approver_user_id is not null then m.user_id = a.approver_user_id
          else 'admin' = any (m.roles)
               or (a.approver_role = any (m.roles) and public._user_can_access_site(m.user_id, r.shop_id))
        end
    and not exists (
      select 1 from public.requisition_approvals o
      where o.requisition_id = r.id and o.step_no <> p_step_no and o.decided_by = m.user_id
        and o.decision = 'approved' and not o.is_auto);
$$;

-- 我现在能不能批这张单的这一层：null = 可以；否则是错误代码
create or replace function public._decide_block(p_requisition_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  a public.requisition_approvals%rowtype;
  m public.company_members%rowtype;
  v_uid uuid := auth.uid();
  v_ok boolean;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  if not found then
    return 'REQUISITION_NOT_FOUND';
  end if;
  if r.status <> 'pending_approval' then
    return 'INVALID_REQUISITION_STATE';
  end if;
  select * into a from public.requisition_approvals x
  where x.requisition_id = r.id and x.step_no = r.current_step and x.decision = 'pending';
  if not found then
    return 'STEP_ALREADY_DECIDED';
  end if;
  if public.is_admin() then
    return null;                                   -- 客服代公司操作（写 audit）
  end if;
  select * into m from public.company_members x
  where x.company_id = r.company_id and x.user_id = v_uid and x.is_active;
  if not found then
    return 'NOT_ALLOWED';
  end if;
  if r.requested_by = v_uid then
    return 'CANNOT_APPROVE_OWN';
  end if;
  v_ok := case
    when a.approver_user_id is not null then a.approver_user_id = v_uid
    else 'admin' = any (m.roles)
         or (a.approver_role = any (m.roles) and public._user_can_access_site(v_uid, r.shop_id))
  end;
  if not coalesce(v_ok, false) then
    return 'NOT_ALLOWED';
  end if;
  if exists (select 1 from public.requisition_approvals o
             where o.requisition_id = r.id and o.step_no <> r.current_step and o.decided_by = v_uid
               and o.decision = 'approved' and not o.is_auto) then
    return 'ALREADY_APPROVED_STEP';
  end if;
  return null;
end;
$$;

create or replace function public._requisition_row_json(r public.requisitions)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', r.id, 'pr_no', r.pr_no, 'company_id', r.company_id, 'title', r.title, 'status', r.status,
    'source', r.source, 'shop_id', r.shop_id,
    'shop_name', (select s.name from public.shops s where s.id = r.shop_id),
    'requested_by', r.requested_by, 'requester_name', public._person_name(r.requested_by),
    'needed_by', r.needed_by,
    -- 草稿 / 退回的还没定价：总额看现在的报价
    'total_sen', case when r.status in ('draft', 'returned')
                      then (public._requisition_quote(r.id) ->> 'total_sen')::bigint else r.total_sen end,
    'line_count', (select count(*) from public.requisition_lines l where l.requisition_id = r.id and l.status <> 'cancelled'),
    'current_step', r.current_step,
    'step_count', (select count(*) from public.requisition_approvals a where a.requisition_id = r.id),
    'flag_count', coalesce(jsonb_array_length(r.insights -> 'flags'), 0),
    'high_flag_count', (select count(*) from jsonb_array_elements(coalesce(r.insights -> 'flags', '[]'::jsonb)) f
                        where f ->> 'severity' = 'high'),
    'po_count', (select count(*) from public.purchase_orders po where po.requisition_id = r.id and po.status <> 'cancelled'),
    'submitted_at', r.submitted_at, 'created_at', r.created_at,
    'cursor', public._doc_cursor(r.created_at, r.id));
$$;

create or replace function public._purchase_order_row_json(po public.purchase_orders)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', po.id, 'po_no', po.po_no, 'status', po.status, 'company_id', po.company_id,
    'shop_id', po.shop_id, 'shop_name', s.name,
    'wholesaler_id', po.wholesaler_id, 'wholesaler_name', w.name,
    'order_id', o.id, 'order_no', o.order_no, 'order_status', o.status,
    'requisition_id', po.requisition_id,
    'pr_no', (select r.pr_no from public.requisitions r where r.id = po.requisition_id),
    'credit_days', po.credit_days,
    'goods_total_sen', o.goods_subtotal_sen, 'shipping_fee_sen', o.shipping_fee_sen, 'total_sen', o.total_sen,
    'item_count', (select count(*) from public.order_items i where i.order_id = o.id),
    'expected_delivery_date', o.expected_delivery_date,
    'issued_at', po.issued_at,
    'cursor', public._doc_cursor(po.issued_at, po.id))
  from public.orders o
  join public.shops s on s.id = po.shop_id
  join public.wholesalers w on w.id = po.wholesaler_id
  where o.id = po.order_id;
$$;

-- 一张申请单的全部：表头、行、报价（草稿 / 退回时是现在的，其他是送出时存的）、审批层、警告、AI 说明、时间线、采购单、能做什么
create or replace function public.get_requisition(p_requisition_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_uid uuid := auth.uid();
  v_co_admin boolean;
  v_owner boolean;
  v_editable boolean;
  v_can_decide boolean;
  v_has_po boolean;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not (public.can_view_requisition(r.id) or public.is_service_call()) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  v_co_admin := public.is_admin() or public.has_company_role(r.company_id, '{admin}');
  v_owner := r.requested_by = v_uid and cardinality(public.company_roles(r.company_id)) > 0;
  v_editable := r.status in ('draft', 'returned') and (v_owner or v_co_admin);
  v_can_decide := public._decide_block(r.id) is null;
  v_has_po := exists (select 1 from public.purchase_orders po where po.requisition_id = r.id and po.status <> 'cancelled');

  return public._requisition_row_json(r) || jsonb_build_object(
    'note', r.note,
    'shop', public._company_site_json(r.shop_id),
    'rule', case when r.rule_id is not null then (
      select jsonb_build_object('id', a.id, 'name', a.name) from public.approval_rules a where a.id = r.rule_id) end,
    'goods_total_sen', r.goods_total_sen,
    'shipping_total_sen', r.shipping_total_sen,
    'approved_total_sen', r.approved_total_sen,
    'quote', case when r.status in ('draft', 'returned') then public._requisition_quote(r.id) else r.quote end,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', l.id, 'line_no', l.line_no, 'kind', l.kind, 'product_id', l.product_id,
        'wholesaler_id', l.wholesaler_id, 'wholesaler_name', w.name,
        'catalog_item_id', l.catalog_item_id, 'category_id', l.category_id,
        'description', l.description, 'unit', l.unit, 'pack_qty', l.pack_qty, 'qty', l.qty,
        -- 草稿：价钱跟着商品现在的价钱走（送出时才定下来）
        'unit_price_sen', case when l.kind = 'catalog' and r.status in ('draft', 'returned') and p.id is not null
                               then p.price_sen else l.unit_price_sen end,
        'line_total_sen', case when l.kind = 'catalog' and r.status in ('draft', 'returned') and p.id is not null
                               then p.price_sen * l.qty else l.line_total_sen end,
        'min_order_qty', p.min_order_qty,
        'cost_center', l.cost_center, 'note', l.note, 'status', l.status,
        'purchase_order_id', l.purchase_order_id,
        'po_no', (select po.po_no from public.purchase_orders po where po.id = l.purchase_order_id)
      ) order by l.line_no)
      from public.requisition_lines l
      left join public.wholesalers w on w.id = l.wholesaler_id
      left join public.products p on p.id = l.product_id
      where l.requisition_id = r.id
    ), '[]'::jsonb),
    'approvals', coalesce((
      select jsonb_agg(jsonb_build_object(
        'step_no', a.step_no, 'approver_user_id', a.approver_user_id,
        'approver_name', public._person_name(a.approver_user_id), 'approver_role', a.approver_role,
        'decision', a.decision, 'decided_by', a.decided_by, 'decided_by_name', public._person_name(a.decided_by),
        'decided_at', a.decided_at, 'comment', a.comment, 'is_auto', a.is_auto,
        'is_current', r.status = 'pending_approval' and a.step_no = r.current_step
      ) order by a.step_no)
      from public.requisition_approvals a where a.requisition_id = r.id
    ), '[]'::jsonb),
    'insights', r.insights,
    'ai_summary', case when r.ai_summary_hash is not null
                            and r.ai_summary_hash = public._insights_hash(r.insights) then r.ai_summary end,
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'action', e.action, 'actor_name', public._person_name(e.actor_id), 'from_status', e.from_status,
        'to_status', e.to_status, 'note', e.note, 'created_at', e.created_at
      ) order by e.created_at, e.id)
      from public.requisition_events e where e.requisition_id = r.id
    ), '[]'::jsonb),
    'purchase_orders', coalesce((
      select jsonb_agg(public._purchase_order_row_json(po) order by po.issued_at, po.po_no)
      from public.purchase_orders po where po.requisition_id = r.id
    ), '[]'::jsonb),
    'actions', jsonb_build_object(
      'can_edit', v_editable,
      'can_submit', v_editable,
      'can_approve', v_can_decide,
      'can_return', v_can_decide,
      'can_reject', v_can_decide,
      'can_cancel', (v_owner and r.status in ('draft', 'pending_approval', 'returned'))
                    or (v_co_admin and not v_has_po
                        and r.status in ('draft', 'pending_approval', 'returned', 'approved', 'partially_ordered')),
      'can_issue', v_co_admin and r.status in ('approved', 'partially_ordered')
                   and exists (select 1 from public.requisition_lines l
                               where l.requisition_id = r.id and l.kind = 'catalog' and l.status = 'open')
    )
  );
end;
$$;

-- 开草稿。要 requisitions 功能；requester / admin，而且能管这个分店
create or replace function public.create_requisition(
  p_shop_id uuid,
  p_title text default null,
  p_needed_by date default null,
  p_note text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  s public.shops%rowtype;
  v_id uuid;
begin
  select * into s from public.shops where id = p_shop_id and company_id is not null and is_active;
  if not found then
    raise exception 'SHOP_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(s.company_id, '{requester,admin}');
  if not (public.is_admin() or public.can_access_site(p_shop_id)) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  perform public._require_company_active(s.company_id);
  perform public._require_company_feature(s.company_id, 'requisitions');
  if length(p_title) > 120 or length(p_note) > 500 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'text';
  end if;
  insert into public.requisitions (pr_no, company_id, shop_id, requested_by, title, needed_by, note)
  values (public._next_doc_no('PR'), s.company_id, p_shop_id, auth.uid(),
          nullif(trim(p_title), ''), p_needed_by, nullif(trim(p_note), ''))
  returning id into v_id;
  perform public._requisition_event(v_id, 'create', null, 'draft');
  perform public._company_audit('create_requisition', 'requisitions', v_id::text, s.company_id);
  return v_id;
end;
$$;

-- 能改这张单的人：申请人自己或公司 admin（客服也可以）；只有 draft / returned 能改
create or replace function public._require_requisition_editable(p_requisition_id uuid)
returns public.requisitions
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  select * into r from public.requisitions where id = p_requisition_id for update;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not (public.is_admin() or public.has_company_role(r.company_id, '{admin}')
          or (r.requested_by = auth.uid() and public.has_company_role(r.company_id, '{requester,admin}'))) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if r.status not in ('draft', 'returned') then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  perform public._require_company_active(r.company_id);
  return r;
end;
$$;

-- 行整份取代：[{kind, product_id?, description?, unit?, pack_qty?, qty, unit_price_sen?（free_text 的估价）,
--   category_id?, cost_center?, note?}]。catalog 行的名字、单位、价钱从商品带（看不到价钱的 → WHOLESALER_LOCKED）。
-- p_header = {title?, needed_by?, note?}（有给才改）。回传 get_requisition（有最新报价和行）
create or replace function public.save_requisition_lines(p_requisition_id uuid, p_lines jsonb, p_header jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  l jsonb;
  p record;
  v_no int := 0;
  v_qty int;
  v_price int;
  v_kind text;
  v_cat uuid;
begin
  r := public._require_requisition_editable(p_requisition_id);
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_lines) > 200 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  if p_header is not null then
    if length(p_header ->> 'title') > 120 or length(p_header ->> 'note') > 500
       or (p_header ->> 'needed_by' is not null and (p_header ->> 'needed_by') !~ '^\d{4}-\d{2}-\d{2}$') then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'header';
    end if;
    update public.requisitions set
      title = case when p_header ? 'title' then nullif(trim(p_header ->> 'title'), '') else title end,
      needed_by = case when p_header ? 'needed_by' then (p_header ->> 'needed_by')::date else needed_by end,
      note = case when p_header ? 'note' then nullif(trim(p_header ->> 'note'), '') else note end
    where id = r.id;
  end if;

  delete from public.requisition_lines where requisition_id = r.id;
  for l in select * from jsonb_array_elements(p_lines) loop
    v_no := v_no + 1;
    v_kind := l ->> 'kind';
    v_qty := case when (l ->> 'qty') ~ '^\d{1,6}$' then (l ->> 'qty')::int end;
    if v_qty is null or v_qty < 1 or v_qty > 100000 then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'qty';
    end if;
    if length(l ->> 'cost_center') > 60 or length(l ->> 'note') > 300 then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'text';
    end if;
    if v_kind = 'catalog' then
      select pr.id, pr.wholesaler_id, pr.catalog_item_id, coalesce(pr.category_id, ci.category_id) as category_id,
             pr.name, pr.unit, pr.pack_qty, pr.price_sen
      into p
      from public.products pr
      left join public.catalog_items ci on ci.id = pr.catalog_item_id
      where pr.id = public._uuid_or_null(l ->> 'product_id') and pr.status = 'active';
      if not found then
        raise exception 'PRODUCT_NOT_FOUND' using errcode = 'P0001', detail = coalesce(l ->> 'product_id', '');
      end if;
      if not public.can_see_prices(r.shop_id, p.wholesaler_id) then
        raise exception 'WHOLESALER_LOCKED' using errcode = 'P0001';
      end if;
      if exists (select 1 from public.requisition_lines x where x.requisition_id = r.id and x.product_id = p.id) then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'duplicate_product';
      end if;
      insert into public.requisition_lines (
        requisition_id, line_no, kind, product_id, wholesaler_id, catalog_item_id, category_id, description,
        unit, pack_qty, qty, unit_price_sen, cost_center, note)
      values (r.id, v_no, 'catalog', p.id, p.wholesaler_id, p.catalog_item_id, p.category_id, p.name,
              p.unit, p.pack_qty, v_qty, p.price_sen, nullif(trim(l ->> 'cost_center'), ''), nullif(trim(l ->> 'note'), ''));
    elsif v_kind = 'free_text' then
      if nullif(trim(l ->> 'description'), '') is null or length(trim(l ->> 'description')) > 300 then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'description';
      end if;
      if l ->> 'unit_price_sen' is not null and (l ->> 'unit_price_sen') !~ '^\d{1,9}$' then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'unit_price_sen';
      end if;
      v_price := (l ->> 'unit_price_sen')::int;
      if v_price::bigint * v_qty > 2000000000 then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'unit_price_sen';
      end if;
      if l ->> 'unit' is not null and not (l ->> 'unit' = any (enum_range(null::public.sell_unit)::text[])) then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'unit';
      end if;
      if l ->> 'pack_qty' is not null and (l ->> 'pack_qty') !~ '^[1-9]\d{0,5}$' then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'pack_qty';
      end if;
      v_cat := public._uuid_or_null(l ->> 'category_id');
      if l ->> 'category_id' is not null and not exists (select 1 from public.categories c where c.id = v_cat) then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'category_id';
      end if;
      insert into public.requisition_lines (
        requisition_id, line_no, kind, category_id, description, unit, pack_qty, qty, unit_price_sen, cost_center, note)
      values (r.id, v_no, 'free_text', v_cat, trim(l ->> 'description'),
              coalesce((l ->> 'unit')::public.sell_unit, 'piece'), coalesce((l ->> 'pack_qty')::int, 1), v_qty, v_price,
              nullif(trim(l ->> 'cost_center'), ''), nullif(trim(l ->> 'note'), ''));
    else
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'kind';
    end if;
  end loop;
  perform public._company_audit('save_requisition_lines', 'requisitions', r.id::text, r.company_id);
  return public.get_requisition(r.id);
end;
$$;

-- 浏览商品时「加入申请单」：加进这个分店我最近的草稿（已经有这样商品就加数量），没有草稿就新建。回传申请单 id
create or replace function public.add_to_requisition(p_shop_id uuid, p_product_id uuid, p_qty int)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  p record;
begin
  if p_qty is null or p_qty < 1 or p_qty > 100000 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'qty';
  end if;
  select r.id into v_id
  from public.requisitions r
  where r.shop_id = p_shop_id and r.requested_by = v_uid and r.status = 'draft' and r.source = 'manual'
  order by r.created_at desc, r.id
  limit 1
  for update;
  if v_id is null then
    v_id := public.create_requisition(p_shop_id);  -- 这里面检查角色、分店、功能
  else
    perform public._require_requisition_editable(v_id);
  end if;

  select pr.id, pr.wholesaler_id, pr.catalog_item_id, coalesce(pr.category_id, ci.category_id) as category_id,
         pr.name, pr.unit, pr.pack_qty, pr.price_sen
  into p
  from public.products pr
  left join public.catalog_items ci on ci.id = pr.catalog_item_id
  where pr.id = p_product_id and pr.status = 'active';
  if not found then
    raise exception 'PRODUCT_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public.can_see_prices(p_shop_id, p.wholesaler_id) then
    raise exception 'WHOLESALER_LOCKED' using errcode = 'P0001';
  end if;

  update public.requisition_lines set qty = least(qty + p_qty, 100000)
  where requisition_id = v_id and product_id = p.id;
  if not found then
    insert into public.requisition_lines (
      requisition_id, line_no, kind, product_id, wholesaler_id, catalog_item_id, category_id, description,
      unit, pack_qty, qty, unit_price_sen)
    select v_id, coalesce(max(x.line_no), 0) + 1, 'catalog', p.id, p.wholesaler_id, p.catalog_item_id, p.category_id,
           p.name, p.unit, p.pack_qty, p_qty, p.price_sen
    from public.requisition_lines x where x.requisition_id = v_id;
  end if;
  return v_id;
end;
$$;

-- 给这一层能批的每个人排一条 pr_submitted
create or replace function public._notify_step_approvers(p_requisition_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  select * into r from public.requisitions where id = p_requisition_id;
  perform public._notify_users(
    array(select public._eligible_approvers(r.id, r.current_step)), r.company_id, 'pr_submitted',
    jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'title', r.title,
      'shop_name', (select s.name from public.shops s where s.id = r.shop_id),
      'requester_name', public._person_name(r.requested_by), 'total_sen', r.total_sen, 'step_no', r.current_step,
      'high_flag_count', (select count(*) from jsonb_array_elements(coalesce(r.insights -> 'flags', '[]'::jsonb)) f
                          where f ->> 'severity' = 'high')));
end;
$$;

-- 开始审批（送出、或发采购单时价钱涨了要重新审批）：算预算和警告、选规则、建审批层。
-- auto_approve 规则而且没有 high 警告 → 直接批准；有 high 警告 → 改成默认一层。
-- 某一层找不到能批的人 → NO_ELIGIBLE_APPROVER（detail = step_no）
create or replace function public._start_approval(p_requisition_id uuid, p_action text, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_rule public.approval_rules%rowtype;
  v_insights jsonb;
  v_high boolean;
  v_blocked boolean := false;
  v_people int;
  s record;
begin
  select * into r from public.requisitions where id = p_requisition_id for update;
  delete from public.requisition_approvals where requisition_id = r.id;

  update public.requisitions set rule_id = public._select_approval_rule(r.id) where id = r.id
  returning rule_id into r.rule_id;
  if r.rule_id is not null then
    select * into v_rule from public.approval_rules where id = r.rule_id;
  end if;
  v_insights := public._requisition_insights(r.id);
  v_high := exists (select 1 from jsonb_array_elements(v_insights -> 'flags') f where f ->> 'severity' = 'high');

  if coalesce(v_rule.auto_approve, false) and not v_high then
    insert into public.requisition_approvals (requisition_id, step_no, decision, decided_at, comment, is_auto)
    values (r.id, 1, 'approved', now(), 'AUTO_APPROVED', true);
    update public.requisitions set insights = v_insights, current_step = 1, ai_summary = null, ai_summary_hash = null
    where id = r.id;
    perform public._requisition_event(r.id, p_action, r.status, 'approved', coalesce(p_note, 'AUTO_APPROVED'));
    perform public._after_final_approval(r.id, r.status);
    return;
  end if;

  if coalesce(v_rule.auto_approve, false) or r.rule_id is null then
    -- 默认一层：approver 角色（自动批准被 high 警告挡下也用这个）
    v_blocked := coalesce(v_rule.auto_approve, false);
    insert into public.requisition_approvals (requisition_id, step_no, approver_role) values (r.id, 1, 'approver');
  else
    -- 没有 multi_tier 功能时只用第一层
    insert into public.requisition_approvals (requisition_id, step_no, approver_user_id, approver_role)
    select r.id, st.step_no, st.approver_user_id, st.approver_role
    from public.approval_rule_steps st
    where st.rule_id = r.rule_id
      and (st.step_no = 1 or public.company_has_feature(r.company_id, 'multi_tier'));
  end if;

  -- 每一层都要找得到人；前 k 层加起来至少要有 k 个不同的人（同一个人只能批一层）
  for s in select a.step_no from public.requisition_approvals a where a.requisition_id = r.id order by a.step_no loop
    if not exists (select 1 from public._eligible_approvers(r.id, s.step_no)) then
      raise exception 'NO_ELIGIBLE_APPROVER' using errcode = 'P0001', detail = s.step_no::text;
    end if;
    select count(distinct e.u) into v_people
    from public.requisition_approvals a
    cross join lateral public._eligible_approvers(r.id, a.step_no) as e(u)
    where a.requisition_id = r.id and a.step_no <= s.step_no;
    if v_people < (select count(*) from public.requisition_approvals a
                   where a.requisition_id = r.id and a.step_no <= s.step_no) then
      raise exception 'NO_ELIGIBLE_APPROVER' using errcode = 'P0001', detail = s.step_no::text;
    end if;
  end loop;

  update public.requisitions set
    status = 'pending_approval', current_step = 1, approved_total_sen = null, approved_at = null, decided_at = null,
    insights = v_insights || jsonb_build_object('rule', (v_insights -> 'rule') || jsonb_build_object(
      'steps', (select count(*) from public.requisition_approvals a where a.requisition_id = r.id),
      'auto_approve_blocked', v_blocked)),
    ai_summary = null, ai_summary_hash = null
  where id = r.id;
  perform public._requisition_event(r.id, p_action, r.status, 'pending_approval',
    coalesce(p_note, case when v_blocked then 'AUTO_APPROVE_BLOCKED' end));
  perform public._notify_step_approvers(r.id);
end;
$$;

-- 最后一层批准之后：状态 approved、记下批准的总额、通知申请人；公司设了 auto_issue_po 就马上发采购单
create or replace function public._after_final_approval(p_requisition_id uuid, p_from public.requisition_status)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  update public.requisitions set
    status = 'approved', approved_total_sen = total_sen, approved_at = now(), decided_at = now()
  where id = p_requisition_id
  returning * into r;
  perform public._notify_users(array[r.requested_by], r.company_id, 'pr_approved',
    jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'title', r.title, 'total_sen', r.total_sen));
  if (select c.auto_issue_po from public.companies c where c.id = r.company_id) then
    perform public._issue_purchase_orders(r.id, null, true);
  end if;
end;
$$;

-- 送出：重新报价（对不上 PRICE_CHANGED，有问题 REQUISITION_HAS_PROBLEMS，detail = 报价）、定下每行的价钱、开始审批。
-- 回传 {id, status, steps, insights}
create or replace function public.submit_requisition(p_requisition_id uuid, p_expected_total_sen int default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_quote jsonb;
begin
  r := public._require_requisition_editable(p_requisition_id);
  perform public._require_company_feature(r.company_id, 'requisitions');
  if r.requested_by is null then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = 'no_requester';
  end if;

  -- 锁住商品，避免算钱的时候刚好有人改价
  perform 1 from public.products p
  where p.id in (select l.product_id from public.requisition_lines l where l.requisition_id = r.id)
  for share;

  v_quote := public._requisition_quote(r.id);
  if (v_quote ->> 'line_count')::int = 0 then
    raise exception 'REQUISITION_EMPTY' using errcode = 'P0001';
  end if;
  if not (v_quote ->> 'can_submit')::boolean then
    raise exception 'REQUISITION_HAS_PROBLEMS' using errcode = 'P0001', detail = v_quote::text;
  end if;
  if p_expected_total_sen is not null and p_expected_total_sen <> (v_quote ->> 'total_sen')::bigint then
    raise exception 'PRICE_CHANGED' using errcode = 'P0001', detail = v_quote::text;
  end if;
  if (v_quote ->> 'total_sen')::bigint > 2000000000 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'total';
  end if;

  -- 价钱快照：catalog 行存送出这一刻的价钱
  update public.requisition_lines l set
    unit_price_sen = p.price_sen, description = p.name, unit = p.unit, pack_qty = p.pack_qty,
    wholesaler_id = p.wholesaler_id, catalog_item_id = p.catalog_item_id,
    category_id = coalesce(p.category_id, (select ci.category_id from public.catalog_items ci where ci.id = p.catalog_item_id))
  from public.products p
  where l.requisition_id = r.id and l.kind = 'catalog' and p.id = l.product_id;

  update public.requisitions set
    quote = v_quote,
    goods_total_sen = (v_quote ->> 'goods_total_sen')::int,
    shipping_total_sen = (v_quote ->> 'shipping_total_sen')::int,
    total_sen = (v_quote ->> 'total_sen')::int,
    submitted_at = now()
  where id = r.id;

  perform public._start_approval(r.id, 'submit');
  perform public._company_audit('submit_requisition', 'requisitions', r.id::text, r.company_id);
  return (
    select jsonb_build_object('id', x.id, 'pr_no', x.pr_no, 'status', x.status, 'insights', x.insights,
      'steps', (select count(*) from public.requisition_approvals a where a.requisition_id = x.id))
    from public.requisitions x where x.id = r.id);
end;
$$;

-- 批准 / 退回 / 不批 共用的检查：锁住这张单；p_step_no 一定要等于现在这一层（两个人同时按，后按的 STEP_ALREADY_DECIDED）
create or replace function public._require_decidable(p_requisition_id uuid, p_step_no int)
returns public.requisitions
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_block text;
begin
  select * into r from public.requisitions where id = p_requisition_id for update;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public.can_view_requisition(r.id) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if r.status in ('draft', 'cancelled') then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if r.status <> 'pending_approval' or r.current_step is distinct from p_step_no then
    raise exception 'STEP_ALREADY_DECIDED' using errcode = 'P0001';
  end if;
  v_block := public._decide_block(r.id);
  if v_block is not null then
    raise exception '%', v_block using errcode = case when v_block = 'NOT_ALLOWED' then '42501' else 'P0001' end;
  end if;
  perform public._require_company_active(r.company_id);
  return r;
end;
$$;

-- 批准这一层：还有下一层 → 轮到下一层（通知）；最后一层 → approved（auto_issue_po 就马上发采购单）
create or replace function public.approve_requisition(p_requisition_id uuid, p_step_no int, p_comment text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  r := public._require_decidable(p_requisition_id, p_step_no);
  if length(p_comment) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.requisition_approvals set
    decision = 'approved', decided_by = auth.uid(), decided_at = now(), comment = nullif(trim(p_comment), '')
  where requisition_id = r.id and step_no = p_step_no;
  perform public._company_audit('approve_requisition', 'requisitions', r.id::text, r.company_id);
  if exists (select 1 from public.requisition_approvals a where a.requisition_id = r.id and a.step_no > p_step_no) then
    update public.requisitions set current_step = p_step_no + 1 where id = r.id;
    perform public._requisition_event(r.id, 'approve', 'pending_approval', 'pending_approval',
      coalesce(nullif(trim(p_comment), ''), 'STEP ' || p_step_no));
    perform public._notify_step_approvers(r.id);
  else
    perform public._requisition_event(r.id, 'approve', 'pending_approval', 'approved', p_comment);
    perform public._after_final_approval(r.id, 'pending_approval');
  end if;
  return public.get_requisition(r.id);
end;
$$;

-- 退回修改（要写原因）：回到 returned，审批记录清掉，改好再送出时重来
create or replace function public.return_requisition(p_requisition_id uuid, p_step_no int, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  r := public._require_decidable(p_requisition_id, p_step_no);
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  delete from public.requisition_approvals where requisition_id = r.id;
  update public.requisitions set status = 'returned', current_step = null, decided_at = now() where id = r.id;
  perform public._requisition_event(r.id, 'return', 'pending_approval', 'returned', p_reason);
  perform public._company_audit('return_requisition', 'requisitions', r.id::text, r.company_id);
  perform public._notify_users(array[r.requested_by], r.company_id, 'pr_returned',
    jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'title', r.title, 'reason', trim(p_reason),
                       'by_name', public._person_name(auth.uid())));
  return public.get_requisition(r.id);
end;
$$;

-- 不批（要写原因）：结束
create or replace function public.reject_requisition(p_requisition_id uuid, p_step_no int, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
begin
  r := public._require_decidable(p_requisition_id, p_step_no);
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.requisition_approvals set
    decision = case when step_no = p_step_no then 'rejected' else 'skipped' end::public.approval_decision,
    decided_by = case when step_no = p_step_no then auth.uid() end,
    decided_at = case when step_no = p_step_no then now() end,
    comment = case when step_no = p_step_no then trim(p_reason) end
  where requisition_id = r.id and decision = 'pending';
  update public.requisitions set status = 'rejected', decided_at = now() where id = r.id;
  perform public._requisition_event(r.id, 'reject', 'pending_approval', 'rejected', p_reason);
  perform public._company_audit('reject_requisition', 'requisitions', r.id::text, r.company_id);
  perform public._notify_users(array[r.requested_by], r.company_id, 'pr_rejected',
    jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'title', r.title, 'reason', trim(p_reason),
                       'by_name', public._person_name(auth.uid())));
  return public.get_requisition(r.id);
end;
$$;

-- 取消：申请人（还没批：draft / pending_approval / returned）；公司 admin（还没有采购单）
create or replace function public.cancel_requisition(p_requisition_id uuid, p_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_co_admin boolean;
  v_owner boolean;
begin
  select * into r from public.requisitions where id = p_requisition_id for update;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  v_co_admin := public.is_admin() or public.has_company_role(r.company_id, '{admin}');
  v_owner := r.requested_by = auth.uid() and cardinality(public.company_roles(r.company_id)) > 0;
  if not (v_co_admin or v_owner) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  if not (
    r.status in ('draft', 'pending_approval', 'returned')
    or (v_co_admin and r.status in ('approved', 'partially_ordered')
        and not exists (select 1 from public.purchase_orders po
                        where po.requisition_id = r.id and po.status <> 'cancelled'))) then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  update public.requisition_approvals set decision = 'skipped' where requisition_id = r.id and decision = 'pending';
  update public.requisition_lines set status = 'cancelled' where requisition_id = r.id and status <> 'ordered';
  update public.requisitions set status = 'cancelled', cancelled_at = now(), cancel_reason = nullif(trim(p_reason), '')
  where id = r.id;
  perform public._requisition_event(r.id, 'cancel', r.status, 'cancelled', p_reason);
  perform public._company_audit('cancel_requisition', 'requisitions', r.id::text, r.company_id);
  return public.get_requisition(r.id);
end;
$$;

-- 列表（新到旧，游标分页）。admin / finance 看全部；其他人看自己的、自己能管的分店的（approver）、指定给自己批的
create or replace function public.list_requisitions(
  p_company_id uuid,
  p_statuses public.requisition_status[] default null,
  p_shop_id uuid default null,
  p_mine boolean default false,
  p_limit int default 50,
  p_after text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_all boolean;
  v_ts timestamptz;
  v_id uuid;
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  perform public._doc_cursor_check(p_after);
  if nullif(p_after, '') is not null then
    v_ts := split_part(p_after, '|', 1)::timestamptz;
    v_id := split_part(p_after, '|', 2)::uuid;
  end if;
  v_all := public.is_admin() or public.has_company_role(p_company_id, '{admin,finance}');
  return coalesce((
    select jsonb_agg(public._requisition_row_json(x) order by x.created_at desc, x.id desc)
    from (
      select r.* from public.requisitions r
      where r.company_id = p_company_id
        and (v_all or public._user_can_view_requisition(v_uid, r.id))
        and (p_statuses is null or cardinality(p_statuses) = 0 or r.status = any (p_statuses))
        and (p_shop_id is null or r.shop_id = p_shop_id)
        and (not coalesce(p_mine, false) or r.requested_by = v_uid)
        and (v_ts is null or (r.created_at, r.id) < (v_ts, v_id))
      order by r.created_at desc, r.id desc
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;

-- 轮到我能批的（p_company_id 空 = 我全部的公司）。旧的在前面（先来先批）
create or replace function public.list_my_approvals(p_company_id uuid default null, p_limit int default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'NOT_LOGGED_IN' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(public._requisition_row_json(x)
                     || jsonb_build_object('company_name', (select c.name from public.companies c where c.id = x.company_id))
                     order by x.submitted_at, x.id)
    from (
      select r.* from public.requisitions r
      where r.status = 'pending_approval'
        and r.company_id in (select public.my_company_ids())
        and (p_company_id is null or r.company_id = p_company_id)
        and v_uid in (select public._eligible_approvers(r.id, r.current_step))
      order by r.submitted_at, r.id
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;

-- =============================================================================
-- G. 采购单
-- =============================================================================

-- 申请单的行变了之后重算状态（只管 approved / partially_ordered / ordered 之间）：
--   全部行都下单了 → ordered；有些下单了或有些还在询价 → partially_ordered；一行都没下单 → approved
create or replace function public._refresh_requisition_status(p_requisition_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.requisition_status;
  v_new public.requisition_status;
  v_open int;
  v_sourcing int;
  v_ordered int;
begin
  select r.status into v_status from public.requisitions r where r.id = p_requisition_id for update;
  if v_status is null or v_status not in ('approved', 'partially_ordered', 'ordered') then
    return;
  end if;
  select count(*) filter (where l.status = 'open'), count(*) filter (where l.status = 'sourcing'),
         count(*) filter (where l.status = 'ordered')
  into v_open, v_sourcing, v_ordered
  from public.requisition_lines l where l.requisition_id = p_requisition_id;
  v_new := case
    when v_open = 0 and v_sourcing = 0 and v_ordered > 0 then 'ordered'
    when v_ordered > 0 or v_sourcing > 0 then 'partially_ordered'
    else 'approved'
  end;
  if v_new <> v_status then
    update public.requisitions set status = v_new where id = p_requisition_id;
    perform public._requisition_event(p_requisition_id, 'status', v_status, v_new);
  end if;
end;
$$;

-- 发采购单（内部：不检查角色。批准那一刻系统自己叫 p_auto = true；admin 手动发走 issue_purchase_orders）。
--   * 还没下单的 catalog 行重新报价；哪一家有问题（缺货、不送、不到最低消费……）那一家不发，行留着 open
--   * 这次要发的 + 已经发的 + 还在询价的估价 > 批准的总额 ×（1 + reissue_tolerance_bp）→ 回到审批第 1 层
--     （不丢错：丢错的话状态改不了。回传 blocked = 'REAPPROVAL_REQUIRED'）
--   * 一家批发商一张订单（source = procurement）+ 一行 purchase_orders；free_text 行变 sourcing（等询价）
-- 回传 {requisition_id, status, blocked, purchase_orders: [...], skipped: [{wholesaler_id, wholesaler_name, reason}]}
create or replace function public._issue_purchase_orders(
  p_requisition_id uuid,
  p_expected_total_sen int,
  p_auto boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  c public.companies%rowtype;
  -- 系统自己发的（批准那一刻）：采购单、订单都不记是谁发的
  v_uid uuid := case when p_auto then null else auth.uid() end;
  v_quote jsonb;
  g jsonb;
  v_reason text;
  v_issuable jsonb := '[]'::jsonb;
  v_skipped jsonb := '[]'::jsonb;
  v_issue_total bigint := 0;
  v_existing bigint;
  v_existing_shipping bigint;
  v_checkout uuid;
  v_po uuid;
  v_po_nos text[] := '{}';
  v_status public.requisition_status;
  o record;
begin
  select * into r from public.requisitions where id = p_requisition_id for update;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  if r.status not in ('approved', 'partially_ordered') then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  select * into c from public.companies where id = r.company_id;

  perform 1 from public.products p
  where p.id in (select l.product_id from public.requisition_lines l
                 where l.requisition_id = r.id and l.kind = 'catalog' and l.status = 'open')
  for share;

  v_quote := public._requisition_quote(r.id, true);
  for g in select * from jsonb_array_elements(v_quote -> 'catalog' -> 'groups') loop
    -- 原因：先看行的问题（缺货、不到起订量……），再看整家的问题（不送这区、不到最低消费）
    v_reason := coalesce((
      select x ->> 'problem' from jsonb_array_elements(g -> 'lines') x where x ->> 'problem' is not null limit 1),
      g ->> 'problem');
    if v_reason is not null then
      v_skipped := v_skipped || jsonb_build_object(
        'wholesaler_id', g -> 'wholesaler_id', 'wholesaler_name', g -> 'wholesaler_name', 'reason', v_reason);
    else
      v_issuable := v_issuable || g;
      v_issue_total := v_issue_total + (g ->> 'goods_subtotal_sen')::bigint + (g ->> 'shipping_fee_sen')::bigint;
    end if;
  end loop;

  select coalesce(sum(o2.total_sen::bigint), 0), coalesce(sum(o2.shipping_fee_sen::bigint), 0)
  into v_existing, v_existing_shipping
  from public.purchase_orders po join public.orders o2 on o2.id = po.order_id
  where po.requisition_id = r.id and po.status <> 'cancelled';

  -- 价钱涨了：超过批准的总额（加容许）→ 重新审批
  if v_issue_total + v_existing + (v_quote ->> 'estimate_total_sen')::bigint + (v_quote ->> 'quoted_total_sen')::bigint
     > coalesce(r.approved_total_sen, r.total_sen)::numeric * (1 + c.reissue_tolerance_bp / 10000.0) then
    update public.requisition_lines l set unit_price_sen = p.price_sen
    from public.products p
    where l.requisition_id = r.id and l.kind = 'catalog' and l.status = 'open' and p.id = l.product_id;
    update public.requisitions set
      quote = v_quote,
      total_sen = (v_existing + (v_quote ->> 'total_sen')::bigint)::int,
      shipping_total_sen = (v_existing_shipping + (v_quote ->> 'shipping_total_sen')::bigint)::int,
      goods_total_sen = (v_existing - v_existing_shipping + (v_quote ->> 'goods_total_sen')::bigint)::int
    where id = r.id;
    perform public._start_approval(r.id, 'reapproval', 'REAPPROVAL_REQUIRED');
    select x.status into v_status from public.requisitions x where x.id = r.id;
    if v_status = 'pending_approval' then
      perform public._notify_company(r.company_id, '{admin}', 'po_issue_blocked',
        jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'reason', 'REAPPROVAL_REQUIRED'));
    end if;
    return jsonb_build_object(
      'requisition_id', r.id, 'status', v_status,
      'blocked', case when v_status = 'pending_approval' then 'REAPPROVAL_REQUIRED' end,
      'purchase_orders', coalesce((
        select jsonb_agg(public._purchase_order_row_json(po) order by po.issued_at, po.po_no)
        from public.purchase_orders po where po.requisition_id = r.id and po.status <> 'cancelled'), '[]'::jsonb),
      'skipped', '[]'::jsonb);
  end if;

  if p_expected_total_sen is not null and p_expected_total_sen <> v_issue_total then
    raise exception 'PRICE_CHANGED' using errcode = 'P0001', detail = v_quote::text;
  end if;

  if jsonb_array_length(v_issuable) > 0 then
    v_checkout := public._insert_orders(
      r.shop_id, 'procurement',
      case when p_auto then 'system' when public.is_admin() then 'admin' else 'app' end::public.event_channel,
      (select jsonb_agg(jsonb_build_object(
          'wholesaler_id', x.value -> 'wholesaler_id',
          'goods_subtotal_sen', x.value -> 'goods_subtotal_sen',
          'shipping_fee_sen', x.value -> 'shipping_fee_sen',
          'expected_delivery_date', x.value -> 'expected_delivery_date',
          'items', (
            select jsonb_agg(jsonb_build_object(
              'product_id', p.id, 'catalog_item_id', p.catalog_item_id, 'name', p.name, 'unit', p.unit,
              'pack_qty', p.pack_qty, 'unit_price_sen', p.price_sen, 'qty', l.qty, 'requisition_line_id', l.id)
              order by l.line_no)
            from public.requisition_lines l
            join public.products p on p.id = l.product_id
            where l.requisition_id = r.id and l.kind = 'catalog' and l.status = 'open'
              and p.wholesaler_id = (x.value ->> 'wholesaler_id')::uuid)
        ) order by x.ord)
       from jsonb_array_elements(v_issuable) with ordinality as x(value, ord)),
      r.note, v_uid);

    for o in select * from public.orders x where x.checkout_id = v_checkout order by x.order_no loop
      insert into public.purchase_orders (
        po_no, company_id, shop_id, wholesaler_id, order_id, requisition_id, credit_days,
        goods_total_sen, shipping_fee_sen, issued_by)
      values (public._next_doc_no('PO'), r.company_id, r.shop_id, o.wholesaler_id, o.id, r.id, 0,
              o.goods_subtotal_sen, o.shipping_fee_sen, v_uid)
      returning id, po_no into v_po, v_reason;
      v_po_nos := v_po_nos || v_reason;
      update public.requisition_lines l set status = 'ordered', purchase_order_id = v_po
      where l.id in (select i.requisition_line_id from public.order_items i where i.order_id = o.id);
    end loop;
  end if;

  -- 没上架的货（free_text）：等询价（第 4 期）
  update public.requisition_lines set status = 'sourcing'
  where requisition_id = r.id and kind = 'free_text' and status = 'open';

  perform public._refresh_requisition_status(r.id);
  select x.status into v_status from public.requisitions x where x.id = r.id;
  if cardinality(v_po_nos) > 0 then
    perform public._requisition_event(r.id, 'issue_po', v_status, v_status, array_to_string(v_po_nos, ', '));
    perform public._notify_users(array[r.requested_by], r.company_id, 'po_issued',
      jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'title', r.title,
                         'po_nos', to_jsonb(v_po_nos), 'po_count', cardinality(v_po_nos)));
  end if;
  if jsonb_array_length(v_skipped) > 0 then
    perform public._notify_company(r.company_id, '{admin}', 'po_issue_blocked',
      jsonb_build_object('requisition_id', r.id, 'pr_no', r.pr_no, 'reason', v_skipped -> 0 -> 'reason',
                         'skipped', v_skipped));
  end if;

  return jsonb_build_object(
    'requisition_id', r.id, 'status', v_status, 'blocked', null,
    'purchase_orders', coalesce((
      select jsonb_agg(public._purchase_order_row_json(po) order by po.po_no)
      from public.purchase_orders po where po.po_no = any (v_po_nos)), '[]'::jsonb),
    'skipped', v_skipped);
end;
$$;

-- admin 手动发采购单（auto_issue_po 关掉的公司，或上次有几家没发成）。
-- p_expected_total_sen = 画面上看到这次要发的总额；对不上 → PRICE_CHANGED（detail = 报价）
create or replace function public.issue_purchase_orders(p_requisition_id uuid, p_expected_total_sen int default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company uuid;
begin
  select r.company_id into v_company from public.requisitions r where r.id = p_requisition_id;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(v_company, '{admin}');
  perform public._require_company_active(v_company);
  perform public._require_company_feature(v_company, 'requisitions');
  perform public._company_audit('issue_purchase_orders', 'requisitions', p_requisition_id::text, v_company);
  return public._issue_purchase_orders(p_requisition_id, p_expected_total_sen, false);
end;
$$;

-- 订单 → 采购单：批发商确认 → acknowledged；缺货 / 取消 → cancelled（申请单那几行回到 open，可以重新发或取消）；
-- 批发商按已送达只记 supplier_delivered_at（第 3 期开收货单才算收到）
create or replace function public.orders_sync_purchase_order()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
begin
  if new.status is not distinct from old.status then
    return null;
  end if;
  select * into po from public.purchase_orders x where x.order_id = new.id for update;
  if not found then
    return null;
  end if;
  if new.status = 'confirmed' and po.status = 'issued' then
    update public.purchase_orders set status = 'acknowledged' where id = po.id;
  elsif new.status in ('out_of_stock', 'cancelled') and po.status in ('issued', 'acknowledged') then
    update public.purchase_orders set
      status = 'cancelled', closed_at = now(),
      close_reason = coalesce(new.cancel_reason, upper(new.status::text))
    where id = po.id;
    update public.requisition_lines set status = 'open', purchase_order_id = null
    where purchase_order_id = po.id and status = 'ordered';
    if po.requisition_id is not null then
      perform public._refresh_requisition_status(po.requisition_id);
    end if;
    if new.status = 'out_of_stock' then
      perform public._notify_company(po.company_id, '{admin}', 'po_issue_blocked',
        jsonb_build_object('requisition_id', po.requisition_id, 'purchase_order_id', po.id, 'po_no', po.po_no,
          'pr_no', (select r.pr_no from public.requisitions r where r.id = po.requisition_id),
          'wholesaler_name', (select w.name from public.wholesalers w where w.id = po.wholesaler_id),
          'reason', 'OUT_OF_STOCK'));
    end if;
  elsif new.status = 'delivered' then
    update public.purchase_orders set supplier_delivered_at = coalesce(supplier_delivered_at, now()) where id = po.id;
  end if;
  return null;
end;
$$;

create trigger orders_sync_purchase_order
  after update of status on public.orders
  for each row execute function public.orders_sync_purchase_order();

-- 订单带的采购单资料（没有就 null）：批发商在订单上看到采购单号、赊账天数、是哪家公司
create or replace function public._po_ref_json(p_order_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('id', po.id, 'po_no', po.po_no, 'credit_days', po.credit_days, 'company_name', c.name)
  from public.purchase_orders po join public.companies c on c.id = po.company_id
  where po.order_id = p_order_id;
$$;

-- 一张采购单：公司（能管那个分店的）、那家批发商、客服
create or replace function public.get_purchase_order(p_po_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  o public.orders%rowtype;
  v_buyer boolean;
begin
  select * into po from public.purchase_orders where id = p_po_id;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  v_buyer := public.can_access_site(po.shop_id);
  if not (v_buyer or public.is_wholesaler_member(po.wholesaler_id) or public.is_admin()) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into o from public.orders where id = po.order_id;
  return public._purchase_order_row_json(po) || jsonb_build_object(
    'company_name', (select c.name from public.companies c where c.id = po.company_id),
    'shop', public._company_site_json(po.shop_id),
    'note', o.note,
    'issued_by_name', public._person_name(po.issued_by),
    'accepted_value_sen', po.accepted_value_sen,
    'invoiced_total_sen', po.invoiced_total_sen,
    'supplier_delivered_at', po.supplier_delivered_at,
    'closed_at', po.closed_at,
    'close_reason', po.close_reason,
    -- 接受 / 拒收 / 开票数量第 3 期才有（收货单、发票），现在都是 0
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', i.id, 'product_id', i.product_id, 'name', i.name_snapshot, 'unit', i.unit_snapshot,
        'pack_qty', i.pack_qty_snapshot, 'unit_price_sen', i.unit_price_sen, 'qty', i.qty,
        'line_total_sen', i.line_total_sen, 'is_out_of_stock', i.is_out_of_stock,
        'accepted_qty', 0, 'rejected_qty', 0, 'invoiced_qty', 0,
        'requisition_line_id', i.requisition_line_id
      ) order by i.is_out_of_stock, i.name_snapshot, i.id)
      from public.order_items i where i.order_id = o.id
    ), '[]'::jsonb),
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'from_status', e.from_status, 'to_status', e.to_status, 'channel', e.channel, 'note', e.note,
        'created_at', e.created_at) order by e.created_at, e.id)
      from public.order_status_events e where e.order_id = o.id
    ), '[]'::jsonb),
    'receipts', '[]'::jsonb,
    'invoices', '[]'::jsonb,
    'actions', jsonb_build_object(
      'can_cancel', (public.is_admin() or public.has_company_role(po.company_id, '{admin}'))
                    and po.status in ('issued', 'acknowledged') and o.status in ('pending', 'confirmed'))
  );
end;
$$;

-- 采购单列表（新到旧，游标分页）。admin / finance 看全部，其他人看自己能管的分店
create or replace function public.list_purchase_orders(
  p_company_id uuid,
  p_statuses public.po_status[] default null,
  p_shop_id uuid default null,
  p_wholesaler_id uuid default null,
  p_limit int default 50,
  p_after text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_all boolean;
  v_ts timestamptz;
  v_id uuid;
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  perform public._doc_cursor_check(p_after);
  if nullif(p_after, '') is not null then
    v_ts := split_part(p_after, '|', 1)::timestamptz;
    v_id := split_part(p_after, '|', 2)::uuid;
  end if;
  v_all := public.is_admin() or public.has_company_role(p_company_id, '{admin,finance}');
  return coalesce((
    select jsonb_agg(public._purchase_order_row_json(x) order by x.issued_at desc, x.id desc)
    from (
      select po.* from public.purchase_orders po
      where po.company_id = p_company_id
        and (v_all or public.can_access_site(po.shop_id))
        and (p_statuses is null or cardinality(p_statuses) = 0 or po.status = any (p_statuses))
        and (p_shop_id is null or po.shop_id = p_shop_id)
        and (p_wholesaler_id is null or po.wholesaler_id = p_wholesaler_id)
        and (v_ts is null or (po.issued_at, po.id) < (v_ts, v_id))
      order by po.issued_at desc, po.id desc
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;

-- =============================================================================
-- H. 扩充旧函数
-- =============================================================================

-- 第二步的 set_order_status 搬进 _set_order_status，多一个 p_internal（cancel_purchase_order 用：公司取消采购单）。
-- 有采购单的订单：买方自己按取消 → USE_PURCHASE_ORDER；买方按「收到了」→ USE_GOODS_RECEIPT（第 3 期开收货单）。
-- 批发商、客服、服务器照旧；没有采购单的订单完全照旧
create or replace function public._set_order_status(
  p_order_id uuid,
  p_status public.order_status,
  p_note text,
  p_channel public.event_channel,
  p_internal boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_uid uuid := auth.uid();
  v_is_admin boolean := public.is_admin();
  v_is_service boolean := public.is_service_call();
  v_is_seller boolean;
  v_is_buyer boolean;
  v_allowed boolean;
  v_channel public.event_channel;
begin
  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'ORDER_NOT_FOUND' using errcode = 'P0001';
  end if;

  v_is_seller := public.is_wholesaler_member(o.wholesaler_id);
  v_is_buyer := public.is_shop_member(o.shop_id);
  if not (v_is_admin or v_is_service or v_is_seller or v_is_buyer or p_internal) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;

  -- 同一个按钮按两次（WhatsApp 常见）：不报错，什么都不做
  if o.status = p_status then
    return;
  end if;

  if not (p_internal or v_is_admin or v_is_service or v_is_seller)
     and p_status in ('cancelled', 'delivered')
     and exists (select 1 from public.purchase_orders po where po.order_id = o.id) then
    raise exception '%', case when p_status = 'cancelled' then 'USE_PURCHASE_ORDER' else 'USE_GOODS_RECEIPT' end
      using errcode = 'P0001';
  end if;

  v_allowed := case
    when o.status = 'pending' and p_status in ('confirmed', 'out_of_stock')
      then v_is_seller or v_is_admin or v_is_service
    when o.status in ('pending', 'confirmed') and p_status = 'cancelled'
      then v_is_buyer or v_is_admin or p_internal
    when o.status = 'confirmed' and p_status = 'delivering'
      then v_is_seller or v_is_admin or v_is_service
    when o.status in ('confirmed', 'delivering') and p_status = 'delivered'
      then v_is_seller or v_is_buyer or v_is_admin or v_is_service
    else false
  end;
  if not v_allowed then
    raise exception 'INVALID_TRANSITION' using errcode = 'P0001', detail = format('%s -> %s', o.status, p_status);
  end if;

  v_channel := case
    when v_is_service then coalesce(p_channel, 'system')
    when v_is_admin then 'admin'
    else 'app'
  end;

  if p_status = 'out_of_stock' then
    update public.order_items set is_out_of_stock = true where order_id = p_order_id;
  end if;

  update public.orders set
    status = p_status,
    confirmed_at = case when p_status = 'confirmed' then now() else confirmed_at end,
    delivering_at = case when p_status = 'delivering' then now() else delivering_at end,
    delivered_at = case when p_status = 'delivered' then now() else delivered_at end,
    cancelled_at = case when p_status = 'cancelled' then now() else cancelled_at end,
    cancel_reason = case when p_status = 'cancelled' then nullif(trim(p_note), '') else cancel_reason end
  where id = p_order_id;

  insert into public.order_status_events (order_id, from_status, to_status, actor_id, channel, note)
  values (p_order_id, o.status, p_status, v_uid, v_channel, nullif(trim(p_note), ''));
end;
$$;

create or replace function public.set_order_status(
  p_order_id uuid,
  p_status public.order_status,
  p_note text default null,
  p_channel public.event_channel default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  select public._set_order_status(p_order_id, p_status, p_note, p_channel, false);
$$;

-- 公司取消采购单：订单还是 pending / confirmed（这一期还没有收货单）。订单取消后 trigger 把采购单改成 cancelled、
-- 申请单那几行回到 open
create or replace function public.cancel_purchase_order(p_po_id uuid, p_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v_order_status public.order_status;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(po.company_id, '{admin}');
  perform public._require_company_active(po.company_id);
  if length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  select o.status into v_order_status from public.orders o where o.id = po.order_id for update;
  if po.status not in ('issued', 'acknowledged') or v_order_status not in ('pending', 'confirmed') then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  perform public._set_order_status(po.order_id, 'cancelled', p_reason, null, true);
  perform public._company_audit('cancel_purchase_order', 'purchase_orders', po.id::text, po.company_id);
  return public.get_purchase_order(po.id);
end;
$$;

-- get_order（照 20261201000100 的最新定义）：多回传 purchase_order {id, po_no, credit_days, company_name}（没有就 null）；
-- 有采购单时买方的「取消」「收到了」按钮不给
create or replace function public.get_order(p_order_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  o public.orders%rowtype;
  v_is_buyer boolean;
  v_is_seller boolean;
  v_is_admin boolean := public.is_admin();
  v_po jsonb;
begin
  select * into o from public.orders where id = p_order_id;
  if not found then
    raise exception 'ORDER_NOT_FOUND' using errcode = 'P0001';
  end if;
  v_is_buyer := public.is_shop_member(o.shop_id);
  v_is_seller := public.is_wholesaler_member(o.wholesaler_id);
  if not (v_is_buyer or v_is_seller or v_is_admin) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  v_po := public._po_ref_json(o.id);

  return jsonb_build_object(
    'id', o.id,
    'order_no', o.order_no,
    'checkout_id', o.checkout_id,
    'status', o.status,
    'source', o.source,
    'goods_subtotal_sen', o.goods_subtotal_sen,
    'shipping_fee_sen', o.shipping_fee_sen,
    'total_sen', o.total_sen,
    'note', o.note,
    'expected_delivery_date', o.expected_delivery_date,
    'created_at', o.created_at,
    'confirmed_at', o.confirmed_at,
    'delivering_at', o.delivering_at,
    'delivered_at', o.delivered_at,
    'cancelled_at', o.cancelled_at,
    'cancel_reason', o.cancel_reason,
    'shop', (
      select jsonb_build_object('id', s.id, 'name', s.name, 'address', s.address, 'phone', s.phone,
                                'contact_name', s.contact_name, 'zone_name', z.name)
             -- WhatsApp 号码只给这家批发商和客服（联络买家用）；买家自己那边不需要
             || case when v_is_seller or v_is_admin
                     then jsonb_build_object('whatsapp_phone', s.whatsapp_phone)
                     else '{}'::jsonb end
      from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = o.shop_id
    ),
    'wholesaler', (
      select jsonb_build_object('id', w.id, 'name', w.name, 'phone', w.phone, 'whatsapp_phone', w.whatsapp_phone,
                                'payment_terms', w.payment_terms)
      from public.wholesalers w where w.id = o.wholesaler_id
    ),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', i.id, 'product_id', i.product_id, 'name', i.name_snapshot, 'unit', i.unit_snapshot,
        'pack_qty', i.pack_qty_snapshot, 'unit_price_sen', i.unit_price_sen, 'qty', i.qty,
        'line_total_sen', i.line_total_sen, 'is_out_of_stock', i.is_out_of_stock
      ) order by i.is_out_of_stock, i.name_snapshot)
      from public.order_items i where i.order_id = o.id
    ), '[]'::jsonb),
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'from_status', e.from_status, 'to_status', e.to_status, 'channel', e.channel,
        'note', e.note, 'created_at', e.created_at
      ) order by e.created_at, e.id)
      from public.order_status_events e where e.order_id = o.id
    ), '[]'::jsonb),
    'review', (
      select jsonb_build_object('rating', r.rating, 'tags', r.tags, 'comment', r.comment, 'created_at', r.created_at)
      from public.reviews r where r.order_id = o.id
    ),
    'purchase_order', v_po,
    'actions', jsonb_build_object(
      -- 有采购单的订单：买方要用 cancel_purchase_order / 收货单（第 3 期），这里的按钮不给
      'can_cancel', o.status in ('pending', 'confirmed') and (v_is_admin or (v_is_buyer and v_po is null)),
      'can_mark_received', o.status in ('confirmed', 'delivering') and (v_is_admin or (v_is_buyer and v_po is null)),
      'can_review', o.status = 'delivered' and v_is_buyer,
      'can_confirm', o.status = 'pending' and (v_is_seller or v_is_admin),
      'can_mark_delivering', o.status = 'confirmed' and (v_is_seller or v_is_admin),
      'can_mark_delivered', o.status in ('confirmed', 'delivering') and (v_is_seller or v_is_admin)
    )
  );
end;
$$;
-- list_seller_orders（照 20261201000100 的最新定义）：有采购单的订单多回传 purchase_order
create or replace function public.list_seller_orders(
  p_wholesaler_id uuid,
  p_statuses public.order_status[] default null,
  p_delivery_date date default null,
  p_limit int default 50,
  p_after text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_seg text;
  v_ts timestamptz;
  v_id uuid;
begin
  if not (public.is_wholesaler_member(p_wholesaler_id) or public.is_admin()) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if not exists (select 1 from public.wholesalers w where w.id = p_wholesaler_id) then
    raise exception 'WHOLESALER_NOT_FOUND' using errcode = 'P0001';
  end if;
  if nullif(p_after, '') is not null then
    if p_after !~ '^[po]\|\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{6}Z\|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' then
      raise exception 'INVALID_CURSOR' using errcode = 'P0001';
    end if;
    v_seg := split_part(p_after, '|', 1);
    v_ts := split_part(p_after, '|', 2)::timestamptz;
    v_id := split_part(p_after, '|', 3)::uuid;
  end if;

  return coalesce((
    select jsonb_agg(x.j order by x.rn)
    from (
      select row_number() over (
               order by (o.status = 'pending') desc,
                        case when o.status = 'pending' then o.created_at end asc,
                        case when o.status = 'pending' then o.id end asc,
                        o.created_at desc,
                        o.id desc) as rn,
             jsonb_build_object(
               'id', o.id,
               'order_no', o.order_no,
               'status', o.status,
               'shop_name', s.name,
               'zone_name', z.name,
               'item_count', (select count(*) from public.order_items i where i.order_id = o.id),
               'out_of_stock_count', (select count(*) from public.order_items i where i.order_id = o.id and i.is_out_of_stock),
               'goods_subtotal_sen', o.goods_subtotal_sen,
               'shipping_fee_sen', o.shipping_fee_sen,
               'total_sen', o.total_sen,
               'note', o.note,
               'created_at', o.created_at,
               'expected_delivery_date', o.expected_delivery_date,
               'cursor', public._seller_order_cursor(o.status = 'pending', o.created_at, o.id)
             )
             -- 有采购单的订单才多这一栏（没有采购单的订单，每一行的栏位跟以前一模一样）
             || jsonb_strip_nulls(jsonb_build_object('purchase_order', public._po_ref_json(o.id))) as j
      from public.orders o
      join public.shops s on s.id = o.shop_id
      join public.delivery_zones z on z.id = o.zone_id
      where o.wholesaler_id = p_wholesaler_id
        and (p_statuses is null or cardinality(p_statuses) = 0 or o.status = any (p_statuses))
        and (p_delivery_date is null or o.expected_delivery_date = p_delivery_date)
        and (v_seg is null
             -- 上一页停在 pending 那一段：pending 里比它晚的，再加上全部不是 pending 的
             or (v_seg = 'p' and (o.status <> 'pending' or (o.created_at, o.id) > (v_ts, v_id)))
             -- 停在其他那一段：不是 pending、而且比它早的
             or (v_seg = 'o' and o.status <> 'pending' and (o.created_at, o.id) < (v_ts, v_id)))
      order by rn
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;
-- get_delivery_summary（照 20261127000100 的定义）：每张单多回传 purchase_order
create or replace function public.get_delivery_summary(p_wholesaler_id uuid, p_date date default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_date date := coalesce(p_date, public.today_myt());
  v_w public.wholesalers%rowtype;
begin
  if not (public.is_wholesaler_member(p_wholesaler_id) or public.is_admin()) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into v_w from public.wholesalers where id = p_wholesaler_id;
  if not found then
    raise exception 'WHOLESALER_NOT_FOUND' using errcode = 'P0001';
  end if;

  return (
    with day_orders as (
      select o.*, s.name as shop_name, s.contact_name as shop_contact_name,
             coalesce(s.phone, s.whatsapp_phone) as shop_phone, s.address as shop_address,
             z.name as zone_name, z.sort_order as zone_sort, z.code as zone_code
      from public.orders o
      join public.shops s on s.id = o.shop_id
      join public.delivery_zones z on z.id = o.zone_id
      where o.wholesaler_id = p_wholesaler_id
        and o.expected_delivery_date = v_date
        and o.status in ('confirmed', 'delivering')
    )
    select jsonb_build_object(
      'date', v_date,
      'wholesaler', jsonb_build_object('id', v_w.id, 'name', v_w.name, 'phone', coalesce(v_w.phone, v_w.whatsapp_phone)),
      'order_count', (select count(*) from day_orders),
      'pending_count', (
        select count(*) from public.orders o
        where o.wholesaler_id = p_wholesaler_id and o.expected_delivery_date = v_date and o.status = 'pending'),
      'goods_total_sen', (select coalesce(sum(d.goods_subtotal_sen), 0) from day_orders d),
      'shipping_total_sen', (select coalesce(sum(d.shipping_fee_sen), 0) from day_orders d),
      'total_sen', (select coalesce(sum(d.total_sen), 0) from day_orders d),
      'picking', coalesce((
        select jsonb_agg(jsonb_build_object('name', p.name, 'unit', p.unit, 'pack_qty', p.pack_qty, 'qty', p.qty)
                         order by p.name, p.unit, p.pack_qty)
        from (
          select i.name_snapshot as name, i.unit_snapshot as unit, i.pack_qty_snapshot as pack_qty, sum(i.qty)::int as qty
          from day_orders d
          join public.order_items i on i.order_id = d.id and not i.is_out_of_stock
          group by i.name_snapshot, i.unit_snapshot, i.pack_qty_snapshot
        ) p
      ), '[]'::jsonb),
      'orders', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', d.id,
          'order_no', d.order_no,
          'status', d.status,
          'shop', jsonb_build_object(
            'name', d.shop_name, 'contact_name', d.shop_contact_name, 'phone', d.shop_phone,
            'address', d.shop_address, 'zone_name', d.zone_name),
          'items', coalesce((
            select jsonb_agg(jsonb_build_object(
              'name', i.name_snapshot, 'unit', i.unit_snapshot, 'pack_qty', i.pack_qty_snapshot, 'qty', i.qty,
              'unit_price_sen', i.unit_price_sen, 'line_total_sen', i.line_total_sen,
              'is_out_of_stock', i.is_out_of_stock
            ) order by i.is_out_of_stock, i.name_snapshot)
            from public.order_items i where i.order_id = d.id
          ), '[]'::jsonb),
          'goods_subtotal_sen', d.goods_subtotal_sen,
          'shipping_fee_sen', d.shipping_fee_sen,
          'total_sen', d.total_sen,
          'note', d.note,
          'payment_terms', to_jsonb(v_w.payment_terms),
          'purchase_order', public._po_ref_json(d.id)
        ) order by d.zone_sort, d.zone_code, d.shop_name, d.order_no)
        from day_orders d
      ), '[]'::jsonb)
    )
  );
end;
$$;
-- 订单类通知附上的订单资料（照 20261127000100 的定义）：采购单的订单多 po_no、credit_days
create or replace function public._notification_order_details(p_order_id uuid, p_locale public.app_locale)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  o record;
  it record;
  v_parts text[] := '{}';
  v_full text;
  v_text text;
  v_oos_label text := case coalesce(p_locale, 'zh')
    when 'en' then ' (out of stock)' when 'ms' then ' (habis stok)' else '（缺货）' end;
  i int;
begin
  select ord.*, s.name as shop_name, s.address as shop_address, coalesce(s.phone, s.whatsapp_phone) as shop_phone,
         w.name as wholesaler_name
  into o
  from public.orders ord
  join public.shops s on s.id = ord.shop_id
  join public.wholesalers w on w.id = ord.wholesaler_id
  where ord.id = p_order_id;
  if not found then
    return null;
  end if;

  for it in
    select i.name_snapshot, i.unit_snapshot, i.qty, i.is_out_of_stock
    from public.order_items i where i.order_id = p_order_id
    order by i.is_out_of_stock, i.name_snapshot, i.id
  loop
    -- WhatsApp 模板的参数不能有换行、不能有一串空白
    v_parts := v_parts || (
      regexp_replace(trim(it.name_snapshot), '\s+', ' ', 'g') || ' x' || it.qty || ' '
      || public._unit_label(it.unit_snapshot, p_locale)
      || case when it.is_out_of_stock then v_oos_label else '' end);
  end loop;

  v_full := array_to_string(v_parts, '; ');
  if length(v_full) <= 900 then
    v_text := v_full;
  else
    v_text := null;
    for i in 1 .. cardinality(v_parts) loop
      exit when length(array_to_string(v_parts[1:i], '; ') || '; …') > 900;
      v_text := array_to_string(v_parts[1:i], '; ') || '; …';
    end loop;
    v_text := coalesce(v_text, left(v_full, 899) || '…');
  end if;

  return jsonb_build_object(
    'order_id', o.id,
    'order_no', o.order_no,
    'status', o.status,
    'shop_name', o.shop_name,
    'shop_address', o.shop_address,
    'shop_phone', o.shop_phone,
    'wholesaler_name', o.wholesaler_name,
    'items_text', coalesce(v_text, ''),
    'item_count', cardinality(v_parts),
    'total_sen', o.total_sen,
    'expected_delivery_date', o.expected_delivery_date,
    'out_of_stock_count', (select count(*) from public.order_items i where i.order_id = o.id and i.is_out_of_stock)
  )
  -- 采购单的订单：多采购单号、赊账天数（没有采购单的订单不多这两栏）
  || coalesce((
    select jsonb_build_object('po_no', po.po_no, 'credit_days', po.credit_days)
    from public.purchase_orders po where po.order_id = o.id), '{}'::jsonb);
end;
$$;
-- get_company_context（照 20261202000200 的最新定义）：pending_approvals 改成真的数字；counts 多申请单、采购单
create or replace function public.get_company_context(p_company_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  m public.company_members%rowtype;
  v_all boolean;
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  select * into m from public.company_members x
  where x.company_id = p_company_id and x.user_id = auth.uid() and x.is_active;
  v_all := m.user_id is null or m.all_sites or m.roles && '{admin,finance}'::public.company_role[];
  return jsonb_build_object(
    'company', public._company_json(p_company_id),
    'my_roles', to_jsonb(coalesce(m.roles, '{}'::public.company_role[])),
    'all_sites', v_all,
    'acting_as_admin', m.user_id is null,
    'sites', coalesce((
      select jsonb_agg(public._company_site_json(s.id) order by s.is_active desc, s.name, s.id)
      from public.shops s
      where s.company_id = p_company_id
        and (v_all or exists (select 1 from public.company_member_sites x
                              where x.company_id = p_company_id and x.user_id = m.user_id and x.shop_id = s.id))
    ), '[]'::jsonb),
    'subscription', public._company_subscription_json(p_company_id),
    'pending_approvals', (
      select count(*) from public.requisitions r
      where r.company_id = p_company_id and r.status = 'pending_approval'
        and auth.uid() in (select public._eligible_approvers(r.id, r.current_step))),
    'counts', jsonb_build_object(
      'sites', (select count(*) from public.shops s where s.company_id = p_company_id and s.is_active),
      'members', (select count(*) from public.company_members x where x.company_id = p_company_id and x.is_active),
      'open_invites', (select count(*) from public.company_invites i
                       where i.company_id = p_company_id and i.accepted_at is null and i.expires_at > now()),
      'unread_inbox', (select count(*) from public.notifications n
                       where n.user_id = auth.uid() and n.read_at is null and n.payload ->> 'company_id' = p_company_id::text),
      'my_open_requisitions', (select count(*) from public.requisitions r
                               where r.company_id = p_company_id and r.requested_by = auth.uid()
                                 and r.status in ('draft', 'returned', 'pending_approval')),
      'open_purchase_orders', (select count(*) from public.purchase_orders po
                               join public.orders o on o.id = po.order_id
                               where po.company_id = p_company_id and po.status in ('issued', 'acknowledged')
                                 and o.status in ('pending', 'confirmed', 'delivering')
                                 and (v_all or public.can_access_site(po.shop_id)))
    )
  );
end;
$$;

-- archive_company_site（照 20261202000200 的最新定义）：多看没完成的申请单、采购单
create or replace function public.archive_company_site(p_shop_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  s public.shops%rowtype;
begin
  select * into s from public.shops where id = p_shop_id and company_id is not null for update;
  if not found then
    raise exception 'SHOP_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(s.company_id, '{admin}');
  perform public._require_company_active(s.company_id);
  if exists (select 1 from public.orders o where o.shop_id = s.id and o.status in ('pending', 'confirmed', 'delivering'))
     or exists (select 1 from public.requisitions r where r.shop_id = s.id
                and r.status in ('pending_approval', 'returned', 'approved', 'partially_ordered'))
     or exists (select 1 from public.purchase_orders po where po.shop_id = s.id
                and po.status in ('issued', 'acknowledged', 'partially_received')) then
    raise exception 'SITE_HAS_OPEN_DOCUMENTS' using errcode = 'P0001';
  end if;
  update public.shops set is_active = false where id = s.id;
  perform public._company_audit('archive_company_site', 'shops', s.id::text, s.company_id,
    jsonb_build_object('is_active', s.is_active), jsonb_build_object('is_active', false));
  return public._company_site_json(s.id);
end;
$$;

-- =============================================================================
-- I. AI（procurement-insights）：只给服务器。AI 只写说明，状态只有人能改
-- =============================================================================

create or replace function public._insights_hash(p_insights jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select pg_catalog.encode(pg_catalog.sha256(pg_catalog.convert_to(coalesce(p_insights::text, ''), 'UTF8')), 'hex');
$$;

-- 用量上限（数字只在这里）：每家公司 10 分钟 10 次 / 1 小时 40 / 1 天 150；审批说明另外每张申请单 1 小时 3 次
create or replace function public._procurement_ai_limits()
returns table (scope text, window_name text, window_sec int, max_runs int)
language sql
immutable
set search_path = ''
as $$
  values ('owner', '10min', 600, 10), ('owner', 'hour', 3600, 40), ('owner', 'day', 86400, 150),
         ('requisition', 'hour', 3600, 3);
$$;

-- 给 AI 的资料：{result: ok | not_found | not_allowed | no_feature, hash, flag_count, cached, input}
-- p_user_id = 叫的人（要看得到这张单；空 = 服务器自己叫）。cached = 同一份 insights 已经写过的说明
create or replace function public.get_requisition_ai_input(p_requisition_id uuid, p_user_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.requisitions%rowtype;
  v_hash text;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into r from public.requisitions where id = p_requisition_id;
  if not found then
    return jsonb_build_object('result', 'not_found');
  end if;
  if p_user_id is not null and not (
       public._user_can_view_requisition(p_user_id, r.id)
       or exists (select 1 from public.profiles p where p.id = p_user_id and p.role = 'admin')) then
    return jsonb_build_object('result', 'not_allowed');
  end if;
  if not public.company_has_feature(r.company_id, 'ai_insights') then
    return jsonb_build_object('result', 'no_feature');
  end if;
  v_hash := public._insights_hash(r.insights);
  return jsonb_build_object(
    'result', 'ok',
    'requisition_id', r.id,
    'company_id', r.company_id,
    'hash', v_hash,
    'flag_count', coalesce(jsonb_array_length(r.insights -> 'flags'), 0),
    'cached', case when r.ai_summary_hash = v_hash then r.ai_summary end,
    'input', jsonb_build_object(
      'pr_no', r.pr_no, 'title', r.title, 'note', r.note, 'status', r.status, 'needed_by', r.needed_by,
      'site_name', (select s.name from public.shops s where s.id = r.shop_id),
      'requester_name', public._person_name(r.requested_by),
      'goods_total_sen', r.goods_total_sen, 'shipping_total_sen', r.shipping_total_sen, 'total_sen', r.total_sen,
      'lines', coalesce((
        select jsonb_agg(jsonb_build_object(
          'line_no', l.line_no, 'kind', l.kind, 'description', l.description,
          'supplier_name', (select w.name from public.wholesalers w where w.id = l.wholesaler_id),
          'qty', l.qty, 'unit', l.unit, 'pack_qty', l.pack_qty, 'unit_price_sen', l.unit_price_sen,
          'line_total_sen', l.line_total_sen, 'note', l.note) order by l.line_no)
        from public.requisition_lines l where l.requisition_id = r.id and l.status <> 'cancelled'
      ), '[]'::jsonb),
      'insights', r.insights));
end;
$$;

-- 占一次 AI 用量。p_kind = 'requisition_brief'（p_ref_id = 申请单）。回传跟 reserve_price_list_run 一样：
-- {result: ok | not_found | not_member | quota, window, retry_after_sec}
create or replace function public.reserve_procurement_ai_run(p_kind text, p_ref_id uuid, p_user_id uuid, p_run_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company uuid;
  l record;
  v_count int;
  v_oldest timestamptz;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if p_run_id is null then
    raise exception 'INVALID_RUN_ID' using errcode = 'P0001';
  end if;
  if p_kind is distinct from 'requisition_brief' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'kind';
  end if;
  select r.company_id into v_company from public.requisitions r where r.id = p_ref_id;
  if not found then
    return jsonb_build_object('result', 'not_found');
  end if;
  if p_user_id is not null and not (
       public._user_can_view_requisition(p_user_id, p_ref_id)
       or exists (select 1 from public.profiles p where p.id = p_user_id and p.role = 'admin')) then
    return jsonb_build_object('result', 'not_member');
  end if;
  -- 同一家公司同时进来的几个请求排队，一个一个数
  perform 1 from public.companies c where c.id = v_company for no key update;
  if exists (select 1 from public.procurement_ai_runs x where x.run_id = p_run_id) then
    return jsonb_build_object('result', 'ok');
  end if;
  for l in select * from public._procurement_ai_limits() order by window_sec loop
    select count(*), min(x.created_at) into v_count, v_oldest
    from public.procurement_ai_runs x
    where x.created_at > now() - make_interval(secs => l.window_sec)
      and case when l.scope = 'requisition' then x.ref_id = p_ref_id and x.kind = p_kind
               else x.company_id = v_company end;
    if v_count >= l.max_runs then
      return jsonb_build_object('result', 'quota', 'window', l.window_name,
        'retry_after_sec', greatest(1, ceil(extract(epoch from v_oldest + make_interval(secs => l.window_sec) - now()))::int));
    end if;
  end loop;
  insert into public.procurement_ai_runs (run_id, kind, company_id, user_id, ref_id)
  values (p_run_id, p_kind, v_company, p_user_id, p_ref_id);
  return jsonb_build_object('result', 'ok');
end;
$$;

-- 存 AI 写的说明。p_hash 要等于现在这份 insights 的 hash（中间重新送出过就不存）。回传有没有存
create or replace function public.save_requisition_ai_summary(p_requisition_id uuid, p_hash text, p_summary jsonb)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if jsonb_typeof(coalesce(p_summary, 'null'::jsonb)) <> 'object' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'summary';
  end if;
  update public.requisitions r set ai_summary = p_summary, ai_summary_hash = p_hash
  where r.id = p_requisition_id and public._insights_hash(r.insights) = p_hash;
  get diagnostics v_count = row_count;
  return v_count > 0;
end;
$$;

-- =============================================================================
-- J. RLS：全部表只开 select，新增 / 修改全部走函数
-- =============================================================================

alter table public.company_budgets enable row level security;
alter table public.approval_rules enable row level security;
alter table public.approval_rule_steps enable row level security;
alter table public.requisitions enable row level security;
alter table public.requisition_lines enable row level security;
alter table public.requisition_approvals enable row level security;
alter table public.requisition_events enable row level security;
alter table public.purchase_orders enable row level security;
alter table public.procurement_ai_runs enable row level security;

do $$
declare
  t text;
begin
  foreach t in array array[
    'company_budgets', 'approval_rules', 'approval_rule_steps', 'requisitions', 'requisition_lines',
    'requisition_approvals', 'requisition_events', 'purchase_orders'
  ] loop
    execute format(
      'create policy "admin: read" on public.%I for select to authenticated using ((select public.is_admin()))', t);
  end loop;
end;
$$;

create policy "member: read company budgets" on public.company_budgets for select to authenticated
  using (company_id in (select public.my_company_ids()));
create policy "member: read approval rules" on public.approval_rules for select to authenticated
  using (company_id in (select public.my_company_ids()));
create policy "member: read approval rule steps" on public.approval_rule_steps for select to authenticated
  using (exists (select 1 from public.approval_rules a
                 where a.id = rule_id and a.company_id in (select public.my_company_ids())));
create policy "member: read requisitions" on public.requisitions for select to authenticated
  using (public.can_view_requisition(id));
create policy "member: read requisition lines" on public.requisition_lines for select to authenticated
  using (public.can_view_requisition(requisition_id));
create policy "member: read requisition approvals" on public.requisition_approvals for select to authenticated
  using (public.can_view_requisition(requisition_id));
create policy "member: read requisition events" on public.requisition_events for select to authenticated
  using (public.can_view_requisition(requisition_id));
create policy "site member: read purchase orders" on public.purchase_orders for select to authenticated
  using (public.can_access_site(shop_id));
create policy "seller: read own purchase orders" on public.purchase_orders for select to authenticated
  using (public.is_wholesaler_member(wholesaler_id));
-- procurement_ai_runs：没有 policy = 只有服务器读得到

-- =============================================================================
-- K. 函数权限
-- =============================================================================

revoke execute on function
  public._quote_items(uuid, jsonb),
  public._quote_cart(uuid),
  public._insert_orders(uuid, public.order_source, public.event_channel, jsonb, text, uuid),
  public.place_order(uuid, int, text, public.order_source),
  public._category_under(uuid, uuid),
  public._doc_cursor(timestamptz, uuid),
  public._doc_cursor_check(text),
  public._person_name(uuid),
  public._notify_users(uuid[], uuid, text, jsonb),
  public._user_can_access_site(uuid, uuid),
  public._user_can_view_requisition(uuid, uuid),
  public.can_view_requisition(uuid),
  public._requisition_event(uuid, text, public.requisition_status, public.requisition_status, text),
  public._budget_usage(uuid, uuid, uuid, date, uuid),
  public._budgets_json(uuid, date, uuid),
  public.get_budget_status(uuid, date, uuid),
  public.set_company_budgets(uuid, date, jsonb),
  public._approval_rules_json(uuid),
  public.get_approval_rules(uuid),
  public.set_approval_rules(uuid, jsonb),
  public._benchmark_for(uuid, uuid),
  public._requisition_budget(uuid),
  public._select_approval_rule(uuid),
  public._requisition_insights(uuid),
  public._requisition_quote(uuid, boolean),
  public._eligible_approvers(uuid, int),
  public._decide_block(uuid),
  public._requisition_row_json(public.requisitions),
  public._purchase_order_row_json(public.purchase_orders),
  public.get_requisition(uuid),
  public.create_requisition(uuid, text, date, text),
  public._require_requisition_editable(uuid),
  public.save_requisition_lines(uuid, jsonb, jsonb),
  public.add_to_requisition(uuid, uuid, int),
  public._notify_step_approvers(uuid),
  public._start_approval(uuid, text, text),
  public._after_final_approval(uuid, public.requisition_status),
  public.submit_requisition(uuid, int),
  public._require_decidable(uuid, int),
  public.approve_requisition(uuid, int, text),
  public.return_requisition(uuid, int, text),
  public.reject_requisition(uuid, int, text),
  public.cancel_requisition(uuid, text),
  public.list_requisitions(uuid, public.requisition_status[], uuid, boolean, int, text),
  public.list_my_approvals(uuid, int),
  public._refresh_requisition_status(uuid),
  public._issue_purchase_orders(uuid, int, boolean),
  public.issue_purchase_orders(uuid, int),
  public.orders_sync_purchase_order(),
  public._po_ref_json(uuid),
  public.get_purchase_order(uuid),
  public.list_purchase_orders(uuid, public.po_status[], uuid, uuid, int, text),
  public._set_order_status(uuid, public.order_status, text, public.event_channel, boolean),
  public.set_order_status(uuid, public.order_status, text, public.event_channel),
  public.cancel_purchase_order(uuid, text),
  public.get_order(uuid),
  public.list_seller_orders(uuid, public.order_status[], date, int, text),
  public.get_delivery_summary(uuid, date),
  public._notification_order_details(uuid, public.app_locale),
  public.get_company_context(uuid),
  public.archive_company_site(uuid),
  public._insights_hash(jsonb),
  public._procurement_ai_limits(),
  public.get_requisition_ai_input(uuid, uuid),
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.save_requisition_ai_summary(uuid, text, jsonb)
from public, anon, authenticated;

-- RLS 规则要用到的
grant execute on function public.can_view_requisition(uuid) to authenticated;

-- App / 网页（函数里面再检查角色）
grant execute on function
  public.place_order(uuid, int, text, public.order_source),
  public.set_order_status(uuid, public.order_status, text, public.event_channel),
  public.get_order(uuid),
  public.list_seller_orders(uuid, public.order_status[], date, int, text),
  public.get_delivery_summary(uuid, date),
  public.get_company_context(uuid),
  public.archive_company_site(uuid),
  public.get_budget_status(uuid, date, uuid),
  public.set_company_budgets(uuid, date, jsonb),
  public.get_approval_rules(uuid),
  public.set_approval_rules(uuid, jsonb),
  public.get_requisition(uuid),
  public.create_requisition(uuid, text, date, text),
  public.save_requisition_lines(uuid, jsonb, jsonb),
  public.add_to_requisition(uuid, uuid, int),
  public.submit_requisition(uuid, int),
  public.approve_requisition(uuid, int, text),
  public.return_requisition(uuid, int, text),
  public.reject_requisition(uuid, int, text),
  public.cancel_requisition(uuid, text),
  public.list_requisitions(uuid, public.requisition_status[], uuid, boolean, int, text),
  public.list_my_approvals(uuid, int),
  public.issue_purchase_orders(uuid, int),
  public.get_purchase_order(uuid),
  public.list_purchase_orders(uuid, public.po_status[], uuid, uuid, int, text),
  public.cancel_purchase_order(uuid, text)
to authenticated;

-- 服务器（whatsapp-webhook 的按钮、procurement-insights）
grant execute on function
  public.set_order_status(uuid, public.order_status, text, public.event_channel),
  public.get_requisition_ai_input(uuid, uuid),
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.save_requisition_ai_summary(uuid, text, jsonb)
to service_role;
