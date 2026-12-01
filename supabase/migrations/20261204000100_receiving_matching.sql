-- =============================================================================
-- 第八步第 3 期：收货、发票、三方对账、赊账、月结单（docs/08-procurement-spec.md 第 3.4、4.2、4.3、4.4、7.3、16 节）
--
--   A. 新表：收货单和行、赊账条件、批发商发票和行、月结单和行、付款记录、给 AI 读的文件
--   B. 小工具：采购单每一行的订 / 收 / 开票数量、赊账额度用了多少
--   C. 佣金：有采购单的订单在 delivered 时不建佣金；采购单第一次到 received 时按实收货价建一条
--   D. 收货单：post_goods_receipt、void_goods_receipt、close_po_short、close_purchase_order
--   E. 发票和三方对账：_match_invoice、create_invoice_from_po、save / submit / approve / dispute / void、读、列表
--   F. 赊账：request / respond / revoke、列表；发采购单时快照天数、检查额度（CREDIT_LIMIT_EXCEEDED）
--   G. 月结单和付款：generate_supplier_statements、record / confirm / dispute 付款
--   H. 扩充旧函数：get_purchase_order、采购单列表的一行、预算（已收货看收货单）、get_company_context；批发商的采购首页
--   I. AI 读发票 / 送货单（parse-procurement-doc）：文件、占位和用量、给 AI 的采购单行、写回草稿、失败、卡住的
--   J. 定时任务 run_procurement_daily（自动收货、关采购单、到期提醒、月结单）、只推送的通知
--   K. RLS、Storage
--   L. 函数权限
--
-- 规则：
--   * 平台不经手货款：赊账、月结单、付款都只是记录。
--   * AI 只写草稿：发票草稿要人按送出，收货单只是画面预填；AI 回传的数字在这里重新检查。
--   * 小店的订单（没有采购单）完全照旧：佣金在 delivered 时建。
-- =============================================================================

-- =============================================================================
-- A. 表
-- =============================================================================

alter table public.purchase_orders
  add column short_closed_at timestamptz,          -- 「剩下的不要了」
  add column short_close_reason text;

-- 收货单：一送出就定（posted），只有 admin 可以作废（void）
create table public.goods_receipts (
  id uuid primary key default gen_random_uuid(),
  grn_no text not null unique,                     -- 例：GR2612-00012
  purchase_order_id uuid not null references public.purchase_orders (id),
  shop_id uuid not null references public.shops (id),
  status public.grn_status not null default 'posted',
  received_by uuid references public.profiles (id) on delete set null,   -- 空 = 系统自动
  received_at timestamptz not null default now(),
  delivery_order_no text check (length(delivery_order_no) <= 60),
  photo_paths text[] not null default '{}',
  note text check (length(note) <= 500),
  is_auto boolean not null default false,
  voided_by uuid references public.profiles (id) on delete set null,
  voided_at timestamptz,
  void_reason text,
  created_at timestamptz not null default now()
);
create index goods_receipts_po_idx on public.goods_receipts (purchase_order_id, received_at);
create index goods_receipts_shop_idx on public.goods_receipts (shop_id, received_at desc);

create table public.goods_receipt_lines (
  id uuid primary key default gen_random_uuid(),
  grn_id uuid not null references public.goods_receipts (id) on delete cascade,
  order_item_id uuid not null references public.order_items (id),
  received_qty int not null check (received_qty > 0),
  accepted_qty int not null check (accepted_qty >= 0),
  rejected_qty int not null default 0 check (rejected_qty >= 0),
  reject_reason text check (reject_reason in ('damaged', 'wrong_item', 'expired', 'quality', 'other')),
  note text check (length(note) <= 300),
  unique (grn_id, order_item_id),
  check (received_qty = accepted_qty + rejected_qty),
  check (rejected_qty = 0 or reject_reason is not null)
);
create index goods_receipt_lines_item_idx on public.goods_receipt_lines (order_item_id);

-- 赊账条件：每对（公司、批发商）一行。status = 现在生效的状态；pending_* = 公司提出、等批发商回的新条件
create table public.company_supplier_terms (
  company_id uuid not null references public.companies (id) on delete cascade,
  wholesaler_id uuid not null references public.wholesalers (id) on delete cascade,
  credit_days int not null default 0 check (credit_days in (0, 7, 14, 30, 45, 60)),
  credit_limit_sen int check (credit_limit_sen > 0),
  status public.terms_status not null default 'requested',
  pending_credit_days int check (pending_credit_days in (0, 7, 14, 30, 45, 60)),
  pending_credit_limit_sen int check (pending_credit_limit_sen > 0),
  requested_by uuid references public.profiles (id) on delete set null,
  requested_at timestamptz,
  decided_by uuid references public.profiles (id) on delete set null,
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (company_id, wholesaler_id)
);
create index company_supplier_terms_wholesaler_idx on public.company_supplier_terms (wholesaler_id);

create table public.supplier_statements (
  id uuid primary key default gen_random_uuid(),
  statement_no text not null unique,               -- 例：ST2612-0001
  company_id uuid not null references public.companies (id),
  wholesaler_id uuid not null references public.wholesalers (id),
  period_month date not null check (extract(day from period_month) = 1),
  invoice_count int not null default 0,
  total_sen bigint not null default 0,
  paid_sen bigint not null default 0,
  due_sen bigint not null default 0,
  status public.statement_status not null default 'issued',
  issued_at timestamptz not null default now(),
  settled_at timestamptz,
  pdf_path text,
  unique (company_id, wholesaler_id, period_month)
);
create index supplier_statements_wholesaler_idx on public.supplier_statements (wholesaler_id, period_month desc);

-- 批发商的发票（跟采购单、收货单逐行对）
create table public.supplier_invoices (
  id uuid primary key default gen_random_uuid(),
  wholesaler_id uuid not null references public.wholesalers (id),
  company_id uuid not null references public.companies (id),
  purchase_order_id uuid not null references public.purchase_orders (id),
  invoice_no text check (length(trim(invoice_no)) between 1 and 40),     -- 批发商自己的号码；草稿可以先空着
  invoice_date date not null,
  due_date date not null,
  goods_sen int not null default 0 check (goods_sen >= 0),
  shipping_sen int not null default 0 check (shipping_sen >= 0),
  tax_sen int not null default 0 check (tax_sen >= 0),
  total_sen int not null default 0 check (total_sen >= 0),
  einvoice_uuid text check (length(einvoice_uuid) <= 80),
  file_path text,
  source text not null check (source in ('seller_app', 'company_upload', 'admin', 'from_grn')),
  status public.supplier_invoice_status not null default 'draft',
  match jsonb,
  exception_note text,
  approved_by uuid references public.profiles (id) on delete set null,
  approved_at timestamptz,
  dispute_reason text,
  void_reason text,
  statement_id uuid references public.supplier_statements (id) on delete set null,
  paid_sen int not null default 0 check (paid_sen >= 0),
  due_reminded_at timestamptz,
  submitted_at timestamptz,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- 同一家批发商的发票号码不能重复（作废的不算，可以用同一个号码重开）
create unique index supplier_invoices_no_idx on public.supplier_invoices (wholesaler_id, invoice_no)
  where status <> 'void' and invoice_no is not null;
create index supplier_invoices_company_idx on public.supplier_invoices (company_id, created_at desc, id desc);
create index supplier_invoices_wholesaler_idx on public.supplier_invoices (wholesaler_id, created_at desc, id desc);
create index supplier_invoices_po_idx on public.supplier_invoices (purchase_order_id);

create table public.supplier_invoice_lines (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.supplier_invoices (id) on delete cascade,
  line_no int not null,
  order_item_id uuid references public.order_items (id) on delete set null,
  description text not null check (length(trim(description)) between 1 and 300),
  qty int not null check (qty > 0 and qty <= 100000),
  unit_price_sen int not null check (unit_price_sen >= 0),
  line_total_sen int generated always as (unit_price_sen * qty) stored,
  result public.match_result,
  unique (invoice_id, line_no)
);
create index supplier_invoice_lines_item_idx on public.supplier_invoice_lines (order_item_id);

create table public.supplier_statement_lines (
  id uuid primary key default gen_random_uuid(),
  statement_id uuid not null references public.supplier_statements (id) on delete cascade,
  invoice_id uuid not null references public.supplier_invoices (id),
  amount_sen int not null,                         -- 月结单发出时这张发票还欠多少
  due_date date not null,
  unique (statement_id, invoice_id)
);
create index supplier_statement_lines_invoice_idx on public.supplier_statement_lines (invoice_id);

-- 付款记录（钱是公司和批发商自己转的；这里只记）
create table public.supplier_payments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id),
  wholesaler_id uuid not null references public.wholesalers (id),
  statement_id uuid references public.supplier_statements (id) on delete set null,
  amount_sen int not null check (amount_sen > 0),
  paid_on date not null,
  reference text check (length(reference) <= 120),
  recorded_by uuid references public.profiles (id) on delete set null,
  confirmed_by uuid references public.profiles (id) on delete set null,
  confirmed_at timestamptz,
  disputed_at timestamptz,
  dispute_reason text,
  unallocated_sen int not null default 0,          -- 确认时扣完全部已批发票还剩的（多付了）
  created_at timestamptz not null default now()
);
create index supplier_payments_company_idx on public.supplier_payments (company_id, created_at desc);
create index supplier_payments_wholesaler_idx on public.supplier_payments (wholesaler_id, created_at desc);

-- 上传给 AI 读的文件（这一期：发票、送货单；第 4 期加报价单）
create table public.procurement_documents (
  id uuid primary key default gen_random_uuid(),
  kind public.proc_doc_kind not null,
  company_id uuid references public.companies (id) on delete cascade,      -- 上传的那一方（二选一）
  wholesaler_id uuid references public.wholesalers (id) on delete cascade,
  purchase_order_id uuid references public.purchase_orders (id) on delete cascade,
  rfq_id uuid,                                     -- 第 4 期
  invite_wholesaler_id uuid,                       -- 第 4 期
  file_path text not null,
  file_type public.import_file_type not null,
  status public.import_status not null default 'processing',
  ai_raw jsonb,
  error_message text,
  result_ref uuid,                                 -- 建出来的发票草稿
  whatsapp_message_id uuid,                        -- 第 4 期
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((company_id is null) <> (wholesaler_id is null))
);
create index procurement_documents_company_idx on public.procurement_documents (company_id, created_at desc);
create index procurement_documents_wholesaler_idx on public.procurement_documents (wholesaler_id, created_at desc);

create trigger company_supplier_terms_updated_at before update on public.company_supplier_terms
  for each row execute function public.set_updated_at();
create trigger supplier_invoices_updated_at before update on public.supplier_invoices
  for each row execute function public.set_updated_at();
create trigger procurement_documents_updated_at before update on public.procurement_documents
  for each row execute function public.set_updated_at();

-- =============================================================================
-- B. 小工具
-- =============================================================================

-- 采购单每一行：订的数量、已接受、已拒收（没作废的收货单）、开票数量
--   open_qty     = 全部没作废的发票（包括草稿）：「用收货数量开发票」用它，避免重复开
--   billed_qty   = 已送出的发票（不含草稿、作废）
--   approved_qty = 已批 / 已付的发票
create or replace function public._po_lines(p_po_id uuid)
returns table (
  order_item_id uuid, name text, unit public.sell_unit, pack_qty int, unit_price_sen int, ordered_qty int,
  is_out_of_stock boolean, accepted_qty int, rejected_qty int, open_qty int, billed_qty int, approved_qty int)
language sql
stable
security definer
set search_path = ''
as $$
  select i.id, i.name_snapshot, i.unit_snapshot, i.pack_qty_snapshot, i.unit_price_sen, i.qty, i.is_out_of_stock,
         coalesce(g.accepted, 0)::int, coalesce(g.rejected, 0)::int,
         coalesce(v.open_qty, 0)::int, coalesce(v.billed, 0)::int, coalesce(v.approved, 0)::int
  from public.purchase_orders po
  join public.order_items i on i.order_id = po.order_id
  left join lateral (
    select sum(gl.accepted_qty) as accepted, sum(gl.rejected_qty) as rejected
    from public.goods_receipt_lines gl
    join public.goods_receipts gr on gr.id = gl.grn_id
    where gl.order_item_id = i.id and gr.status = 'posted'
  ) g on true
  left join lateral (
    select sum(il.qty) filter (where si.status <> 'void') as open_qty,
           sum(il.qty) filter (where si.status not in ('void', 'draft')) as billed,
           sum(il.qty) filter (where si.status in ('approved', 'paid')) as approved
    from public.supplier_invoice_lines il
    join public.supplier_invoices si on si.id = il.invoice_id
    where il.order_item_id = i.id and si.purchase_order_id = po.id
  ) v on true
  where po.id = p_po_id;
$$;

-- 这家公司欠这家批发商多少（赊账额度用）：已批没付清的发票 + 发出了还没开（批）发票的采购单
create or replace function public._credit_exposure(p_company_id uuid, p_wholesaler_id uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select sum(greatest(si.total_sen - si.paid_sen, 0)::bigint)
    from public.supplier_invoices si
    where si.company_id = p_company_id and si.wholesaler_id = p_wholesaler_id and si.status = 'approved'
  ), 0) + coalesce((
    select sum(greatest(
      case when po.status = 'received' then po.accepted_value_sen + po.shipping_fee_sen else o.total_sen end
      - coalesce((select sum(si.total_sen) from public.supplier_invoices si
                  where si.purchase_order_id = po.id and si.status in ('approved', 'paid')), 0), 0)::bigint)
    from public.purchase_orders po
    join public.orders o on o.id = po.order_id
    where po.company_id = p_company_id and po.wholesaler_id = p_wholesaler_id
      and po.status in ('issued', 'acknowledged', 'partially_received', 'received')
  ), 0);
$$;

-- 给批发商排一条通知（payload 多 company_name）
create or replace function public._notify_wholesaler(p_wholesaler_id uuid, p_company_id uuid, p_event_type text, p_payload jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (wholesaler_id, event_type, payload)
  select p_wholesaler_id, p_event_type,
         coalesce(p_payload, '{}'::jsonb) || jsonb_build_object('company_id', c.id, 'company_name', c.name)
  from public.companies c where c.id = p_company_id;
$$;

-- 是这家批发商的人，或客服；否则 NOT_ALLOWED
create or replace function public._require_wholesaler_member(p_wholesaler_id uuid)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'NOT_LOGGED_IN' using errcode = '42501';
  end if;
  if not exists (select 1 from public.wholesalers w where w.id = p_wholesaler_id) then
    raise exception 'WHOLESALER_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not (public.is_admin() or public.is_wholesaler_member(p_wholesaler_id)) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
end;
$$;

-- 客服代批发商操作：写一行 audit_logs（不是客服就不写）
create or replace function public._wholesaler_audit(p_action text, p_table text, p_record_id text, p_wholesaler_id uuid, p_company_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.audit_logs (actor_id, acting_for_wholesaler_id, acting_for_company_id, action, table_name, record_id)
  select auth.uid(), p_wholesaler_id, p_company_id, p_action, p_table, p_record_id
  where public.is_admin();
$$;

-- =============================================================================
-- C. 佣金：公司订单按实收的货算，在收货完成时建
-- =============================================================================

-- orders_after_change（照 20261125000700 的最新定义）：只多一个条件——有采购单的订单在 delivered 时不建佣金
-- （采购单第一次到 received 时由 _po_refresh 建，按实收货价）。小店的订单一个字都没变。
create or replace function public.orders_after_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_shop_name text;
  v_wholesaler_name text;
  v_oos int;
begin
  select s.name into v_shop_name from public.shops s where s.id = new.shop_id;
  select w.name into v_wholesaler_name from public.wholesalers w where w.id = new.wholesaler_id;

  if tg_op = 'INSERT' then
    insert into public.notifications (wholesaler_id, event_type, payload)
    values (new.wholesaler_id, 'order_new', jsonb_build_object(
      'order_id', new.id, 'order_no', new.order_no, 'shop_name', v_shop_name,
      'total_sen', new.total_sen, 'expected_delivery_date', new.expected_delivery_date));
    return null;
  end if;

  if new.status is distinct from old.status then
    if new.status = 'cancelled' then
      insert into public.notifications (wholesaler_id, event_type, payload)
      values (new.wholesaler_id, 'order_cancelled', jsonb_build_object(
        'order_id', new.id, 'order_no', new.order_no, 'shop_name', v_shop_name,
        'reason', new.cancel_reason));
    else
      select count(*) into v_oos from public.order_items i where i.order_id = new.id and i.is_out_of_stock;
      insert into public.notifications (shop_id, event_type, payload)
      values (new.shop_id, 'order_status_changed', jsonb_build_object(
        'order_id', new.id, 'order_no', new.order_no, 'status', new.status,
        'wholesaler_name', v_wholesaler_name, 'total_sen', new.total_sen,
        'out_of_stock_count', v_oos));
    end if;

    if new.status = 'delivered'
       and not exists (select 1 from public.purchase_orders po where po.order_id = new.id) then
      insert into public.commission_records (
        order_id, wholesaler_id, period_month, base_amount_sen, rate, rate_source, commission_sen
      )
      select
        new.id,
        new.wholesaler_id,
        date_trunc('month', coalesce(new.delivered_at, now()) at time zone 'Asia/Kuala_Lumpur')::date,
        new.goods_subtotal_sen,
        r.rate,
        r.rate_source,
        round(new.goods_subtotal_sen * r.rate)::int
      from public.commission_rate_for(new.wholesaler_id) r
      on conflict (order_id) do nothing;
    end if;
  end if;
  return null;
end;
$$;

-- 收货单 / 发票变了之后重算采购单：
--   accepted_value_sen = 没作废的收货单接受的数量 × 采购单价
--   状态：每一行（不算缺货的）接受 + 拒收 ≥ 订的数量，或「剩下的不要了」→ received；有收货单 → partially_received；
--         收货单都作废了 → 回到 acknowledged
--   第一次到 received：订单还没 delivered 就改成 delivered（内部调用）；建一条佣金（base = 实收货价，不含运费；
--     一张订单只有一条：on conflict do nothing，所以第 2 期已经在 delivered 时建过的旧订单不会再算一次）
--   收货单作废、离开 received：还没进佣金账单的那条佣金删掉，再收完时重建（已经进账单的留着，不重复算）
--   received 而且每行已批发票数量 ≥ 接受的数量 → closed
create or replace function public._po_refresh(p_po_id uuid)
returns public.po_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  o public.orders%rowtype;
  v_new public.po_status;
  v_accepted bigint;
  v_lines int;
  v_done int;
  v_any boolean;
  v_invoiced bigint;
  v_all_approved boolean;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found or po.status in ('cancelled', 'closed', 'issued') then
    return po.status;
  end if;
  select * into o from public.orders where id = po.order_id for update;

  select coalesce(sum(l.accepted_qty::bigint * l.unit_price_sen), 0),
         count(*) filter (where not l.is_out_of_stock),
         count(*) filter (where not l.is_out_of_stock and l.accepted_qty + l.rejected_qty >= l.ordered_qty),
         coalesce(bool_and(l.approved_qty >= l.accepted_qty), true)
  into v_accepted, v_lines, v_done, v_all_approved
  from public._po_lines(po.id) l;
  v_any := exists (select 1 from public.goods_receipts g where g.purchase_order_id = po.id and g.status = 'posted');
  select coalesce(sum(si.total_sen::bigint), 0) into v_invoiced
  from public.supplier_invoices si
  where si.purchase_order_id = po.id and si.status in ('matched', 'exception', 'approved', 'disputed', 'paid');

  v_new := case
    when po.short_closed_at is not null or (v_lines > 0 and v_done = v_lines) then 'received'
    when v_any then 'partially_received'
    else 'acknowledged'
  end;

  update public.purchase_orders set
    status = v_new,
    accepted_value_sen = v_accepted::int,
    invoiced_total_sen = v_invoiced::int,
    received_at = case when v_new = 'received' then coalesce(received_at, now()) else null end
  where id = po.id;

  if v_new = 'received' and po.status <> 'received' then
    if o.status in ('confirmed', 'delivering') then
      perform public._set_order_status(o.id, 'delivered', null, 'app', true);
    end if;
    if v_accepted > 0 then
      insert into public.commission_records (
        order_id, wholesaler_id, period_month, base_amount_sen, rate, rate_source, commission_sen)
      select o.id, po.wholesaler_id, date_trunc('month', now() at time zone 'Asia/Kuala_Lumpur')::date,
             v_accepted::int, r.rate, r.rate_source, round(v_accepted * r.rate)::int
      from public.commission_rate_for(po.wholesaler_id) r
      on conflict (order_id) do nothing;
    end if;
  elsif v_new <> 'received' and po.status = 'received' then
    delete from public.commission_records cr where cr.order_id = o.id and cr.invoice_id is null;
  end if;

  if v_new = 'received' and v_all_approved then
    update public.purchase_orders set
      status = 'closed', closed_at = now(), close_reason = coalesce(close_reason, 'INVOICED')
    where id = po.id;
    v_new := 'closed';
    if po.requisition_id is not null then
      perform public._refresh_requisition_closed(po.requisition_id);
    end if;
  end if;
  return v_new;
end;
$$;

-- 申请单：全部行都下单了、采购单都关了（或取消）→ closed
create or replace function public._refresh_requisition_closed(p_requisition_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status public.requisition_status;
begin
  select r.status into v_status from public.requisitions r where r.id = p_requisition_id for update;
  if v_status is distinct from 'ordered' then
    return;
  end if;
  if exists (select 1 from public.purchase_orders po where po.requisition_id = p_requisition_id and po.status <> 'cancelled')
     and not exists (select 1 from public.purchase_orders po
                     where po.requisition_id = p_requisition_id and po.status not in ('closed', 'cancelled')) then
    update public.requisitions set status = 'closed' where id = p_requisition_id;
    perform public._requisition_event(p_requisition_id, 'status', 'ordered', 'closed');
  end if;
end;
$$;

-- =============================================================================
-- D. 收货单
-- =============================================================================

-- 这张采购单没作废的发票（等批 / 有异常的）重新对账：新收货单、收货单作废之后叫
create or replace function public._rematch_po_invoices(p_po_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v record;
begin
  for v in select si.id from public.supplier_invoices si
           where si.purchase_order_id = p_po_id and si.status in ('matched', 'exception') order by si.created_at loop
    perform public._match_invoice(v.id);
  end loop;
end;
$$;

-- 开收货单（内部：不检查角色。p_auto = 系统自动收货，received_by 空）。
-- p_lines = [{order_item_id, received_qty, rejected_qty?, reject_reason?, note?}]；received_qty = 0 的行不存
create or replace function public._post_goods_receipt(
  p_po_id uuid,
  p_lines jsonb,
  p_delivery_order_no text,
  p_photo_paths text[],
  p_note text,
  p_auto boolean
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v_order_status public.order_status;
  v_grn uuid;
  v_grn_no text;
  x jsonb;
  v_item uuid;
  v_recv int;
  v_rej int;
  v_reason text;
  l record;
  v_seen uuid[] := '{}';
  v_count int := 0;
  v_accepted_lines int := 0;
  v_rejected_lines int := 0;
  v_path text;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  select o.status into v_order_status from public.orders o where o.id = po.order_id for update;
  if po.status not in ('acknowledged', 'partially_received')
     or v_order_status not in ('confirmed', 'delivering', 'delivered') then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_lines) = 0 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  if length(p_delivery_order_no) > 60 or length(p_note) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  if cardinality(coalesce(p_photo_paths, '{}')) > 6 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'photo_paths';
  end if;
  -- 照片只能是这家公司自己上传的
  foreach v_path in array coalesce(p_photo_paths, '{}') loop
    if v_path is null or v_path not like 'company/' || po.company_id::text || '/%' then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'photo_paths';
    end if;
  end loop;

  insert into public.goods_receipts (
    grn_no, purchase_order_id, shop_id, received_by, delivery_order_no, photo_paths, note, is_auto)
  values (public._next_doc_no('GR'), po.id, po.shop_id, case when p_auto then null else auth.uid() end,
          nullif(trim(p_delivery_order_no), ''), coalesce(p_photo_paths, '{}'), nullif(trim(p_note), ''), p_auto)
  returning id, grn_no into v_grn, v_grn_no;

  for x in select * from jsonb_array_elements(p_lines) loop
    v_item := public._uuid_or_null(x ->> 'order_item_id');
    if v_item is null or v_item = any (v_seen) then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'order_item_id';
    end if;
    v_seen := v_seen || v_item;
    if coalesce(x ->> 'received_qty', '') !~ '^\d{1,6}$' or coalesce(x ->> 'rejected_qty', '0') !~ '^\d{1,6}$' then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'qty';
    end if;
    v_recv := (x ->> 'received_qty')::int;
    v_rej := coalesce(x ->> 'rejected_qty', '0')::int;
    if v_rej > v_recv then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'rejected_qty';
    end if;
    select * into l from public._po_lines(po.id) pl where pl.order_item_id = v_item;
    if not found or l.is_out_of_stock then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'order_item_id';
    end if;
    continue when v_recv = 0;
    -- 累计接受 + 拒收不能超过订的数量
    if l.accepted_qty + l.rejected_qty + v_recv > l.ordered_qty then
      raise exception 'OVER_RECEIPT' using errcode = 'P0001', detail = v_item::text;
    end if;
    v_reason := nullif(trim(x ->> 'reject_reason'), '');
    if v_rej > 0 and (v_reason is null or v_reason not in ('damaged', 'wrong_item', 'expired', 'quality', 'other')) then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'reject_reason';
    end if;
    if length(x ->> 'note') > 300 then
      raise exception 'INVALID_NOTE' using errcode = 'P0001';
    end if;
    insert into public.goods_receipt_lines (grn_id, order_item_id, received_qty, accepted_qty, rejected_qty, reject_reason, note)
    values (v_grn, v_item, v_recv, v_recv - v_rej, v_rej, case when v_rej > 0 then v_reason end, nullif(trim(x ->> 'note'), ''));
    v_count := v_count + 1;
    if v_recv - v_rej > 0 then v_accepted_lines := v_accepted_lines + 1; end if;
    if v_rej > 0 then v_rejected_lines := v_rejected_lines + 1; end if;
  end loop;
  if v_count = 0 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;

  perform public._po_refresh(po.id);
  perform public._rematch_po_invoices(po.id);
  perform public._notify_wholesaler(po.wholesaler_id, po.company_id, 'grn_posted', jsonb_build_object(
    'purchase_order_id', po.id, 'po_no', po.po_no, 'order_id', po.order_id, 'grn_id', v_grn, 'grn_no', v_grn_no,
    'accepted_lines', v_accepted_lines, 'rejected_lines', v_rejected_lines, 'is_auto', p_auto,
    'shop_name', (select s.name from public.shops s where s.id = po.shop_id)));
  return v_grn;
end;
$$;

-- 开收货单：能管这个分店的 admin / approver / requester（finance 不收货）。可以分几次收、可以拒收。
-- 订单要是 confirmed / delivering / delivered。回传 get_purchase_order
create or replace function public.post_goods_receipt(
  p_po_id uuid,
  p_lines jsonb,
  p_delivery_order_no text default null,
  p_photo_paths text[] default '{}',
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v_grn uuid;
begin
  select * into po from public.purchase_orders where id = p_po_id;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(po.company_id, '{admin,approver,requester}');
  if not (public.is_admin() or public.can_access_site(po.shop_id)) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  perform public._require_company_active(po.company_id);
  v_grn := public._post_goods_receipt(p_po_id, p_lines, p_delivery_order_no, p_photo_paths, p_note, false);
  perform public._company_audit('post_goods_receipt', 'goods_receipts', v_grn::text, po.company_id);
  return public.get_purchase_order(p_po_id);
end;
$$;

-- 作废收货单：公司 admin。采购单还没 closed；作废之后每一行已批的发票数量不能超过剩下接受的数量
create or replace function public.void_goods_receipt(p_grn_id uuid, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  g public.goods_receipts%rowtype;
  po public.purchase_orders%rowtype;
begin
  select * into g from public.goods_receipts where id = p_grn_id;
  if not found then
    raise exception 'GRN_NOT_FOUND' using errcode = 'P0001';
  end if;
  select * into po from public.purchase_orders where id = g.purchase_order_id for update;
  perform public._require_company_role(po.company_id, '{admin}');
  perform public._require_company_active(po.company_id);
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  select * into g from public.goods_receipts where id = p_grn_id for update;
  if g.status <> 'posted' or po.status in ('closed', 'cancelled') then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  update public.goods_receipts set status = 'void', voided_by = auth.uid(), voided_at = now(), void_reason = trim(p_reason)
  where id = g.id;
  if exists (select 1 from public._po_lines(po.id) l where l.approved_qty > l.accepted_qty) then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = 'invoiced';
  end if;
  perform public._po_refresh(po.id);
  perform public._rematch_po_invoices(po.id);
  perform public._company_audit('void_goods_receipt', 'goods_receipts', g.id::text, po.company_id);
  return public.get_purchase_order(po.id);
end;
$$;

-- 「剩下的不要了」：公司 admin。采购单当成收完（received），佣金只算已经接受的
create or replace function public.close_po_short(p_po_id uuid, p_reason text)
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
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  select o.status into v_order_status from public.orders o where o.id = po.order_id;
  if po.status not in ('acknowledged', 'partially_received')
     or v_order_status not in ('confirmed', 'delivering', 'delivered') then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  update public.purchase_orders set short_closed_at = now(), short_close_reason = trim(p_reason) where id = po.id;
  perform public._po_refresh(po.id);
  perform public._rematch_po_invoices(po.id);
  perform public._notify_wholesaler(po.wholesaler_id, po.company_id, 'po_closed_short', jsonb_build_object(
    'purchase_order_id', po.id, 'po_no', po.po_no, 'order_id', po.order_id, 'reason', trim(p_reason)));
  perform public._company_audit('close_po_short', 'purchase_orders', po.id::text, po.company_id);
  return public.get_purchase_order(po.id);
end;
$$;

-- 手动关采购单：admin / finance。要已经收完（received）；例如发票不用再等了
create or replace function public.close_purchase_order(p_po_id uuid, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(po.company_id, '{admin,finance}');
  perform public._require_company_active(po.company_id);
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  if po.status <> 'received' then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  update public.purchase_orders set status = 'closed', closed_at = now(), close_reason = trim(p_reason) where id = po.id;
  if po.requisition_id is not null then
    perform public._refresh_requisition_closed(po.requisition_id);
  end if;
  perform public._company_audit('close_purchase_order', 'purchase_orders', po.id::text, po.company_id);
  return public.get_purchase_order(po.id);
end;
$$;

-- =============================================================================
-- E. 发票和三方对账
-- =============================================================================

-- 对账：发票每一行跟采购单、收货单比（按顺序）：
--   not_ordered    对不到这张采购单的任何一行（或那一行缺货）
--   not_received   这一行一个都还没接受
--   qty_variance   这张 + 其他已送出、没作废的发票的累计数量 > 接受的数量 ×（1 + match_qty_tolerance_bp）
--   price_variance 发票单价 > 采购单价 ×（1 + match_price_tolerance_bp）
--   matched        其他
-- 整张：全部行 matched，而且运费 ≤ 采购单运费里还没被别的发票用掉的部分 → matched，否则 exception。
-- （goods_sen、total_sen 是这里从行算出来的，所以「总额 ≤ 接受的货价 + 运费 + 税」只剩运费要比。）
-- 只改 submitted / matched / exception 的发票状态；回传是不是 matched
create or replace function public._match_invoice(p_invoice_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
  po public.purchase_orders%rowtype;
  c public.companies%rowtype;
  l record;
  v_result public.match_result;
  v_all boolean := true;
  v_lines jsonb := '[]'::jsonb;
  v_other_shipping bigint;
  v_shipping_left bigint;
  v_ok boolean;
  v_cum bigint;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  select * into po from public.purchase_orders where id = v.purchase_order_id;
  select * into c from public.companies where id = v.company_id;

  for l in
    select il.id, il.line_no, il.description, il.qty, il.unit_price_sen, il.line_total_sen, il.order_item_id,
           pl.order_item_id as po_item, pl.ordered_qty, pl.accepted_qty, pl.rejected_qty, pl.is_out_of_stock,
           pl.unit_price_sen as po_price, pl.name as po_name,
           coalesce((select sum(x.qty) from public.supplier_invoice_lines x
                     join public.supplier_invoices xi on xi.id = x.invoice_id
                     where x.order_item_id = il.order_item_id and xi.purchase_order_id = v.purchase_order_id
                       and xi.id <> v.id and xi.status not in ('void', 'draft')), 0) as other_qty,
           coalesce((select sum(x.qty) from public.supplier_invoice_lines x
                     where x.invoice_id = v.id and x.order_item_id = il.order_item_id and x.line_no < il.line_no), 0) as same_qty
    from public.supplier_invoice_lines il
    left join public._po_lines(v.purchase_order_id) pl on pl.order_item_id = il.order_item_id
    where il.invoice_id = v.id
    order by il.line_no
  loop
    v_cum := l.other_qty + l.same_qty + l.qty;
    v_result := case
      when l.po_item is null or l.is_out_of_stock then 'not_ordered'
      when l.accepted_qty = 0 then 'not_received'
      when v_cum > l.accepted_qty::numeric * (1 + c.match_qty_tolerance_bp / 10000.0) then 'qty_variance'
      when l.unit_price_sen > l.po_price::numeric * (1 + c.match_price_tolerance_bp / 10000.0) then 'price_variance'
      else 'matched'
    end;
    update public.supplier_invoice_lines set result = v_result where id = l.id;
    v_all := v_all and v_result = 'matched';
    v_lines := v_lines || jsonb_build_object(
      'line_no', l.line_no, 'order_item_id', l.po_item, 'description', l.description, 'result', v_result,
      'ordered_qty', l.ordered_qty, 'accepted_qty', l.accepted_qty, 'rejected_qty', l.rejected_qty,
      'invoiced_qty', l.qty, 'other_invoiced_qty', l.other_qty + l.same_qty,
      'po_unit_price_sen', l.po_price, 'unit_price_sen', l.unit_price_sen,
      'qty_over', case when l.po_item is not null then greatest(v_cum - l.accepted_qty, 0) end,
      'price_diff_sen', case when l.po_item is not null then l.unit_price_sen - l.po_price end,
      'line_total_sen', l.line_total_sen);
  end loop;

  select coalesce(sum(x.shipping_sen::bigint), 0) into v_other_shipping
  from public.supplier_invoices x
  where x.purchase_order_id = v.purchase_order_id and x.id <> v.id and x.status not in ('void', 'draft');
  v_shipping_left := greatest(po.shipping_fee_sen - v_other_shipping, 0);
  v_ok := v_all and jsonb_array_length(v_lines) > 0 and v.shipping_sen <= v_shipping_left;

  update public.supplier_invoices set
    match = jsonb_build_object(
      'version', 1, 'matched_at', now(), 'result', case when v_ok then 'matched' else 'exception' end,
      'lines', v_lines,
      'shipping', jsonb_build_object('po_shipping_sen', po.shipping_fee_sen, 'other_invoiced_sen', v_other_shipping,
                                     'allowed_sen', v_shipping_left, 'invoiced_sen', v.shipping_sen,
                                     'over_sen', greatest(v.shipping_sen - v_shipping_left, 0)),
      'accepted_value_sen', po.accepted_value_sen,
      'tolerance', jsonb_build_object('price_bp', c.match_price_tolerance_bp, 'qty_bp', c.match_qty_tolerance_bp)),
    status = case when status in ('submitted', 'matched', 'exception')
                  then (case when v_ok then 'matched' else 'exception' end)::public.supplier_invoice_status
                  else status end
  where id = v.id;
  return v_ok;
end;
$$;

-- 这张发票是谁的：'seller'（批发商自己开的）或 'company'（公司代传的）
create or replace function public._invoice_side(p_source text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when p_source = 'company_upload' then 'company' else 'seller' end;
$$;

-- 我能不能改 / 送出 / 作废这张发票（建的那一方，或客服）
create or replace function public._can_edit_invoice(v public.supplier_invoices)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
      or (public._invoice_side(v.source) = 'seller' and public.is_wholesaler_member(v.wholesaler_id))
      or (public._invoice_side(v.source) = 'company' and public.has_company_role(v.company_id, '{admin,finance}'));
$$;

-- 我能不能看这张发票：公司 admin / finance（批发商还没送出的草稿看不到）、那家批发商（公司代传的草稿看不到）、客服
create or replace function public._can_view_invoice(v public.supplier_invoices)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
      or (public.has_company_role(v.company_id, '{admin,finance}')
          and (v.status <> 'draft' or public._invoice_side(v.source) = 'company'))
      or (public.is_wholesaler_member(v.wholesaler_id)
          and (v.status <> 'draft' or public._invoice_side(v.source) = 'seller'));
$$;

create or replace function public._supplier_invoice_row_json(v public.supplier_invoices)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', v.id, 'invoice_no', v.invoice_no, 'status', v.status, 'source', v.source,
    'company_id', v.company_id, 'company_name', c.name,
    'wholesaler_id', v.wholesaler_id, 'wholesaler_name', w.name,
    'purchase_order_id', po.id, 'po_no', po.po_no, 'shop_name', s.name,
    'invoice_date', v.invoice_date, 'due_date', v.due_date, 'credit_days', po.credit_days,
    'goods_sen', v.goods_sen, 'shipping_sen', v.shipping_sen, 'tax_sen', v.tax_sen, 'total_sen', v.total_sen,
    'paid_sen', v.paid_sen, 'match_result', v.match ->> 'result',
    'line_count', (select count(*) from public.supplier_invoice_lines il where il.invoice_id = v.id),
    'exception_count', (select count(*) from public.supplier_invoice_lines il
                        where il.invoice_id = v.id and il.result is distinct from 'matched'),
    'statement_id', v.statement_id, 'submitted_at', v.submitted_at, 'created_at', v.created_at,
    'cursor', public._doc_cursor(v.created_at, v.id))
  from public.purchase_orders po
  join public.companies c on c.id = v.company_id
  join public.wholesalers w on w.id = v.wholesaler_id
  join public.shops s on s.id = po.shop_id
  where po.id = v.purchase_order_id;
$$;

-- 一张发票：表头、行（对账结果）、match、能做什么
create or replace function public.get_supplier_invoice(p_invoice_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
  v_finance boolean;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public._can_view_invoice(v) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  v_finance := public.is_admin() or public.has_company_role(v.company_id, '{finance}');
  return public._supplier_invoice_row_json(v) || jsonb_build_object(
    'einvoice_uuid', v.einvoice_uuid, 'file_path', v.file_path, 'match', v.match,
    'exception_note', v.exception_note, 'dispute_reason', v.dispute_reason, 'void_reason', v.void_reason,
    'approved_by_name', public._person_name(v.approved_by), 'approved_at', v.approved_at,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', il.id, 'line_no', il.line_no, 'order_item_id', il.order_item_id, 'description', il.description,
        'qty', il.qty, 'unit_price_sen', il.unit_price_sen, 'line_total_sen', il.line_total_sen, 'result', il.result
      ) order by il.line_no)
      from public.supplier_invoice_lines il where il.invoice_id = v.id), '[]'::jsonb),
    'actions', jsonb_build_object(
      'can_edit', v.status = 'draft' and public._can_edit_invoice(v),
      'can_submit', v.status = 'draft' and public._can_edit_invoice(v),
      'can_approve', v_finance and v.status in ('matched', 'exception'),
      'can_dispute', v_finance and v.status in ('matched', 'exception'),
      'can_void', v.status in ('draft', 'submitted', 'matched', 'exception', 'disputed') and public._can_edit_invoice(v)));
end;
$$;

-- 存发票草稿（p_invoice_id 空 = 新的）。只有 draft 能改。
-- p_header = {invoice_no?, invoice_date?, shipping_sen?, tax_sen?, einvoice_uuid?, file_path?}
-- p_lines = [{order_item_id?, description?, qty, unit_price_sen}]（整份取代；对到采购单的行名字照采购单）
-- 货价、总额、到期日（发票日期 + 采购单的赊账天数）都在这里算
create or replace function public.save_supplier_invoice(p_invoice_id uuid, p_po_id uuid, p_header jsonb, p_lines jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v public.supplier_invoices%rowtype;
  h jsonb := coalesce(p_header, '{}'::jsonb);
  v_side text;
  v_no text;
  v_date date;
  v_shipping int;
  v_tax int;
  x jsonb;
  v_item uuid;
  v_name text;
  v_line int := 0;
  v_goods bigint := 0;
  v_id uuid;
  k text;
begin
  if p_invoice_id is not null then
    select * into v from public.supplier_invoices where id = p_invoice_id for update;
    if not found then
      raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
    end if;
    if not public._can_edit_invoice(v) then
      raise exception 'NOT_ALLOWED' using errcode = '42501';
    end if;
    if v.status <> 'draft' then
      raise exception 'INVALID_SUPPLIER_INVOICE_STATE' using errcode = 'P0001', detail = v.status::text;
    end if;
    select * into po from public.purchase_orders where id = v.purchase_order_id;
  else
    select * into po from public.purchase_orders where id = p_po_id;
    if not found then
      raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
    end if;
    v_side := case
      when public.is_wholesaler_member(po.wholesaler_id) then 'seller_app'
      when public.has_company_role(po.company_id, '{admin,finance}') then 'company_upload'
      when public.is_admin() then 'admin'
    end;
    if v_side is null then
      raise exception 'NOT_ALLOWED' using errcode = '42501';
    end if;
    if po.status = 'cancelled' then
      raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
    end if;
  end if;
  if v_side = 'company_upload' or (p_invoice_id is not null and v.source = 'company_upload') then
    perform public._require_company_active(po.company_id);
  end if;

  for k in select jsonb_object_keys(h) loop
    if k not in ('invoice_no', 'invoice_date', 'shipping_sen', 'tax_sen', 'einvoice_uuid', 'file_path') then
      raise exception 'INVALID_FIELD' using errcode = 'P0001', detail = k;
    end if;
  end loop;
  v_no := nullif(trim(h ->> 'invoice_no'), '');
  if length(v_no) > 40 or length(h ->> 'einvoice_uuid') > 80 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'invoice_no';
  end if;
  begin
    v_date := coalesce(nullif(h ->> 'invoice_date', '')::date, v.invoice_date, public.today_myt());
  exception when others then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'invoice_date';
  end;
  if v_date > public.today_myt() + 1 or v_date < public.today_myt() - 400 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'invoice_date';
  end if;
  if coalesce(h ->> 'shipping_sen', '0') !~ '^\d{1,9}$' or coalesce(h ->> 'tax_sen', '0') !~ '^\d{1,9}$' then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  v_shipping := coalesce((h ->> 'shipping_sen')::int, v.shipping_sen, 0);
  v_tax := coalesce((h ->> 'tax_sen')::int, v.tax_sen, 0);
  if h ->> 'file_path' is not null
     and (h ->> 'file_path') not like 'company/' || po.company_id::text || '/%'
     and (h ->> 'file_path') not like 'wholesaler/' || po.wholesaler_id::text || '/%' then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'file_path';
  end if;
  if jsonb_typeof(coalesce(p_lines, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_lines) > 200 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;

  begin
    if p_invoice_id is null then
      insert into public.supplier_invoices (
        wholesaler_id, company_id, purchase_order_id, invoice_no, invoice_date, due_date, shipping_sen, tax_sen,
        einvoice_uuid, file_path, source, created_by)
      values (po.wholesaler_id, po.company_id, po.id, v_no, v_date, v_date + po.credit_days, v_shipping, v_tax,
              nullif(trim(h ->> 'einvoice_uuid'), ''), nullif(h ->> 'file_path', ''), v_side, auth.uid())
      returning id into v_id;
    else
      v_id := v.id;
      update public.supplier_invoices set
        invoice_no = case when h ? 'invoice_no' then v_no else invoice_no end,
        invoice_date = v_date, due_date = v_date + po.credit_days,
        shipping_sen = v_shipping, tax_sen = v_tax,
        einvoice_uuid = case when h ? 'einvoice_uuid' then nullif(trim(h ->> 'einvoice_uuid'), '') else einvoice_uuid end,
        file_path = case when h ? 'file_path' then nullif(h ->> 'file_path', '') else file_path end
      where id = v_id;
    end if;
  exception when unique_violation then
    raise exception 'DUPLICATE_INVOICE_NO' using errcode = 'P0001', detail = v_no;
  end;

  delete from public.supplier_invoice_lines where invoice_id = v_id;
  for x in select * from jsonb_array_elements(p_lines) loop
    v_line := v_line + 1;
    if coalesce(x ->> 'qty', '') !~ '^\d{1,6}$' or (x ->> 'qty')::int < 1 or (x ->> 'qty')::int > 100000 then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'qty';
    end if;
    if coalesce(x ->> 'unit_price_sen', '') !~ '^\d{1,9}$' then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'unit_price_sen';
    end if;
    v_item := public._uuid_or_null(x ->> 'order_item_id');
    v_name := null;
    if v_item is not null then
      select i.name_snapshot into v_name from public.order_items i where i.id = v_item and i.order_id = po.order_id;
      if not found then
        v_item := null;                            -- 不是这张采购单的行：当成「没订」的行
      end if;
    end if;
    v_name := coalesce(v_name, nullif(trim(x ->> 'description'), ''));
    if v_name is null or length(v_name) > 300 then
      raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'description';
    end if;
    insert into public.supplier_invoice_lines (invoice_id, line_no, order_item_id, description, qty, unit_price_sen)
    values (v_id, v_line, v_item, v_name, (x ->> 'qty')::int, (x ->> 'unit_price_sen')::int);
    v_goods := v_goods + (x ->> 'qty')::bigint * (x ->> 'unit_price_sen')::bigint;
  end loop;
  if v_goods + v_shipping + v_tax > 2000000000 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  update public.supplier_invoices set goods_sen = v_goods::int, total_sen = (v_goods + v_shipping + v_tax)::int
  where id = v_id;
  perform public._wholesaler_audit('save_supplier_invoice', 'supplier_invoices', v_id::text, po.wholesaler_id, po.company_id);
  return v_id;
end;
$$;

-- 「用收货数量开发票」：那家批发商。用已接受、还没开过发票（草稿也算）的数量和采购单价钱建草稿。
-- 运费 = 采购单运费里还没开过的部分。发票号码先给一个（批发商可以改成自己的）。没有可以开的 → NOTHING_TO_INVOICE
create or replace function public.create_invoice_from_po(p_po_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v_id uuid;
  v_no text;
  v_n int := 0;
  v_goods bigint;
  v_shipping bigint;
  v_today date := public.today_myt();
begin
  select * into po from public.purchase_orders where id = p_po_id for update;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_wholesaler_member(po.wholesaler_id);
  if po.status = 'cancelled' then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  if not exists (select 1 from public._po_lines(po.id) l where l.accepted_qty > l.open_qty) then
    raise exception 'NOTHING_TO_INVOICE' using errcode = 'P0001';
  end if;
  select greatest(po.shipping_fee_sen - coalesce(sum(x.shipping_sen), 0), 0) into v_shipping
  from public.supplier_invoices x where x.purchase_order_id = po.id and x.status <> 'void';
  loop
    v_n := v_n + 1;
    v_no := 'INV-' || substr(po.po_no, 3) || case when v_n > 1 then '-' || v_n else '' end;
    exit when not exists (select 1 from public.supplier_invoices x
                          where x.wholesaler_id = po.wholesaler_id and x.invoice_no = v_no and x.status <> 'void');
  end loop;
  insert into public.supplier_invoices (
    wholesaler_id, company_id, purchase_order_id, invoice_no, invoice_date, due_date, shipping_sen, source, created_by)
  values (po.wholesaler_id, po.company_id, po.id, v_no, v_today, v_today + po.credit_days, v_shipping::int, 'from_grn', auth.uid())
  returning id into v_id;
  insert into public.supplier_invoice_lines (invoice_id, line_no, order_item_id, description, qty, unit_price_sen)
  select v_id, row_number() over (order by l.name, l.order_item_id), l.order_item_id, l.name,
         l.accepted_qty - l.open_qty, l.unit_price_sen
  from public._po_lines(po.id) l
  where l.accepted_qty > l.open_qty;
  select coalesce(sum(il.line_total_sen::bigint), 0) into v_goods from public.supplier_invoice_lines il where il.invoice_id = v_id;
  update public.supplier_invoices set goods_sen = v_goods::int, total_sen = (v_goods + v_shipping)::int where id = v_id;
  perform public._wholesaler_audit('create_invoice_from_po', 'supplier_invoices', v_id::text, po.wholesaler_id, po.company_id);
  return v_id;
end;
$$;

-- 送出发票：建的那一方。要有号码、至少一行；号码重复 → DUPLICATE_INVOICE_NO；自动对账 → matched / exception。
-- 回传 get_supplier_invoice
create or replace function public.submit_supplier_invoice(p_invoice_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
  po public.purchase_orders%rowtype;
  v_ok boolean;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public._can_edit_invoice(v) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if v.status <> 'draft' then
    raise exception 'INVALID_SUPPLIER_INVOICE_STATE' using errcode = 'P0001', detail = v.status::text;
  end if;
  if v.invoice_no is null then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'invoice_no';
  end if;
  if not exists (select 1 from public.supplier_invoice_lines il where il.invoice_id = v.id) then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'lines';
  end if;
  if exists (select 1 from public.supplier_invoices x
             where x.wholesaler_id = v.wholesaler_id and x.invoice_no = v.invoice_no and x.id <> v.id and x.status <> 'void') then
    raise exception 'DUPLICATE_INVOICE_NO' using errcode = 'P0001', detail = v.invoice_no;
  end if;
  select * into po from public.purchase_orders where id = v.purchase_order_id for update;
  if po.status = 'cancelled' then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  update public.supplier_invoices set status = 'submitted', submitted_at = now() where id = v.id;
  v_ok := public._match_invoice(v.id);
  perform public._po_refresh(po.id);
  update public.procurement_documents set status = 'applied' where result_ref = v.id and status = 'review';
  perform public._notify_company(v.company_id, '{finance}', case when v_ok then 'invoice_submitted' else 'invoice_exception' end,
    jsonb_build_object('invoice_id', v.id, 'invoice_no', v.invoice_no, 'purchase_order_id', po.id, 'po_no', po.po_no,
      'total_sen', v.total_sen, 'wholesaler_name', (select w.name from public.wholesalers w where w.id = v.wholesaler_id)));
  perform public._wholesaler_audit('submit_supplier_invoice', 'supplier_invoices', v.id::text, v.wholesaler_id, v.company_id);
  return public.get_supplier_invoice(v.id);
end;
$$;

-- finance 批准发票。有异常（exception）的一定要写原因
create or replace function public.approve_supplier_invoice(p_invoice_id uuid, p_note text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(v.company_id, '{finance}');
  perform public._require_company_active(v.company_id);
  if v.status not in ('matched', 'exception') then
    raise exception 'INVALID_SUPPLIER_INVOICE_STATE' using errcode = 'P0001', detail = v.status::text;
  end if;
  if length(p_note) > 500 or (v.status = 'exception' and nullif(trim(p_note), '') is null) then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.supplier_invoices set
    status = 'approved', approved_by = auth.uid(), approved_at = now(), exception_note = nullif(trim(p_note), '')
  where id = v.id;
  perform public._po_refresh(v.purchase_order_id);
  perform public._notify_wholesaler(v.wholesaler_id, v.company_id, 'invoice_approved', jsonb_build_object(
    'invoice_id', v.id, 'invoice_no', v.invoice_no, 'total_sen', v.total_sen, 'due_date', v.due_date));
  perform public._company_audit('approve_supplier_invoice', 'supplier_invoices', v.id::text, v.company_id);
  return public.get_supplier_invoice(v.id);
end;
$$;

-- finance 有疑问：退给批发商（批发商作废重开）
create or replace function public.dispute_supplier_invoice(p_invoice_id uuid, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_company_role(v.company_id, '{finance}');
  perform public._require_company_active(v.company_id);
  if v.status not in ('matched', 'exception') then
    raise exception 'INVALID_SUPPLIER_INVOICE_STATE' using errcode = 'P0001', detail = v.status::text;
  end if;
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.supplier_invoices set status = 'disputed', dispute_reason = trim(p_reason) where id = v.id;
  perform public._po_refresh(v.purchase_order_id);
  perform public._notify_wholesaler(v.wholesaler_id, v.company_id, 'invoice_disputed', jsonb_build_object(
    'invoice_id', v.id, 'invoice_no', v.invoice_no, 'total_sen', v.total_sen, 'reason', trim(p_reason)));
  perform public._company_audit('dispute_supplier_invoice', 'supplier_invoices', v.id::text, v.company_id);
  return public.get_supplier_invoice(v.id);
end;
$$;

-- 作废：建的那一方，还没批准的才可以。草稿可以不写原因
create or replace function public.void_supplier_invoice(p_invoice_id uuid, p_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.supplier_invoices%rowtype;
begin
  select * into v from public.supplier_invoices where id = p_invoice_id for update;
  if not found then
    raise exception 'INVOICE_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public._can_edit_invoice(v) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if v.status not in ('draft', 'submitted', 'matched', 'exception', 'disputed') then
    raise exception 'INVALID_SUPPLIER_INVOICE_STATE' using errcode = 'P0001', detail = v.status::text;
  end if;
  if length(p_reason) > 500 or (v.status <> 'draft' and nullif(trim(p_reason), '') is null) then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.supplier_invoices set status = 'void', void_reason = nullif(trim(p_reason), '') where id = v.id;
  perform public._po_refresh(v.purchase_order_id);
  perform public._rematch_po_invoices(v.purchase_order_id);
  perform public._wholesaler_audit('void_supplier_invoice', 'supplier_invoices', v.id::text, v.wholesaler_id, v.company_id);
  return public.get_supplier_invoice(v.id);
end;
$$;

-- 发票列表（新到旧，游标分页）。公司 admin / finance 给 p_company_id；批发商给 p_wholesaler_id；
-- 两个都给：其中一个要是自己的。客服都可以
create or replace function public.list_supplier_invoices(
  p_company_id uuid default null,
  p_wholesaler_id uuid default null,
  p_statuses public.supplier_invoice_status[] default null,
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
  v_company boolean := p_company_id is not null and public.has_company_role(p_company_id, '{admin,finance}');
  v_seller boolean := p_wholesaler_id is not null and public.is_wholesaler_member(p_wholesaler_id);
  v_admin boolean := public.is_admin();
  v_ts timestamptz;
  v_id uuid;
begin
  if p_company_id is null and p_wholesaler_id is null then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'scope';
  end if;
  if not (v_admin or v_company or v_seller) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  perform public._doc_cursor_check(p_after);
  if nullif(p_after, '') is not null then
    v_ts := split_part(p_after, '|', 1)::timestamptz;
    v_id := split_part(p_after, '|', 2)::uuid;
  end if;
  return coalesce((
    select jsonb_agg(public._supplier_invoice_row_json(x) order by x.created_at desc, x.id desc)
    from (
      select si.* from public.supplier_invoices si
      where (p_company_id is null or si.company_id = p_company_id)
        and (p_wholesaler_id is null or si.wholesaler_id = p_wholesaler_id)
        and (p_statuses is null or cardinality(p_statuses) = 0 or si.status = any (p_statuses))
        -- 对方还没送出的草稿看不到
        and (v_admin or si.status <> 'draft'
             or (v_seller and public._invoice_side(si.source) = 'seller')
             or (v_company and public._invoice_side(si.source) = 'company'))
        and (v_ts is null or (si.created_at, si.id) < (v_ts, v_id))
      order by si.created_at desc, si.id desc
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;

-- =============================================================================
-- F. 赊账条件
-- =============================================================================

create or replace function public._credit_terms_json(t public.company_supplier_terms)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'company_id', t.company_id, 'company_name', c.name, 'wholesaler_id', t.wholesaler_id, 'wholesaler_name', w.name,
    'status', t.status,
    'credit_days', case when t.status = 'approved' then t.credit_days else 0 end,
    'credit_limit_sen', case when t.status = 'approved' then t.credit_limit_sen end,
    'pending_credit_days', t.pending_credit_days, 'pending_credit_limit_sen', t.pending_credit_limit_sen,
    'has_pending', t.pending_credit_days is not null,
    'requested_by_name', public._person_name(t.requested_by), 'requested_at', t.requested_at,
    'decided_at', t.decided_at,
    'exposure_sen', public._credit_exposure(t.company_id, t.wholesaler_id))
  from public.companies c, public.wholesalers w
  where c.id = t.company_id and w.id = t.wholesaler_id;
$$;

-- 公司（admin / finance）向批发商申请赊账：几天、额度（空 = 不限）。批发商同意了才生效；
-- 已经有生效的条件时，新的申请放在 pending_*，批发商回之前旧条件照用
create or replace function public.request_credit_terms(
  p_company_id uuid,
  p_wholesaler_id uuid,
  p_credit_days int,
  p_credit_limit_sen int default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.company_supplier_terms%rowtype;
begin
  perform public._require_company_role(p_company_id, '{admin,finance}');
  perform public._require_company_active(p_company_id);
  if not exists (select 1 from public.wholesalers w where w.id = p_wholesaler_id and w.status = 'active') then
    raise exception 'WHOLESALER_NOT_FOUND' using errcode = 'P0001';
  end if;
  if p_credit_days is null or p_credit_days not in (7, 14, 30, 45, 60) then
    raise exception 'INVALID_DAYS' using errcode = 'P0001';
  end if;
  if p_credit_limit_sen is not null and p_credit_limit_sen <= 0 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  insert into public.company_supplier_terms (
    company_id, wholesaler_id, status, pending_credit_days, pending_credit_limit_sen, requested_by, requested_at)
  values (p_company_id, p_wholesaler_id, 'requested', p_credit_days, p_credit_limit_sen, auth.uid(), now())
  on conflict (company_id, wholesaler_id) do update set
    status = case when public.company_supplier_terms.status = 'approved' then 'approved' else 'requested' end::public.terms_status,
    pending_credit_days = excluded.pending_credit_days,
    pending_credit_limit_sen = excluded.pending_credit_limit_sen,
    requested_by = excluded.requested_by, requested_at = excluded.requested_at
  returning * into t;
  perform public._notify_wholesaler(p_wholesaler_id, p_company_id, 'credit_terms_requested', jsonb_build_object(
    'credit_days', p_credit_days, 'credit_limit_sen', p_credit_limit_sen));
  perform public._company_audit('request_credit_terms', 'company_supplier_terms', p_wholesaler_id::text, p_company_id);
  return public._credit_terms_json(t);
end;
$$;

-- 批发商回：同意（可以改天数、额度；不给就照公司申请的）或不同意
create or replace function public.respond_credit_terms(
  p_company_id uuid,
  p_wholesaler_id uuid,
  p_approve boolean,
  p_credit_days int default null,
  p_credit_limit_sen int default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.company_supplier_terms%rowtype;
  v_days int;
  v_limit int;
begin
  perform public._require_wholesaler_member(p_wholesaler_id);
  select * into t from public.company_supplier_terms
  where company_id = p_company_id and wholesaler_id = p_wholesaler_id for update;
  if not found or t.pending_credit_days is null then
    raise exception 'TERMS_NOT_FOUND' using errcode = 'P0001';
  end if;
  if coalesce(p_approve, false) then
    v_days := coalesce(p_credit_days, t.pending_credit_days);
    v_limit := coalesce(p_credit_limit_sen, t.pending_credit_limit_sen);
    if v_days not in (7, 14, 30, 45, 60) then
      raise exception 'INVALID_DAYS' using errcode = 'P0001';
    end if;
    if v_limit is not null and v_limit <= 0 then
      raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
    end if;
    update public.company_supplier_terms set
      status = 'approved', credit_days = v_days, credit_limit_sen = v_limit,
      pending_credit_days = null, pending_credit_limit_sen = null, decided_by = auth.uid(), decided_at = now()
    where company_id = p_company_id and wholesaler_id = p_wholesaler_id
    returning * into t;
  else
    -- 不同意：原来生效的条件照旧；本来没有的 → declined
    update public.company_supplier_terms set
      status = case when status = 'approved' then 'approved' else 'declined' end::public.terms_status,
      pending_credit_days = null, pending_credit_limit_sen = null, decided_by = auth.uid(), decided_at = now()
    where company_id = p_company_id and wholesaler_id = p_wholesaler_id
    returning * into t;
  end if;
  perform public._notify_company(p_company_id, '{admin,finance}', 'credit_terms_decided', jsonb_build_object(
    'wholesaler_id', p_wholesaler_id, 'wholesaler_name', (select w.name from public.wholesalers w where w.id = p_wholesaler_id),
    'approved', coalesce(p_approve, false), 'status', t.status,
    'credit_days', case when t.status = 'approved' then t.credit_days else 0 end,
    'credit_limit_sen', case when t.status = 'approved' then t.credit_limit_sen end));
  perform public._wholesaler_audit('respond_credit_terms', 'company_supplier_terms', p_company_id::text, p_wholesaler_id, p_company_id);
  return public._credit_terms_json(t);
end;
$$;

-- 撤销：公司（admin / finance）或批发商都可以。只影响之后发的采购单（已经发的照原来的天数）
create or replace function public.revoke_credit_terms(p_company_id uuid, p_wholesaler_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.company_supplier_terms%rowtype;
  v_seller boolean := public.is_wholesaler_member(p_wholesaler_id);
begin
  if not v_seller then
    perform public._require_company_role(p_company_id, '{admin,finance}');
  end if;
  select * into t from public.company_supplier_terms
  where company_id = p_company_id and wholesaler_id = p_wholesaler_id for update;
  if not found then
    raise exception 'TERMS_NOT_FOUND' using errcode = 'P0001';
  end if;
  update public.company_supplier_terms set
    status = 'revoked', pending_credit_days = null, pending_credit_limit_sen = null,
    decided_by = auth.uid(), decided_at = now()
  where company_id = p_company_id and wholesaler_id = p_wholesaler_id
  returning * into t;
  if v_seller then
    perform public._notify_company(p_company_id, '{admin,finance}', 'credit_terms_decided', jsonb_build_object(
      'wholesaler_id', p_wholesaler_id, 'wholesaler_name', (select w.name from public.wholesalers w where w.id = p_wholesaler_id),
      'approved', false, 'status', 'revoked', 'credit_days', 0));
  end if;
  perform public._company_audit('revoke_credit_terms', 'company_supplier_terms', p_wholesaler_id::text, p_company_id);
  return public._credit_terms_json(t);
end;
$$;

-- 赊账条件列表。公司（admin / finance）：每一家买过的或有条件的批发商一行（没有条件的 status = null、0 天）；
-- 批发商：每一家有条件 / 有申请的公司一行
create or replace function public.list_credit_terms(p_company_id uuid default null, p_wholesaler_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_company_id is not null and p_wholesaler_id is null then
    perform public._require_company_role(p_company_id, '{admin,finance}');
    return coalesce((
      select jsonb_agg(coalesce(public._credit_terms_json(t), jsonb_build_object(
          'company_id', p_company_id, 'wholesaler_id', w.id, 'wholesaler_name', w.name, 'status', null,
          'credit_days', 0, 'credit_limit_sen', null, 'pending_credit_days', null, 'pending_credit_limit_sen', null,
          'has_pending', false, 'exposure_sen', public._credit_exposure(p_company_id, w.id)))
        || jsonb_build_object('po_count', (select count(*) from public.purchase_orders po
                                           where po.company_id = p_company_id and po.wholesaler_id = w.id
                                             and po.status <> 'cancelled'))
        order by w.name, w.id)
      from public.wholesalers w
      left join public.company_supplier_terms t on t.company_id = p_company_id and t.wholesaler_id = w.id
      where t.company_id is not null
         or exists (select 1 from public.purchase_orders po where po.company_id = p_company_id and po.wholesaler_id = w.id)
    ), '[]'::jsonb);
  elsif p_wholesaler_id is not null and p_company_id is null then
    perform public._require_wholesaler_member(p_wholesaler_id);
    return coalesce((
      select jsonb_agg(public._credit_terms_json(t) order by (t.pending_credit_days is null), t.requested_at desc nulls last)
      from public.company_supplier_terms t where t.wholesaler_id = p_wholesaler_id
    ), '[]'::jsonb);
  end if;
  raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'scope';
end;
$$;

-- _issue_purchase_orders（照 20261203000100 的最新定义）多两件事：
--   * 赊账天数：发出时把这家批发商已同意（approved）的天数快照进采购单；没有 = 0（货到付款）
--   * 额度：已批没付的发票 + 发出了还没开发票的采购单 + 这张 > credit_limit_sen → 这家不发（CREDIT_LIMIT_EXCEEDED），
--     行留着 open，通知 admin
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
  v_limit int;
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
    -- 赊账额度：这家有额度，而且已经欠的 + 这张会超过 → 不发
    if v_reason is null then
      select t.credit_limit_sen into v_limit from public.company_supplier_terms t
      where t.company_id = r.company_id and t.wholesaler_id = (g ->> 'wholesaler_id')::uuid and t.status = 'approved';
      if found and v_limit is not null
         and public._credit_exposure(r.company_id, (g ->> 'wholesaler_id')::uuid)
             + (g ->> 'goods_subtotal_sen')::bigint + (g ->> 'shipping_fee_sen')::bigint > v_limit then
        v_reason := 'CREDIT_LIMIT_EXCEEDED';
      end if;
    end if;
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
      values (public._next_doc_no('PO'), r.company_id, r.shop_id, o.wholesaler_id, o.id, r.id,
              coalesce((select t.credit_days from public.company_supplier_terms t
                        where t.company_id = r.company_id and t.wholesaler_id = o.wholesaler_id and t.status = 'approved'), 0),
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

-- =============================================================================
-- G. 月结单和付款
-- =============================================================================

-- 月结单的数字跟着发票走：total = 列进去的发票总额，paid = 这些发票已经付的，due = total − paid；due = 0 → settled
create or replace function public._refresh_statements(p_company_id uuid, p_wholesaler_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.supplier_statements st set
    total_sen = x.total, paid_sen = x.paid, due_sen = x.total - x.paid,
    status = case when x.total - x.paid <= 0 then 'settled' else 'issued' end::public.statement_status,
    settled_at = case when x.total - x.paid <= 0 then coalesce(st.settled_at, now()) end
  from (
    select sl.statement_id, coalesce(sum(si.total_sen::bigint), 0) as total,
           coalesce(sum(least(si.paid_sen, si.total_sen)::bigint), 0) as paid
    from public.supplier_statement_lines sl
    join public.supplier_invoices si on si.id = sl.invoice_id
    group by sl.statement_id
  ) x
  where x.statement_id = st.id and st.company_id = p_company_id and st.wholesaler_id = p_wholesaler_id
    and st.status <> 'void';
$$;

-- 每月 1 号：上个月的月结单。每对（公司、批发商）把「那个月底以前批的、还没付清」的发票列进去（按到期日）。
-- 只给有 statements 功能的公司；同一对同一个月只有一张（再跑一次不会多出来）。回传新开了几张
create or replace function public.generate_supplier_statements(p_period_month date default null)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', coalesce(p_period_month, public.today_myt() - interval '1 month'))::date;
  v_end timestamptz := ((v_month + interval '1 month')::timestamp at time zone 'Asia/Kuala_Lumpur');
  p record;
  v_id uuid;
  v_no text;
  v_count int := 0;
begin
  if not (public.is_service_call() or public.is_admin()) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  for p in
    select si.company_id, si.wholesaler_id, count(*) as n
    from public.supplier_invoices si
    where si.status = 'approved' and si.paid_sen < si.total_sen and si.approved_at < v_end
      and public.company_has_feature(si.company_id, 'statements')
      and not exists (select 1 from public.supplier_statements st
                      where st.company_id = si.company_id and st.wholesaler_id = si.wholesaler_id and st.period_month = v_month)
    group by si.company_id, si.wholesaler_id
    order by si.company_id, si.wholesaler_id
  loop
    insert into public.supplier_statements (statement_no, company_id, wholesaler_id, period_month, invoice_count)
    values (public._next_doc_no('ST'), p.company_id, p.wholesaler_id, v_month, p.n)
    returning id, statement_no into v_id, v_no;
    insert into public.supplier_statement_lines (statement_id, invoice_id, amount_sen, due_date)
    select v_id, si.id, si.total_sen - si.paid_sen, si.due_date
    from public.supplier_invoices si
    where si.company_id = p.company_id and si.wholesaler_id = p.wholesaler_id
      and si.status = 'approved' and si.paid_sen < si.total_sen and si.approved_at < v_end;
    update public.supplier_invoices si set statement_id = v_id
    where si.id in (select sl.invoice_id from public.supplier_statement_lines sl where sl.statement_id = v_id);
    perform public._refresh_statements(p.company_id, p.wholesaler_id);
    perform public._notify_company(p.company_id, '{finance}', 'statement_issued', (
      select jsonb_build_object('statement_id', st.id, 'statement_no', st.statement_no, 'period_month', st.period_month,
        'due_sen', st.due_sen, 'invoice_count', st.invoice_count,
        'wholesaler_name', (select w.name from public.wholesalers w where w.id = st.wholesaler_id))
      from public.supplier_statements st where st.id = v_id));
    perform public._notify_wholesaler(p.wholesaler_id, p.company_id, 'statement_issued', (
      select jsonb_build_object('statement_id', st.id, 'statement_no', st.statement_no, 'period_month', st.period_month,
        'due_sen', st.due_sen, 'invoice_count', st.invoice_count)
      from public.supplier_statements st where st.id = v_id));
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public._supplier_statement_row_json(st public.supplier_statements)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', st.id, 'statement_no', st.statement_no, 'company_id', st.company_id, 'company_name', c.name,
    'wholesaler_id', st.wholesaler_id, 'wholesaler_name', w.name, 'period_month', st.period_month,
    'invoice_count', st.invoice_count, 'total_sen', st.total_sen, 'paid_sen', st.paid_sen, 'due_sen', st.due_sen,
    'status', st.status, 'issued_at', st.issued_at, 'settled_at', st.settled_at,
    'next_due_date', (select min(sl.due_date) from public.supplier_statement_lines sl
                      join public.supplier_invoices si on si.id = sl.invoice_id
                      where sl.statement_id = st.id and si.status = 'approved'))
  from public.companies c, public.wholesalers w
  where c.id = st.company_id and w.id = st.wholesaler_id;
$$;

create or replace function public._supplier_payment_json(p public.supplier_payments)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p.id, 'company_id', p.company_id, 'company_name', c.name, 'wholesaler_id', p.wholesaler_id,
    'wholesaler_name', w.name, 'statement_id', p.statement_id,
    'statement_no', (select st.statement_no from public.supplier_statements st where st.id = p.statement_id),
    'amount_sen', p.amount_sen, 'paid_on', p.paid_on, 'reference', p.reference,
    'recorded_by_name', public._person_name(p.recorded_by),
    'status', case when p.confirmed_at is not null then 'confirmed' when p.disputed_at is not null then 'disputed' else 'recorded' end,
    'confirmed_at', p.confirmed_at, 'disputed_at', p.disputed_at, 'dispute_reason', p.dispute_reason,
    'unallocated_sen', p.unallocated_sen, 'created_at', p.created_at)
  from public.companies c, public.wholesalers w
  where c.id = p.company_id and w.id = p.wholesaler_id;
$$;

-- 一张月结单：表头、发票、这一对的付款记录。公司 admin / finance、那家批发商、客服
create or replace function public.get_supplier_statement(p_statement_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  st public.supplier_statements%rowtype;
  v_finance boolean;
begin
  select * into st from public.supplier_statements where id = p_statement_id;
  if not found then
    raise exception 'STATEMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  v_finance := public.is_admin() or public.has_company_role(st.company_id, '{finance}');
  if not (public.is_admin() or public.has_company_role(st.company_id, '{admin,finance}')
          or public.is_wholesaler_member(st.wholesaler_id)) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  return public._supplier_statement_row_json(st) || jsonb_build_object(
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'invoice_id', si.id, 'invoice_no', si.invoice_no, 'po_no', po.po_no, 'invoice_date', si.invoice_date,
        'due_date', sl.due_date, 'total_sen', si.total_sen, 'paid_sen', least(si.paid_sen, si.total_sen),
        'due_sen', greatest(si.total_sen - si.paid_sen, 0), 'amount_sen', sl.amount_sen, 'status', si.status
      ) order by sl.due_date, si.invoice_no)
      from public.supplier_statement_lines sl
      join public.supplier_invoices si on si.id = sl.invoice_id
      join public.purchase_orders po on po.id = si.purchase_order_id
      where sl.statement_id = st.id), '[]'::jsonb),
    'payments', coalesce((
      select jsonb_agg(public._supplier_payment_json(p) order by p.created_at desc)
      from public.supplier_payments p
      where p.company_id = st.company_id and p.wholesaler_id = st.wholesaler_id
        and (p.statement_id = st.id or p.statement_id is null) and p.created_at >= st.issued_at), '[]'::jsonb),
    'actions', jsonb_build_object('can_record_payment', v_finance and st.status = 'issued'));
end;
$$;

-- 月结单列表（新到旧）。公司给 p_company_id，批发商给 p_wholesaler_id
create or replace function public.list_supplier_statements(
  p_company_id uuid default null,
  p_wholesaler_id uuid default null,
  p_period_month date default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_company_id is null and p_wholesaler_id is null then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'scope';
  end if;
  if not (public.is_admin()
          or (p_company_id is not null and public.has_company_role(p_company_id, '{admin,finance}'))
          or (p_wholesaler_id is not null and public.is_wholesaler_member(p_wholesaler_id))) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(public._supplier_statement_row_json(st) order by st.period_month desc, st.statement_no desc)
    from public.supplier_statements st
    where (p_company_id is null or st.company_id = p_company_id)
      and (p_wholesaler_id is null or st.wholesaler_id = p_wholesaler_id)
      and (p_period_month is null or st.period_month = date_trunc('month', p_period_month)::date)
      and st.status <> 'void'
  ), '[]'::jsonb);
end;
$$;

-- finance 记录「我们付了」（钱是公司自己转给批发商的）。批发商确认收到才算数
create or replace function public.record_supplier_payment(
  p_company_id uuid,
  p_wholesaler_id uuid,
  p_amount_sen int,
  p_paid_on date,
  p_reference text,
  p_statement_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.supplier_payments%rowtype;
begin
  perform public._require_company_role(p_company_id, '{finance}');
  perform public._require_company_active(p_company_id);
  if not exists (select 1 from public.wholesalers w where w.id = p_wholesaler_id) then
    raise exception 'WHOLESALER_NOT_FOUND' using errcode = 'P0001';
  end if;
  if p_amount_sen is null or p_amount_sen <= 0 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  if p_paid_on is null or p_paid_on > public.today_myt() + 1 or p_paid_on < public.today_myt() - 400 then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'paid_on';
  end if;
  if length(p_reference) > 120 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  if p_statement_id is not null and not exists (
       select 1 from public.supplier_statements st
       where st.id = p_statement_id and st.company_id = p_company_id and st.wholesaler_id = p_wholesaler_id) then
    raise exception 'STATEMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  insert into public.supplier_payments (company_id, wholesaler_id, statement_id, amount_sen, paid_on, reference, recorded_by)
  values (p_company_id, p_wholesaler_id, p_statement_id, p_amount_sen, p_paid_on, nullif(trim(p_reference), ''), auth.uid())
  returning * into p;
  perform public._notify_wholesaler(p_wholesaler_id, p_company_id, 'supplier_payment_recorded', jsonb_build_object(
    'payment_id', p.id, 'amount_sen', p.amount_sen, 'paid_on', p.paid_on, 'reference', p.reference,
    'statement_id', p.statement_id));
  perform public._company_audit('record_supplier_payment', 'supplier_payments', p.id::text, p_company_id);
  return public._supplier_payment_json(p);
end;
$$;

-- 批发商确认收到：从最早到期的已批发票开始扣；扣满的发票 → paid；月结单欠款 0 → settled
create or replace function public.confirm_supplier_payment(p_payment_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.supplier_payments%rowtype;
  v_left bigint;
  v_take bigint;
  i record;
begin
  select * into p from public.supplier_payments where id = p_payment_id for update;
  if not found then
    raise exception 'SUPPLIER_PAYMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_wholesaler_member(p.wholesaler_id);
  if p.confirmed_at is not null then
    return public._supplier_payment_json(p);       -- 按两次：什么都不做
  end if;
  v_left := p.amount_sen;
  for i in
    select si.id, si.total_sen - si.paid_sen as due
    from public.supplier_invoices si
    where si.company_id = p.company_id and si.wholesaler_id = p.wholesaler_id
      and si.status = 'approved' and si.paid_sen < si.total_sen
    order by si.due_date, si.invoice_date, si.created_at, si.invoice_no, si.id
    for update
  loop
    exit when v_left <= 0;
    v_take := least(v_left, i.due);
    update public.supplier_invoices set
      paid_sen = paid_sen + v_take::int,
      status = case when paid_sen + v_take >= total_sen then 'paid' else status end::public.supplier_invoice_status
    where id = i.id;
    v_left := v_left - v_take;
  end loop;
  update public.supplier_payments set
    confirmed_by = auth.uid(), confirmed_at = now(), disputed_at = null, dispute_reason = null, unallocated_sen = v_left::int
  where id = p.id
  returning * into p;
  perform public._refresh_statements(p.company_id, p.wholesaler_id);
  perform public._notify_company(p.company_id, '{finance}', 'supplier_payment_confirmed', jsonb_build_object(
    'payment_id', p.id, 'amount_sen', p.amount_sen, 'paid_on', p.paid_on,
    'wholesaler_name', (select w.name from public.wholesalers w where w.id = p.wholesaler_id)));
  perform public._wholesaler_audit('confirm_supplier_payment', 'supplier_payments', p.id::text, p.wholesaler_id, p.company_id);
  return public._supplier_payment_json(p);
end;
$$;

-- 批发商说没收到（要写原因）。之后收到了还可以再按确认
create or replace function public.dispute_supplier_payment(p_payment_id uuid, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.supplier_payments%rowtype;
begin
  select * into p from public.supplier_payments where id = p_payment_id for update;
  if not found then
    raise exception 'SUPPLIER_PAYMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  perform public._require_wholesaler_member(p.wholesaler_id);
  if p.confirmed_at is not null then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'confirmed';
  end if;
  if nullif(trim(p_reason), '') is null or length(p_reason) > 500 then
    raise exception 'INVALID_NOTE' using errcode = 'P0001';
  end if;
  update public.supplier_payments set disputed_at = now(), dispute_reason = trim(p_reason) where id = p.id
  returning * into p;
  perform public._notify_company(p.company_id, '{finance}', 'supplier_payment_disputed', jsonb_build_object(
    'payment_id', p.id, 'amount_sen', p.amount_sen, 'paid_on', p.paid_on, 'reason', p.dispute_reason,
    'wholesaler_name', (select w.name from public.wholesalers w where w.id = p.wholesaler_id)));
  perform public._wholesaler_audit('dispute_supplier_payment', 'supplier_payments', p.id::text, p.wholesaler_id, p.company_id);
  return public._supplier_payment_json(p);
end;
$$;

-- 付款记录列表（新到旧）。公司 admin / finance 或批发商
create or replace function public.list_supplier_payments(
  p_company_id uuid default null,
  p_wholesaler_id uuid default null,
  p_limit int default 50
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_company_id is null and p_wholesaler_id is null then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'scope';
  end if;
  if not (public.is_admin()
          or (p_company_id is not null and public.has_company_role(p_company_id, '{admin,finance}'))
          or (p_wholesaler_id is not null and public.is_wholesaler_member(p_wholesaler_id))) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(public._supplier_payment_json(x) order by x.created_at desc, x.id)
    from (
      select p.* from public.supplier_payments p
      where (p_company_id is null or p.company_id = p_company_id)
        and (p_wholesaler_id is null or p.wholesaler_id = p_wholesaler_id)
      order by p.created_at desc
      limit greatest(least(coalesce(p_limit, 50), 200), 1)
    ) x
  ), '[]'::jsonb);
end;
$$;

-- =============================================================================
-- H. 扩充旧函数
-- =============================================================================

-- 采购单列表的一行（照 20261203000100）：多收货 / 开票的数字，列表上就看得到收了多少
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
    'accepted_value_sen', po.accepted_value_sen, 'invoiced_total_sen', po.invoiced_total_sen,
    'received_at', po.received_at, 'supplier_delivered_at', po.supplier_delivered_at,
    'receipt_count', (select count(*) from public.goods_receipts g where g.purchase_order_id = po.id and g.status = 'posted'),
    'cursor', public._doc_cursor(po.issued_at, po.id))
  from public.orders o
  join public.shops s on s.id = po.shop_id
  join public.wholesalers w on w.id = po.wholesaler_id
  where o.id = po.order_id;
$$;

-- get_purchase_order（照 20261203000100）：行有真的接受 / 拒收 / 开票数量；多收货单、发票、能做什么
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
  v_admin boolean := public.is_admin();
  v_buyer boolean;
  v_seller boolean;
  v_co_admin boolean;
  v_receiver boolean;
  v_finance boolean;
  v_receivable boolean;
begin
  select * into po from public.purchase_orders where id = p_po_id;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  v_buyer := public.can_access_site(po.shop_id);
  v_seller := public.is_wholesaler_member(po.wholesaler_id);
  if not (v_buyer or v_seller or v_admin) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  select * into o from public.orders where id = po.order_id;
  v_co_admin := v_admin or public.has_company_role(po.company_id, '{admin}');
  v_receiver := v_admin or (v_buyer and public.has_company_role(po.company_id, '{admin,approver,requester}'));
  v_finance := v_admin or public.has_company_role(po.company_id, '{admin,finance}');
  v_receivable := po.status in ('acknowledged', 'partially_received') and o.status in ('confirmed', 'delivering', 'delivered');
  return public._purchase_order_row_json(po) || jsonb_build_object(
    'company_name', (select c.name from public.companies c where c.id = po.company_id),
    'shop', public._company_site_json(po.shop_id),
    'note', o.note,
    'issued_by_name', public._person_name(po.issued_by),
    'closed_at', po.closed_at,
    'close_reason', po.close_reason,
    'short_closed_at', po.short_closed_at,
    'short_close_reason', po.short_close_reason,
    'lines', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', i.id, 'product_id', i.product_id, 'name', i.name_snapshot, 'unit', i.unit_snapshot,
        'pack_qty', i.pack_qty_snapshot, 'unit_price_sen', i.unit_price_sen, 'qty', i.qty,
        'line_total_sen', i.line_total_sen, 'is_out_of_stock', i.is_out_of_stock,
        'accepted_qty', l.accepted_qty, 'rejected_qty', l.rejected_qty, 'invoiced_qty', l.billed_qty,
        'approved_invoice_qty', l.approved_qty,
        'remaining_qty', case when i.is_out_of_stock then 0 else greatest(i.qty - l.accepted_qty - l.rejected_qty, 0) end,
        'requisition_line_id', i.requisition_line_id
      ) order by i.is_out_of_stock, i.name_snapshot, i.id)
      from public.order_items i
      join public._po_lines(po.id) l on l.order_item_id = i.id
      where i.order_id = o.id
    ), '[]'::jsonb),
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'from_status', e.from_status, 'to_status', e.to_status, 'channel', e.channel, 'note', e.note,
        'created_at', e.created_at) order by e.created_at, e.id)
      from public.order_status_events e where e.order_id = o.id
    ), '[]'::jsonb),
    'receipts', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', g.id, 'grn_no', g.grn_no, 'status', g.status, 'received_at', g.received_at,
        'received_by_name', public._person_name(g.received_by), 'is_auto', g.is_auto,
        'delivery_order_no', g.delivery_order_no, 'note', g.note, 'photo_paths', to_jsonb(g.photo_paths),
        'void_reason', g.void_reason,
        'lines', (
          select jsonb_agg(jsonb_build_object(
            'order_item_id', gl.order_item_id, 'name', i.name_snapshot, 'received_qty', gl.received_qty,
            'accepted_qty', gl.accepted_qty, 'rejected_qty', gl.rejected_qty, 'reject_reason', gl.reject_reason,
            'note', gl.note) order by i.name_snapshot, i.id)
          from public.goods_receipt_lines gl join public.order_items i on i.id = gl.order_item_id
          where gl.grn_id = g.id)
      ) order by g.received_at, g.grn_no)
      from public.goods_receipts g where g.purchase_order_id = po.id
    ), '[]'::jsonb),
    'invoices', coalesce((
      select jsonb_agg(public._supplier_invoice_row_json(si) order by si.created_at, si.id)
      from public.supplier_invoices si
      where si.purchase_order_id = po.id and si.status <> 'void'
        and (v_admin or si.status <> 'draft'
             or (v_seller and public._invoice_side(si.source) = 'seller')
             or (v_finance and public._invoice_side(si.source) = 'company'))
        and (v_admin or v_seller or v_finance)
    ), '[]'::jsonb),
    'actions', jsonb_build_object(
      'can_cancel', v_co_admin and po.status in ('issued', 'acknowledged') and o.status in ('pending', 'confirmed'),
      'can_receive', v_receiver and v_receivable,
      'can_close_short', v_co_admin and v_receivable,
      'can_close', v_finance and po.status = 'received',
      'can_void_receipt', v_co_admin and po.status in ('partially_received', 'received'),
      'can_invoice', (v_seller or v_admin) and po.status <> 'cancelled'
                     and exists (select 1 from public._po_lines(po.id) l where l.accepted_qty > l.open_qty))
  );
end;
$$;

-- 预算用了多少（照 20261203000100，改成看收货单）。货价，不含运费：
--   received  = 那个月开的收货单接受的数量 × 采购单价（没有采购单的订单照旧看那个月已送达的）
--   committed = 已批还没下单的申请单行（那个月批的）
--               + 那个月发出、还没收完的采购单剩下的数量（订的 − 接受 − 拒收；「剩下的不要了」之后不算）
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
    select o.id as order_id, o.status, i.id as item_id, i.qty, i.unit_price_sen, i.line_total_sen::bigint as amount,
           po.id as po_id, po.status as po_status,
           (date_trunc('month', coalesce(o.delivered_at, o.created_at) at time zone 'Asia/Kuala_Lumpur'))::date as month,
           (date_trunc('month', o.created_at at time zone 'Asia/Kuala_Lumpur'))::date as issued_month
    from public.orders o
    join public.shops s on s.id = o.shop_id and s.company_id = p_company_id
    join public.order_items i on i.order_id = o.id and not i.is_out_of_stock
    left join public.purchase_orders po on po.order_id = o.id
    left join public.products p on p.id = i.product_id
    left join public.catalog_items ci on ci.id = i.catalog_item_id
    where (p_shop_id is null or o.shop_id = p_shop_id)
      and o.status in ('pending', 'confirmed', 'delivering', 'delivered')
      and (p_category_id is null or public._category_under(coalesce(p.category_id, ci.category_id), p_category_id))
  ),
  receipts as (
    select it.item_id,
           sum(gl.accepted_qty) as accepted, sum(gl.rejected_qty) as rejected,
           sum(gl.accepted_qty::bigint * it.unit_price_sen)
             filter (where (date_trunc('month', g.received_at at time zone 'Asia/Kuala_Lumpur'))::date = p_month) as in_month
    from items it
    join public.goods_receipt_lines gl on gl.order_item_id = it.item_id
    join public.goods_receipts g on g.id = gl.grn_id and g.status = 'posted'
    where it.po_id is not null
    group by it.item_id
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
    (coalesce((select sum(amount) from items where po_id is null and status = 'delivered' and month = p_month), 0)
      + coalesce((select sum(in_month) from receipts), 0))::bigint,
    (coalesce((select sum(amount) from items where po_id is null and status <> 'delivered' and month = p_month), 0)
      + coalesce((
          select sum(greatest(it.qty - coalesce(rc.accepted, 0) - coalesce(rc.rejected, 0), 0)::bigint * it.unit_price_sen)
          from items it left join receipts rc on rc.item_id = it.item_id
          where it.po_id is not null and it.po_status in ('issued', 'acknowledged', 'partially_received')
            and it.issued_month = p_month), 0)
      + (select amount from approved))::bigint;
$$;

-- get_company_context（照 20261203000100）：counts 多 to_receive、invoices_to_review、statements_due、payments_disputed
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
  v_fin boolean;
begin
  perform public._require_company_role(p_company_id, '{admin,approver,finance,requester}');
  select * into m from public.company_members x
  where x.company_id = p_company_id and x.user_id = auth.uid() and x.is_active;
  v_all := m.user_id is null or m.all_sites or m.roles && '{admin,finance}'::public.company_role[];
  v_fin := m.user_id is null or m.roles && '{admin,finance}'::public.company_role[];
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
                                 and (v_all or public.can_access_site(po.shop_id))),
      'to_receive', (select count(*) from public.purchase_orders po
                     join public.orders o on o.id = po.order_id
                     where po.company_id = p_company_id and po.status in ('acknowledged', 'partially_received')
                       and o.status in ('confirmed', 'delivering', 'delivered')
                       and (v_all or public.can_access_site(po.shop_id))),
      'invoices_to_review', case when v_fin then (
        select count(*) from public.supplier_invoices si
        where si.company_id = p_company_id and si.status in ('matched', 'exception')) else 0 end,
      'statements_due', case when v_fin then (
        select count(*) from public.supplier_statements st
        where st.company_id = p_company_id and st.status = 'issued') else 0 end,
      'payments_disputed', case when v_fin then (
        select count(*) from public.supplier_payments p
        where p.company_id = p_company_id and p.confirmed_at is null and p.disputed_at is not null) else 0 end
    )
  );
end;
$$;

-- 批发商 App 的「公司采购」：要开发票的采购单、发票有问题的、月结单、等确认的付款、赊账申请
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
      'credit_requests', jsonb_array_length(v_credit)));
end;
$$;

-- =============================================================================
-- I. AI 读发票 / 送货单（parse-procurement-doc）。AI 只出草稿：发票草稿要人送出，收货单只是画面预填
-- =============================================================================

-- 采购单的行给 AI 对（P1、P2…；不算缺货的），照名字排，每次都一样
create or replace function public._po_doc_lines(p_po_id uuid)
returns table (
  ref text, order_item_id uuid, name text, unit public.sell_unit, pack_qty int, ordered_qty int, unit_price_sen int,
  accepted_qty int, rejected_qty int, open_qty int)
language sql
stable
security definer
set search_path = ''
as $$
  select 'P' || row_number() over (order by l.name, l.order_item_id), l.order_item_id, l.name, l.unit, l.pack_qty,
         l.ordered_qty, l.unit_price_sen, l.accepted_qty, l.rejected_qty, l.open_qty
  from public._po_lines(p_po_id) l
  where not l.is_out_of_stock;
$$;

-- 正整数（1 到 p_max），不是就 null
create or replace function public._pos_int(p text, p_max bigint)
returns int
language sql
immutable
set search_path = ''
as $$
  select case when p ~ '^\d{1,10}$' and p::bigint between 1 and least(p_max, 2000000000) then p::int end;
$$;

create or replace function public._procurement_doc_json(d public.procurement_documents)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', d.id, 'kind', d.kind, 'status', d.status, 'error_message', d.error_message,
    'purchase_order_id', d.purchase_order_id, 'file_path', d.file_path, 'file_type', d.file_type,
    'result_ref', d.result_ref, 'draft', d.ai_raw -> 'result', 'created_at', d.created_at);
$$;

-- 我能不能碰这份文件（上传的那一方）
create or replace function public._can_access_procurement_doc(d public.procurement_documents)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
      or (d.wholesaler_id is not null and public.is_wholesaler_member(d.wholesaler_id))
      or (d.company_id is not null and exists (
            select 1 from public.purchase_orders po
            where po.id = d.purchase_order_id
              and (public.can_access_site(po.shop_id) or public.has_company_role(d.company_id, '{admin,finance}'))));
$$;

-- 登记一份上传好的文件（照片 / PDF 已经在 procurement-docs bucket 里），之后叫 parse-procurement-doc。
--   delivery_order：公司那边能收货的人（收货单预填）
--   invoice：那家批发商（自己的发票），或公司 admin / finance（代传）
create or replace function public.create_procurement_document(
  p_kind public.proc_doc_kind,
  p_po_id uuid,
  p_file_path text,
  p_file_type public.import_file_type
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  po public.purchase_orders%rowtype;
  v_seller boolean;
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'NOT_LOGGED_IN' using errcode = '42501';
  end if;
  select * into po from public.purchase_orders where id = p_po_id;
  if not found then
    raise exception 'PO_NOT_FOUND' using errcode = 'P0001';
  end if;
  if p_kind is null or p_kind not in ('invoice', 'delivery_order') or p_file_type is null or p_file_type not in ('image', 'pdf') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'kind';
  end if;
  v_seller := public.is_wholesaler_member(po.wholesaler_id);
  if p_kind = 'invoice' and v_seller then
    null;
  elsif p_kind = 'invoice' and (public.is_admin() or public.has_company_role(po.company_id, '{admin,finance}')) then
    v_seller := false;
  elsif p_kind = 'delivery_order'
        and (public.is_admin() or (public.can_access_site(po.shop_id)
                                   and public.has_company_role(po.company_id, '{admin,approver,requester}'))) then
    v_seller := false;
  else
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if not v_seller then
    perform public._require_company_active(po.company_id);
  end if;
  if po.status = 'cancelled' then
    raise exception 'INVALID_PO_STATE' using errcode = 'P0001', detail = po.status::text;
  end if;
  if p_file_path is null or length(p_file_path) > 300 or p_file_path like '%..%'
     or p_file_path not like ((case when v_seller then 'wholesaler/' || po.wholesaler_id::text
                                    else 'company/' || po.company_id::text end) || '/' || p_kind::text || '/%') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'file_path';
  end if;
  insert into public.procurement_documents (kind, company_id, wholesaler_id, purchase_order_id, file_path, file_type, created_by)
  values (p_kind, case when v_seller then null else po.company_id end, case when v_seller then po.wholesaler_id end,
          po.id, p_file_path, p_file_type, auth.uid())
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.get_procurement_document(p_doc_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
begin
  select * into d from public.procurement_documents where id = p_doc_id;
  if not found then
    raise exception 'DOCUMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public._can_access_procurement_doc(d) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  return public._procurement_doc_json(d);
end;
$$;

-- App 叫不到 parse-procurement-doc 时自己标失败（只能 processing → failed，代码只能是这三个）
create or replace function public.mark_procurement_document_failed(p_doc_id uuid, p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  d public.procurement_documents%rowtype;
begin
  select * into d from public.procurement_documents where id = p_doc_id for update;
  if not found then
    raise exception 'DOCUMENT_NOT_FOUND' using errcode = 'P0001';
  end if;
  if not public._can_access_procurement_doc(d) then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;
  if p_code is null or p_code not in ('START_FAILED', 'NETWORK', 'AUTH') then
    raise exception 'INVALID_VALUE' using errcode = 'P0001', detail = 'code';
  end if;
  if d.status = 'processing' and coalesce(d.ai_raw ->> 'state', '') <> 'running' then
    update public.procurement_documents set status = 'failed', error_message = p_code where id = d.id returning * into d;
  end if;
  return public._procurement_doc_json(d);
end;
$$;

-- 用量上限（照 20261203000100，数字没变）：每家公司或批发商 10 分钟 10 次 / 1 小时 40 / 1 天 150；
-- 审批说明另外每张申请单 1 小时 3 次
create or replace function public._procurement_ai_limits()
returns table (scope text, window_name text, window_sec int, max_runs int)
language sql
immutable
set search_path = ''
as $$
  values ('owner', '10min', 600, 10), ('owner', 'hour', 3600, 40), ('owner', 'day', 86400, 150),
         ('requisition', 'hour', 3600, 3);
$$;

-- 占一次 AI 用量（照 20261203000100）。多两种 p_kind：'invoice'、'delivery_order'（p_ref_id = procurement_documents.id）：
-- 检查这个人是上传那一方的、文件还在 processing、没有人在跑；用量算在上传那一方（公司或批发商）；占位
-- （ai_raw = {version, state: running, run_id, claimed_at, claimed_by}）。
-- 回传 {result: ok | not_found | not_member | not_processing | already_running | quota, …}；
-- 文件的 ok 多 {document_id, kind, file_path, file_type, purchase_order_id}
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
  v_doc boolean := p_kind in ('invoice', 'delivery_order');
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
  if p_kind is null or p_kind not in ('requisition_brief', 'invoice', 'delivery_order') then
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
               join public.purchase_orders po on po.id = d.purchase_order_id
               where m.company_id = v_company and m.user_id = p_user_id and m.is_active
                 and (m.roles && '{admin,finance}'::public.company_role[]
                      or public._user_can_access_site(p_user_id, po.shop_id))))) then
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
      'file_type', d.file_type, 'purchase_order_id', d.purchase_order_id);
  end if;
  return jsonb_build_object('result', 'ok');
end;
$$;

-- 给 AI 的资料：采购单号、两边的名字、采购单的行（P1…）。只给服务器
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

-- 写回 AI 的结果（Edge Function 已经整理过；数字在这里再检查一次）。p_run_id 要是占位的那一次。
--   delivery_order：只存「预填」（每行对到采购单的哪一行、数量夹在还没收的范围里），画面拿去预填，不建收货单
--   invoice：建一张发票草稿（status = draft；对到的行名字照采购单；没读到的数量 = 1、单价照采购单），
--            文件的 result_ref = 发票 id。要人看过按送出才对账
-- 回传 {result: ok | stale, document}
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

-- AI 失败：文件标成 failed（代码写进 error_message）。回传有没有标到
create or replace function public.fail_procurement_doc(p_run_id uuid, p_error_code text)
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
  update public.procurement_documents d set
    status = 'failed',
    error_message = left(coalesce(nullif(trim(p_error_code), ''), 'AI_FAILED'), 60),
    ai_raw = d.ai_raw || jsonb_build_object('state', 'failed', 'error', p_error_code, 'finished_at', now())
  where d.ai_raw ->> 'run_id' = p_run_id::text and d.status = 'processing';
  get diagnostics v_count = row_count;
  return v_count > 0;
end;
$$;

-- 卡住的文件（跟价目表同一套规则）：在跑超过 15 分钟 → AI_TIMEOUT；没人跑、15 分钟没动 → START_FAILED。
-- 顺便删掉两天前的用量记录。回传标了几份
create or replace function public.fail_stuck_procurement_docs()
returns int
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
  with stuck as (
    select d.id, case when d.ai_raw ->> 'state' = 'running' then 'AI_TIMEOUT' else 'START_FAILED' end as code
    from public.procurement_documents d
    where d.status = 'processing'
      and case when d.ai_raw ->> 'state' = 'running'
               then coalesce(public._try_timestamptz(d.ai_raw ->> 'claimed_at'), d.updated_at)
               else d.updated_at end < now() - interval '15 minutes'
    for update skip locked
  ),
  marked as (
    update public.procurement_documents d set
      status = 'failed', error_message = s.code,
      ai_raw = jsonb_build_object('version', 1)
        || case when jsonb_typeof(d.ai_raw) = 'object' then d.ai_raw else '{}'::jsonb end
        || jsonb_build_object('state', 'failed', 'error', s.code, 'interrupted', 'sweep', 'finished_at', now())
    from stuck s where d.id = s.id
    returning d.id
  )
  select count(*)::int into v_count from marked;
  delete from public.procurement_ai_runs r where r.created_at < now() - interval '2 days';
  return v_count;
end;
$$;

-- =============================================================================
-- J. 定时任务、通知
-- =============================================================================

-- 每天（马来西亚 00:40）：
--   1. 自动收货：批发商按了已送达（或订单已送达）超过公司的 auto_receive_days 天、一张收货单都没有 → 全数接受
--      （is_auto，通知能管那个分店的成员）。auto_receive_days 空 = 这家公司不自动
--   2. 关采购单：已经收完、发票都批了的（平常批发票那一刻就关了，这里补漏）
--   3. 发票到期提醒：已批没付清、3 天内到期的，提醒 finance 一次
--   4. 月结单：上个月的（generate_supplier_statements 自己不会重复开）
create or replace function public.run_procurement_daily()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  p record;
  v_auto int := 0;
  v_closed int := 0;
  v_reminded int := 0;
  v_statements int;
  v_grn uuid;
begin
  if not public.is_service_call() then
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;

  for p in
    select po.id, po.po_no, po.company_id, po.shop_id
    from public.purchase_orders po
    join public.orders o on o.id = po.order_id
    join public.companies c on c.id = po.company_id
    where po.status = 'acknowledged' and o.status in ('confirmed', 'delivering', 'delivered')
      and c.auto_receive_days is not null
      and coalesce(po.supplier_delivered_at, o.delivered_at) < now() - make_interval(days => c.auto_receive_days)
      and not exists (select 1 from public.goods_receipts g where g.purchase_order_id = po.id and g.status = 'posted')
    order by po.issued_at
    for update of po skip locked
  loop
    v_grn := public._post_goods_receipt(p.id, (
      select jsonb_agg(jsonb_build_object('order_item_id', l.order_item_id, 'received_qty', l.ordered_qty, 'rejected_qty', 0))
      from public._po_lines(p.id) l where not l.is_out_of_stock), null, '{}', null, true);
    perform public._notify_users(
      (select array_agg(m.user_id) from public.company_members m
       where m.company_id = p.company_id and m.is_active and public._user_can_access_site(m.user_id, p.shop_id)),
      p.company_id, 'po_auto_received',
      jsonb_build_object('purchase_order_id', p.id, 'po_no', p.po_no, 'grn_id', v_grn,
                         'shop_name', (select s.name from public.shops s where s.id = p.shop_id)));
    v_auto := v_auto + 1;
  end loop;

  for p in select po.id from public.purchase_orders po where po.status = 'received' loop
    if public._po_refresh(p.id) = 'closed' then
      v_closed := v_closed + 1;
    end if;
  end loop;

  for p in
    select si.id, si.company_id, si.invoice_no, si.total_sen - si.paid_sen as due_sen, si.due_date, si.wholesaler_id
    from public.supplier_invoices si
    where si.status = 'approved' and si.paid_sen < si.total_sen and si.due_reminded_at is null
      and si.due_date <= public.today_myt() + 3
    for update skip locked
  loop
    update public.supplier_invoices set due_reminded_at = now() where id = p.id;
    perform public._notify_company(p.company_id, '{finance}', 'supplier_invoice_due', jsonb_build_object(
      'invoice_id', p.id, 'invoice_no', p.invoice_no, 'due_sen', p.due_sen, 'due_date', p.due_date,
      'wholesaler_name', (select w.name from public.wholesalers w where w.id = p.wholesaler_id)));
    v_reminded := v_reminded + 1;
  end loop;

  v_statements := public.generate_supplier_statements();
  return jsonb_build_object('auto_received', v_auto, 'closed', v_closed, 'due_reminders', v_reminded, 'statements', v_statements);
end;
$$;

-- 定时任务（同名更新）：procurement-daily 多跑收货 / 月结；procurement-docs-sweep 每 5 分钟清卡住的文件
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

-- 只用推送的通知（照 20261130000100）：多这一期给批发商的（收货了、发票批了 / 有疑问、月结单、请确认付款、赊账申请）。
-- 没装 App 的批发商不发 WhatsApp（省钱；要另外送审模板），App 里看得到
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
    'supplier_payment_recorded', 'credit_terms_requested');
$$;

-- =============================================================================
-- K. RLS：全部表只开 select，新增 / 修改全部走函数；Storage
-- =============================================================================

alter table public.goods_receipts enable row level security;
alter table public.goods_receipt_lines enable row level security;
alter table public.company_supplier_terms enable row level security;
alter table public.supplier_invoices enable row level security;
alter table public.supplier_invoice_lines enable row level security;
alter table public.supplier_statements enable row level security;
alter table public.supplier_statement_lines enable row level security;
alter table public.supplier_payments enable row level security;
alter table public.procurement_documents enable row level security;

do $$
declare
  t text;
begin
  foreach t in array array[
    'goods_receipts', 'goods_receipt_lines', 'company_supplier_terms', 'supplier_invoices', 'supplier_invoice_lines',
    'supplier_statements', 'supplier_statement_lines', 'supplier_payments', 'procurement_documents'
  ] loop
    execute format(
      'create policy "admin: read" on public.%I for select to authenticated using ((select public.is_admin()))', t);
  end loop;
end;
$$;

-- RLS 用：我看不看得到这张采购单（能管那个分店，或是那家批发商）、这张发票、这张月结单
create or replace function public.can_view_purchase_order(p_po_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.purchase_orders po
                 where po.id = p_po_id
                   and (public.can_access_site(po.shop_id) or public.is_wholesaler_member(po.wholesaler_id)));
$$;

create or replace function public.can_view_supplier_invoice(p_invoice_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.supplier_invoices v where v.id = p_invoice_id and public._can_view_invoice(v));
$$;

create or replace function public.can_view_supplier_statement(p_statement_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.supplier_statements st
                 where st.id = p_statement_id
                   and (public.has_company_role(st.company_id, '{admin,finance}') or public.is_wholesaler_member(st.wholesaler_id)));
$$;

create policy "site member or seller: read goods receipts" on public.goods_receipts for select to authenticated
  using (public.can_view_purchase_order(purchase_order_id));
create policy "site member or seller: read goods receipt lines" on public.goods_receipt_lines for select to authenticated
  using (exists (select 1 from public.goods_receipts g where g.id = grn_id and public.can_view_purchase_order(g.purchase_order_id)));
create policy "admin finance: read supplier terms" on public.company_supplier_terms for select to authenticated
  using (public.has_company_role(company_id, '{admin,finance}'));
create policy "seller: read own supplier terms" on public.company_supplier_terms for select to authenticated
  using (public.is_wholesaler_member(wholesaler_id));
create policy "both sides: read supplier invoices" on public.supplier_invoices for select to authenticated
  using (public.can_view_supplier_invoice(id));
create policy "both sides: read supplier invoice lines" on public.supplier_invoice_lines for select to authenticated
  using (public.can_view_supplier_invoice(invoice_id));
create policy "both sides: read supplier statements" on public.supplier_statements for select to authenticated
  using (public.has_company_role(company_id, '{admin,finance}') or public.is_wholesaler_member(wholesaler_id));
create policy "both sides: read supplier statement lines" on public.supplier_statement_lines for select to authenticated
  using (public.can_view_supplier_statement(statement_id));
create policy "both sides: read supplier payments" on public.supplier_payments for select to authenticated
  using (public.has_company_role(company_id, '{admin,finance}') or public.is_wholesaler_member(wholesaler_id));
create policy "uploader: read procurement documents" on public.procurement_documents for select to authenticated
  using ((company_id is not null and company_id in (select public.my_company_ids()))
         or (wholesaler_id is not null and public.is_wholesaler_member(wholesaler_id)));

-- Storage 用：对方看不看得到这个档案——被一张自己看得到的发票（已送出）或收货单用到
create or replace function public.can_read_procurement_object(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.supplier_invoices v
                 where v.file_path = p_name and v.status <> 'draft' and public._can_view_invoice(v))
      or exists (select 1 from public.goods_receipts g
                 where p_name = any (g.photo_paths) and public.can_view_purchase_order(g.purchase_order_id));
$$;

-- bucket procurement-docs（私人，10 MB）。路径 company/<公司 id>/<kind>/<uuid>.<副档名> 或 wholesaler/<批发商 id>/<kind>/…
-- 自己那一方的成员可以上传 / 读；对方用 can_read_procurement_object；客服全部。可以重复跑
create or replace function public._setup_procurement_storage()
returns boolean
language plpgsql
set search_path = ''
as $$
begin
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null
     or to_regprocedure('storage.foldername(text)') is null then
    return false;
  end if;

  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('procurement-docs', 'procurement-docs', false, 10485760, array[
    'image/jpeg', 'image/png', 'image/webp', 'application/pdf',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'application/vnd.ms-excel', 'text/csv'])
  on conflict (id) do update set
    public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

  drop policy if exists "procurement docs: own side read" on storage.objects;
  drop policy if exists "procurement docs: own side upload" on storage.objects;
  drop policy if exists "procurement docs: admin full access" on storage.objects;

  create policy "procurement docs: own side read" on storage.objects for select to authenticated
    using (
      bucket_id = 'procurement-docs'
      and (((storage.foldername(name))[1] = 'company'
            and (storage.foldername(name))[2] in (select t.id::text from public.my_company_ids() as t(id)))
        or ((storage.foldername(name))[1] = 'wholesaler'
            and (storage.foldername(name))[2] in (select t.id::text from public.my_wholesaler_ids() as t(id)))
        or public.can_read_procurement_object(name))
    );
  create policy "procurement docs: own side upload" on storage.objects for insert to authenticated
    with check (
      bucket_id = 'procurement-docs'
      and (((storage.foldername(name))[1] = 'company'
            and (storage.foldername(name))[2] in (select t.id::text from public.my_company_ids() as t(id)))
        or ((storage.foldername(name))[1] = 'wholesaler'
            and (storage.foldername(name))[2] in (select t.id::text from public.my_wholesaler_ids() as t(id))))
    );
  create policy "procurement docs: admin full access" on storage.objects for all to authenticated
    using (bucket_id = 'procurement-docs' and (select public.is_admin()))
    with check (bucket_id = 'procurement-docs' and (select public.is_admin()));
  return true;
end;
$$;

do $$
begin
  if not public._setup_procurement_storage() then
    raise notice '没有 storage schema，跳过 procurement-docs bucket 和规则';
  end if;
end;
$$;

-- =============================================================================
-- L. 函数权限
-- =============================================================================

revoke execute on function
  public._po_lines(uuid),
  public._credit_exposure(uuid, uuid),
  public._notify_wholesaler(uuid, uuid, text, jsonb),
  public._require_wholesaler_member(uuid),
  public._wholesaler_audit(text, text, text, uuid, uuid),
  public.orders_after_change(),
  public._po_refresh(uuid),
  public._refresh_requisition_closed(uuid),
  public._rematch_po_invoices(uuid),
  public._post_goods_receipt(uuid, jsonb, text, text[], text, boolean),
  public.post_goods_receipt(uuid, jsonb, text, text[], text),
  public.void_goods_receipt(uuid, text),
  public.close_po_short(uuid, text),
  public.close_purchase_order(uuid, text),
  public._match_invoice(uuid),
  public._invoice_side(text),
  public._can_edit_invoice(public.supplier_invoices),
  public._can_view_invoice(public.supplier_invoices),
  public._supplier_invoice_row_json(public.supplier_invoices),
  public.get_supplier_invoice(uuid),
  public.save_supplier_invoice(uuid, uuid, jsonb, jsonb),
  public.create_invoice_from_po(uuid),
  public.submit_supplier_invoice(uuid),
  public.approve_supplier_invoice(uuid, text),
  public.dispute_supplier_invoice(uuid, text),
  public.void_supplier_invoice(uuid, text),
  public.list_supplier_invoices(uuid, uuid, public.supplier_invoice_status[], int, text),
  public._credit_terms_json(public.company_supplier_terms),
  public.request_credit_terms(uuid, uuid, int, int),
  public.respond_credit_terms(uuid, uuid, boolean, int, int),
  public.revoke_credit_terms(uuid, uuid),
  public.list_credit_terms(uuid, uuid),
  public._issue_purchase_orders(uuid, int, boolean),
  public._refresh_statements(uuid, uuid),
  public.generate_supplier_statements(date),
  public._supplier_statement_row_json(public.supplier_statements),
  public._supplier_payment_json(public.supplier_payments),
  public.get_supplier_statement(uuid),
  public.list_supplier_statements(uuid, uuid, date),
  public.record_supplier_payment(uuid, uuid, int, date, text, uuid),
  public.confirm_supplier_payment(uuid),
  public.dispute_supplier_payment(uuid, text),
  public.list_supplier_payments(uuid, uuid, int),
  public._purchase_order_row_json(public.purchase_orders),
  public.get_purchase_order(uuid),
  public._budget_usage(uuid, uuid, uuid, date, uuid),
  public.get_company_context(uuid),
  public.get_seller_procurement_home(uuid),
  public._po_doc_lines(uuid),
  public._pos_int(text, bigint),
  public._procurement_doc_json(public.procurement_documents),
  public._can_access_procurement_doc(public.procurement_documents),
  public.create_procurement_document(public.proc_doc_kind, uuid, text, public.import_file_type),
  public.get_procurement_document(uuid),
  public.mark_procurement_document_failed(uuid, text),
  public._procurement_ai_limits(),
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.get_procurement_doc_context(uuid),
  public.apply_procurement_doc(uuid, jsonb, jsonb),
  public.fail_procurement_doc(uuid, text),
  public.fail_stuck_procurement_docs(),
  public.run_procurement_daily(),
  public._schedule_procurement_jobs(),
  public._push_only_event(text),
  public.can_view_purchase_order(uuid),
  public.can_view_supplier_invoice(uuid),
  public.can_view_supplier_statement(uuid),
  public.can_read_procurement_object(text),
  public._setup_procurement_storage()
from public, anon, authenticated;

revoke execute on function public._schedule_procurement_jobs(), public._setup_procurement_storage() from service_role;

-- RLS / Storage 规则要用到的
grant execute on function
  public.can_view_purchase_order(uuid),
  public.can_view_supplier_invoice(uuid),
  public.can_view_supplier_statement(uuid),
  public.can_read_procurement_object(text)
to authenticated;

-- App / 网页（函数里面再检查角色）
grant execute on function
  public.post_goods_receipt(uuid, jsonb, text, text[], text),
  public.void_goods_receipt(uuid, text),
  public.close_po_short(uuid, text),
  public.close_purchase_order(uuid, text),
  public.get_supplier_invoice(uuid),
  public.save_supplier_invoice(uuid, uuid, jsonb, jsonb),
  public.create_invoice_from_po(uuid),
  public.submit_supplier_invoice(uuid),
  public.approve_supplier_invoice(uuid, text),
  public.dispute_supplier_invoice(uuid, text),
  public.void_supplier_invoice(uuid, text),
  public.list_supplier_invoices(uuid, uuid, public.supplier_invoice_status[], int, text),
  public.request_credit_terms(uuid, uuid, int, int),
  public.respond_credit_terms(uuid, uuid, boolean, int, int),
  public.revoke_credit_terms(uuid, uuid),
  public.list_credit_terms(uuid, uuid),
  public.get_supplier_statement(uuid),
  public.list_supplier_statements(uuid, uuid, date),
  public.record_supplier_payment(uuid, uuid, int, date, text, uuid),
  public.confirm_supplier_payment(uuid),
  public.dispute_supplier_payment(uuid, text),
  public.list_supplier_payments(uuid, uuid, int),
  public.get_purchase_order(uuid),
  public.get_company_context(uuid),
  public.get_seller_procurement_home(uuid),
  public.create_procurement_document(public.proc_doc_kind, uuid, text, public.import_file_type),
  public.get_procurement_document(uuid),
  public.mark_procurement_document_failed(uuid, text),
  public.generate_supplier_statements(date)
to authenticated;

-- 服务器（parse-procurement-doc、procurement-insights、定时任务）
grant execute on function
  public.reserve_procurement_ai_run(text, uuid, uuid, uuid),
  public.get_procurement_doc_context(uuid),
  public.apply_procurement_doc(uuid, jsonb, jsonb),
  public.fail_procurement_doc(uuid, text),
  public.fail_stuck_procurement_docs(),
  public.run_procurement_daily(),
  public.generate_supplier_statements(date)
to service_role;
