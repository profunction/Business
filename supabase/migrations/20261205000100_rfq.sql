-- =============================================================================
-- 第八步第 4 期：询价、报价、还价、反向竞价、中标（docs/08-procurement-spec.md 第 3.5、4.5、4.6、4.7、7.4、17 节）
--
--   A. 新表：询价单和行、邀请、报价和行、还价、中标和行、实时状态、时间线；旧表补外键
--   B. 小工具：现在的状态（不等定时任务）、名次、实时状态、时间线、谁看得到
--   C. 公司这边：建 / 改询价、从申请单建、建议批发商、邀请、发出、截止、重开、取消、读、比较表、列表
--   D. 批发商这边：列表、读、存草稿、送出报价、撤回、不报价、竞价出价
--   E. 还价：公司提出、批发商接受 / 不接受
--   F. 中标：建中标申请单走审批（已批申请单在容差内自动通过）→ 批准后每家一张采购单；被退掉回到 closed
--   G. AI 读报价（parse-procurement-doc 的 quote）、WhatsApp 报价、公司代传、客服
--   H. 定时任务 run_procurement_minutely、通知、Realtime
--   I. RLS
--   J. 函数权限
--
-- 规则：
--   * 批发商之间永远看不到别家的名字和价钱；target 价钱批发商永远看不到（批发商只能用函数读）。
--   * sealed（截止才一起打开）：截止之前公司这边一个价钱都读不到——rfq_bids / rfq_bid_lines 完全不开放给公司成员
--     （RLS 没有他们的规则），只能用 get_rfq / get_rfq_comparison，这两个函数截止前只给「几家报了」。
--   * 时间到了不等定时任务：函数里用 now() 自己判断（_rfq_sync）。
--   * AI 只写报价草稿，一定要批发商（或客服打电话确认后）按送出。
-- =============================================================================

-- =============================================================================
-- A. 表
-- =============================================================================

create table public.rfqs (
  id uuid primary key default gen_random_uuid(),
  rfq_no text not null unique,                     -- 例：RFQ2612-0012
  company_id uuid not null references public.companies (id),
  shop_id uuid not null references public.shops (id),                     -- 送到哪里
  requisition_id uuid references public.requisitions (id) on delete set null,
  title text not null check (length(trim(title)) between 1 and 120),
  kind public.rfq_kind not null default 'quotation',
  status public.rfq_status not null default 'draft',
  round int not null default 1,
  needed_by date,
  quote_deadline timestamptz,                      -- quotation / sealed
  auction_starts_at timestamptz,
  auction_ends_at timestamptz,
  auction_rule text not null default 'beat_own' check (auction_rule in ('beat_own', 'beat_best')),
  min_decrement_bp int not null default 50 check (min_decrement_bp between 0 and 5000),
  extend_minutes int not null default 2 check (extend_minutes between 0 and 30),
  max_extensions int not null default 10 check (max_extensions between 0 and 50),
  extensions_used int not null default 0,
  show_rank boolean not null default true,
  show_best_price boolean not null default false,
  max_counter_rounds int not null default 2 check (max_counter_rounds between 0 and 5),
  credit_days_wanted int check (credit_days_wanted between 0 and 120),
  notes text check (length(notes) <= 1000),
  created_by uuid references public.profiles (id) on delete set null,
  published_at timestamptz,
  closed_at timestamptz,
  awarded_at timestamptz,
  cancel_reason text,
  starting_notified_at timestamptz,                -- 「竞价快开始了」只通知一次
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index rfqs_company_idx on public.rfqs (company_id, created_at desc, id desc);
create index rfqs_due_idx on public.rfqs (status) where status in ('scheduled', 'open');
create index rfqs_requisition_idx on public.rfqs (requisition_id);

create table public.rfq_lines (
  id uuid primary key default gen_random_uuid(),
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  line_no int not null,
  catalog_item_id uuid references public.catalog_items (id) on delete set null,
  requisition_line_id uuid references public.requisition_lines (id) on delete set null,
  description text not null check (length(trim(description)) between 1 and 300),
  spec text check (length(spec) <= 500),
  unit public.sell_unit not null default 'piece',
  pack_qty int check (pack_qty > 0),
  qty int not null check (qty > 0 and qty <= 1000000),
  target_unit_price_sen int check (target_unit_price_sen > 0),   -- 批发商永远看不到
  attachment_paths text[] not null default '{}',
  unique (rfq_id, line_no)
);

create table public.rfq_invites (
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  wholesaler_id uuid not null references public.wholesalers (id) on delete cascade,
  status public.rfq_invite_status not null default 'invited',
  invited_at timestamptz not null default now(),
  notified_at timestamptz,                         -- 发出时（或之后加进来时）通知过了
  viewed_at timestamptz,
  declined_reason text,
  quote_requested_at timestamptz,                  -- WhatsApp 按了「我会报价」
  primary key (rfq_id, wholesaler_id)
);
create index rfq_invites_wholesaler_idx on public.rfq_invites (wholesaler_id, invited_at desc);

create table public.rfq_bids (
  id uuid primary key default gen_random_uuid(),
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  wholesaler_id uuid not null references public.wholesalers (id) on delete cascade,
  revision int not null,
  round int not null default 1,
  status public.bid_status not null default 'draft',
  goods_total_sen int not null default 0 check (goods_total_sen >= 0),
  shipping_fee_sen int not null default 0 check (shipping_fee_sen >= 0),
  total_sen int not null default 0 check (total_sen >= 0),
  lead_time_days int check (lead_time_days between 0 and 365),
  valid_until date,
  credit_days int check (credit_days between 0 and 120),
  note text check (length(note) <= 500),
  source text not null default 'app'
    check (source in ('app', 'upload_ai', 'whatsapp_ai', 'buyer_upload', 'admin', 'counter')),
  document_id uuid references public.procurement_documents (id) on delete set null,
  submitted_by uuid references public.profiles (id) on delete set null,
  submitted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (rfq_id, wholesaler_id, revision)
);
-- 每家每张询价最多一条 submitted、一条 draft
create unique index rfq_bids_submitted_idx on public.rfq_bids (rfq_id, wholesaler_id) where status = 'submitted';
create unique index rfq_bids_draft_idx on public.rfq_bids (rfq_id, wholesaler_id) where status = 'draft';
create index rfq_bids_wholesaler_idx on public.rfq_bids (wholesaler_id, created_at desc);

create table public.rfq_bid_lines (
  id uuid primary key default gen_random_uuid(),
  bid_id uuid not null references public.rfq_bids (id) on delete cascade,
  rfq_line_id uuid not null references public.rfq_lines (id) on delete cascade,
  can_supply boolean not null default true,
  product_id uuid references public.products (id) on delete set null,
  unit public.sell_unit,
  pack_qty int check (pack_qty > 0),
  unit_price_sen int check (unit_price_sen > 0),
  offered_qty int check (offered_qty > 0),
  alt_description text check (length(alt_description) <= 300),   -- 替代品写这里
  line_total_sen int generated always as (unit_price_sen * offered_qty) stored,
  price_per_base_millisen int,
  unique (bid_id, rfq_line_id)
);

create table public.rfq_counters (
  id uuid primary key default gen_random_uuid(),
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  wholesaler_id uuid not null references public.wholesalers (id) on delete cascade,
  bid_id uuid not null references public.rfq_bids (id) on delete cascade,   -- 针对哪一版
  counter_round int not null,
  lines jsonb not null,                            -- [{rfq_line_id, unit_price_sen}]
  message text check (length(message) <= 500),
  status public.counter_status not null default 'open',
  expires_at timestamptz not null,
  created_by uuid references public.profiles (id) on delete set null,
  responded_at timestamptz,
  response_note text,
  result_bid_id uuid references public.rfq_bids (id) on delete set null,   -- 接受后建的那一版
  created_at timestamptz not null default now()
);
create index rfq_counters_rfq_idx on public.rfq_counters (rfq_id, wholesaler_id, counter_round);
create index rfq_counters_open_idx on public.rfq_counters (expires_at) where status = 'open';

create table public.rfq_awards (
  id uuid primary key default gen_random_uuid(),
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  wholesaler_id uuid not null references public.wholesalers (id),
  bid_id uuid not null references public.rfq_bids (id),
  requisition_id uuid not null references public.requisitions (id) on delete cascade,   -- 中标申请单
  purchase_order_id uuid references public.purchase_orders (id) on delete set null,
  status text not null default 'pending_approval' check (status in ('pending_approval', 'approved', 'rejected')),
  note text check (length(note) <= 500),
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index rfq_awards_rfq_idx on public.rfq_awards (rfq_id);
create index rfq_awards_requisition_idx on public.rfq_awards (requisition_id);

create table public.rfq_award_lines (
  id uuid primary key default gen_random_uuid(),
  award_id uuid not null references public.rfq_awards (id) on delete cascade,
  rfq_line_id uuid not null references public.rfq_lines (id) on delete cascade,
  bid_line_id uuid not null references public.rfq_bid_lines (id),
  qty int not null check (qty > 0),
  is_active boolean not null default true          -- 中标被审批退掉 = false（留着记录）
);
-- 一行只能给一家
create unique index rfq_award_lines_line_idx on public.rfq_award_lines (rfq_line_id) where is_active;

-- 实时看板（Realtime）。best_total_sen：竞价而且开了 show_best_price 才有
create table public.rfq_live_status (
  rfq_id uuid primary key references public.rfqs (id) on delete cascade,
  status public.rfq_status not null,
  ends_at timestamptz,
  bid_count int not null default 0,
  best_total_sen int,
  updated_at timestamptz not null default now()
);

-- 时间线：发出、延长、出价、还价、截止、中标
create table public.rfq_events (
  id bigint generated always as identity primary key,
  rfq_id uuid not null references public.rfqs (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  wholesaler_id uuid references public.wholesalers (id) on delete set null,
  action text not null,
  data jsonb not null default '{}',
  created_at timestamptz not null default now()
);
create index rfq_events_rfq_idx on public.rfq_events (rfq_id, created_at);

create trigger rfqs_updated_at before update on public.rfqs
  for each row execute function public.set_updated_at();
create trigger rfq_bids_updated_at before update on public.rfq_bids
  for each row execute function public.set_updated_at();

-- 前几期留着的栏位补上外键
alter table public.requisitions
  add constraint requisitions_rfq_fk foreign key (rfq_id) references public.rfqs (id) on delete set null;
alter table public.requisition_lines
  add constraint requisition_lines_rfq_line_fk foreign key (rfq_line_id) references public.rfq_lines (id) on delete set null,
  add constraint requisition_lines_bid_line_fk foreign key (bid_line_id) references public.rfq_bid_lines (id) on delete set null;
alter table public.purchase_orders
  add constraint purchase_orders_rfq_fk foreign key (rfq_id) references public.rfqs (id) on delete set null;
alter table public.procurement_documents
  add constraint procurement_documents_rfq_fk foreign key (rfq_id) references public.rfqs (id) on delete cascade,
  add constraint procurement_documents_invite_fk
    foreign key (invite_wholesaler_id) references public.wholesalers (id) on delete cascade,
  add constraint procurement_documents_wa_fk
    foreign key (whatsapp_message_id) references public.whatsapp_messages (id) on delete set null;
create unique index procurement_documents_wa_idx on public.procurement_documents (whatsapp_message_id)
  where whatsapp_message_id is not null;
create index procurement_documents_rfq_idx on public.procurement_documents (rfq_id) where rfq_id is not null;

-- =============================================================================
-- B. 小工具
-- =============================================================================

-- 这张询价「现在」的状态：时间到了就算数，不等定时任务
create or replace function public._rfq_status_now(r public.rfqs)
returns public.rfq_status
language sql
stable
set search_path = ''
as $$
  select case
    when r.status = 'scheduled' and now() >= r.auction_ends_at then 'closed'
    when r.status = 'scheduled' and now() >= r.auction_starts_at then 'open'
    when r.status = 'open' and r.kind = 'reverse_auction' and now() >= r.auction_ends_at then 'closed'
    when r.status = 'open' and r.kind <> 'reverse_auction' and now() >= r.quote_deadline then 'closed'
    else r.status
  end::public.rfq_status;
$$;

-- 什么时候截止（报价截止，或竞价结束）
create or replace function public._rfq_ends_at(r public.rfqs)
returns timestamptz
language sql
immutable
set search_path = ''
as $$
  select case when r.kind = 'reverse_auction' then r.auction_ends_at else r.quote_deadline end;
$$;

create or replace function public._rfq_event(p_rfq_id uuid, p_action text, p_wholesaler_id uuid default null, p_data jsonb default '{}')
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.rfq_events (rfq_id, actor_id, wholesaler_id, action, data)
  values (p_rfq_id, auth.uid(), p_wholesaler_id, p_action, coalesce(p_data, '{}'::jsonb));
$$;

-- 更新实时看板那一行
create or replace function public._rfq_live_refresh(p_rfq_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.rfq_live_status as s (rfq_id, status, ends_at, bid_count, best_total_sen, updated_at)
  select r.id, r.status, public._rfq_ends_at(r),
         (select count(*) from public.rfq_bids b where b.rfq_id = r.id and b.status in ('submitted', 'awarded', 'not_awarded')),
         case when r.kind = 'reverse_auction' and r.show_best_price
              then (select min(b.total_sen) from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted') end,
         now()
  from public.rfqs r where r.id = p_rfq_id
  on conflict (rfq_id) do update set
    status = excluded.status, ends_at = excluded.ends_at, bid_count = excluded.bid_count,
    best_total_sen = excluded.best_total_sen, updated_at = excluded.updated_at;
$$;

-- 名次：现在有效的报价照总价排（同价先到的排前面）。没有报价 = null
create or replace function public._rfq_rank(p_rfq_id uuid, p_wholesaler_id uuid)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select x.rk::int from (
    select b.wholesaler_id, row_number() over (order by b.total_sen, b.submitted_at, b.id) as rk
    from public.rfq_bids b where b.rfq_id = p_rfq_id and b.status = 'submitted'
  ) x where x.wholesaler_id = p_wholesaler_id;
$$;

-- 截止（时间到了或手动）：通知公司 admin
create or replace function public._rfq_close(p_rfq_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  update public.rfqs set status = 'closed', closed_at = now() where id = p_rfq_id returning * into r;
  perform public._rfq_event(r.id, 'closed', null, jsonb_build_object('reason', p_reason));
  perform public._rfq_live_refresh(r.id);
  perform public._notify_company(r.company_id, '{admin}', 'rfq_closed', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind,
    'bid_count', (select count(*) from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted')));
end;
$$;

-- 把时间到了的状态写进去（scheduled → open → closed）。回传最新的那一行。
-- 没到时间不锁（竞价出价很密，不要互相挡）
create or replace function public._rfq_sync(p_rfq_id uuid)
returns public.rfqs
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_now public.rfq_status;
begin
  select * into r from public.rfqs where id = p_rfq_id;
  if not found then
    raise exception 'RFQ_NOT_FOUND' using errcode = 'P0001';
  end if;
  if public._rfq_status_now(r) = r.status then
    return r;
  end if;
  select * into r from public.rfqs where id = p_rfq_id for update;
  v_now := public._rfq_status_now(r);
  if v_now = r.status then
    return r;
  end if;
  if r.status = 'scheduled' then
    update public.rfqs set status = 'open' where id = r.id;
    perform public._rfq_event(r.id, 'auction_started');
    perform public._rfq_live_refresh(r.id);
  end if;
  if v_now = 'closed' then
    perform public._rfq_close(r.id, 'deadline');
  end if;
  select * into r from public.rfqs where id = p_rfq_id;
  return r;
end;
$$;

-- 公司这边谁看得到这张询价：
--   full  = 公司 admin / finance、客服（看得到报价，sealed 要等截止）
--   basic = 这张询价是从自己的申请单来的 requester、能管那个分店的成员（只看进度和结果，不看价钱）
create or replace function public._rfq_access(r public.rfqs)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when public.is_admin() or public.has_company_role(r.company_id, '{admin,finance}') then 'full'
    when cardinality(public.company_roles(r.company_id)) > 0
         and (public.can_access_site(r.shop_id)
              or exists (select 1 from public.requisitions q where q.id = r.requisition_id and q.requested_by = auth.uid()))
      then 'basic'
  end;
$$;

-- RLS 用
create or replace function public.can_view_rfq(p_rfq_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.rfqs r
    where r.id = p_rfq_id
      and (public.has_company_role(r.company_id, '{admin,finance}')
           or exists (select 1 from public.requisitions q
                      where q.id = r.requisition_id and q.requested_by = auth.uid()
                        and cardinality(public.company_roles(r.company_id)) > 0)));
$$;

create or replace function public.is_rfq_invited(p_rfq_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.rfq_invites i
    join public.rfqs r on r.id = i.rfq_id
    where i.rfq_id = p_rfq_id and r.status <> 'draft' and public.is_wholesaler_member(i.wholesaler_id));
$$;

-- 公司这边现在能不能看价钱：sealed 要等截止
create or replace function public._rfq_prices_visible(r public.rfqs)
returns boolean
language sql
stable
set search_path = ''
as $$
  select r.kind <> 'sealed' or public._rfq_status_now(r) in ('closed', 'awarded');
$$;

-- 这张询价有没有等审批的中标
create or replace function public._rfq_pending_award(p_rfq_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.rfq_awards a where a.rfq_id = p_rfq_id and a.status = 'pending_approval');
$$;

-- 一版报价的行（给两边的读函数用；不含别家资料）
create or replace function public._rfq_bid_lines_json(p_bid_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', bl.id, 'rfq_line_id', bl.rfq_line_id, 'line_no', l.line_no, 'can_supply', bl.can_supply,
    'product_id', bl.product_id, 'unit', coalesce(bl.unit, l.unit), 'pack_qty', coalesce(bl.pack_qty, l.pack_qty),
    'unit_price_sen', bl.unit_price_sen, 'offered_qty', bl.offered_qty, 'alt_description', bl.alt_description,
    'line_total_sen', bl.line_total_sen, 'price_per_base_millisen', bl.price_per_base_millisen) order by l.line_no), '[]'::jsonb)
  from public.rfq_bid_lines bl
  join public.rfq_lines l on l.id = bl.rfq_line_id
  where bl.bid_id = p_bid_id;
$$;

create or replace function public._rfq_bid_json(b public.rfq_bids, p_with_lines boolean default true)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', b.id, 'rfq_id', b.rfq_id, 'wholesaler_id', b.wholesaler_id, 'revision', b.revision, 'round', b.round,
    'status', b.status, 'goods_total_sen', b.goods_total_sen, 'shipping_fee_sen', b.shipping_fee_sen,
    'total_sen', b.total_sen, 'lead_time_days', b.lead_time_days, 'valid_until', b.valid_until,
    'credit_days', b.credit_days, 'note', b.note, 'source', b.source, 'document_id', b.document_id,
    'submitted_at', b.submitted_at, 'created_at', b.created_at)
    || case when p_with_lines then jsonb_build_object('lines', public._rfq_bid_lines_json(b.id)) else '{}'::jsonb end;
$$;

create or replace function public._rfq_counter_json(c public.rfq_counters)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', c.id, 'rfq_id', c.rfq_id, 'wholesaler_id', c.wholesaler_id, 'bid_id', c.bid_id,
    'counter_round', c.counter_round, 'message', c.message,
    'status', case when c.status = 'open' and c.expires_at <= now() then 'expired' else c.status::text end,
    'expires_at', c.expires_at, 'responded_at', c.responded_at, 'response_note', c.response_note,
    'created_at', c.created_at,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'rfq_line_id', l.id, 'line_no', l.line_no, 'description', l.description,
        'unit_price_sen', (x ->> 'unit_price_sen')::int,
        'bid_unit_price_sen', bl.unit_price_sen, 'offered_qty', bl.offered_qty) order by l.line_no)
      from jsonb_array_elements(c.lines) x
      join public.rfq_lines l on l.id = (x ->> 'rfq_line_id')::uuid
      left join public.rfq_bid_lines bl on bl.bid_id = c.bid_id and bl.rfq_line_id = l.id), '[]'::jsonb),
    'new_total_sen', (
      select b.shipping_fee_sen + coalesce(sum(
        coalesce((select (x ->> 'unit_price_sen')::bigint from jsonb_array_elements(c.lines) x
                  where (x ->> 'rfq_line_id')::uuid = bl.rfq_line_id), bl.unit_price_sen) * bl.offered_qty), 0)
      from public.rfq_bids b
      left join public.rfq_bid_lines bl on bl.bid_id = b.id and bl.can_supply
      where b.id = c.bid_id group by b.id));
$$;

-- 列表的一行（公司这边）
create or replace function public._rfq_row_json(r public.rfqs)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', r.id, 'rfq_no', r.rfq_no, 'company_id', r.company_id, 'title', r.title, 'kind', r.kind,
    'status', public._rfq_status_now(r), 'round', r.round,
    'shop_id', r.shop_id, 'shop_name', (select s.name from public.shops s where s.id = r.shop_id),
    'requisition_id', r.requisition_id,
    'pr_no', (select q.pr_no from public.requisitions q where q.id = r.requisition_id),
    'needed_by', r.needed_by, 'quote_deadline', r.quote_deadline,
    'auction_starts_at', r.auction_starts_at, 'auction_ends_at', r.auction_ends_at,
    'ends_at', public._rfq_ends_at(r),
    'line_count', (select count(*) from public.rfq_lines l where l.rfq_id = r.id),
    'invite_count', (select count(*) from public.rfq_invites i where i.rfq_id = r.id),
    'bid_count', (select count(*) from public.rfq_bids b
                  where b.rfq_id = r.id and b.status in ('submitted', 'awarded', 'not_awarded')),
    'pending_award', public._rfq_pending_award(r.id),
    'published_at', r.published_at, 'closed_at', r.closed_at, 'awarded_at', r.awarded_at,
    'created_at', r.created_at, 'cursor', public._doc_cursor(r.created_at, r.id));
$$;

-- =============================================================================
-- C. 公司这边
-- =============================================================================

-- 检查并写进表头的栏位、整份取代行（create_rfq / update_rfq 共用；只有草稿能改）
create or replace function public._rfq_apply(p_rfq_id uuid, p_fields jsonb, p_lines jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  f jsonb := coalesce(p_fields, '{}'::jsonb);
  k text;
  x jsonb;
  v_n int := 0;
begin
  select * into r from public.rfqs where id = p_rfq_id for update;
  if jsonb_typeof(f) <> 'object' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'fields';
  end if;
  for k in select jsonb_object_keys(f) loop
    if k not in ('title', 'kind', 'shop_id', 'needed_by', 'quote_deadline', 'auction_starts_at', 'auction_ends_at',
                 'auction_rule', 'min_decrement_bp', 'extend_minutes', 'max_extensions', 'show_rank', 'show_best_price',
                 'max_counter_rounds', 'credit_days_wanted', 'notes') then
      raise exception 'INVALID_FIELD' using errcode = 'P0001', detail = k;
    end if;
  end loop;
  if f ? 'shop_id' and not exists (select 1 from public.shops s
                                    where s.id = public._uuid_or_null(f ->> 'shop_id') and s.company_id = r.company_id
                                      and s.is_active) then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'shop_id';
  end if;
  if f ? 'kind' and (f ->> 'kind') is distinct from r.kind::text
     and (f ->> 'kind') = 'reverse_auction' then
    perform public._require_company_feature(r.company_id, 'reverse_auction');
  end if;
  begin
    update public.rfqs set
      title = case when f ? 'title' then trim(f ->> 'title') else title end,
      kind = case when f ? 'kind' then (f ->> 'kind')::public.rfq_kind else kind end,
      shop_id = case when f ? 'shop_id' then (f ->> 'shop_id')::uuid else shop_id end,
      needed_by = case when f ? 'needed_by' then (f ->> 'needed_by')::date else needed_by end,
      quote_deadline = case when f ? 'quote_deadline' then (f ->> 'quote_deadline')::timestamptz else quote_deadline end,
      auction_starts_at = case when f ? 'auction_starts_at' then (f ->> 'auction_starts_at')::timestamptz else auction_starts_at end,
      auction_ends_at = case when f ? 'auction_ends_at' then (f ->> 'auction_ends_at')::timestamptz else auction_ends_at end,
      auction_rule = case when f ? 'auction_rule' then f ->> 'auction_rule' else auction_rule end,
      min_decrement_bp = case when f ? 'min_decrement_bp' then (f ->> 'min_decrement_bp')::int else min_decrement_bp end,
      extend_minutes = case when f ? 'extend_minutes' then (f ->> 'extend_minutes')::int else extend_minutes end,
      max_extensions = case when f ? 'max_extensions' then (f ->> 'max_extensions')::int else max_extensions end,
      show_rank = case when f ? 'show_rank' then (f ->> 'show_rank')::boolean else show_rank end,
      show_best_price = case when f ? 'show_best_price' then (f ->> 'show_best_price')::boolean else show_best_price end,
      max_counter_rounds = case when f ? 'max_counter_rounds' then (f ->> 'max_counter_rounds')::int else max_counter_rounds end,
      credit_days_wanted = case when f ? 'credit_days_wanted' then (f ->> 'credit_days_wanted')::int else credit_days_wanted end,
      notes = case when f ? 'notes' then nullif(trim(f ->> 'notes'), '') else notes end
    where id = r.id;
  exception
    when check_violation or not_null_violation or invalid_text_representation or datetime_field_overflow
         or invalid_datetime_format or numeric_value_out_of_range then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'fields';
  end;

  if p_lines is null then
    return;
  end if;
  if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) > 100 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  delete from public.rfq_lines where rfq_id = r.id;
  for x in select * from jsonb_array_elements(p_lines) loop
    v_n := v_n + 1;
    begin
      insert into public.rfq_lines (
        rfq_id, line_no, catalog_item_id, requisition_line_id, description, spec, unit, pack_qty, qty, target_unit_price_sen)
      values (
        r.id, v_n,
        (select ci.id from public.catalog_items ci where ci.id = public._uuid_or_null(x ->> 'catalog_item_id')),
        (select rl.id from public.requisition_lines rl
         where rl.id = public._uuid_or_null(x ->> 'requisition_line_id') and rl.requisition_id = r.requisition_id),
        trim(x ->> 'description'), nullif(trim(x ->> 'spec'), ''),
        coalesce(nullif(x ->> 'unit', ''), 'piece')::public.sell_unit,
        nullif(x ->> 'pack_qty', '')::int, (x ->> 'qty')::int, nullif(x ->> 'target_unit_price_sen', '')::int);
    exception
      when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'line ' || v_n;
    end;
  end loop;
end;
$$;

-- 建询价草稿。admin；要 rfq 功能（竞价要 reverse_auction）。
-- p_lines = [{description, spec?, unit?, pack_qty?, qty, target_unit_price_sen?, catalog_item_id?}]
-- p_settings = {needed_by, quote_deadline, auction_starts_at, auction_ends_at, auction_rule, min_decrement_bp, extend_minutes,
--               max_extensions, show_rank, show_best_price, max_counter_rounds, credit_days_wanted, notes}
create or replace function public.create_rfq(
  p_company_id uuid,
  p_shop_id uuid,
  p_kind public.rfq_kind,
  p_title text,
  p_lines jsonb default '[]',
  p_settings jsonb default '{}'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  perform public._require_company_role(p_company_id, '{admin}');
  perform public._require_company_active(p_company_id);
  perform public._require_company_feature(p_company_id, 'rfq');
  if p_kind = 'reverse_auction' then
    perform public._require_company_feature(p_company_id, 'reverse_auction');
  end if;
  if p_kind is null or nullif(trim(p_title), '') is null or length(p_title) > 120 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'title';
  end if;
  if not exists (select 1 from public.shops s where s.id = p_shop_id and s.company_id = p_company_id and s.is_active) then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'shop_id';
  end if;
  if coalesce(p_settings, '{}'::jsonb) ?| array['title', 'kind', 'shop_id'] then
    raise exception 'INVALID_FIELD' using errcode = 'P0001', detail = 'settings';
  end if;
  insert into public.rfqs (rfq_no, company_id, shop_id, title, kind, created_by)
  values (public._next_doc_no('RFQ'), p_company_id, p_shop_id, trim(p_title), p_kind, auth.uid())
  returning id into v_id;
  perform public._rfq_apply(v_id, p_settings, coalesce(p_lines, '[]'::jsonb));
  perform public._rfq_event(v_id, 'created');
  perform public._company_audit('create_rfq', 'rfqs', v_id::text, p_company_id);
  return v_id;
end;
$$;

-- 公司 admin 才能改询价；回传锁住的那一行（时间到了的状态先写进去）
create or replace function public._require_rfq_admin(p_rfq_id uuid)
returns public.rfqs
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  r := public._rfq_sync(p_rfq_id);
  perform public._require_company_role(r.company_id, '{admin}');
  perform public._require_company_active(r.company_id);
  select * into r from public.rfqs where id = p_rfq_id for update;
  return r;
end;
$$;

create or replace function public.update_rfq(p_rfq_id uuid, p_fields jsonb, p_lines jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status <> 'draft' then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  perform public._rfq_apply(r.id, p_fields, p_lines);
  perform public._company_audit('update_rfq', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 从申请单建询价：把还在找货（sourcing）、没有在别张还没结束的询价里的 free_text 行变成询价行
create or replace function public.create_rfq_from_requisition(p_requisition_id uuid, p_kind public.rfq_kind default 'quotation')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  q public.requisitions%rowtype;
  v_id uuid;
  v_lines int;
begin
  select * into q from public.requisitions where id = p_requisition_id for update;
  if not found then
    raise exception 'REQUISITION_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(q.company_id, '{admin}');
  perform public._require_company_active(q.company_id);
  perform public._require_company_feature(q.company_id, 'rfq');
  if coalesce(p_kind, 'quotation') = 'reverse_auction' then
    perform public._require_company_feature(q.company_id, 'reverse_auction');
  end if;
  if q.status not in ('approved', 'partially_ordered') then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = q.status::text;
  end if;
  insert into public.rfqs (rfq_no, company_id, shop_id, requisition_id, title, kind, needed_by, created_by)
  values (public._next_doc_no('RFQ'), q.company_id, q.shop_id, q.id,
          left(coalesce(nullif(trim(q.title), ''), q.pr_no), 120), coalesce(p_kind, 'quotation'), q.needed_by, auth.uid())
  returning id into v_id;
  insert into public.rfq_lines (rfq_id, line_no, catalog_item_id, requisition_line_id, description, spec, unit, pack_qty, qty,
                                target_unit_price_sen)
  select v_id, row_number() over (order by l.line_no), l.catalog_item_id, l.id, l.description, l.note, l.unit, l.pack_qty, l.qty,
         nullif(l.unit_price_sen, 0)
  from public.requisition_lines l
  where l.requisition_id = q.id and l.kind = 'free_text' and l.status = 'sourcing'
    and not exists (select 1 from public.rfq_lines x join public.rfqs r2 on r2.id = x.rfq_id
                    where x.requisition_line_id = l.id and r2.status not in ('cancelled', 'awarded'));
  get diagnostics v_lines = row_count;
  if v_lines = 0 then
    raise exception 'INVALID_REQUISITION_STATE' using errcode = 'P0001', detail = 'no_sourcing_lines';
  end if;
  perform public._rfq_event(v_id, 'created', null, jsonb_build_object('pr_no', q.pr_no));
  perform public._requisition_event(q.id, 'rfq_created', q.status, q.status,
    (select r.rfq_no from public.rfqs r where r.id = v_id));
  perform public._company_audit('create_rfq', 'rfqs', v_id::text, q.company_id);
  return v_id;
end;
$$;

-- 建议邀请谁：active、同一个地区的批发商；送这个分店那一区的排前面，再看有卖几行（同标准商品，或同分类）、评分
create or replace function public.suggest_rfq_suppliers(p_rfq_id uuid, p_limit int default 20)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_zone uuid;
  v_region uuid;
begin
  select * into r from public.rfqs where id = p_rfq_id;
  if not found then
    raise exception 'RFQ_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(r.company_id, '{admin}');
  select s.zone_id, z.region_id into v_zone, v_region
  from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id;
  return coalesce((
    select jsonb_agg(x.j order by x.delivers desc, x.matched desc, x.rating_avg desc, x.name)
    from (
      select w.name, w.rating_avg, d.delivers, m.matched,
             jsonb_build_object(
               'wholesaler_id', w.id, 'name', w.name, 'rating_avg', w.rating_avg, 'rating_count', w.rating_count,
               'delivers', d.delivers, 'matched_lines', m.matched,
               'invited', exists (select 1 from public.rfq_invites i where i.rfq_id = r.id and i.wholesaler_id = w.id),
               'bought_before', exists (select 1 from public.purchase_orders po
                                        where po.company_id = r.company_id and po.wholesaler_id = w.id)) as j
      from public.wholesalers w
      cross join lateral (
        select exists (select 1 from public.wholesaler_delivery_zones dz
                       where dz.wholesaler_id = w.id and dz.zone_id = v_zone) as delivers) d
      cross join lateral (
        select count(*)::int as matched
        from public.rfq_lines l
        where l.rfq_id = r.id and l.catalog_item_id is not null and exists (
          select 1 from public.products p
          left join public.catalog_items pc on pc.id = p.catalog_item_id
          join public.catalog_items lc on lc.id = l.catalog_item_id
          where p.wholesaler_id = w.id and p.status = 'active'
            and (p.catalog_item_id = l.catalog_item_id
                 or coalesce(p.category_id, pc.category_id) = lc.category_id))) m
      where w.status = 'active' and w.region_id = v_region
      order by d.delivers desc, m.matched desc, w.rating_avg desc, w.name
      limit greatest(least(coalesce(p_limit, 20), 100), 1)
    ) x), '[]'::jsonb);
end;
$$;

-- 通知一家被邀请的批发商（没装 App 的走 WhatsApp 模板 rfq_invite_v1）
create or replace function public._rfq_notify_invite(p_rfq_id uuid, p_wholesaler_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  select * into r from public.rfqs where id = p_rfq_id;
  update public.rfq_invites set notified_at = now() where rfq_id = r.id and wholesaler_id = p_wholesaler_id;
  perform public._notify_wholesaler(p_wholesaler_id, r.company_id, 'rfq_invite', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind,
    'line_count', (select count(*) from public.rfq_lines l where l.rfq_id = r.id),
    'items', (select string_agg(x.d, ', ') from (
                select left(l.description, 40) || ' x' || l.qty as d from public.rfq_lines l
                where l.rfq_id = r.id order by l.line_no limit 3) x),
    'deadline', coalesce(r.quote_deadline, r.auction_starts_at),
    'auction_ends_at', r.auction_ends_at,
    'site_area', (select z.name from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id)));
end;
$$;

-- 邀请：草稿时整份取代；发出后只能加（新加的马上通知）。只能邀请 active 的批发商，最多 30 家
create or replace function public.set_rfq_invites(p_rfq_id uuid, p_wholesaler_ids uuid[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_ids uuid[] := array(select distinct x from unnest(coalesce(p_wholesaler_ids, '{}')) x where x is not null);
  w uuid;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status not in ('draft', 'scheduled', 'open') then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if exists (select 1 from unnest(v_ids) x
             where not exists (select 1 from public.wholesalers w2 where w2.id = x and w2.status = 'active')) then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'wholesaler';
  end if;
  if r.status = 'draft' then
    delete from public.rfq_invites i where i.rfq_id = r.id and not i.wholesaler_id = any (v_ids);
  end if;
  insert into public.rfq_invites (rfq_id, wholesaler_id)
  select r.id, x from unnest(v_ids) x
  on conflict do nothing;
  if (select count(*) from public.rfq_invites i where i.rfq_id = r.id) > 30 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'too_many_invites';
  end if;
  if r.status <> 'draft' then
    for w in select i.wholesaler_id from public.rfq_invites i where i.rfq_id = r.id and i.notified_at is null loop
      perform public._rfq_notify_invite(r.id, w);
      perform public._rfq_event(r.id, 'invited', w);
    end loop;
  end if;
  perform public._company_audit('set_rfq_invites', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 发出：至少 1 行、至少 1 家（竞价 2 家）；截止 / 开始时间在将来；竞价 15 分钟到 7 天。通知被邀请的
create or replace function public.publish_rfq(p_rfq_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_invites int;
  w uuid;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status <> 'draft' then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  perform public._require_company_feature(r.company_id, 'rfq');
  if not exists (select 1 from public.rfq_lines l where l.rfq_id = r.id) then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  select count(*) into v_invites from public.rfq_invites i where i.rfq_id = r.id;
  if v_invites = 0 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'invites';
  end if;
  if r.kind = 'reverse_auction' then
    perform public._require_company_feature(r.company_id, 'reverse_auction');
    if v_invites < 2 then
      raise exception 'AUCTION_NEEDS_TWO' using errcode = 'P0001';
    end if;
    if r.auction_starts_at is null or r.auction_ends_at is null or r.auction_starts_at <= now()
       or r.auction_ends_at - r.auction_starts_at < interval '15 minutes'
       or r.auction_ends_at - r.auction_starts_at > interval '7 days' then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'auction_window';
    end if;
    update public.rfqs set status = 'scheduled', published_at = now(), quote_deadline = null, extensions_used = 0
    where id = r.id;
  else
    if r.quote_deadline is null or r.quote_deadline <= now() or r.quote_deadline > now() + interval '90 days' then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'quote_deadline';
    end if;
    update public.rfqs set status = 'open', published_at = now(), auction_starts_at = null, auction_ends_at = null
    where id = r.id;
  end if;
  perform public._rfq_event(r.id, 'published', null, jsonb_build_object('invites', v_invites));
  perform public._rfq_live_refresh(r.id);
  for w in select i.wholesaler_id from public.rfq_invites i where i.rfq_id = r.id loop
    perform public._rfq_notify_invite(r.id, w);
  end loop;
  perform public._company_audit('publish_rfq', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 手动截止（开着的才可以）
create or replace function public.close_rfq(p_rfq_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status <> 'open' then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  perform public._rfq_close(r.id, 'manual');
  perform public._company_audit('close_rfq', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 重开一轮（quotation / sealed；closed、没有等审批的中标；最多 3 轮）
create or replace function public.reopen_rfq(p_rfq_id uuid, p_deadline timestamptz)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  w uuid;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status <> 'closed' or r.kind = 'reverse_auction' or public._rfq_pending_award(r.id) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001',
      detail = case when r.kind = 'reverse_auction' then 'auction' else r.status::text end;
  end if;
  if r.round >= 3 then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = 'max_rounds';
  end if;
  if p_deadline is null or p_deadline <= now() or p_deadline > now() + interval '90 days' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'quote_deadline';
  end if;
  update public.rfqs set status = 'open', round = round + 1, quote_deadline = p_deadline, closed_at = null where id = r.id;
  perform public._rfq_event(r.id, 'reopened', null, jsonb_build_object('round', r.round + 1, 'deadline', p_deadline));
  perform public._rfq_live_refresh(r.id);
  for w in select i.wholesaler_id from public.rfq_invites i where i.rfq_id = r.id and i.status <> 'declined' loop
    perform public._rfq_notify_invite(r.id, w);
  end loop;
  perform public._company_audit('reopen_rfq', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 取消（要写原因）：还没中标、没有等审批的中标。报过价的批发商会收到结果通知
create or replace function public.cancel_rfq(p_rfq_id uuid, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  b record;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.status in ('awarded', 'cancelled') or public._rfq_pending_award(r.id) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.rfqs set status = 'cancelled', cancel_reason = trim(p_reason), closed_at = coalesce(closed_at, now())
  where id = r.id;
  update public.rfq_counters set status = 'expired' where rfq_id = r.id and status = 'open';
  delete from public.rfq_bids where rfq_id = r.id and status = 'draft';
  for b in select x.wholesaler_id from public.rfq_bids x where x.rfq_id = r.id and x.status = 'submitted' loop
    perform public._notify_wholesaler(b.wholesaler_id, r.company_id, 'rfq_result',
      jsonb_build_object('rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'result', 'cancelled'));
  end loop;
  update public.rfq_bids set status = 'not_awarded' where rfq_id = r.id and status = 'submitted';
  perform public._rfq_event(r.id, 'cancelled', null, jsonb_build_object('reason', trim(p_reason)));
  perform public._rfq_live_refresh(r.id);
  perform public._company_audit('cancel_rfq', 'rfqs', r.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 一张询价的全部（公司这边）。
--   full（admin / finance / 客服）：表头、行（含 target）、邀请和每家现在的报价、还价、竞价出价记录、中标、时间线、能做什么
--   basic（从自己申请单来的 requester、能管那个分店的成员）：进度和结果，不含价钱、target
--   sealed 还没截止：报价只给「报了没有」，没有任何金额（prices_visible = false）
create or replace function public.get_rfq(p_rfq_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_access text;
  v_full boolean;
  v_prices boolean;
  v_admin boolean;
  v_pending boolean;
begin
  r := public._rfq_sync(p_rfq_id);
  v_access := public._rfq_access(r);
  if v_access is null then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  v_full := v_access = 'full';
  v_prices := v_full and public._rfq_prices_visible(r);
  v_admin := public.is_admin() or public.has_company_role(r.company_id, '{admin}');
  v_pending := public._rfq_pending_award(r.id);

  return public._rfq_row_json(r) || jsonb_build_object(
    'access', v_access,
    'prices_visible', v_prices,
    'server_now', now(),
    'notes', r.notes,
    'site_area', (select z.name from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id),
    'created_by_name', public._person_name(r.created_by),
    'auction_rule', r.auction_rule, 'min_decrement_bp', r.min_decrement_bp, 'extend_minutes', r.extend_minutes,
    'max_extensions', r.max_extensions, 'extensions_used', r.extensions_used,
    'show_rank', r.show_rank, 'show_best_price', r.show_best_price,
    'max_counter_rounds', r.max_counter_rounds, 'credit_days_wanted', r.credit_days_wanted,
    'cancel_reason', r.cancel_reason,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', l.id, 'line_no', l.line_no, 'catalog_item_id', l.catalog_item_id,
        'requisition_line_id', l.requisition_line_id, 'description', l.description, 'spec', l.spec,
        'unit', l.unit, 'pack_qty', l.pack_qty, 'qty', l.qty,
        'target_unit_price_sen', case when v_full then l.target_unit_price_sen end,
        'awarded_wholesaler_name', (
          select w.name from public.rfq_award_lines al
          join public.rfq_awards a on a.id = al.award_id and a.status <> 'rejected'
          join public.wholesalers w on w.id = a.wholesaler_id
          where al.rfq_line_id = l.id and al.is_active)) order by l.line_no)
      from public.rfq_lines l where l.rfq_id = r.id), '[]'::jsonb),
    'invites', coalesce((
      select jsonb_agg(jsonb_build_object(
        'wholesaler_id', i.wholesaler_id, 'wholesaler_name', w.name, 'status', i.status,
        'invited_at', i.invited_at, 'viewed_at', i.viewed_at, 'declined_reason', i.declined_reason,
        'rating_avg', w.rating_avg, 'rating_count', w.rating_count,
        'has_bid', b.id is not null,
        'bid', case when v_prices and b.id is not null
                    then public._rfq_bid_json(b, false) || jsonb_build_object('rank', public._rfq_rank(r.id, i.wholesaler_id)) end,
        'counters', case when v_prices then coalesce((
          select jsonb_agg(public._rfq_counter_json(c) order by c.counter_round)
          from public.rfq_counters c where c.rfq_id = r.id and c.wholesaler_id = i.wholesaler_id), '[]'::jsonb)
          else '[]'::jsonb end
      ) order by w.name)
      from public.rfq_invites i
      join public.wholesalers w on w.id = i.wholesaler_id
      left join public.rfq_bids b on b.rfq_id = i.rfq_id and b.wholesaler_id = i.wholesaler_id
                                 and b.status in ('submitted', 'awarded', 'not_awarded')
                                 and not exists (select 1 from public.rfq_bids n
                                                 where n.rfq_id = b.rfq_id and n.wholesaler_id = b.wholesaler_id
                                                   and n.status in ('submitted', 'awarded', 'not_awarded')
                                                   and n.revision > b.revision)
      where i.rfq_id = r.id), '[]'::jsonb),
    -- 竞价看板：每一次出价（新到旧，最多 200 条）
    'bid_history', case when v_prices and r.kind = 'reverse_auction' then coalesce((
      select jsonb_agg(x.j order by x.submitted_at desc, x.id desc)
      from (
        select b.submitted_at, b.id, jsonb_build_object(
          'bid_id', b.id, 'wholesaler_id', b.wholesaler_id, 'wholesaler_name', w.name, 'revision', b.revision,
          'total_sen', b.total_sen, 'submitted_at', b.submitted_at, 'status', b.status) as j
        from public.rfq_bids b join public.wholesalers w on w.id = b.wholesaler_id
        where b.rfq_id = r.id and b.status <> 'draft' and b.submitted_at is not null
        order by b.submitted_at desc, b.id desc limit 200) x), '[]'::jsonb) else '[]'::jsonb end,
    'award', (
      select jsonb_build_object(
        'requisition_id', q.id, 'pr_no', q.pr_no, 'requisition_status', q.status,
        'status', a.status, 'total_sen', q.total_sen, 'created_at', a.created_at,
        'suppliers', (
          select jsonb_agg(jsonb_build_object(
            'wholesaler_id', a2.wholesaler_id, 'wholesaler_name', w.name, 'status', a2.status,
            'purchase_order_id', a2.purchase_order_id,
            'po_no', (select po.po_no from public.purchase_orders po where po.id = a2.purchase_order_id),
            'line_count', (select count(*) from public.rfq_award_lines al where al.award_id = a2.id)) order by w.name)
          from public.rfq_awards a2 join public.wholesalers w on w.id = a2.wholesaler_id
          where a2.requisition_id = q.id))
      from public.rfq_awards a join public.requisitions q on q.id = a.requisition_id
      where a.rfq_id = r.id
      order by (a.status = 'rejected'), a.created_at desc limit 1),
    'events', case when v_full then coalesce((
      select jsonb_agg(jsonb_build_object(
        'action', e.action, 'actor_name', public._person_name(e.actor_id),
        'wholesaler_name', (select w.name from public.wholesalers w where w.id = e.wholesaler_id),
        -- sealed 截止前时间线也不给金额
        'data', case when v_prices then e.data else e.data - 'total_sen' - 'new_total_sen' end,
        'created_at', e.created_at) order by e.created_at, e.id)
      from public.rfq_events e where e.rfq_id = r.id), '[]'::jsonb) else '[]'::jsonb end,
    'live', (select jsonb_build_object('status', s.status, 'ends_at', s.ends_at, 'bid_count', s.bid_count,
                                       'best_total_sen', case when v_prices then
                                         (select min(b.total_sen) from public.rfq_bids b
                                          where b.rfq_id = r.id and b.status = 'submitted') end)
             from public.rfq_live_status s where s.rfq_id = r.id),
    'actions', jsonb_build_object(
      'can_edit', v_admin and r.status = 'draft',
      'can_publish', v_admin and r.status = 'draft',
      'can_invite', v_admin and r.status in ('draft', 'scheduled', 'open'),
      'can_close', v_admin and r.status = 'open',
      'can_reopen', v_admin and r.status = 'closed' and r.kind <> 'reverse_auction' and r.round < 3 and not v_pending,
      'can_cancel', v_admin and r.status not in ('awarded', 'cancelled') and not v_pending,
      'can_counter', v_admin and v_prices and r.kind <> 'reverse_auction' and r.status in ('open', 'closed') and not v_pending,
      'can_award', v_admin and not v_pending
                   and (r.status = 'closed' or (r.status = 'open' and r.kind = 'quotation'))
                   and exists (select 1 from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted'),
      'can_compare', v_prices));
end;
$$;

-- 比较表（admin / finance）。sealed 还没截止 → INVALID_RFQ_STATE（detail sealed）。
-- {rfq, suppliers: [...每家现在的报价], lines: [{…, cells: [每家这一行]}], best_single, best_split}
-- 有结果之后（awarded / cancelled）没中的那几家照样列出来，方便回头看
create or replace function public.get_rfq_comparison(p_rfq_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_region uuid;
  v_line_count int;
  v_best_single jsonb;
  v_best_split jsonb;
begin
  r := public._rfq_sync(p_rfq_id);
  if not (public.is_admin() or public.has_company_role(r.company_id, '{admin,finance}')) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if r.status = 'draft' then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if not public._rfq_prices_visible(r) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = 'sealed';
  end if;
  select z.region_id into v_region from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id;
  select count(*) into v_line_count from public.rfq_lines l where l.rfq_id = r.id;

  -- 一家全包最便宜的
  select jsonb_build_object('wholesaler_id', b.wholesaler_id, 'bid_id', b.id, 'total_sen', b.total_sen) into v_best_single
  from public.rfq_bids b
  where b.rfq_id = r.id and b.status in ('submitted', 'awarded', 'not_awarded')
    and (select count(*) from public.rfq_bid_lines bl where bl.bid_id = b.id and bl.can_supply) = v_line_count
  order by b.total_sen, b.submitted_at, b.id limit 1;

  -- 每行选最便宜的那一家（货价照每行最低，运费 = 用到的每一家各算一次）
  with pick as (
    select distinct on (l.id) l.id as rfq_line_id, l.line_no, b.wholesaler_id, b.id as bid_id, bl.line_total_sen, b.shipping_fee_sen
    from public.rfq_lines l
    join public.rfq_bid_lines bl on bl.rfq_line_id = l.id and bl.can_supply
    join public.rfq_bids b on b.id = bl.bid_id and b.status in ('submitted', 'awarded', 'not_awarded')
    where l.rfq_id = r.id
    order by l.id, bl.price_per_base_millisen, bl.line_total_sen, b.submitted_at, b.id
  )
  select jsonb_build_object(
    'goods_total_sen', coalesce(sum(p.line_total_sen), 0),
    'shipping_total_sen', coalesce((select sum(s.shipping_fee_sen) from (select distinct wholesaler_id, shipping_fee_sen from pick) s), 0),
    'total_sen', coalesce(sum(p.line_total_sen), 0)
                 + coalesce((select sum(s.shipping_fee_sen) from (select distinct wholesaler_id, shipping_fee_sen from pick) s), 0),
    'covers_all', count(*) = v_line_count,
    'lines', coalesce(jsonb_agg(jsonb_build_object('rfq_line_id', p.rfq_line_id, 'wholesaler_id', p.wholesaler_id, 'bid_id', p.bid_id)
                                order by p.line_no), '[]'::jsonb))
  into v_best_split from pick p;

  return jsonb_build_object(
    'rfq', public._rfq_row_json(r) || jsonb_build_object('max_counter_rounds', r.max_counter_rounds),
    'suppliers', coalesce((
      select jsonb_agg(public._rfq_bid_json(b, false) || jsonb_build_object(
        'wholesaler_name', w.name, 'rating_avg', w.rating_avg, 'rating_count', w.rating_count,
        'rank', public._rfq_rank(r.id, b.wholesaler_id),
        'covers_all', (select count(*) from public.rfq_bid_lines bl where bl.bid_id = b.id and bl.can_supply) = v_line_count,
        'counters_used', (select count(*) from public.rfq_counters c where c.rfq_id = r.id and c.wholesaler_id = b.wholesaler_id),
        'open_counter', (select public._rfq_counter_json(c) from public.rfq_counters c
                         where c.rfq_id = r.id and c.wholesaler_id = b.wholesaler_id and c.status = 'open'
                           and c.expires_at > now()
                         order by c.counter_round desc limit 1)
      ) order by b.total_sen, b.submitted_at, b.id)
      from public.rfq_bids b join public.wholesalers w on w.id = b.wholesaler_id
      where b.rfq_id = r.id and b.status in ('submitted', 'awarded', 'not_awarded')), '[]'::jsonb),
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'rfq_line_id', l.id, 'line_no', l.line_no, 'description', l.description, 'spec', l.spec, 'unit', l.unit,
        'pack_qty', l.pack_qty, 'qty', l.qty, 'target_unit_price_sen', l.target_unit_price_sen,
        'benchmark', case when l.catalog_item_id is not null then public._benchmark_for(l.catalog_item_id, v_region) end,
        'cells', coalesce((
          select jsonb_agg(jsonb_build_object(
            'wholesaler_id', b.wholesaler_id, 'bid_id', b.id, 'bid_line_id', bl.id, 'can_supply', bl.can_supply,
            'unit', coalesce(bl.unit, l.unit), 'pack_qty', coalesce(bl.pack_qty, l.pack_qty),
            'unit_price_sen', bl.unit_price_sen, 'offered_qty', bl.offered_qty,
            'line_total_sen', bl.line_total_sen, 'price_per_base_millisen', bl.price_per_base_millisen,
            'alt_description', bl.alt_description,
            'is_lowest', bl.can_supply and bl.id = (
              select bl2.id from public.rfq_bid_lines bl2
              join public.rfq_bids b2 on b2.id = bl2.bid_id and b2.status in ('submitted', 'awarded', 'not_awarded')
              where bl2.rfq_line_id = l.id and bl2.can_supply
              order by bl2.price_per_base_millisen, bl2.line_total_sen, b2.submitted_at, b2.id limit 1))
            order by b.total_sen, b.submitted_at, b.id)
          from public.rfq_bids b
          join public.rfq_bid_lines bl on bl.bid_id = b.id and bl.rfq_line_id = l.id
          where b.rfq_id = r.id and b.status in ('submitted', 'awarded', 'not_awarded')), '[]'::jsonb)) order by l.line_no)
      from public.rfq_lines l where l.rfq_id = r.id), '[]'::jsonb),
    'best_single', v_best_single,
    'best_split', v_best_split);
end;
$$;

-- 列表（新到旧，游标分页）。admin / finance 看全部；其他成员看自己能管的分店的、从自己申请单来的；草稿只有 admin / finance 看
create or replace function public.list_rfqs(
  p_company_id uuid,
  p_statuses public.rfq_status[] default null,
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
  v_full boolean := public.is_admin() or public.has_company_role(p_company_id, '{admin,finance}');
  v_ts timestamptz;
  v_id uuid;
begin
  if not (v_full or cardinality(public.company_roles(p_company_id)) > 0) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  perform public._doc_cursor_check(p_after);
  if nullif(p_after, '') is not null then
    v_ts := split_part(p_after, '|', 1)::timestamptz;
    v_id := split_part(p_after, '|', 2)::uuid;
  end if;
  return coalesce((
    select jsonb_agg(public._rfq_row_json(x) order by x.created_at desc, x.id desc)
    from (
      select r.* from public.rfqs r
      where r.company_id = p_company_id
        and (v_full or (r.status <> 'draft' and (
               public.can_access_site(r.shop_id)
               or exists (select 1 from public.requisitions q where q.id = r.requisition_id and q.requested_by = auth.uid()))))
        and (p_statuses is null or public._rfq_status_now(r) = any (p_statuses))
        and (v_ts is null or (r.created_at, r.id) < (v_ts, v_id))
      order by r.created_at desc, r.id desc
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x), '[]'::jsonb);
end;
$$;

-- =============================================================================
-- D. 批发商这边
-- =============================================================================

-- 是这家批发商的人（或客服），而且这家被邀请了（草稿的询价当成不存在）。回传最新的询价那一行
create or replace function public._require_rfq_invite(p_rfq_id uuid, p_wholesaler_id uuid)
returns public.rfqs
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  perform public._require_wholesaler_member(p_wholesaler_id);
  if not exists (select 1 from public.rfqs x where x.id = p_rfq_id and x.status <> 'draft') then
    raise exception 'RFQ_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.rfq_invites i where i.rfq_id = p_rfq_id and i.wholesaler_id = p_wholesaler_id) then
    raise exception 'NOT_INVITED' using errcode = '42501';
  end if;
  r := public._rfq_sync(p_rfq_id);
  return r;
end;
$$;

-- 这家现在算数的那一版（submitted / awarded / not_awarded 里最新的）
create or replace function public._rfq_current_bid(p_rfq_id uuid, p_wholesaler_id uuid)
returns public.rfq_bids
language sql
stable
security definer
set search_path = ''
as $$
  select b.* from public.rfq_bids b
  where b.rfq_id = p_rfq_id and b.wholesaler_id = p_wholesaler_id and b.status in ('submitted', 'awarded', 'not_awarded')
  order by b.revision desc limit 1;
$$;

-- 批发商的询价列表。p_tab：
--   open      = 等我报价（还没报、没说不报，询价还开着或快开始），加上有等我回的还价
--   submitted = 我报了价、还没有结果
--   closed    = 有结果了（中 / 没中 / 取消）、我说不报、或截止了我没报
create or replace function public.list_seller_rfqs(p_wholesaler_id uuid, p_tab text default 'open')
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._require_wholesaler_member(p_wholesaler_id);
  if p_tab is null or p_tab not in ('open', 'submitted', 'closed') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'tab';
  end if;
  return coalesce((
    select jsonb_agg(x.j order by x.ends_at nulls last, x.rfq_no)
    from (
      select y.ends_at, y.rfq_no, y.j
      from (
        select public._rfq_ends_at(r) as ends_at, r.rfq_no,
               public._rfq_status_now(r) as st, i.status as ist, b.id as bid_id, b.status as bst,
               exists (select 1 from public.rfq_counters c
                       where c.rfq_id = r.id and c.wholesaler_id = i.wholesaler_id and c.status = 'open'
                         and c.expires_at > now()) as has_counter,
               jsonb_build_object(
                 'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind,
                 'status', public._rfq_status_now(r), 'company_name', c.name,
                 'site_area', (select z.name from public.shops s join public.delivery_zones z on z.id = s.zone_id
                               where s.id = r.shop_id),
                 'quote_deadline', r.quote_deadline, 'auction_starts_at', r.auction_starts_at,
                 'auction_ends_at', r.auction_ends_at, 'ends_at', public._rfq_ends_at(r),
                 'line_count', (select count(*) from public.rfq_lines l where l.rfq_id = r.id),
                 'invite_status', i.status, 'my_bid_status', b.status, 'my_total_sen', b.total_sen,
                 'has_draft', exists (select 1 from public.rfq_bids d
                                      where d.rfq_id = r.id and d.wholesaler_id = i.wholesaler_id and d.status = 'draft'),
                 'my_rank', case when r.kind = 'reverse_auction' and r.show_rank and b.status = 'submitted'
                                 then public._rfq_rank(r.id, i.wholesaler_id) end,
                 'open_counter', exists (select 1 from public.rfq_counters c2
                                         where c2.rfq_id = r.id and c2.wholesaler_id = i.wholesaler_id
                                           and c2.status = 'open' and c2.expires_at > now())) as j
        from public.rfq_invites i
        join public.rfqs r on r.id = i.rfq_id and r.status <> 'draft'
        join public.companies c on c.id = r.company_id
        left join lateral public._rfq_current_bid(r.id, i.wholesaler_id) b on b.id is not null
        where i.wholesaler_id = p_wholesaler_id
      ) y
      where case p_tab
        when 'open' then (y.st in ('scheduled', 'open') and y.ist <> 'declined' and (y.bid_id is null or y.has_counter
                            or (y.st = 'open' and (y.j ->> 'kind') = 'reverse_auction')))
                         or (y.st = 'closed' and y.has_counter)
        when 'submitted' then y.bst = 'submitted' and y.st in ('open', 'closed') and not y.has_counter
                              and not (y.st = 'open' and (y.j ->> 'kind') = 'reverse_auction')
        else y.st in ('awarded', 'cancelled') or (y.ist = 'declined')
             or (y.st = 'closed' and y.bid_id is null) or (y.bst = 'not_awarded')
      end
      order by y.ends_at nulls last
      limit 200
    ) x), '[]'::jsonb);
end;
$$;

-- 批发商看一张询价：没有 target 价钱、没有别家的任何资料。第一次看 → invite viewed
create or replace function public.get_seller_rfq(p_rfq_id uuid, p_wholesaler_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  i public.rfq_invites%rowtype;
  b public.rfq_bids%rowtype;
  d public.rfq_bids%rowtype;
  v_live boolean;
  v_counter boolean;
begin
  r := public._require_rfq_invite(p_rfq_id, p_wholesaler_id);
  update public.rfq_invites set status = 'viewed', viewed_at = now()
  where rfq_id = r.id and wholesaler_id = p_wholesaler_id and status = 'invited' and not public.is_admin();
  select * into i from public.rfq_invites where rfq_id = r.id and wholesaler_id = p_wholesaler_id;
  b := public._rfq_current_bid(r.id, p_wholesaler_id);
  select * into d from public.rfq_bids x where x.rfq_id = r.id and x.wholesaler_id = p_wholesaler_id and x.status = 'draft';
  v_live := r.kind = 'reverse_auction' and r.status = 'open';
  v_counter := exists (select 1 from public.rfq_counters c
                       where c.rfq_id = r.id and c.wholesaler_id = p_wholesaler_id and c.status = 'open' and c.expires_at > now());

  return jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind, 'status', r.status, 'round', r.round,
    'company_name', (select c.name from public.companies c where c.id = r.company_id),
    'site_area', (select z.name from public.shops s join public.delivery_zones z on z.id = s.zone_id where s.id = r.shop_id),
    'needed_by', r.needed_by, 'quote_deadline', r.quote_deadline,
    'auction_starts_at', r.auction_starts_at, 'auction_ends_at', r.auction_ends_at, 'ends_at', public._rfq_ends_at(r),
    'notes', r.notes, 'credit_days_wanted', r.credit_days_wanted, 'server_now', now(),
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', l.id, 'line_no', l.line_no, 'description', l.description, 'spec', l.spec, 'unit', l.unit,
        'pack_qty', l.pack_qty, 'qty', l.qty) order by l.line_no)
      from public.rfq_lines l where l.rfq_id = r.id), '[]'::jsonb),
    'invite', jsonb_build_object('status', i.status, 'viewed_at', i.viewed_at, 'declined_reason', i.declined_reason),
    'my_bid', case when b.id is not null then public._rfq_bid_json(b) end,
    'draft', case when d.id is not null then public._rfq_bid_json(d) end,
    'history', coalesce((
      select jsonb_agg(jsonb_build_object('revision', x.revision, 'status', x.status, 'total_sen', x.total_sen,
                                          'submitted_at', x.submitted_at, 'source', x.source) order by x.revision desc)
      from public.rfq_bids x where x.rfq_id = r.id and x.wholesaler_id = p_wholesaler_id and x.status <> 'draft'), '[]'::jsonb),
    'counters', coalesce((
      select jsonb_agg(public._rfq_counter_json(c) order by c.counter_round desc)
      from public.rfq_counters c where c.rfq_id = r.id and c.wholesaler_id = p_wholesaler_id), '[]'::jsonb),
    'auction', case when r.kind = 'reverse_auction' then jsonb_build_object(
      'rule', r.auction_rule, 'min_decrement_bp', r.min_decrement_bp, 'extend_minutes', r.extend_minutes,
      'max_extensions', r.max_extensions, 'extensions_used', r.extensions_used,
      'show_rank', r.show_rank, 'show_best_price', r.show_best_price,
      'my_rank', case when r.show_rank and b.status = 'submitted' then public._rfq_rank(r.id, p_wholesaler_id) end,
      'best_total_sen', case when r.show_best_price then
        (select min(x.total_sen) from public.rfq_bids x where x.rfq_id = r.id and x.status = 'submitted') end,
      'my_total_sen', b.total_sen,
      'max_next_total_sen', case when b.status = 'submitted'
        then floor(b.total_sen::numeric * (10000 - r.min_decrement_bp) / 10000)::int end) end,
    'result', case
      when r.status = 'cancelled' then jsonb_build_object('status', 'cancelled')
      when r.status = 'awarded' and b.id is not null then jsonb_build_object(
        'status', case when b.status = 'awarded' then 'won' else 'lost' end,
        'line_nos', (select coalesce(jsonb_agg(l.line_no order by l.line_no), '[]'::jsonb)
                     from public.rfq_awards a
                     join public.rfq_award_lines al on al.award_id = a.id and al.is_active
                     join public.rfq_lines l on l.id = al.rfq_line_id
                     where a.rfq_id = r.id and a.wholesaler_id = p_wholesaler_id and a.status = 'approved'),
        'po_no', (select po.po_no from public.rfq_awards a join public.purchase_orders po on po.id = a.purchase_order_id
                  where a.rfq_id = r.id and a.wholesaler_id = p_wholesaler_id and a.status = 'approved' limit 1),
        'order_id', (select po.order_id from public.rfq_awards a join public.purchase_orders po on po.id = a.purchase_order_id
                     where a.rfq_id = r.id and a.wholesaler_id = p_wholesaler_id and a.status = 'approved' limit 1)) end,
    'actions', jsonb_build_object(
      'can_quote', r.status = 'open' and r.kind <> 'reverse_auction' and i.status <> 'declined',
      'can_upload', r.status = 'open' and r.kind <> 'reverse_auction' and i.status <> 'declined',
      'can_withdraw', r.status = 'open' and r.kind <> 'reverse_auction' and coalesce(b.status = 'submitted', false),
      'can_decline', r.status in ('scheduled', 'open') and i.status <> 'declined' and b.id is null,
      'can_bid', v_live and i.status <> 'declined',
      'can_respond_counter', v_counter and r.status in ('open', 'closed')));
end;
$$;

-- 重算一版报价的每行每个基本单位价钱、货价、总额
create or replace function public._bid_recalc(p_bid_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_goods bigint;
  v_shipping int;
begin
  update public.rfq_bid_lines bl set
    price_per_base_millisen = case when bl.can_supply and bl.unit_price_sen is not null
      then round(bl.unit_price_sen::numeric * 1000 / coalesce(bl.pack_qty, l.pack_qty, 1))::int end
  from public.rfq_lines l
  where bl.bid_id = p_bid_id and l.id = bl.rfq_line_id;
  select coalesce(sum(bl.line_total_sen::bigint), 0) into v_goods
  from public.rfq_bid_lines bl where bl.bid_id = p_bid_id and bl.can_supply;
  select b.shipping_fee_sen into v_shipping from public.rfq_bids b where b.id = p_bid_id;
  if v_goods + v_shipping > 2000000000 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  update public.rfq_bids set goods_total_sen = v_goods::int, total_sen = (v_goods + v_shipping)::int where id = p_bid_id;
end;
$$;

-- 存报价草稿（内部：不检查身份）。一家一张询价只有一份草稿，整份取代。
-- p_bid = {shipping_fee_sen, lead_time_days, valid_until, credit_days, note,
--          lines: [{rfq_line_id, can_supply, unit_price_sen, offered_qty?, unit?, pack_qty?, alt_description?, product_id?}]}
-- 草稿可以不完整（送出时才检查）
create or replace function public._save_bid_draft(
  p_rfq_id uuid, p_wholesaler_id uuid, p_bid jsonb, p_source text, p_document_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_bid jsonb := coalesce(p_bid, '{}'::jsonb);
  v_id uuid;
  x jsonb;
  l public.rfq_lines%rowtype;
  v_price int;
  v_seen uuid[] := '{}';
begin
  select * into r from public.rfqs where id = p_rfq_id;
  if jsonb_typeof(v_bid) <> 'object' or jsonb_typeof(coalesce(v_bid -> 'lines', '[]'::jsonb)) <> 'array' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'bid';
  end if;
  -- 同一家的两个请求排队（revision 才不会撞）
  perform 1 from public.rfq_invites i where i.rfq_id = p_rfq_id and i.wholesaler_id = p_wholesaler_id for update;
  select b.id into v_id from public.rfq_bids b
  where b.rfq_id = p_rfq_id and b.wholesaler_id = p_wholesaler_id and b.status = 'draft';
  begin
    if v_id is null then
      insert into public.rfq_bids (rfq_id, wholesaler_id, revision, round, status, source, document_id)
      values (p_rfq_id, p_wholesaler_id,
              (select coalesce(max(b.revision), 0) + 1 from public.rfq_bids b
               where b.rfq_id = p_rfq_id and b.wholesaler_id = p_wholesaler_id),
              r.round, 'draft', p_source, p_document_id)
      returning id into v_id;
    end if;
    update public.rfq_bids set
      round = r.round, source = p_source, document_id = p_document_id,
      shipping_fee_sen = coalesce(nullif(v_bid ->> 'shipping_fee_sen', '')::int, 0),
      lead_time_days = nullif(v_bid ->> 'lead_time_days', '')::int,
      valid_until = nullif(v_bid ->> 'valid_until', '')::date,
      credit_days = nullif(v_bid ->> 'credit_days', '')::int,
      note = nullif(trim(v_bid ->> 'note'), '')
    where id = v_id;
    delete from public.rfq_bid_lines where bid_id = v_id;
    for x in select * from jsonb_array_elements(coalesce(v_bid -> 'lines', '[]'::jsonb)) loop
      select * into l from public.rfq_lines y where y.id = public._uuid_or_null(x ->> 'rfq_line_id') and y.rfq_id = p_rfq_id;
      if not found or l.id = any (v_seen) then
        raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'rfq_line_id';
      end if;
      v_seen := v_seen || l.id;
      v_price := nullif(x ->> 'unit_price_sen', '')::int;
      insert into public.rfq_bid_lines (bid_id, rfq_line_id, can_supply, product_id, unit, pack_qty, unit_price_sen,
                                        offered_qty, alt_description)
      values (v_id, l.id, coalesce((x ->> 'can_supply')::boolean, v_price is not null),
              (select p.id from public.products p
               where p.id = public._uuid_or_null(x ->> 'product_id') and p.wholesaler_id = p_wholesaler_id),
              nullif(x ->> 'unit', '')::public.sell_unit, nullif(x ->> 'pack_qty', '')::int, v_price,
              coalesce(nullif(x ->> 'offered_qty', '')::int, l.qty), nullif(trim(x ->> 'alt_description'), ''));
    end loop;
  exception
    when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range
         or datetime_field_overflow or invalid_datetime_format then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'bid';
  end;
  perform public._bid_recalc(v_id);
  return v_id;
end;
$$;

-- 批发商存报价草稿（quotation / sealed，开着的时候）
create or replace function public.save_bid_draft(p_rfq_id uuid, p_wholesaler_id uuid, p_bid jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_id uuid;
  v_old public.rfq_bids%rowtype;
begin
  r := public._require_rfq_invite(p_rfq_id, p_wholesaler_id);
  if r.status <> 'open' or r.kind = 'reverse_auction' then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  if exists (select 1 from public.rfq_invites i
             where i.rfq_id = r.id and i.wholesaler_id = p_wholesaler_id and i.status = 'declined') then
    raise exception 'NOT_INVITED' using errcode = '42501', detail = 'declined';
  end if;
  -- AI 读出来的草稿改过之后还是记得来源（upload_ai / whatsapp_ai）
  select * into v_old from public.rfq_bids b
  where b.rfq_id = r.id and b.wholesaler_id = p_wholesaler_id and b.status = 'draft';
  v_id := public._save_bid_draft(r.id, p_wholesaler_id, p_bid,
    case when v_old.source in ('upload_ai', 'whatsapp_ai') then v_old.source when public.is_admin() then 'admin' else 'app' end,
    v_old.document_id);
  perform public._wholesaler_audit('save_bid_draft', 'rfq_bids', v_id::text, p_wholesaler_id, r.company_id);
  return v_id;
end;
$$;

-- 一版草稿变成有效的报价（内部）：检查完整、上一版变 superseded、邀请变 quoted、等回的还价作废、通知公司 admin
create or replace function public._submit_bid(p_bid_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  b public.rfq_bids%rowtype;
  r public.rfqs%rowtype;
  v_bad uuid;
begin
  select * into b from public.rfq_bids where id = p_bid_id for update;
  select * into r from public.rfqs where id = b.rfq_id;
  -- 能供的行一定要有价钱和数量
  select bl.rfq_line_id into v_bad from public.rfq_bid_lines bl
  join public.rfq_lines l on l.id = bl.rfq_line_id
  where bl.bid_id = b.id and bl.can_supply and (bl.unit_price_sen is null or bl.offered_qty is null)
  order by l.line_no limit 1;
  if v_bad is not null then
    raise exception 'BID_INCOMPLETE' using errcode = 'P0001', detail = v_bad::text;
  end if;
  if not exists (select 1 from public.rfq_bid_lines bl where bl.bid_id = b.id and bl.can_supply) then
    raise exception 'BID_INCOMPLETE' using errcode = 'P0001';
  end if;
  if b.valid_until is not null and b.valid_until < public.today_myt() then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'valid_until';
  end if;
  -- 没写的行当成「不能供」
  insert into public.rfq_bid_lines (bid_id, rfq_line_id, can_supply)
  select b.id, l.id, false from public.rfq_lines l
  where l.rfq_id = r.id and not exists (select 1 from public.rfq_bid_lines bl where bl.bid_id = b.id and bl.rfq_line_id = l.id);
  perform public._bid_recalc(b.id);

  update public.rfq_bids set status = 'superseded'
  where rfq_id = b.rfq_id and wholesaler_id = b.wholesaler_id and status = 'submitted';
  update public.rfq_bids set status = 'submitted', round = r.round, submitted_by = auth.uid(), submitted_at = clock_timestamp()
  where id = b.id returning * into b;
  update public.rfq_invites set status = 'quoted', declined_reason = null
  where rfq_id = b.rfq_id and wholesaler_id = b.wholesaler_id;
  update public.rfq_counters set status = 'superseded', responded_at = now()
  where rfq_id = b.rfq_id and wholesaler_id = b.wholesaler_id and status = 'open';
  if b.document_id is not null then
    update public.procurement_documents set status = 'applied' where id = b.document_id and status = 'review';
  end if;
  perform public._rfq_event(b.rfq_id, 'bid_submitted', b.wholesaler_id,
    jsonb_build_object('revision', b.revision, 'total_sen', b.total_sen, 'source', b.source));
  perform public._rfq_live_refresh(b.rfq_id);
  -- sealed：通知里不说价钱
  perform public._notify_company(r.company_id, '{admin}', 'rfq_bid_received', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind,
    'wholesaler_name', (select w.name from public.wholesalers w where w.id = b.wholesaler_id),
    'revision', b.revision, 'source', b.source)
    || case when r.kind = 'sealed' then '{}'::jsonb else jsonb_build_object('total_sen', b.total_sen) end);
end;
$$;

-- 送出报价（批发商；客服代送会写 audit）。sealed 截止前可以再存再送（新的一版取代旧的）
create or replace function public.submit_bid(p_bid_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  b public.rfq_bids%rowtype;
  r public.rfqs%rowtype;
begin
  select * into b from public.rfq_bids where id = p_bid_id;
  if not found then
    raise exception 'BID_NOT_FOUND' using errcode = 'P0001';
  end if;
  r := public._require_rfq_invite(b.rfq_id, b.wholesaler_id);
  if b.status <> 'draft' then
    raise exception 'INVALID_BID_STATE' using errcode = 'P0001', detail = b.status::text;
  end if;
  if b.source = 'buyer_upload' then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if r.status <> 'open' or r.kind = 'reverse_auction' then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  perform public._submit_bid(b.id);
  perform public._wholesaler_audit('submit_bid', 'rfq_bids', b.id::text, b.wholesaler_id, r.company_id);
  return public.get_seller_rfq(r.id, b.wholesaler_id);
end;
$$;

-- 撤回报价（询价开着才可以；竞价不可以）
create or replace function public.withdraw_bid(p_bid_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  b public.rfq_bids%rowtype;
  r public.rfqs%rowtype;
begin
  select * into b from public.rfq_bids where id = p_bid_id for update;
  if not found then
    raise exception 'BID_NOT_FOUND' using errcode = 'P0001';
  end if;
  r := public._require_rfq_invite(b.rfq_id, b.wholesaler_id);
  if b.status <> 'submitted' then
    raise exception 'INVALID_BID_STATE' using errcode = 'P0001', detail = b.status::text;
  end if;
  if r.status <> 'open' or r.kind = 'reverse_auction' then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  update public.rfq_bids set status = 'withdrawn' where id = b.id;
  update public.rfq_invites set status = 'viewed' where rfq_id = b.rfq_id and wholesaler_id = b.wholesaler_id;
  update public.rfq_counters set status = 'superseded', responded_at = now()
  where rfq_id = b.rfq_id and wholesaler_id = b.wholesaler_id and status = 'open';
  perform public._rfq_event(b.rfq_id, 'bid_withdrawn', b.wholesaler_id, jsonb_build_object('revision', b.revision));
  perform public._rfq_live_refresh(b.rfq_id);
  perform public._wholesaler_audit('withdraw_bid', 'rfq_bids', b.id::text, b.wholesaler_id, r.company_id);
  return public.get_seller_rfq(r.id, b.wholesaler_id);
end;
$$;

-- 不报价（已经报了要先撤回）
create or replace function public.decline_rfq(p_rfq_id uuid, p_wholesaler_id uuid, p_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
begin
  r := public._require_rfq_invite(p_rfq_id, p_wholesaler_id);
  if r.status not in ('scheduled', 'open') then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  if (public._rfq_current_bid(r.id, p_wholesaler_id)).id is not null then
    raise exception 'INVALID_BID_STATE' using errcode = 'P0001', detail = 'submitted';
  end if;
  if length(p_reason) > 300 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.rfq_invites set status = 'declined', declined_reason = nullif(trim(p_reason), '')
  where rfq_id = r.id and wholesaler_id = p_wholesaler_id;
  delete from public.rfq_bids where rfq_id = r.id and wholesaler_id = p_wholesaler_id and status = 'draft';
  perform public._rfq_event(r.id, 'declined', p_wholesaler_id, jsonb_build_object('reason', nullif(trim(p_reason), '')));
  perform public._wholesaler_audit('decline_rfq', 'rfq_invites', r.id::text, p_wholesaler_id, r.company_id);
  return public.get_seller_rfq(r.id, p_wholesaler_id);
end;
$$;

-- 竞价出价。锁住询价那一行：同时进来的出价一个一个排队。
--   * 每一行都要报；now() 在开始和结束之间（不看定时任务），否则 AUCTION_NOT_LIVE
--   * 新的总价 ≤ 自己上一次 ×（1 − min_decrement_bp），否则 BID_TOO_HIGH（detail = 最高可以出多少）
--   * beat_best：还要比现在最低的低，否则 BID_NOT_LOWEST
--   * 最后 extend_minutes 分钟内出价 → 结束时间往后延 extend_minutes（最多 max_extensions 次）
--   * 同价：先到的排前面
-- 回传 {bid_id, rank, total_sen, best_total_sen（开了才有）, ends_at, extended}
create or replace function public.place_auction_bid(
  p_rfq_id uuid,
  p_wholesaler_id uuid,
  p_lines jsonb,
  p_shipping_fee_sen int default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_prev public.rfq_bids%rowtype;
  v_best int;
  v_total bigint := coalesce(p_shipping_fee_sen, 0);
  v_max int;
  v_bid uuid;
  v_extended boolean := false;
  v_before jsonb;
  l record;
  v_price int;
  w record;
begin
  perform public._require_rfq_invite(p_rfq_id, p_wholesaler_id);
  select * into r from public.rfqs where id = p_rfq_id for update;
  if r.kind <> 'reverse_auction' then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.kind::text;
  end if;
  if exists (select 1 from public.rfq_invites i
             where i.rfq_id = r.id and i.wholesaler_id = p_wholesaler_id and i.status = 'declined') then
    raise exception 'NOT_INVITED' using errcode = '42501', detail = 'declined';
  end if;
  if r.status not in ('scheduled', 'open') or now() < r.auction_starts_at or now() >= r.auction_ends_at then
    raise exception 'AUCTION_NOT_LIVE' using errcode = 'P0001';
  end if;
  if r.status = 'scheduled' then                   -- 时间到了、定时任务还没跑
    r := public._rfq_sync(r.id);
  end if;
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' or coalesce(p_shipping_fee_sen, 0) < 0
     or coalesce(p_shipping_fee_sen, 0) > 100000000 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  -- 每一行都要有价钱
  for l in select x.id, x.qty, x.line_no from public.rfq_lines x where x.rfq_id = r.id order by x.line_no loop
    select public._pos_int(e ->> 'unit_price_sen', 100000000) into v_price
    from jsonb_array_elements(p_lines) e where e ->> 'rfq_line_id' = l.id::text limit 1;
    if v_price is null then
      raise exception 'BID_INCOMPLETE' using errcode = 'P0001', detail = l.id::text;
    end if;
    v_total := v_total + v_price::bigint * l.qty;
  end loop;
  if v_total > 2000000000 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;

  select * into v_prev from public.rfq_bids b
  where b.rfq_id = r.id and b.wholesaler_id = p_wholesaler_id and b.status = 'submitted';
  if found then
    v_max := floor(v_prev.total_sen::numeric * (10000 - r.min_decrement_bp) / 10000)::int;
    if v_total > v_max then
      raise exception 'BID_TOO_HIGH' using errcode = 'P0001', detail = v_max::text;
    end if;
  end if;
  select min(b.total_sen) into v_best from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted';
  if r.auction_rule = 'beat_best' and v_best is not null and v_total >= v_best then
    raise exception 'BID_NOT_LOWEST' using errcode = 'P0001', detail = (v_best - 1)::text;
  end if;

  -- 出价前每家的名次（之后比一比谁掉了）
  select coalesce(jsonb_object_agg(x.wholesaler_id, x.rk), '{}'::jsonb) into v_before
  from (select b.wholesaler_id, row_number() over (order by b.total_sen, b.submitted_at, b.id) as rk
        from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted') x;

  update public.rfq_bids set status = 'superseded' where id = v_prev.id;
  insert into public.rfq_bids (rfq_id, wholesaler_id, revision, round, status, shipping_fee_sen, source, submitted_by, submitted_at)
  values (r.id, p_wholesaler_id,
          (select coalesce(max(b.revision), 0) + 1 from public.rfq_bids b where b.rfq_id = r.id and b.wholesaler_id = p_wholesaler_id),
          r.round, 'submitted', coalesce(p_shipping_fee_sen, 0), case when public.is_admin() then 'admin' else 'app' end,
          auth.uid(), clock_timestamp())
  returning id into v_bid;
  insert into public.rfq_bid_lines (bid_id, rfq_line_id, can_supply, unit_price_sen, offered_qty)
  select v_bid, x.id, true,
         (select public._pos_int(e ->> 'unit_price_sen', 100000000) from jsonb_array_elements(p_lines) e
          where e ->> 'rfq_line_id' = x.id::text limit 1), x.qty
  from public.rfq_lines x where x.rfq_id = r.id;
  perform public._bid_recalc(v_bid);
  update public.rfq_invites set status = 'quoted' where rfq_id = r.id and wholesaler_id = p_wholesaler_id;
  perform public._rfq_event(r.id, 'auction_bid', p_wholesaler_id, jsonb_build_object('total_sen', v_total));

  -- 最后几分钟出价：自动延长
  if r.extend_minutes > 0 and r.extensions_used < r.max_extensions
     and r.auction_ends_at - now() <= make_interval(mins => r.extend_minutes) then
    update public.rfqs set
      auction_ends_at = auction_ends_at + make_interval(mins => r.extend_minutes), extensions_used = extensions_used + 1
    where id = r.id returning * into r;
    v_extended := true;
    perform public._rfq_event(r.id, 'auction_extended', null,
      jsonb_build_object('ends_at', r.auction_ends_at, 'extensions_used', r.extensions_used));
    for w in select i.wholesaler_id from public.rfq_invites i where i.rfq_id = r.id and i.status <> 'declined' loop
      perform public._notify_wholesaler(w.wholesaler_id, r.company_id, 'auction_extended', jsonb_build_object(
        'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'ends_at', r.auction_ends_at));
    end loop;
  end if;
  perform public._rfq_live_refresh(r.id);

  -- 名次掉了的批发商：通知（每家 5 分钟最多一条）
  for w in
    select x.wholesaler_id, x.rk
    from (select b.wholesaler_id, row_number() over (order by b.total_sen, b.submitted_at, b.id) as rk
          from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted') x
    where x.wholesaler_id <> p_wholesaler_id and x.rk > (v_before ->> x.wholesaler_id::text)::int
  loop
    if not exists (select 1 from public.notifications n
                   where n.wholesaler_id = w.wholesaler_id and n.event_type = 'auction_outbid'
                     and n.payload ->> 'rfq_id' = r.id::text and n.created_at > now() - interval '5 minutes') then
      perform public._notify_wholesaler(w.wholesaler_id, r.company_id, 'auction_outbid', jsonb_build_object(
        'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title)
        || case when r.show_rank then jsonb_build_object('rank', w.rk) else '{}'::jsonb end);
    end if;
  end loop;
  perform public._wholesaler_audit('place_auction_bid', 'rfq_bids', v_bid::text, p_wholesaler_id, r.company_id);

  return jsonb_build_object(
    'bid_id', v_bid, 'total_sen', v_total, 'ends_at', r.auction_ends_at, 'extended', v_extended,
    'extensions_used', r.extensions_used,
    'rank', case when r.show_rank then public._rfq_rank(r.id, p_wholesaler_id) end,
    'best_total_sen', case when r.show_best_price then
      (select min(b.total_sen) from public.rfq_bids b where b.rfq_id = r.id and b.status = 'submitted') end,
    'max_next_total_sen', floor(v_total::numeric * (10000 - r.min_decrement_bp) / 10000)::int);
end;
$$;

-- =============================================================================
-- E. 还价
-- =============================================================================

-- 公司对某一家现在的报价提出每行的价钱。quotation / sealed；开着或截止了都可以（sealed 要截止了才看得到价钱，所以也要截止）。
-- 每家最多 max_counter_rounds 轮（COUNTER_LIMIT_REACHED）；竞价不可以（COUNTER_NOT_ALLOWED）。48 小时没回 = 过期
create or replace function public.send_counter_offer(
  p_rfq_id uuid,
  p_wholesaler_id uuid,
  p_bid_id uuid,
  p_lines jsonb,
  p_message text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  b public.rfq_bids%rowtype;
  v_lines jsonb := '[]'::jsonb;
  x jsonb;
  v_price int;
  v_round int;
  v_id uuid;
begin
  r := public._require_rfq_admin(p_rfq_id);
  if r.kind = 'reverse_auction' then
    raise exception 'COUNTER_NOT_ALLOWED' using errcode = 'P0001', detail = 'auction';
  end if;
  if r.status not in ('open', 'closed') or public._rfq_pending_award(r.id) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if not public._rfq_prices_visible(r) then
    raise exception 'COUNTER_NOT_ALLOWED' using errcode = 'P0001', detail = 'sealed';
  end if;
  select * into b from public.rfq_bids y where y.id = p_bid_id and y.rfq_id = r.id and y.wholesaler_id = p_wholesaler_id for update;
  if not found then
    raise exception 'BID_NOT_FOUND' using errcode = 'P0001';
  end if;
  if b.status <> 'submitted' then
    raise exception 'INVALID_BID_STATE' using errcode = 'P0001', detail = b.status::text;
  end if;
  if length(p_message) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  select count(*) into v_round from public.rfq_counters c where c.rfq_id = r.id and c.wholesaler_id = p_wholesaler_id;
  if v_round >= r.max_counter_rounds then
    raise exception 'COUNTER_LIMIT_REACHED' using errcode = 'P0001', detail = r.max_counter_rounds::text;
  end if;
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  for x in select * from jsonb_array_elements(p_lines) loop
    v_price := public._pos_int(x ->> 'unit_price_sen', 100000000);
    if v_price is null
       or not exists (select 1 from public.rfq_bid_lines bl
                      where bl.bid_id = b.id and bl.rfq_line_id = public._uuid_or_null(x ->> 'rfq_line_id') and bl.can_supply)
       or exists (select 1 from jsonb_array_elements(v_lines) y where y ->> 'rfq_line_id' = x ->> 'rfq_line_id') then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
    end if;
    v_lines := v_lines || jsonb_build_object('rfq_line_id', x ->> 'rfq_line_id', 'unit_price_sen', v_price);
  end loop;
  if jsonb_array_length(v_lines) = 0 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  update public.rfq_counters set status = 'superseded', responded_at = now()
  where rfq_id = r.id and wholesaler_id = p_wholesaler_id and status = 'open';
  insert into public.rfq_counters (rfq_id, wholesaler_id, bid_id, counter_round, lines, message, expires_at, created_by)
  values (r.id, p_wholesaler_id, b.id, v_round + 1, v_lines, nullif(trim(p_message), ''), now() + interval '48 hours', auth.uid())
  returning id into v_id;
  perform public._rfq_event(r.id, 'counter_sent', p_wholesaler_id, jsonb_build_object('counter_round', v_round + 1));
  perform public._notify_wholesaler(p_wholesaler_id, r.company_id, 'rfq_counter', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'counter_id', v_id, 'counter_round', v_round + 1));
  perform public._company_audit('send_counter_offer', 'rfq_counters', v_id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- 批发商回还价前的检查：是自己的、还开着、没过期、询价还没有结果
create or replace function public._require_open_counter(p_counter_id uuid)
returns public.rfq_counters
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.rfq_counters%rowtype;
  r public.rfqs%rowtype;
begin
  select * into c from public.rfq_counters where id = p_counter_id for update;
  if not found then
    raise exception 'COUNTER_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_wholesaler_member(c.wholesaler_id);
  r := public._rfq_sync(c.rfq_id);
  if c.status <> 'open' or c.expires_at <= now() then
    raise exception 'COUNTER_NOT_ALLOWED' using errcode = 'P0001',
      detail = case when c.status = 'open' then 'expired' else c.status::text end;
  end if;
  if r.status not in ('open', 'closed') or public._rfq_pending_award(r.id) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  return c;
end;
$$;

-- 接受还价：自动建新的一版报价（source = counter，价钱照还价，其他照原来那一版）
create or replace function public.accept_counter(p_counter_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.rfq_counters%rowtype;
  b public.rfq_bids%rowtype;
  r public.rfqs%rowtype;
  v_new uuid;
begin
  c := public._require_open_counter(p_counter_id);
  select * into r from public.rfqs where id = c.rfq_id;
  select * into b from public.rfq_bids where id = c.bid_id for update;
  if b.status <> 'submitted' then
    raise exception 'COUNTER_NOT_ALLOWED' using errcode = 'P0001', detail = 'stale';
  end if;
  update public.rfq_bids set status = 'superseded' where id = b.id;
  insert into public.rfq_bids (rfq_id, wholesaler_id, revision, round, status, shipping_fee_sen, lead_time_days, valid_until,
                               credit_days, note, source, submitted_by, submitted_at)
  values (b.rfq_id, b.wholesaler_id,
          (select max(x.revision) + 1 from public.rfq_bids x where x.rfq_id = b.rfq_id and x.wholesaler_id = b.wholesaler_id),
          r.round, 'submitted', b.shipping_fee_sen, b.lead_time_days, b.valid_until, b.credit_days, b.note, 'counter',
          auth.uid(), clock_timestamp())
  returning id into v_new;
  insert into public.rfq_bid_lines (bid_id, rfq_line_id, can_supply, product_id, unit, pack_qty, unit_price_sen, offered_qty,
                                    alt_description)
  select v_new, bl.rfq_line_id, bl.can_supply, bl.product_id, bl.unit, bl.pack_qty,
         coalesce((select (x ->> 'unit_price_sen')::int from jsonb_array_elements(c.lines) x
                   where x ->> 'rfq_line_id' = bl.rfq_line_id::text), bl.unit_price_sen),
         bl.offered_qty, bl.alt_description
  from public.rfq_bid_lines bl where bl.bid_id = b.id;
  perform public._bid_recalc(v_new);
  update public.rfq_counters set status = 'accepted', responded_at = now(), result_bid_id = v_new where id = c.id;
  perform public._rfq_event(c.rfq_id, 'counter_accepted', c.wholesaler_id,
    jsonb_build_object('counter_round', c.counter_round, 'new_total_sen', (select x.total_sen from public.rfq_bids x where x.id = v_new)));
  perform public._rfq_live_refresh(c.rfq_id);
  perform public._notify_company(r.company_id, '{admin}', 'rfq_bid_received', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind, 'source', 'counter', 'counter', 'accepted',
    'wholesaler_name', (select w.name from public.wholesalers w where w.id = c.wholesaler_id),
    'total_sen', (select x.total_sen from public.rfq_bids x where x.id = v_new)));
  perform public._wholesaler_audit('accept_counter', 'rfq_counters', c.id::text, c.wholesaler_id, r.company_id);
  return public.get_seller_rfq(c.rfq_id, c.wholesaler_id);
end;
$$;

-- 不接受还价（原来的报价照旧有效）
create or replace function public.reject_counter(p_counter_id uuid, p_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.rfq_counters%rowtype;
  r public.rfqs%rowtype;
begin
  c := public._require_open_counter(p_counter_id);
  select * into r from public.rfqs where id = c.rfq_id;
  if length(p_reason) > 300 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.rfq_counters set status = 'rejected', responded_at = now(), response_note = nullif(trim(p_reason), '')
  where id = c.id;
  perform public._rfq_event(c.rfq_id, 'counter_rejected', c.wholesaler_id, jsonb_build_object('counter_round', c.counter_round));
  perform public._notify_company(r.company_id, '{admin}', 'rfq_bid_received', jsonb_build_object(
    'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title, 'kind', r.kind, 'source', 'counter', 'counter', 'rejected',
    'wholesaler_name', (select w.name from public.wholesalers w where w.id = c.wholesaler_id)));
  perform public._wholesaler_audit('reject_counter', 'rfq_counters', c.id::text, c.wholesaler_id, r.company_id);
  return public.get_seller_rfq(c.rfq_id, c.wholesaler_id);
end;
$$;

-- =============================================================================
-- F. 中标 → 中标申请单 → 审批 → 采购单
-- =============================================================================

-- 中标申请单批准之后：每家中标的批发商一张订单 + 采购单。价钱、运费照报价（不重新报价、不检查起订量 / 送货区）；
-- 报价 awarded、其他 not_awarded；询价 awarded；原申请单那几行 ordered；通知每家报了价的（中 / 没中）
create or replace function public._issue_award_orders(p_requisition_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  q public.requisitions%rowtype;
  r public.rfqs%rowtype;
  v_groups jsonb;
  v_checkout uuid;
  v_po uuid;
  v_po_no text;
  v_po_nos text[] := '{}';
  o record;
  a public.rfq_awards%rowtype;
  b record;
begin
  select * into q from public.requisitions where id = p_requisition_id for update;
  select * into r from public.rfqs where id = q.rfq_id for update;
  if not found then
    return;
  end if;
  select jsonb_agg(jsonb_build_object(
    'wholesaler_id', a2.wholesaler_id,
    'goods_subtotal_sen', (select coalesce(sum(l.line_total_sen), 0) from public.requisition_lines l
                           where l.requisition_id = q.id and l.wholesaler_id = a2.wholesaler_id and l.status = 'open'),
    'shipping_fee_sen', bd.shipping_fee_sen,
    'expected_delivery_date', greatest(public.today_myt() + coalesce(bd.lead_time_days, 1), coalesce(q.needed_by, public.today_myt())),
    'items', (
      select jsonb_agg(jsonb_build_object(
        'product_id', l.product_id, 'catalog_item_id', l.catalog_item_id, 'name', l.description, 'unit', l.unit,
        'pack_qty', l.pack_qty, 'unit_price_sen', l.unit_price_sen, 'qty', l.qty, 'requisition_line_id', l.id)
        order by l.line_no)
      from public.requisition_lines l
      where l.requisition_id = q.id and l.wholesaler_id = a2.wholesaler_id and l.status = 'open')) order by a2.created_at, a2.id)
  into v_groups
  from public.rfq_awards a2 join public.rfq_bids bd on bd.id = a2.bid_id
  where a2.requisition_id = q.id and a2.status = 'pending_approval';
  if v_groups is null then
    return;
  end if;

  v_checkout := public._insert_orders(q.shop_id, 'procurement', 'system', v_groups, q.note, null);
  for o in select * from public.orders x where x.checkout_id = v_checkout order by x.order_no loop
    select * into a from public.rfq_awards y
    where y.requisition_id = q.id and y.wholesaler_id = o.wholesaler_id and y.status = 'pending_approval';
    insert into public.purchase_orders (
      po_no, company_id, shop_id, wholesaler_id, order_id, requisition_id, rfq_id, credit_days,
      goods_total_sen, shipping_fee_sen, issued_by)
    values (public._next_doc_no('PO'), q.company_id, q.shop_id, o.wholesaler_id, o.id, q.id, r.id,
            coalesce((select bd.credit_days from public.rfq_bids bd where bd.id = a.bid_id),
                     (select t.credit_days from public.company_supplier_terms t
                      where t.company_id = q.company_id and t.wholesaler_id = o.wholesaler_id and t.status = 'approved'), 0),
            o.goods_subtotal_sen, o.shipping_fee_sen, null)
    returning id, po_no into v_po, v_po_no;
    v_po_nos := v_po_nos || v_po_no;
    update public.requisition_lines l set status = 'ordered', purchase_order_id = v_po
    where l.id in (select i.requisition_line_id from public.order_items i where i.order_id = o.id);
    -- 原申请单那几行（free_text，还在找货）也算下单了
    update public.requisition_lines sl set status = 'ordered', purchase_order_id = v_po
    from public.rfq_award_lines al join public.rfq_lines rl on rl.id = al.rfq_line_id
    where al.award_id = a.id and al.is_active and sl.id = rl.requisition_line_id and sl.status = 'sourcing';
    update public.rfq_awards set status = 'approved', purchase_order_id = v_po where id = a.id;
    update public.rfq_bids set status = 'awarded' where id = a.bid_id;
  end loop;

  update public.rfqs set status = 'awarded', awarded_at = now(), closed_at = coalesce(closed_at, now()) where id = r.id;
  for b in select x.id, x.wholesaler_id, x.status from public.rfq_bids x
           where x.rfq_id = r.id and x.status in ('submitted', 'awarded') loop
    if b.status = 'submitted' then
      update public.rfq_bids set status = 'not_awarded' where id = b.id;
    end if;
    perform public._notify_wholesaler(b.wholesaler_id, r.company_id, 'rfq_result', jsonb_build_object(
      'rfq_id', r.id, 'rfq_no', r.rfq_no, 'title', r.title,
      'result', case when b.status = 'awarded' then 'won' else 'lost' end));
  end loop;
  update public.rfq_counters set status = 'expired' where rfq_id = r.id and status = 'open';
  delete from public.rfq_bids where rfq_id = r.id and status = 'draft';
  perform public._rfq_event(r.id, 'awarded', null, jsonb_build_object('pr_no', q.pr_no, 'po_nos', to_jsonb(v_po_nos)));
  perform public._rfq_live_refresh(r.id);

  perform public._refresh_requisition_status(q.id);
  perform public._requisition_event(q.id, 'issue_po', 'approved', 'ordered', array_to_string(v_po_nos, ', '));
  perform public._notify_users(array[q.requested_by], q.company_id, 'po_issued',
    jsonb_build_object('requisition_id', q.id, 'pr_no', q.pr_no, 'title', q.title,
                       'po_nos', to_jsonb(v_po_nos), 'po_count', cardinality(v_po_nos)));
  if r.requisition_id is not null then
    perform public._refresh_requisition_status(r.requisition_id);
  end if;
end;
$$;

-- _after_final_approval（照 20261203000100 的最新定义）：中标申请单（source = rfq_award）批准后直接照报价发采购单
-- （不看 auto_issue_po：价钱已经定了，没有「再报价」这一步）；其他申请单照旧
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
  if r.source = 'rfq_award' then
    perform public._issue_award_orders(r.id);
  elsif (select c.auto_issue_po from public.companies c where c.id = r.company_id) then
    perform public._issue_purchase_orders(r.id, null, true);
  end if;
end;
$$;

-- 中标申请单被审批退掉（不批 / 退回 / 取消）：中标作废、报价照旧是 submitted、询价回到 closed 可以重选。
-- 退回的中标申请单没有东西可以改（价钱是报价），直接当成取消
create or replace function public.requisitions_rfq_award_sync()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.source <> 'rfq_award' or new.status is not distinct from old.status
     or new.status not in ('rejected', 'returned', 'cancelled') then
    return null;
  end if;
  if exists (select 1 from public.rfq_awards a where a.requisition_id = new.id and a.status = 'pending_approval') then
    update public.rfq_award_lines set is_active = false
    where award_id in (select a.id from public.rfq_awards a where a.requisition_id = new.id);
    update public.rfq_awards set status = 'rejected' where requisition_id = new.id and status = 'pending_approval';
    update public.rfqs set status = 'closed' where id = new.rfq_id and status not in ('awarded', 'cancelled');
    perform public._rfq_event(new.rfq_id, 'award_rejected', null, jsonb_build_object('pr_no', new.pr_no, 'status', new.status));
    perform public._rfq_live_refresh(new.rfq_id);
    perform public._notify_company(new.company_id, '{admin}', 'rfq_closed', jsonb_build_object(
      'rfq_id', new.rfq_id, 'rfq_no', (select r.rfq_no from public.rfqs r where r.id = new.rfq_id),
      'title', new.title, 'award_rejected', true, 'pr_no', new.pr_no));
  end if;
  if new.status = 'returned' then
    update public.requisition_lines set status = 'cancelled' where requisition_id = new.id and status <> 'ordered';
    update public.requisitions set status = 'cancelled', cancelled_at = now(), cancel_reason = 'AWARD_RETURNED' where id = new.id;
    perform public._requisition_event(new.id, 'cancel', 'returned', 'cancelled', 'AWARD_RETURNED');
  end if;
  return null;
end;
$$;

create trigger requisitions_rfq_award_sync
  after update of status on public.requisitions
  for each row execute function public.requisitions_rfq_award_sync();

-- 询价来的采购单被取消（批发商缺货 / 公司取消）：中标申请单那几行取消；原申请单那几行回到「找货中」，可以再开一张询价
create or replace function public.purchase_orders_rfq_cancel()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent uuid;
begin
  if new.rfq_id is null or new.status <> 'cancelled' or old.status = 'cancelled' then
    return null;
  end if;
  select q.parent_requisition_id into v_parent from public.requisitions q where q.id = new.requisition_id;
  update public.requisition_lines set status = 'cancelled', purchase_order_id = null
  where purchase_order_id = new.id and requisition_id = new.requisition_id and kind = 'quoted';
  if v_parent is not null then
    update public.requisition_lines set status = 'sourcing', purchase_order_id = null
    where purchase_order_id = new.id and requisition_id = v_parent;
    perform public._refresh_requisition_status(v_parent);
  end if;
  return null;
end;
$$;

create trigger purchase_orders_rfq_cancel
  after update of status on public.purchase_orders
  for each row execute function public.purchase_orders_rfq_cancel();

-- 选中标。p_lines = [{rfq_line_id, bid_id}]（可以只选一部分行；每行只给一家）。
--   quotation：开着或截止了都可以（开着的会先截止）；sealed / 竞价：截止了才可以
--   建一张中标申请单（source = rfq_award，行 kind = quoted，价钱和运费照报价），照公司的审批规则走。
--   询价是从一张已批的申请单来的，而且中标总额 ≤ 那几行批准的估价 ×（1 + reissue_tolerance_bp）→ 直接批准（PRE_APPROVED）
-- 回传 {requisition_id, pr_no, status, pre_approved, total_sen, purchase_orders}
create or replace function public.award_rfq(p_rfq_id uuid, p_lines jsonb, p_note text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  c public.companies%rowtype;
  x jsonb;
  b public.rfq_bids%rowtype;
  bl public.rfq_bid_lines%rowtype;
  l public.rfq_lines%rowtype;
  v_seen uuid[] := '{}';
  v_bids uuid[] := '{}';
  v_req uuid;
  v_pr text;
  v_n int := 0;
  v_goods bigint := 0;
  v_shipping bigint := 0;
  v_award uuid;
  v_est bigint;
  v_pre boolean := false;
  v_quote jsonb;
  v_status public.requisition_status;
  v_requester uuid;
begin
  r := public._require_rfq_admin(p_rfq_id);
  perform public._require_company_feature(r.company_id, 'rfq');
  select * into c from public.companies where id = r.company_id;
  if public._rfq_pending_award(r.id)
     or not (r.status = 'closed' or (r.status = 'open' and r.kind = 'quotation')) then
    raise exception 'INVALID_RFQ_STATE' using errcode = 'P0001', detail = r.status::text;
  end if;
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'INVALID_AWARD' using errcode = 'P0001', detail = 'lines';
  end if;
  if length(p_note) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  if r.status = 'open' then
    perform public._rfq_close(r.id, 'award');
  end if;
  -- 申请人 = 选中标的人（所以他不能自己批）；客服代做就记在建询价的人名下
  v_requester := case when public.is_admin() then coalesce(r.created_by, auth.uid()) else auth.uid() end;

  insert into public.requisitions (pr_no, company_id, shop_id, requested_by, title, needed_by, note, status, source, rfq_id,
                                   parent_requisition_id, submitted_at)
  values (public._next_doc_no('PR'), r.company_id, r.shop_id, v_requester, left(r.rfq_no || ' ' || r.title, 120), r.needed_by,
          nullif(trim(p_note), ''), 'draft', 'rfq_award', r.id, r.requisition_id, now())
  returning id, pr_no into v_req, v_pr;

  for x in select * from jsonb_array_elements(p_lines) loop
    select * into l from public.rfq_lines y where y.id = public._uuid_or_null(x ->> 'rfq_line_id') and y.rfq_id = r.id;
    if not found or l.id = any (v_seen) then
      raise exception 'INVALID_AWARD' using errcode = 'P0001', detail = 'rfq_line_id';
    end if;
    v_seen := v_seen || l.id;
    select * into b from public.rfq_bids y where y.id = public._uuid_or_null(x ->> 'bid_id') and y.rfq_id = r.id for update;
    if not found or b.status <> 'submitted' then
      raise exception 'INVALID_AWARD' using errcode = 'P0001', detail = 'bid_id';
    end if;
    if b.valid_until is not null and b.valid_until < public.today_myt() then
      raise exception 'INVALID_AWARD' using errcode = 'P0001', detail = 'bid_expired';
    end if;
    select * into bl from public.rfq_bid_lines y where y.bid_id = b.id and y.rfq_line_id = l.id and y.can_supply;
    if not found then
      raise exception 'INVALID_AWARD' using errcode = 'P0001', detail = 'cannot_supply';
    end if;
    if not b.id = any (v_bids) then
      v_bids := v_bids || b.id;
      v_shipping := v_shipping + b.shipping_fee_sen;
      insert into public.rfq_awards (rfq_id, wholesaler_id, bid_id, requisition_id, note, created_by)
      values (r.id, b.wholesaler_id, b.id, v_req, nullif(trim(p_note), ''), auth.uid());
    end if;
    select a.id into v_award from public.rfq_awards a where a.requisition_id = v_req and a.bid_id = b.id;
    insert into public.rfq_award_lines (award_id, rfq_line_id, bid_line_id, qty) values (v_award, l.id, bl.id, bl.offered_qty);
    v_n := v_n + 1;
    insert into public.requisition_lines (
      requisition_id, line_no, kind, product_id, wholesaler_id, catalog_item_id, category_id, description, unit, pack_qty,
      qty, unit_price_sen, rfq_line_id, bid_line_id)
    values (v_req, v_n, 'quoted', bl.product_id, b.wholesaler_id, l.catalog_item_id,
            (select ci.category_id from public.catalog_items ci where ci.id = l.catalog_item_id),
            left(coalesce(bl.alt_description, l.description), 300), coalesce(bl.unit, l.unit),
            coalesce(bl.pack_qty, l.pack_qty, 1), bl.offered_qty, bl.unit_price_sen, l.id, bl.id);
    v_goods := v_goods + bl.line_total_sen;
  end loop;
  if v_goods + v_shipping > 2000000000 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;

  v_quote := public._requisition_quote(v_req) || jsonb_build_object(
    'shipping_total_sen', v_shipping, 'total_sen', v_goods + v_shipping, 'goods_total_sen', v_goods);
  update public.requisitions set
    quote = v_quote, goods_total_sen = v_goods::int, shipping_total_sen = v_shipping::int, total_sen = (v_goods + v_shipping)::int
  where id = v_req;
  perform public._rfq_event(r.id, 'award_proposed', null, jsonb_build_object('pr_no', v_pr, 'total_sen', v_goods + v_shipping));

  -- 已批的申请单来的、每一行都有批准的估价、而且总额在容差内 → 直接批准
  if r.requisition_id is not null
     and exists (select 1 from public.requisitions q where q.id = r.requisition_id
                 and q.status in ('approved', 'partially_ordered', 'ordered')) then
    select case when bool_and(sl.unit_price_sen is not null) then sum(sl.line_total_sen::bigint) end into v_est
    from public.rfq_lines rl
    left join public.requisition_lines sl on sl.id = rl.requisition_line_id and sl.requisition_id = r.requisition_id
    where rl.id = any (v_seen);
    v_pre := v_est is not null and (v_goods + v_shipping) <= v_est::numeric * (1 + c.reissue_tolerance_bp / 10000.0);
  end if;

  if v_pre then
    insert into public.requisition_approvals (requisition_id, step_no, decision, decided_at, comment, is_auto)
    values (v_req, 1, 'approved', now(), 'PRE_APPROVED', true);
    update public.requisitions set
      current_step = 1, insights = public._requisition_insights(v_req) where id = v_req;
    perform public._requisition_event(v_req, 'submit', 'draft', 'approved', 'PRE_APPROVED');
    perform public._after_final_approval(v_req, 'draft');
  else
    perform public._start_approval(v_req, 'submit');
  end if;
  perform public._company_audit('award_rfq', 'rfqs', r.id::text, r.company_id);

  select q.status into v_status from public.requisitions q where q.id = v_req;
  return jsonb_build_object(
    'requisition_id', v_req, 'pr_no', v_pr, 'status', v_status, 'pre_approved', v_pre, 'total_sen', v_goods + v_shipping,
    'purchase_orders', coalesce((
      select jsonb_agg(public._purchase_order_row_json(po) order by po.po_no)
      from public.purchase_orders po where po.requisition_id = v_req), '[]'::jsonb));
end;
$$;

-- =============================================================================
-- G. AI 读报价（parse-procurement-doc 的 quote）、WhatsApp 报价、公司代传、客服
-- =============================================================================

-- WhatsApp 发来的文字报价没有档案
alter table public.procurement_documents alter column file_type drop not null;

-- 文件的资料（照 20261204000100）：多 rfq_id、invite_wholesaler_id
create or replace function public._procurement_doc_json(d public.procurement_documents)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', d.id, 'kind', d.kind, 'status', d.status, 'error_message', d.error_message,
    'purchase_order_id', d.purchase_order_id, 'rfq_id', d.rfq_id,
    'invite_wholesaler_id', d.invite_wholesaler_id, 'file_path', d.file_path, 'file_type', d.file_type,
    'result_ref', d.result_ref, 'draft', d.ai_raw -> 'result', 'created_at', d.created_at);
$$;

-- 我能不能碰这份文件（照 20261204000100）：报价单没有采购单——批发商自己的，或公司 admin（代传）
create or replace function public._can_access_procurement_doc(d public.procurement_documents)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
      or (d.wholesaler_id is not null and public.is_wholesaler_member(d.wholesaler_id))
      or (d.company_id is not null and d.kind = 'quote' and public.has_company_role(d.company_id, '{admin}'))
      or (d.company_id is not null and exists (
            select 1 from public.purchase_orders po
            where po.id = d.purchase_order_id
              and (public.can_access_site(po.shop_id) or public.has_company_role(d.company_id, '{admin,finance}'))));
$$;

-- 登记一份上传好的报价单（照片 / PDF / Excel，已经在 procurement-docs bucket 里），之后叫 parse-procurement-doc。
--   批发商自己上传（p_as_buyer = false）：询价要开着；AI 读成这家的报价草稿，批发商看过才送出
--   公司代传（p_as_buyer = true，admin）：被邀请的批发商用电邮 / 纸本给的报价；开着或截止了都可以
create or replace function public.create_quote_document(
  p_rfq_id uuid,
  p_wholesaler_id uuid,
  p_file_path text,
  p_file_type public.import_file_type,
  p_as_buyer boolean default false
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  v_id uuid;
  v_prefix text;
begin
  if coalesce(p_as_buyer, false) then
    r := public._require_rfq_admin(p_rfq_id);
    if not exists (select 1 from public.rfq_invites i where i.rfq_id = r.id and i.wholesaler_id = p_wholesaler_id) then
      raise exception 'NOT_INVITED' using errcode = 'P0001';
    end if;
    if r.status not in ('open', 'closed') or r.kind = 'reverse_auction' or public._rfq_pending_award(r.id) then
      raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
    end if;
    v_prefix := 'company/' || r.company_id::text;
  else
    r := public._require_rfq_invite(p_rfq_id, p_wholesaler_id);
    if r.status <> 'open' or r.kind = 'reverse_auction' then
      raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
    end if;
    v_prefix := 'wholesaler/' || p_wholesaler_id::text;
  end if;
  if p_file_type is null or p_file_path is null or length(p_file_path) > 300 or p_file_path like '%..%'
     or p_file_path not like (v_prefix || '/quote/%') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'file_path';
  end if;
  insert into public.procurement_documents (kind, company_id, wholesaler_id, rfq_id, invite_wholesaler_id, file_path, file_type,
                                            created_by)
  values ('quote', case when p_as_buyer then r.company_id end, case when not coalesce(p_as_buyer, false) then p_wholesaler_id end,
          r.id, p_wholesaler_id, p_file_path, p_file_type, auth.uid())
  returning id into v_id;
  return v_id;
end;
$$;

-- 占一次 AI 用量（照 20261204000100）。多一种 p_kind：'quote'（报价单；WhatsApp 来的 p_user_id 是空的）
create or replace function public.reserve_procurement_ai_run(p_kind text, p_ref_id uuid, p_user_id uuid, p_run_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company uuid;
  v_wholesaler uuid;
  d public.procurement_documents%rowtype;
  v_doc boolean := p_kind in ('invoice', 'delivery_order', 'quote');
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
  if p_kind is null or p_kind not in ('requisition_brief', 'invoice', 'delivery_order', 'quote') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'kind';
  end if;

  if v_doc then
    select * into d from public.procurement_documents x where x.id = p_ref_id and x.kind::text = p_kind;
    if not found then
      return jsonb_build_object('result', 'not_found');
    end if;
    v_company := d.company_id;
    v_wholesaler := d.wholesaler_id;
    if p_user_id is not null and not (
         exists (select 1 from public.profiles p where p.id = p_user_id and p.role = 'admin')
         or (v_wholesaler is not null and exists (
               select 1 from public.wholesaler_members m where m.wholesaler_id = v_wholesaler and m.user_id = p_user_id))
         or (v_company is not null and exists (
               select 1 from public.company_members m
               left join public.purchase_orders po on po.id = d.purchase_order_id
               where m.company_id = v_company and m.user_id = p_user_id and m.is_active
                 and (m.roles && '{admin,finance}'::public.company_role[]
                      or (po.id is not null and public._user_can_access_site(p_user_id, po.shop_id)))))) then
      return jsonb_build_object('result', 'not_member');
    end if;
  else
    select r.company_id into v_company from public.requisitions r where r.id = p_ref_id;
    if not found then
      return jsonb_build_object('result', 'not_found');
    end if;
    if p_user_id is not null and not (
         public._user_can_view_requisition(p_user_id, p_ref_id)
         or exists (select 1 from public.profiles p where p.id = p_user_id and p.role = 'admin')) then
      return jsonb_build_object('result', 'not_member');
    end if;
  end if;

  -- 同一家公司 / 批发商同时进来的几个请求排队，一个一个数
  if v_company is not null then
    perform 1 from public.companies c where c.id = v_company for no key update;
  else
    perform 1 from public.wholesalers w where w.id = v_wholesaler for no key update;
  end if;
  if exists (select 1 from public.procurement_ai_runs x where x.run_id = p_run_id) then
    return jsonb_build_object('result', 'ok');
  end if;
  if v_doc then
    select * into d from public.procurement_documents x where x.id = p_ref_id for update;
    if d.status <> 'processing' then
      return jsonb_build_object('result', 'not_processing', 'status', d.status);
    end if;
    if d.ai_raw ->> 'state' = 'running'
       and coalesce(public._try_timestamptz(d.ai_raw ->> 'claimed_at'), d.updated_at) > now() - interval '10 minutes' then
      return jsonb_build_object('result', 'already_running');
    end if;
  end if;
  for l in select * from public._procurement_ai_limits() order by window_sec loop
    continue when l.scope = 'requisition' and v_doc;
    select count(*), min(x.created_at) into v_count, v_oldest
    from public.procurement_ai_runs x
    where x.created_at > now() - make_interval(secs => l.window_sec)
      and case when l.scope = 'requisition' then x.ref_id = p_ref_id and x.kind = p_kind
               when v_company is not null then x.company_id = v_company
               else x.wholesaler_id = v_wholesaler end;
    if v_count >= l.max_runs then
      return jsonb_build_object('result', 'quota', 'window', l.window_name,
        'retry_after_sec', greatest(1, ceil(extract(epoch from v_oldest + make_interval(secs => l.window_sec) - now()))::int));
    end if;
  end loop;
  insert into public.procurement_ai_runs (run_id, kind, company_id, wholesaler_id, user_id, ref_id)
  values (p_run_id, p_kind, v_company, v_wholesaler, p_user_id, p_ref_id);
  if v_doc then
    update public.procurement_documents set
      error_message = null,
      ai_raw = jsonb_build_object('version', 1, 'state', 'running', 'run_id', p_run_id, 'claimed_at', now(), 'claimed_by', p_user_id)
    where id = d.id;
    return jsonb_build_object('result', 'ok', 'document_id', d.id, 'kind', d.kind, 'file_path', d.file_path,
      'file_type', d.file_type, 'purchase_order_id', d.purchase_order_id, 'rfq_id', d.rfq_id,
      'whatsapp_message_id', d.whatsapp_message_id);
  end if;
  return jsonb_build_object('result', 'ok');
end;
$$;

-- 给 AI 的资料（照 20261204000100）：多报价单那一种
create or replace function public.get_procurement_doc_context(p_doc_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
  po public.purchase_orders%rowtype;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into d from public.procurement_documents where id = p_doc_id;
  if not found then
    return jsonb_build_object('result', 'not_found');
  end if;
  if d.kind = 'quote' then
    -- 报价单：询价的行（L1、L2…）。不给 target 价钱：AI 读的是批发商自己的报价，不需要知道
    return jsonb_build_object(
      'result', 'ok', 'document_id', d.id, 'kind', d.kind,
      'rfq_no', (select r.rfq_no from public.rfqs r where r.id = d.rfq_id),
      'supplier_name', (select w.name from public.wholesalers w where w.id = d.invite_wholesaler_id),
      'company_name', (select c.name from public.rfqs r join public.companies c on c.id = r.company_id where r.id = d.rfq_id),
      'message', (select jsonb_build_object('type', m.message_type, 'body', m.body,
                                            'media_id', case when jsonb_typeof(m.raw) = 'object' then m.raw ->> 'media_id' end)
                  from public.whatsapp_messages m where m.id = d.whatsapp_message_id),
      'lines', coalesce((
        select jsonb_agg(jsonb_build_object(
          'ref', 'L' || l.line_no, 'description', l.description, 'spec', l.spec, 'unit', l.unit, 'pack_qty', l.pack_qty,
          'qty', l.qty) order by l.line_no)
        from public.rfq_lines l where l.rfq_id = d.rfq_id), '[]'::jsonb));
  end if;
  select * into po from public.purchase_orders where id = d.purchase_order_id;
  return jsonb_build_object(
    'result', 'ok', 'document_id', d.id, 'kind', d.kind,
    'po_no', po.po_no,
    'supplier_name', (select w.name from public.wholesalers w where w.id = po.wholesaler_id),
    'company_name', (select c.name from public.companies c where c.id = po.company_id),
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'ref', l.ref, 'description', l.name, 'unit', l.unit, 'pack_qty', l.pack_qty,
        'ordered_qty', l.ordered_qty, 'unit_price_sen', l.unit_price_sen) order by length(l.ref), l.ref)
      from public._po_doc_lines(po.id) l), '[]'::jsonb));
end;
$$;

-- 把 AI 读出来的报价写成草稿（apply_procurement_doc 的 quote 那一半）。数字在这里再检查一次：
-- 行要对得到（L1、L2…），价钱 / 数量要正整数；总额、每个基本单位价钱都由数据库算。
-- 询价已经不开了 → 文件标 failed（RFQ_NOT_OPEN）。草稿一定要人看过按送出
create or replace function public._apply_quote_doc(p_doc_id uuid, p_result jsonb, p_ai_meta jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
  r public.rfqs%rowtype;
  x jsonb;
  l public.rfq_lines%rowtype;
  v_lines jsonb := '[]'::jsonb;
  v_unmatched jsonb := '[]'::jsonb;
  v_seen uuid[] := '{}';
  v_price int;
  v_unit text;
  v_valid date;
  v_bid uuid;
  v_source text;
  v_ok boolean;
begin
  select * into d from public.procurement_documents where id = p_doc_id for update;
  r := public._rfq_sync(d.rfq_id);
  v_ok := r.kind <> 'reverse_auction' and case when d.company_id is not null
            then r.status in ('open', 'closed') and not public._rfq_pending_award(r.id) else r.status = 'open' end;
  if not v_ok then
    update public.procurement_documents set
      status = 'failed', error_message = 'RFQ_NOT_OPEN',
      ai_raw = d.ai_raw || jsonb_build_object('state', 'failed', 'error', 'RFQ_NOT_OPEN', 'finished_at', now())
    where id = d.id returning * into d;
    return jsonb_build_object('result', 'ok', 'document', public._procurement_doc_json(d));
  end if;

  for x in select * from jsonb_array_elements(coalesce(p_result -> 'lines', '[]'::jsonb)) limit 200 loop
    select * into l from public.rfq_lines y
    where y.rfq_id = r.id and 'L' || y.line_no = upper(trim(x ->> 'rfq_line_ref'));
    v_price := public._pos_int(x ->> 'unit_price_sen', 100000000);
    if found and not l.id = any (v_seen) then
      v_seen := v_seen || l.id;
      v_unit := lower(x ->> 'unit');
      v_lines := v_lines || jsonb_strip_nulls(jsonb_build_object(
        'rfq_line_id', l.id, 'can_supply', v_price is not null, 'unit_price_sen', v_price,
        'offered_qty', least(coalesce(public._pos_int(x ->> 'qty', 1000000), l.qty), l.qty),
        'pack_qty', public._pos_int(x ->> 'pack_qty', 1000000),
        'unit', case when v_unit = any (enum_range(null::public.sell_unit)::text[]) then v_unit end,
        -- 文件上写的名字跟我们的不一样：留着给人看是不是替代品
        'alt_description', case when lower(trim(x ->> 'description')) <> lower(trim(l.description))
                                then left(trim(x ->> 'description'), 300) end));
    elsif nullif(trim(x ->> 'description'), '') is not null then
      v_unmatched := v_unmatched || jsonb_build_object(
        'description', left(x ->> 'description', 300), 'qty', public._pos_int(x ->> 'qty', 1000000),
        'unit_price_sen', v_price);
    end if;
  end loop;

  begin
    v_valid := (p_result ->> 'valid_until')::date;
  exception when others then
    v_valid := null;
  end;
  if v_valid is not null and (v_valid < public.today_myt() or v_valid > public.today_myt() + 400) then
    v_valid := null;
  end if;
  v_source := case when d.company_id is not null then 'buyer_upload'
                   when d.whatsapp_message_id is not null then 'whatsapp_ai' else 'upload_ai' end;
  v_bid := public._save_bid_draft(r.id, d.invite_wholesaler_id, jsonb_strip_nulls(jsonb_build_object(
    'shipping_fee_sen', coalesce(public._pos_int(p_result ->> 'shipping_fee_sen', 100000000), 0),
    'lead_time_days', public._pos_int(p_result ->> 'lead_time_days', 365),
    'credit_days', public._pos_int(p_result ->> 'credit_days', 120),
    'valid_until', v_valid,
    'note', left(nullif(trim(p_result ->> 'document_notes'), ''), 500),
    'lines', v_lines)), v_source, d.id);

  update public.procurement_documents set
    status = 'review', error_message = null, result_ref = v_bid,
    ai_raw = d.ai_raw || jsonb_build_object('state', 'done', 'finished_at', now(),
      'meta', coalesce(p_ai_meta, '{}'::jsonb),
      'result', jsonb_build_object(
        'kind', 'quote', 'bid_id', v_bid, 'rfq_id', r.id, 'rfq_no', r.rfq_no,
        'line_count', (select count(*) from public.rfq_lines y where y.rfq_id = r.id),
        'matched_count', jsonb_array_length(v_lines),
        'total_sen', (select b.total_sen from public.rfq_bids b where b.id = v_bid),
        'lines', public._rfq_bid_lines_json(v_bid),
        'unmatched', v_unmatched,
        'unreadable_count', jsonb_array_length(coalesce(p_result -> 'unreadable', '[]'::jsonb))))
  where id = d.id returning * into d;
  return jsonb_build_object('result', 'ok', 'document', public._procurement_doc_json(d));
end;
$$;

-- 写回 AI 的结果（照 20261204000100）：多报价单（quote → 报价草稿，见 _apply_quote_doc）
create or replace function public.apply_procurement_doc(p_run_id uuid, p_result jsonb, p_ai_meta jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
  po public.purchase_orders%rowtype;
  r jsonb := coalesce(p_result, '{}'::jsonb);
  v_lines jsonb := '[]'::jsonb;
  v_unmatched jsonb := '[]'::jsonb;
  v_draft jsonb;
  x jsonb;
  l record;
  v_qty int;
  v_price int;
  v_inv uuid;
  v_no text;
  v_date date;
  v_shipping int;
  v_tax int;
  v_goods bigint := 0;
  v_n int := 0;
  v_seen uuid[] := '{}';
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into d from public.procurement_documents x2
  where x2.ai_raw ->> 'run_id' = p_run_id::text and x2.status = 'processing' for update;
  if not found then
    return jsonb_build_object('result', 'stale');
  end if;
  if jsonb_typeof(r) <> 'object' or jsonb_typeof(coalesce(r -> 'lines', '[]'::jsonb)) <> 'array' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'result';
  end if;
  if d.kind = 'quote' then
    return public._apply_quote_doc(d.id, r, p_ai_meta);
  end if;
  select * into po from public.purchase_orders where id = d.purchase_order_id;

  if d.kind = 'delivery_order' then
    for x in select * from jsonb_array_elements(coalesce(r -> 'lines', '[]'::jsonb)) limit 200 loop
      select * into l from public._po_doc_lines(po.id) pl where pl.ref = x ->> 'po_line_ref';
      v_qty := public._pos_int(x ->> 'qty', 100000);
      if found and not l.order_item_id = any (v_seen) then
        v_seen := v_seen || l.order_item_id;
        v_lines := v_lines || jsonb_build_object(
          'order_item_id', l.order_item_id, 'name', l.name, 'doc_description', left(x ->> 'description', 300),
          'doc_qty', v_qty,
          'qty', least(coalesce(v_qty, 0), greatest(l.ordered_qty - l.accepted_qty - l.rejected_qty, 0)),
          'confidence', x -> 'confidence');
      else
        v_unmatched := v_unmatched || jsonb_build_object('description', left(x ->> 'description', 300), 'qty', v_qty);
      end if;
    end loop;
    v_draft := jsonb_build_object(
      'kind', 'delivery_order', 'do_no', left(nullif(trim(r ->> 'do_no'), ''), 60),
      'lines', v_lines, 'unmatched', v_unmatched,
      'unreadable_count', jsonb_array_length(coalesce(r -> 'unreadable', '[]'::jsonb)));
  else
    v_no := left(nullif(trim(r ->> 'invoice_no'), ''), 40);
    if v_no is not null and exists (select 1 from public.supplier_invoices si
                                    where si.wholesaler_id = po.wholesaler_id and si.invoice_no = v_no and si.status <> 'void') then
      v_no := null;                                -- 号码已经用过：留空让人填
    end if;
    begin
      v_date := (r ->> 'invoice_date')::date;
    exception when others then
      v_date := null;
    end;
    if v_date is null or v_date > public.today_myt() + 1 or v_date < public.today_myt() - 400 then
      v_date := public.today_myt();
    end if;
    v_shipping := coalesce(public._pos_int(r ->> 'shipping_sen', 100000000), 0);
    v_tax := coalesce(public._pos_int(r ->> 'tax_sen', 100000000), 0);
    insert into public.supplier_invoices (
      wholesaler_id, company_id, purchase_order_id, invoice_no, invoice_date, due_date, shipping_sen, tax_sen,
      einvoice_uuid, file_path, source, created_by)
    values (po.wholesaler_id, po.company_id, po.id, v_no, v_date, v_date + po.credit_days, v_shipping, v_tax,
            left(nullif(trim(r ->> 'einvoice_uuid'), ''), 80), d.file_path,
            case when d.wholesaler_id is not null then 'seller_app' else 'company_upload' end, d.created_by)
    returning id into v_inv;
    for x in select * from jsonb_array_elements(coalesce(r -> 'lines', '[]'::jsonb)) limit 200 loop
      select * into l from public._po_doc_lines(po.id) pl where pl.ref = x ->> 'po_line_ref';
      v_qty := coalesce(public._pos_int(x ->> 'qty', 100000), 1);
      v_price := coalesce(
        public._pos_int(x ->> 'unit_price_sen', 100000000),
        case when public._pos_int(x ->> 'line_total_sen', 2000000000) is not null
             then round(public._pos_int(x ->> 'line_total_sen', 2000000000)::numeric / v_qty)::int end,
        case when found then l.unit_price_sen end, 0);
      continue when not found and nullif(trim(x ->> 'description'), '') is null;
      v_n := v_n + 1;
      insert into public.supplier_invoice_lines (invoice_id, line_no, order_item_id, description, qty, unit_price_sen)
      values (v_inv, v_n, case when found then l.order_item_id end,
              case when found then l.name else left(trim(x ->> 'description'), 300) end, v_qty, v_price);
      v_goods := v_goods + v_qty::bigint * v_price;
    end loop;
    if v_goods + v_shipping + v_tax > 2000000000 then
      raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
    end if;
    update public.supplier_invoices set goods_sen = v_goods::int, total_sen = (v_goods + v_shipping + v_tax)::int
    where id = v_inv;
    v_draft := jsonb_build_object(
      'kind', 'invoice', 'invoice_id', v_inv, 'line_count', v_n,
      'doc_total_sen', public._pos_int(r ->> 'total_sen', 2000000000),
      'total_sen', v_goods + v_shipping + v_tax,
      -- 文件上写的总额跟我们算的不一样：画面提醒人看一下
      'total_mismatch', public._pos_int(r ->> 'total_sen', 2000000000) is not null
                        and public._pos_int(r ->> 'total_sen', 2000000000) <> v_goods + v_shipping + v_tax,
      'unreadable_count', jsonb_array_length(coalesce(r -> 'unreadable', '[]'::jsonb)));
  end if;

  update public.procurement_documents set
    status = 'review', error_message = null, result_ref = v_inv,
    ai_raw = d.ai_raw || jsonb_build_object('state', 'done', 'finished_at', now(), 'result', v_draft,
                                            'meta', coalesce(p_ai_meta, '{}'::jsonb))
  where id = d.id
  returning * into d;
  return jsonb_build_object('result', 'ok', 'document', public._procurement_doc_json(d));
end;
$$;

-- 公司确认代传的报价（AI 读成草稿之后）：变成那家批发商有效的报价，比较表上标「买方录入」
create or replace function public.record_buyer_uploaded_bid(p_rfq_id uuid, p_wholesaler_id uuid, p_document_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  d public.procurement_documents%rowtype;
  b public.rfq_bids%rowtype;
begin
  r := public._require_rfq_admin(p_rfq_id);
  select * into d from public.procurement_documents x
  where x.id = p_document_id and x.kind = 'quote' and x.rfq_id = r.id and x.invite_wholesaler_id = p_wholesaler_id
    and x.company_id = r.company_id for update;
  if not found then
    raise exception 'DOCUMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  if r.status not in ('open', 'closed') or r.kind = 'reverse_auction' or public._rfq_pending_award(r.id) then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  select * into b from public.rfq_bids x where x.id = d.result_ref and x.status = 'draft' and x.source = 'buyer_upload';
  if d.status <> 'review' or not found then
    raise exception 'INVALID_BID_STATE' using errcode = 'P0001', detail = d.status::text;
  end if;
  perform public._submit_bid(b.id);
  perform public._company_audit('record_buyer_uploaded_bid', 'rfq_bids', b.id::text, r.company_id);
  return public.get_rfq(r.id);
end;
$$;

-- WhatsApp 的「我会报价 / 不报价」按钮（handle_whatsapp_button 转过来）。payload RFQQ:<rfq_id> / RFQD:<rfq_id>。
-- 授权跟订单按钮一样：号码是被邀请的那家批发商的（或它的成员的）；没有号码就看按钮是不是按在我们发给这家的消息上
create or replace function public._handle_rfq_button(
  p_msg_id uuid, p_phone text, p_context text, p_payload text, p_locale public.app_locale)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.rfqs%rowtype;
  w public.wholesalers%rowtype;
  v_kind text := split_part(p_payload, ':', 1);
begin
  select * into r from public.rfqs x where x.id = split_part(p_payload, ':', 2)::uuid and x.status <> 'draft';
  if not found then
    return jsonb_build_object('result', 'rfq_not_found', 'locale', p_locale);
  end if;
  select w2.* into w
  from public.rfq_invites i join public.wholesalers w2 on w2.id = i.wholesaler_id
  where i.rfq_id = r.id
    and case
      when p_phone is not null then
        p_phone in (w2.phone, w2.whatsapp_phone)
        or exists (select 1 from public.wholesaler_members m join public.profiles p on p.id = m.user_id
                   where m.wholesaler_id = w2.id and p.phone = p_phone)
      when p_context is not null then
        exists (select 1 from public.whatsapp_messages x
                where x.wa_message_id = p_context and x.direction = 'outbound' and x.wholesaler_id = w2.id)
      else false end
  order by w2.created_at, w2.id limit 1;
  if not found then
    return jsonb_build_object('result', 'not_authorized', 'locale', p_locale);
  end if;
  update public.whatsapp_messages set wholesaler_id = w.id where id = p_msg_id;
  r := public._rfq_sync(r.id);
  if r.status not in ('scheduled', 'open') then
    return jsonb_build_object('result', 'rfq_not_open', 'rfq_no', r.rfq_no, 'locale', w.locale);
  end if;
  if v_kind = 'RFQQ' then
    update public.rfq_invites set
      quote_requested_at = now(), viewed_at = coalesce(viewed_at, now()),
      status = case when status in ('invited', 'declined') then 'viewed' else status end, declined_reason = null
    where rfq_id = r.id and wholesaler_id = w.id;
    return jsonb_build_object('result', 'rfq_quote_requested', 'rfq_no', r.rfq_no, 'kind', r.kind, 'locale', w.locale);
  end if;
  if (public._rfq_current_bid(r.id, w.id)).id is not null then
    return jsonb_build_object('result', 'rfq_already_quoted', 'rfq_no', r.rfq_no, 'locale', w.locale);
  end if;
  update public.rfq_invites set status = 'declined', declined_reason = 'WHATSAPP' where rfq_id = r.id and wholesaler_id = w.id;
  delete from public.rfq_bids where rfq_id = r.id and wholesaler_id = w.id and status = 'draft';
  insert into public.rfq_events (rfq_id, wholesaler_id, action, data) values (r.id, w.id, 'declined', '{"channel": "whatsapp"}');
  return jsonb_build_object('result', 'rfq_declined', 'rfq_no', r.rfq_no, 'locale', w.locale);
end;
$$;

-- handle_whatsapp_button（照 20261127000100 的最新定义）：多询价的两个按钮 RFQQ / RFQD，其他一个字都没改
create or replace function public.handle_whatsapp_button(
  p_from text,
  p_from_user_id text,
  p_context_id text,
  p_payload text,
  p_wa_message_id text,
  p_raw jsonb default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_phone text := public.normalize_phone(p_from);
  v_context text := nullif(trim(p_context_id), '');
  v_payload text := trim(coalesce(p_payload, ''));
  v_msg_id uuid;
  v_sender_wholesaler public.wholesalers%rowtype;
  v_sender_shop public.shops%rowtype;
  v_sender_locale public.app_locale;
  v_kind text;
  o public.orders%rowtype;
  v_w public.wholesalers%rowtype;
  v_authorized boolean := false;
  v_status public.order_status;
  v_result text;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;

  if v_phone is not null then
    select * into v_sender_wholesaler from public.wholesalers w
    where v_phone in (w.phone, w.whatsapp_phone) order by w.created_at, w.id limit 1;
    select * into v_sender_shop from public.shops s
    where v_phone in (s.phone, s.whatsapp_phone) order by s.created_at, s.id limit 1;
  end if;
  v_sender_locale := coalesce(v_sender_wholesaler.locale, v_sender_shop.locale);

  insert into public.whatsapp_messages (
    direction, wa_message_id, phone, from_user_id, context_wa_message_id,
    shop_id, wholesaler_id, message_type, body, raw
  )
  values (
    'inbound', nullif(trim(p_wa_message_id), ''), v_phone, nullif(trim(p_from_user_id), ''), v_context,
    v_sender_shop.id, v_sender_wholesaler.id, 'button', p_payload, p_raw
  )
  on conflict (wa_message_id) do nothing
  returning id into v_msg_id;
  if v_msg_id is null then
    return jsonb_build_object('result', 'duplicate');
  end if;

  if v_payload ~ '^RFQ[QD]:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' then
    return public._handle_rfq_button(v_msg_id, v_phone, v_context, v_payload, v_sender_locale);
  end if;

  if v_payload !~ '^(CONFIRM|OOS):[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' then
    return jsonb_build_object('result', 'invalid_payload', 'locale', v_sender_locale);
  end if;
  v_kind := split_part(v_payload, ':', 1);

  select * into o from public.orders where id = split_part(v_payload, ':', 2)::uuid for update;
  if not found then
    return jsonb_build_object('result', 'order_not_found', 'locale', v_sender_locale);
  end if;
  select * into v_w from public.wholesalers where id = o.wholesaler_id;

  if v_phone is not null then
    v_authorized := coalesce(v_phone in (v_w.phone, v_w.whatsapp_phone), false)
      or exists (
        select 1 from public.wholesaler_members m
        join public.profiles p on p.id = m.user_id
        where m.wholesaler_id = o.wholesaler_id and p.phone = v_phone
      );
  elsif v_context is not null then
    v_authorized := exists (
      select 1 from public.whatsapp_messages x
      where x.wa_message_id = v_context
        and x.direction = 'outbound'
        and x.wholesaler_id = o.wholesaler_id
        and x.order_id = o.id
    );
  end if;
  if not v_authorized then
    return jsonb_build_object('result', 'not_authorized', 'locale', v_sender_locale);
  end if;

  update public.whatsapp_messages set order_id = o.id, wholesaler_id = o.wholesaler_id where id = v_msg_id;

  if o.status = 'pending' then
    if v_kind = 'CONFIRM' then
      v_status := public.confirm_order(o.id, '{}', 'whatsapp');
    else
      perform public.set_order_status(o.id, 'out_of_stock', null, 'whatsapp');
      v_status := 'out_of_stock';
    end if;
    v_result := v_status::text;
  else
    v_status := o.status;
    v_result := 'already_' || o.status::text;
  end if;

  return jsonb_build_object('result', v_result, 'order_no', o.order_no, 'status', v_status, 'locale', v_w.locale);
end;
$$;

-- WhatsApp 进来的一条消息（record_whatsapp_message 记好之后）：是不是批发商发来的报价。
-- 批发商的号码、文字 / 照片 / 文件、而且有开着的邀请（quotation / sealed，没说不报）：
--   选 24 小时内按过「我会报价」的那张，没有就最近邀请的那张 → 建一份文件（kind quote）并占一次 AI 用量。
-- 回传 {result: queued | no_open_rfq | duplicate | not_wholesaler | unsupported | quota | not_found, rfq_no, document_id,
--        message_type, body, media_id, locale}
create or replace function public.reserve_whatsapp_quote(p_message_id uuid, p_run_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  m public.whatsapp_messages%rowtype;
  r public.rfqs%rowtype;
  v_locale public.app_locale;
  v_doc uuid;
  v_res jsonb;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if p_run_id is null then
    raise exception 'INVALID_RUN_ID' using errcode = 'P0001';
  end if;
  select * into m from public.whatsapp_messages x where x.id = p_message_id;
  if not found then
    return jsonb_build_object('result', 'not_found');
  end if;
  if m.direction <> 'inbound' or m.wholesaler_id is null then
    return jsonb_build_object('result', 'not_wholesaler');
  end if;
  select w.locale into v_locale from public.wholesalers w where w.id = m.wholesaler_id;
  if exists (select 1 from public.procurement_documents d where d.whatsapp_message_id = m.id) then
    return jsonb_build_object('result', 'duplicate', 'locale', v_locale);
  end if;
  select x.* into r
  from public.rfq_invites i join public.rfqs x on x.id = i.rfq_id
  where i.wholesaler_id = m.wholesaler_id and i.status <> 'declined'
    and x.kind <> 'reverse_auction' and public._rfq_status_now(x) = 'open'
  order by (i.quote_requested_at > now() - interval '24 hours') desc nulls last, i.quote_requested_at desc nulls last,
           i.invited_at desc, x.rfq_no desc
  limit 1;
  if not found then
    return jsonb_build_object('result', 'no_open_rfq', 'locale', v_locale);
  end if;
  if m.message_type not in ('text', 'image', 'document')
     or (m.message_type = 'text' and length(trim(coalesce(m.body, ''))) < 3) then
    return jsonb_build_object('result', 'unsupported', 'rfq_no', r.rfq_no, 'locale', v_locale);
  end if;
  insert into public.procurement_documents (kind, wholesaler_id, rfq_id, invite_wholesaler_id, file_path, file_type,
                                            whatsapp_message_id)
  values ('quote', m.wholesaler_id, r.id, m.wholesaler_id, 'whatsapp/' || m.id::text,
          case m.message_type when 'image' then 'image' when 'document' then 'pdf' end::public.import_file_type, m.id)
  returning id into v_doc;
  v_res := public.reserve_procurement_ai_run('quote', v_doc, null, p_run_id);
  if v_res ->> 'result' <> 'ok' then
    update public.procurement_documents set status = 'failed', error_message = 'TOO_MANY_AI_RUNS' where id = v_doc;
    return v_res || jsonb_build_object('rfq_no', r.rfq_no, 'document_id', v_doc, 'locale', v_locale);
  end if;
  return jsonb_build_object(
    'result', 'queued', 'rfq_id', r.id, 'rfq_no', r.rfq_no, 'document_id', v_doc, 'locale', v_locale,
    'message_type', m.message_type, 'body', m.body,
    'media_id', case when jsonb_typeof(m.raw) = 'object' then m.raw ->> 'media_id' end);
end;
$$;

-- 客服：WhatsApp 发来的报价（AI 草稿）。看过、需要时打电话确认，再用 save_bid_draft / submit_bid 代送
create or replace function public.admin_list_whatsapp_quotes(p_status public.import_status default 'review', p_limit int default 100)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._require_admin();
  return coalesce((
    select jsonb_agg(x.j order by x.created_at desc)
    from (
      select d.created_at, jsonb_build_object(
        'id', d.id, 'status', d.status, 'error_message', d.error_message, 'created_at', d.created_at,
        'rfq_id', r.id, 'rfq_no', r.rfq_no, 'rfq_title', r.title, 'rfq_status', public._rfq_status_now(r),
        'rfq_ends_at', public._rfq_ends_at(r),
        'company_name', c.name, 'wholesaler_id', w.id, 'wholesaler_name', w.name,
        'wholesaler_phone', coalesce(w.whatsapp_phone, w.phone),
        'message_type', m.message_type, 'message_body', m.body,
        'bid', (select public._rfq_bid_json(b) from public.rfq_bids b where b.id = d.result_ref),
        'rfq_lines', (select jsonb_agg(jsonb_build_object('id', l.id, 'line_no', l.line_no, 'description', l.description,
                                                          'unit', l.unit, 'pack_qty', l.pack_qty, 'qty', l.qty) order by l.line_no)
                      from public.rfq_lines l where l.rfq_id = r.id),
        'unmatched', coalesce(d.ai_raw -> 'result' -> 'unmatched', '[]'::jsonb),
        -- 可以改派给这家别张开着的询价
        'other_rfqs', coalesce((
          select jsonb_agg(jsonb_build_object('rfq_id', o.id, 'rfq_no', o.rfq_no, 'title', o.title) order by o.rfq_no)
          from public.rfq_invites i join public.rfqs o on o.id = i.rfq_id
          where i.wholesaler_id = w.id and i.status <> 'declined' and o.id <> r.id
            and o.kind <> 'reverse_auction' and public._rfq_status_now(o) = 'open'), '[]'::jsonb)) as j
      from public.procurement_documents d
      join public.rfqs r on r.id = d.rfq_id
      join public.companies c on c.id = r.company_id
      join public.wholesalers w on w.id = d.invite_wholesaler_id
      left join public.whatsapp_messages m on m.id = d.whatsapp_message_id
      where d.kind = 'quote' and d.whatsapp_message_id is not null and (p_status is null or d.status = p_status)
      order by d.created_at desc
      limit greatest(least(coalesce(p_limit, 100), 500), 1)
    ) x), '[]'::jsonb);
end;
$$;

-- 客服：这份 WhatsApp 报价其实是报另一张询价的 → 改派。旧草稿删掉，文件回到 processing，客服后台再叫一次 AI
create or replace function public.admin_reassign_quote_document(p_document_id uuid, p_rfq_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
  r public.rfqs%rowtype;
begin
  perform public._require_admin();
  select * into d from public.procurement_documents x where x.id = p_document_id and x.kind = 'quote' for update;
  if not found then
    raise exception 'DOCUMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  if d.status not in ('review', 'failed') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = d.status::text;
  end if;
  r := public._rfq_sync(p_rfq_id);
  if r.status <> 'open' or r.kind = 'reverse_auction' then
    raise exception 'RFQ_NOT_OPEN' using errcode = 'P0001', detail = r.status::text;
  end if;
  if not exists (select 1 from public.rfq_invites i
                 where i.rfq_id = r.id and i.wholesaler_id = d.invite_wholesaler_id and i.status <> 'declined') then
    raise exception 'NOT_INVITED' using errcode = 'P0001';
  end if;
  delete from public.rfq_bids b where b.id = d.result_ref and b.status = 'draft';
  update public.procurement_documents set
    rfq_id = r.id, status = 'processing', error_message = null, result_ref = null, ai_raw = null
  where id = d.id returning * into d;
  insert into public.audit_logs (actor_id, acting_for_wholesaler_id, acting_for_company_id, action, table_name, record_id)
  values (auth.uid(), d.invite_wholesaler_id, r.company_id, 'admin_reassign_quote_document', 'procurement_documents', d.id::text);
  return public._procurement_doc_json(d);
end;
$$;

-- 客服：询价监看（全部公司）
create or replace function public.admin_list_rfqs(
  p_status public.rfq_status default null, p_search text default null, p_limit int default 100)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._require_admin();
  return coalesce((
    select jsonb_agg(public._rfq_row_json(x) || jsonb_build_object(
      'company_name', (select c.name from public.companies c where c.id = x.company_id),
      'best_total_sen', (select min(b.total_sen) from public.rfq_bids b where b.rfq_id = x.id and b.status in ('submitted', 'awarded')),
      'extensions_used', x.extensions_used) order by x.created_at desc, x.id desc)
    from (
      select r.* from public.rfqs r join public.companies c on c.id = r.company_id
      where (p_status is null or public._rfq_status_now(r) = p_status)
        and (nullif(trim(p_search), '') is null
             or r.rfq_no ilike '%' || trim(p_search) || '%' or r.title ilike '%' || trim(p_search) || '%'
             or c.name ilike '%' || trim(p_search) || '%')
      order by r.created_at desc, r.id desc
      limit greatest(least(coalesce(p_limit, 100), 500), 1)
    ) x), '[]'::jsonb);
end;
$$;

-- 批发商的采购首页（照 20261204000100）：counts 多 rfqs、rfq_invites、rfq_counters
create or replace function public.get_seller_procurement_home(p_wholesaler_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_to_invoice jsonb;
  v_statements jsonb;
  v_payments jsonb;
  v_credit jsonb;
begin
  perform public._require_wholesaler_member(p_wholesaler_id);
  select coalesce(jsonb_agg(x.row order by x.received_at nulls last, x.po_no), '[]'::jsonb) into v_to_invoice
  from (
    select public._purchase_order_row_json(po) || jsonb_build_object(
             'company_name', c.name,
             'uninvoiced_sen', (select coalesce(sum((l.accepted_qty - l.open_qty)::bigint * l.unit_price_sen), 0)
                                from public._po_lines(po.id) l where l.accepted_qty > l.open_qty)) as row,
           po.received_at, po.po_no
    from public.purchase_orders po
    join public.companies c on c.id = po.company_id
    where po.wholesaler_id = p_wholesaler_id and po.status in ('partially_received', 'received', 'closed')
      and exists (select 1 from public._po_lines(po.id) l where l.accepted_qty > l.open_qty)
    limit 100
  ) x;
  select coalesce(jsonb_agg(public._supplier_statement_row_json(st) order by st.period_month desc, st.statement_no), '[]'::jsonb)
  into v_statements
  from public.supplier_statements st where st.wholesaler_id = p_wholesaler_id and st.status = 'issued';
  select coalesce(jsonb_agg(public._supplier_payment_json(p) order by p.created_at), '[]'::jsonb) into v_payments
  from public.supplier_payments p
  where p.wholesaler_id = p_wholesaler_id and p.confirmed_at is null and p.disputed_at is null;
  select coalesce(jsonb_agg(public._credit_terms_json(t) order by t.requested_at), '[]'::jsonb) into v_credit
  from public.company_supplier_terms t where t.wholesaler_id = p_wholesaler_id and t.pending_credit_days is not null;
  return jsonb_build_object(
    'to_invoice', v_to_invoice,
    'statements', v_statements,
    'payments_to_confirm', v_payments,
    'credit_requests', v_credit,
    'counts', jsonb_build_object(
      'to_invoice', jsonb_array_length(v_to_invoice),
      'invoice_drafts', (select count(*) from public.supplier_invoices si
                         where si.wholesaler_id = p_wholesaler_id and si.status = 'draft' and si.source <> 'company_upload'),
      'invoice_issues', (select count(*) from public.supplier_invoices si
                         where si.wholesaler_id = p_wholesaler_id and si.status in ('exception', 'disputed')),
      'statements', jsonb_array_length(v_statements),
      'payments_to_confirm', jsonb_array_length(v_payments),
      'credit_requests', jsonb_array_length(v_credit),
      -- 第 4 期：等我报价的询价（含进行中的竞价、等我回的还价）
      'rfqs', jsonb_array_length(public.list_seller_rfqs(p_wholesaler_id, 'open')),
      -- 被邀请过的询价（不管有没有结果）：有就在首页显示「询价」
      'rfq_invites', (select count(*) from public.rfq_invites i join public.rfqs q on q.id = i.rfq_id
                      where i.wholesaler_id = p_wholesaler_id and q.status <> 'draft'),
      'rfq_counters', (select count(*) from public.rfq_counters c
                       where c.wholesaler_id = p_wholesaler_id and c.status = 'open' and c.expires_at > now())));
end;
$$;

-- =============================================================================
-- H. 定时任务、通知、Realtime
-- =============================================================================

-- 每分钟：
--   1. scheduled 到时间 → open；open 过截止 / 结束 → closed（通知公司 admin）
--   2. 竞价开始前 15 分钟通知被邀请的批发商（一次）
--   3. 还价过了 48 小时没回 → expired
--   4. 截止了的询价里，过了 valid_until 还没中标的报价 → expired
create or replace function public.run_procurement_minutely()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  x record;
  w record;
  v_synced int := 0;
  v_starting int := 0;
  v_counters int;
  v_bids int;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  for x in select r.id from public.rfqs r
           where r.status in ('scheduled', 'open') and public._rfq_status_now(r) <> r.status order by r.created_at loop
    perform public._rfq_sync(x.id);
    v_synced := v_synced + 1;
  end loop;

  for x in select r.* from public.rfqs r
           where r.status = 'scheduled' and r.starting_notified_at is null
             and r.auction_starts_at <= now() + interval '15 minutes'
           for update skip locked loop
    update public.rfqs set starting_notified_at = now() where id = x.id;
    for w in select i.wholesaler_id from public.rfq_invites i where i.rfq_id = x.id and i.status <> 'declined' loop
      perform public._notify_wholesaler(w.wholesaler_id, x.company_id, 'auction_starting', jsonb_build_object(
        'rfq_id', x.id, 'rfq_no', x.rfq_no, 'title', x.title, 'starts_at', x.auction_starts_at, 'ends_at', x.auction_ends_at));
    end loop;
    v_starting := v_starting + 1;
  end loop;

  with e as (
    update public.rfq_counters c set status = 'expired' where c.status = 'open' and c.expires_at <= now() returning c.rfq_id
  )
  select count(*)::int into v_counters from e;
  insert into public.rfq_events (rfq_id, wholesaler_id, action, data)
  select c.rfq_id, c.wholesaler_id, 'counter_expired', jsonb_build_object('counter_round', c.counter_round)
  from public.rfq_counters c
  where c.status = 'expired' and c.expires_at > now() - interval '2 minutes' and c.responded_at is null
    and not exists (select 1 from public.rfq_events e2 where e2.rfq_id = c.rfq_id and e2.action = 'counter_expired'
                    and e2.wholesaler_id = c.wholesaler_id and (e2.data ->> 'counter_round')::int = c.counter_round);

  with e as (
    update public.rfq_bids b set status = 'expired'
    from public.rfqs r
    where r.id = b.rfq_id and r.status = 'closed' and b.status = 'submitted' and b.valid_until < public.today_myt()
      and not public._rfq_pending_award(r.id)
    returning b.rfq_id
  )
  select count(*)::int into v_bids from e;
  return jsonb_build_object('synced', v_synced, 'auction_starting', v_starting, 'counters_expired', v_counters,
                            'bids_expired', v_bids);
end;
$$;

-- 定时任务（同名更新；照 20261204000100）：多一个每分钟的 procurement-minutely
create or replace function public._schedule_procurement_jobs()
returns boolean
language plpgsql
set search_path = ''
as $$
begin
  if to_regprocedure('cron.schedule(text,text,text)') is null then
    return false;
  end if;
  perform cron.schedule('procurement-daily', '40 16 * * *',
    'select public.run_procurement_daily(); select public.run_company_billing_daily();');
  perform cron.schedule('procurement-docs-sweep', '*/5 * * * *', 'select public.fail_stuck_procurement_docs()');
  perform cron.schedule('procurement-minutely', '* * * * *', 'select public.run_procurement_minutely()');
  return true;
end;
$$;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform public._schedule_procurement_jobs();
  else
    raise notice 'pg_cron 不可用，跳过定时任务';
  end if;
end;
$$;

-- 只用推送的通知（照 20261204000100）：多这一期的还价、竞价快开始 / 延长 / 名次掉了。
-- rfq_invite、rfq_result 不在这里：没装 App 的批发商用 WhatsApp 模板（rfq_invite_v1、rfq_result_v1）
create or replace function public._push_only_event(p_event_type text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(p_event_type, '') in (
    'daily_summary', 'order_unconfirmed',
    'invoice_issued', 'invoice_due_soon', 'invoice_overdue', 'subscription_ending', 'payment_received',
    'grn_posted', 'po_closed_short', 'invoice_approved', 'invoice_disputed', 'statement_issued',
    'supplier_payment_recorded', 'credit_terms_requested',
    'rfq_counter', 'auction_starting', 'auction_extended', 'auction_outbid');
$$;

-- Realtime：竞价看板
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.rfq_live_status;
  else
    raise notice '没有 supabase_realtime publication，跳过';
  end if;
end;
$$;

-- =============================================================================
-- I. RLS：全部表只开 select，新增 / 修改全部走函数。
--   公司：询价、行、邀请、中标、时间线 → admin / finance、从自己申请单来的 requester。
--         报价、报价行、还价 → **没有规则**（读不到）：只能用 get_rfq / get_rfq_comparison，sealed 才守得住
--   批发商：自己的报价、报价行、还价；询价本身读不到（只能 get_seller_rfq，才不会看到 target 价钱和别家）
--   实时看板：公司 admin / finance、被邀请的批发商
-- =============================================================================

alter table public.rfqs enable row level security;
alter table public.rfq_lines enable row level security;
alter table public.rfq_invites enable row level security;
alter table public.rfq_bids enable row level security;
alter table public.rfq_bid_lines enable row level security;
alter table public.rfq_counters enable row level security;
alter table public.rfq_awards enable row level security;
alter table public.rfq_award_lines enable row level security;
alter table public.rfq_live_status enable row level security;
alter table public.rfq_events enable row level security;

do $$
declare
  t text;
begin
  foreach t in array array[
    'rfqs', 'rfq_lines', 'rfq_invites', 'rfq_bids', 'rfq_bid_lines', 'rfq_counters', 'rfq_awards', 'rfq_award_lines',
    'rfq_live_status', 'rfq_events'
  ] loop
    execute format(
      'create policy "admin: read" on public.%I for select to authenticated using ((select public.is_admin()))', t);
  end loop;
end;
$$;

create policy "company: read rfqs" on public.rfqs for select to authenticated
  using (public.can_view_rfq(id));
create policy "company: read rfq lines" on public.rfq_lines for select to authenticated
  using (public.can_view_rfq(rfq_id));
create policy "company: read rfq invites" on public.rfq_invites for select to authenticated
  using (public.can_view_rfq(rfq_id));
create policy "company: read rfq awards" on public.rfq_awards for select to authenticated
  using (public.can_view_rfq(rfq_id));
create policy "company: read rfq award lines" on public.rfq_award_lines for select to authenticated
  using (exists (select 1 from public.rfq_awards a where a.id = award_id and public.can_view_rfq(a.rfq_id)));
create policy "seller: read own bids" on public.rfq_bids for select to authenticated
  using (public.is_wholesaler_member(wholesaler_id));
create policy "seller: read own bid lines" on public.rfq_bid_lines for select to authenticated
  using (exists (select 1 from public.rfq_bids b where b.id = bid_id and public.is_wholesaler_member(b.wholesaler_id)));
create policy "seller: read own counters" on public.rfq_counters for select to authenticated
  using (public.is_wholesaler_member(wholesaler_id));
create policy "company admin finance: read live status" on public.rfq_live_status for select to authenticated
  using (exists (select 1 from public.rfqs r where r.id = rfq_id and public.has_company_role(r.company_id, '{admin,finance}')));
create policy "invited seller: read live status" on public.rfq_live_status for select to authenticated
  using (public.is_rfq_invited(rfq_id));

-- =============================================================================
-- J. 函数权限
-- =============================================================================

revoke execute on function
  public._rfq_status_now(public.rfqs),
  public._rfq_ends_at(public.rfqs),
  public._rfq_event(uuid, text, uuid, jsonb),
  public._rfq_live_refresh(uuid),
  public._rfq_rank(uuid, uuid),
  public._rfq_close(uuid, text),
  public._rfq_sync(uuid),
  public._rfq_access(public.rfqs),
  public.can_view_rfq(uuid),
  public.is_rfq_invited(uuid),
  public._rfq_prices_visible(public.rfqs),
  public._rfq_pending_award(uuid),
  public._rfq_bid_lines_json(uuid),
  public._rfq_bid_json(public.rfq_bids, boolean),
  public._rfq_counter_json(public.rfq_counters),
  public._rfq_row_json(public.rfqs),
  public._rfq_apply(uuid, jsonb, jsonb),
  public.create_rfq(uuid, uuid, public.rfq_kind, text, jsonb, jsonb),
  public._require_rfq_admin(uuid),
  public.update_rfq(uuid, jsonb, jsonb),
  public.create_rfq_from_requisition(uuid, public.rfq_kind),
  public.suggest_rfq_suppliers(uuid, int),
  public._rfq_notify_invite(uuid, uuid),
  public.set_rfq_invites(uuid, uuid[]),
  public.publish_rfq(uuid),
  public.close_rfq(uuid),
  public.reopen_rfq(uuid, timestamptz),
  public.cancel_rfq(uuid, text),
  public.get_rfq(uuid),
  public.get_rfq_comparison(uuid),
  public.list_rfqs(uuid, public.rfq_status[], int, text),
  public._require_rfq_invite(uuid, uuid),
  public._rfq_current_bid(uuid, uuid),
  public.list_seller_rfqs(uuid, text),
  public.get_seller_rfq(uuid, uuid),
  public._bid_recalc(uuid),
  public._save_bid_draft(uuid, uuid, jsonb, text, uuid),
  public.save_bid_draft(uuid, uuid, jsonb),
  public._submit_bid(uuid),
  public.submit_bid(uuid),
  public.withdraw_bid(uuid),
  public.decline_rfq(uuid, uuid, text),
  public.place_auction_bid(uuid, uuid, jsonb, int),
  public.send_counter_offer(uuid, uuid, uuid, jsonb, text),
  public._require_open_counter(uuid),
  public.accept_counter(uuid),
  public.reject_counter(uuid, text),
  public._issue_award_orders(uuid),
  public._after_final_approval(uuid, public.requisition_status),
  public.requisitions_rfq_award_sync(),
  public.purchase_orders_rfq_cancel(),
  public.award_rfq(uuid, jsonb, text),
  public._procurement_doc_json(public.procurement_documents),
  public._can_access_procurement_doc(public.procurement_documents),
  public.create_quote_document(uuid, uuid, text, public.import_file_type, boolean),
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.get_procurement_doc_context(uuid),
  public._apply_quote_doc(uuid, jsonb, jsonb),
  public.apply_procurement_doc(uuid, jsonb, jsonb),
  public.record_buyer_uploaded_bid(uuid, uuid, uuid),
  public._handle_rfq_button(uuid, text, text, text, public.app_locale),
  public.handle_whatsapp_button(text, text, text, text, text, jsonb),
  public.reserve_whatsapp_quote(uuid, uuid),
  public.admin_list_whatsapp_quotes(public.import_status, int),
  public.admin_reassign_quote_document(uuid, uuid),
  public.admin_list_rfqs(public.rfq_status, text, int),
  public.get_seller_procurement_home(uuid),
  public.run_procurement_minutely(),
  public._schedule_procurement_jobs(),
  public._push_only_event(text)
from public, anon, authenticated;

revoke execute on function public._schedule_procurement_jobs() from service_role;

-- RLS 规则要用到的
grant execute on function public.can_view_rfq(uuid), public.is_rfq_invited(uuid) to authenticated;

-- App / 网页（函数里面再检查角色）
grant execute on function
  public.create_rfq(uuid, uuid, public.rfq_kind, text, jsonb, jsonb),
  public.update_rfq(uuid, jsonb, jsonb),
  public.create_rfq_from_requisition(uuid, public.rfq_kind),
  public.suggest_rfq_suppliers(uuid, int),
  public.set_rfq_invites(uuid, uuid[]),
  public.publish_rfq(uuid),
  public.close_rfq(uuid),
  public.reopen_rfq(uuid, timestamptz),
  public.cancel_rfq(uuid, text),
  public.get_rfq(uuid),
  public.get_rfq_comparison(uuid),
  public.list_rfqs(uuid, public.rfq_status[], int, text),
  public.list_seller_rfqs(uuid, text),
  public.get_seller_rfq(uuid, uuid),
  public.save_bid_draft(uuid, uuid, jsonb),
  public.submit_bid(uuid),
  public.withdraw_bid(uuid),
  public.decline_rfq(uuid, uuid, text),
  public.place_auction_bid(uuid, uuid, jsonb, int),
  public.send_counter_offer(uuid, uuid, uuid, jsonb, text),
  public.accept_counter(uuid),
  public.reject_counter(uuid, text),
  public.award_rfq(uuid, jsonb, text),
  public.create_quote_document(uuid, uuid, text, public.import_file_type, boolean),
  public.record_buyer_uploaded_bid(uuid, uuid, uuid),
  public.admin_list_whatsapp_quotes(public.import_status, int),
  public.admin_reassign_quote_document(uuid, uuid),
  public.admin_list_rfqs(public.rfq_status, text, int),
  public.get_seller_procurement_home(uuid)
to authenticated;

-- 服务器（whatsapp-webhook、parse-procurement-doc、定时任务）
grant execute on function
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.get_procurement_doc_context(uuid),
  public.apply_procurement_doc(uuid, jsonb, jsonb),
  public.handle_whatsapp_button(text, text, text, text, text, jsonb),
  public.reserve_whatsapp_quote(uuid, uuid),
  public.run_procurement_minutely()
to service_role;
