-- 导出公司采购网页（procure_web）和客服后台「公司」的示范数据（packages/core/test/fixtures/procure_*.json、admin_compan*.json）。
-- 由 tool/export_fixtures.sh 在「全部迁移 + seed.sql」的本机数据库上跑：用公司 admin 的身份注册公司、加分店、邀请成员、
-- 选方案；跑一次每天的公司收费工作（试用快结束 → 开第一期账单、通知）；再用 admin / requester / 客服的身份读出来。
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
\set QUIET 1

-- ---------- 账号 ----------
insert into auth.users (id, phone, raw_user_meta_data) values
  ('22222222-2222-4222-8222-222222222201', '60120000005', '{"locale": "zh", "full_name": "林美玲"}'),
  ('22222222-2222-4222-8222-222222222202', '60120000006', '{"locale": "en", "full_name": "Rajesh Kumar"}'),
  ('22222222-2222-4222-8222-222222222203', '60120000007', '{"locale": "ms", "full_name": "Aisyah"}'),
  ('00000000-0000-4000-c000-000000000003', '60120000003', '{"locale": "zh"}');
update public.profiles set role = 'admin', full_name = '客服 Mei' where id = '00000000-0000-4000-c000-000000000003';

-- ---------- 公司 admin：注册公司、分店、成员、方案 ----------
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.register_company('Grand Hotel Johor Bahru', 'hotel', (select id from public.regions where code = 'JHB'),
  '202301012345 (1234567-X)', 'ap@grandhotel.example',
  jsonb_build_object('name', 'Grand Hotel 中央厨房', 'zone_id', (select id from public.delivery_zones where code = 'tebrau'),
    'address', 'Jalan Molek 1, Taman Molek', 'contact_name', 'Chef Lim', 'phone', '0123334001', 'site_code', 'CK',
    'cost_center', 'CC-100')) is not null;
select public.add_company_site(c.id, 'Grand Hotel 宴会厅', (select id from public.delivery_zones where code = 'skudai'),
  'Jalan Skudai 8', 'Ms Tan', '0123334002', 'BQ', 'CC-200') is not null
from public.companies c;
select public.update_company(c.id, '{"legal_name": "Grand Hotel JB Sdn Bhd", "tin": "C2581234560", "billing_address": "Jalan Molek 1, 81100 Johor Bahru"}') is not null
from public.companies c;
select public.invite_company_member(c.id, '0120000006', '{finance}', true, null) is not null from public.companies c;
select public.invite_company_member(c.id, '0120000007', '{requester}', false,
  array[(select s.id from public.shops s where s.site_code = 'BQ')]) is not null from public.companies c;
select public.invite_company_member(c.id, '012-333 4444', '{approver}', true, null) is not null from public.companies c;
select public.change_company_plan(c.id, 'co_pro', 'monthly') is not null from public.companies c;

-- ---------- 试用还剩 5 天：每天的工作开第一期账单、通知 admin / finance ----------
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
update public.company_subscriptions set trial_ends_at = now() + interval '5 days';
select (public.run_company_billing_daily() ->> 'issued')::int = 1;
update public.notifications set read_at = now()
where event_type = 'company_trial_ending' and user_id = '22222222-2222-4222-8222-222222222201';

-- ---------- 第 2 期：审批规则、预算、申请单、采购单 ----------
-- 商品、分店的 id（seed.sql 的示范商品）
select id as cup16_a from public.products where name = '16安士 PP杯 95口径' \gset
select id as cup22_a from public.products where name = '22安士 PP杯 95口径' \gset
select id as lid_a from public.products where name = '95 平盖' \gset
select id as box_a from public.products where name = '650ml 长方饭盒连盖' \gset
select id as sauce_b from public.products where name = 'Sauce Cup 1oz + Lid' \gset
select id as cup16_c from public.products where name = 'Cawan PP 16oz 95mm' \gset
select id as napkin_c from public.products where name = 'Tisu Napkin 1 lapis' \gset
select id as ck from public.shops where site_code = 'CK' \gset
select id as bq from public.shops where site_code = 'BQ' \gset
select id as co from public.companies \gset

-- admin：规则（小额自动批准；超预算要财务也批；RM5,000 以下一层；大额两层）和这个月的预算
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.set_approval_rules(:'co', '[
  {"name": "小额自动批准（RM200 以下）", "priority": 1, "max_total_sen": 20000, "auto_approve": true},
  {"name": "超预算：财务也要批", "priority": 5, "over_budget_only": true,
   "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]},
  {"name": "RM5,000 以下", "priority": 10, "max_total_sen": 500000, "steps": [{"approver_role": "approver"}]},
  {"name": "大额（RM5,000 以上）", "priority": 20, "steps": [{"approver_role": "approver"}, {"approver_role": "finance"}]}
]'::jsonb) is not null;
select public.set_company_budgets(:'co', public.today_myt(), jsonb_build_array(
  jsonb_build_object('shop_id', :'bq', 'amount_sen', 400000),
  jsonb_build_object('shop_id', :'ck', 'amount_sen', 800000),
  jsonb_build_object('category_id', (select id from public.categories where code = 'cups'), 'amount_sen', 1000000))) is not null;

-- requester（Aisyah，只管宴会厅）
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
-- R1：上个月的补货（批准 → 自动发采购单 → 批发商送到了）
select public.create_requisition(:'bq', '宴会厅每周补货', null, null) as r1 \gset
select public.save_requisition_lines(:'r1', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup16_a', 'qty', 2),
  jsonb_build_object('kind', 'catalog', 'product_id', :'lid_a', 'qty', 2))) is not null;
select public.submit_requisition(:'r1', (public.get_requisition(:'r1') -> 'quote' ->> 'total_sen')::int) is not null;
-- R7：饭盒（等一下被退回）
select public.create_requisition(:'bq', '打包饭盒', public.today_myt() + 5, null) as r7 \gset
select public.save_requisition_lines(:'r7', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'box_a', 'qty', 5))) is not null;
select public.submit_requisition(:'r7', (public.get_requisition(:'r7') -> 'quote' ->> 'total_sen')::int) is not null;

select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.approve_requisition(:'r1', 1, null) is not null;
select public.return_requisition(:'r7', 1, '饭盒请改跟 Skudai Plastik 买，每个便宜 7%') is not null;

-- R1 是 40 天前的事：批发商确认、送到了（时间往前移，不算进这个月的预算、也不在 72 小时内）
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
select (select order_id from public.purchase_orders where requisition_id = :'r1') as o1 \gset
select public.confirm_order(:'o1') is not null;
select public.set_order_status(:'o1', 'delivering') is null;
select public.set_order_status(:'o1', 'delivered') is null;
update public.requisitions set pr_no = 'PR' || to_char(now() - interval '40 days', 'YYMM') || '-00001' where id = :'r1';
update public.purchase_orders set po_no = 'PO' || to_char(now() - interval '40 days', 'YYMM') || '-00001' where requisition_id = :'r1';
update public.requisitions set created_at = created_at - interval '40 days', submitted_at = submitted_at - interval '40 days',
  approved_at = approved_at - interval '40 days', decided_at = decided_at - interval '40 days' where id = :'r1';
update public.requisition_events set created_at = created_at - interval '40 days' where requisition_id = :'r1';
update public.requisition_approvals set decided_at = decided_at - interval '40 days' where requisition_id = :'r1';
update public.purchase_orders set issued_at = issued_at - interval '40 days',
  supplier_delivered_at = supplier_delivered_at - interval '38 days' where requisition_id = :'r1';
update public.orders set created_at = created_at - interval '40 days', confirmed_at = confirmed_at - interval '40 days',
  delivering_at = delivering_at - interval '39 days', delivered_at = delivered_at - interval '38 days' where id = :'o1';
update public.order_status_events set created_at = created_at - interval '39 days' where order_id = :'o1';
update public.notifications set created_at = created_at - interval '40 days', read_at = now() - interval '39 days'
where payload ->> 'requisition_id' = :'r1';

select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
-- R6：纸巾 RM71（小额：自动批准、系统马上发采购单）
select public.create_requisition(:'bq', '纸巾', null, null) as r6 \gset
select public.save_requisition_lines(:'r6', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'napkin_c', 'qty', 30))) is not null;
select public.submit_requisition(:'r6', (public.get_requisition(:'r6') -> 'quote' ->> 'total_sen')::int) is not null;
-- R5：圣诞旺季的大单（两层：approver 批了，等财务）
select public.create_requisition(:'bq', '圣诞旺季备货', public.today_myt() + 7, '12 月 20 日前要到，分两车送也可以') as r5 \gset
select public.save_requisition_lines(:'r5', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup16_c', 'qty', 40),
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup22_a', 'qty', 25))) is not null;
select public.submit_requisition(:'r5', (public.get_requisition(:'r5') -> 'quote' ->> 'total_sen')::int) is not null;
-- R2：圣诞晚宴（超这个月的预算一点 → 财务也要批；等第 1 层）
select public.create_requisition(:'bq', '圣诞晚宴用的杯和饭盒', public.today_myt() + 4, null) as r2 \gset
select public.save_requisition_lines(:'r2', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup16_a', 'qty', 30, 'cost_center', 'CC-200'),
  jsonb_build_object('kind', 'catalog', 'product_id', :'box_a', 'qty', 20, 'cost_center', 'CC-200'))) is not null;
select public.submit_requisition(:'r2', (public.get_requisition(:'r2') -> 'quote' ->> 'total_sen')::int) is not null;
-- R3：同一天再开一张（跟 R2 加起来超过 RM5,000 → 拆单警告）
select public.create_requisition(:'bq', '22 安士杯补货', public.today_myt() + 4, null) as r3 \gset
select public.save_requisition_lines(:'r3', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup22_a', 'qty', 20))) is not null;
select public.submit_requisition(:'r3', (public.get_requisition(:'r3') -> 'quote' ->> 'total_sen')::int) is not null;

select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.approve_requisition(:'r5', 1, '圣诞旺季，数量跟去年差不多') is not null;
-- R4：admin 自己在中央厨房开的草稿（有一家不到最低消费、有一行没上架的货）
select public.create_requisition(:'ck', '中央厨房 12 月补货', null, null) as r4 \gset
select public.save_requisition_lines(:'r4', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'sauce_b', 'qty', 1),
  jsonb_build_object('kind', 'catalog', 'product_id', :'napkin_c', 'qty', 10),
  jsonb_build_object('kind', 'free_text', 'description', '不锈钢保温汤桶 40L', 'qty', 2, 'unit', 'piece', 'unit_price_sen', 18000))) is not null;

-- 审批说明（示范用的样本：真的是 Edge Function procurement-insights 叫 Claude 写的，这里照同一个格式手写两份存进去）
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
select public.save_requisition_ai_summary(:'r3', public._insights_hash(r.insights), jsonb_build_object(
  'recommendation', 'review',
  'summary', jsonb_build_object(
    'zh', '宴会厅申请 20 箱 22 安士杯，共 RM 1,960.00。同一个申请人今天还有另一张 RM 4,110.00 的申请单在等审批，两张加起来超过 RM 5,000.00 的审批限额。',
    'en', 'The banquet hall requests 20 cartons of 22oz cups for RM 1,960.00. The same requester has another RM 4,110.00 requisition waiting today; together they exceed the RM 5,000.00 approval limit.',
    'ms', 'Dewan bankuet memohon 20 karton cawan 22oz berjumlah RM 1,960.00. Pemohon yang sama ada satu lagi permohonan RM 4,110.00 hari ini; jumlah kedua-duanya melebihi had kelulusan RM 5,000.00.'),
  'points', jsonb_build_array(jsonb_build_object('code', 'split_suspected', 'line_no', null, 'text', jsonb_build_object(
    'zh', '可能是拆单：这张加上 ' || (select pr_no from public.requisitions where id = :'r2') || ' 共 RM 6,070.00，超过 RM 5,000.00。可以问申请人为什么分开，或合成一张走大额审批。',
    'en', 'Possible split: with ' || (select pr_no from public.requisitions where id = :'r2') || ' the total is RM 6,070.00, above RM 5,000.00. Ask the requester why they are separate, or combine them for large-amount approval.',
    'ms', 'Mungkin dipecahkan: bersama ' || (select pr_no from public.requisitions where id = :'r2') || ' jumlahnya RM 6,070.00, melebihi RM 5,000.00. Tanya pemohon mengapa diasingkan, atau gabungkan untuk kelulusan jumlah besar.'))),
  'model', 'claude-opus-5-5', 'generated_at', now()))
from public.requisitions r where r.id = :'r3';
select public.save_requisition_ai_summary(:'r2', public._insights_hash(r.insights), jsonb_build_object(
  'recommendation', 'review',
  'summary', jsonb_build_object(
    'zh', '宴会厅为圣诞晚宴申请 30 箱 16 安士杯和 20 箱饭盒，共 RM 4,110.00。批了之后这个月的预算会超 RM 176.00；饭盒另一家每个便宜一点。',
    'en', 'The banquet hall requests 30 cartons of 16oz cups and 20 cartons of containers for the Christmas dinner, RM 4,110.00 in total. Approving it puts this month''s budget RM 176.00 over; another supplier lists the containers slightly cheaper.',
    'ms', 'Dewan bankuet memohon 30 karton cawan 16oz dan 20 karton bekas untuk makan malam Krismas, berjumlah RM 4,110.00. Jika diluluskan, bajet bulan ini terlebih RM 176.00; pembekal lain menawarkan bekas dengan harga lebih rendah sedikit.'),
  'points', jsonb_build_array(
    jsonb_build_object('code', 'over_budget', 'line_no', null, 'text', jsonb_build_object(
      'zh', '宴会厅这个月的预算是 RM 4,000.00，批了这张会超 RM 176.00，所以财务也要批。',
      'en', 'The banquet hall budget this month is RM 4,000.00; this requisition takes it RM 176.00 over, so finance must approve too.',
      'ms', 'Bajet dewan bankuet bulan ini RM 4,000.00; permohonan ini melebihinya sebanyak RM 176.00, jadi kewangan juga perlu meluluskan.')),
    jsonb_build_object('code', 'cheaper_offer_available', 'line_no', 2, 'text', jsonb_build_object(
      'zh', '饭盒：Demo Pemborong C: Skudai Plastik 每个 RM 0.2400，比现在选的 RM 0.2600 便宜 7.7%。可以请申请人改跟这家买。',
      'en', 'Containers: Demo Pemborong C: Skudai Plastik lists RM 0.2400 per piece, 7.7% below the chosen RM 0.2600. You could ask the requester to switch.',
      'ms', 'Bekas: Demo Pemborong C: Skudai Plastik menawarkan RM 0.2400 sebiji, 7.7% lebih rendah daripada RM 0.2600 yang dipilih. Boleh minta pemohon tukar pembekal.'))),
  'model', 'claude-opus-5-5', 'generated_at', now()))
from public.requisitions r where r.id = :'r2';

-- ---------- 第 3 期：赊账、收货、发票和对账、月结单、付款 ----------
select (select wholesaler_id from public.products where id = :'cup16_a') as w_a \gset
select (select wholesaler_id from public.products where id = :'napkin_c') as w_c \gset
select (select id from public.purchase_orders where requisition_id = :'r1') as po1 \gset
select (select id from public.purchase_orders where requisition_id = :'r6') as po6 \gset

-- R1 的采购单（上个月）：Aisyah 收货 → 批发商用收货数量开发票 → finance 批准 → 上个月的月结单 → finance 记录付款（等批发商确认）
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.post_goods_receipt(:'po1', (
  select jsonb_agg(jsonb_build_object('order_item_id', i.id, 'received_qty', i.qty))
  from public.order_items i where i.order_id = :'o1'), 'DO-20611', '{}', null) is not null;
-- 客服代批发商开发票（示范资料里批发商没有自己的账号）
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.create_invoice_from_po(:'po1') as inv1 \gset
select public.save_supplier_invoice(:'inv1', null, '{"invoice_no": "KP-10611"}', (
  select jsonb_agg(jsonb_build_object('order_item_id', il.order_item_id, 'qty', il.qty, 'unit_price_sen', il.unit_price_sen) order by il.line_no)
  from public.supplier_invoice_lines il where il.invoice_id = :'inv1')) is not null;
select public.submit_supplier_invoice(:'inv1') is not null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222202", "role": "authenticated"}', false) is not null;
select public.approve_supplier_invoice(:'inv1') is not null;
-- 这些都是 38 天前的事
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
update public.goods_receipts set received_at = received_at - interval '38 days',
  grn_no = 'GR' || to_char(now() - interval '38 days', 'YYMM') || '-00001' where purchase_order_id = :'po1';
update public.purchase_orders set received_at = received_at - interval '38 days', closed_at = closed_at - interval '37 days' where id = :'po1';
update public.supplier_invoices set invoice_date = invoice_date - 37, due_date = due_date - 37,
  created_at = created_at - interval '37 days', submitted_at = submitted_at - interval '37 days',
  approved_at = approved_at - interval '36 days' where id = :'inv1';
update public.commission_records set period_month = date_trunc('month', now() - interval '38 days')::date,
  created_at = created_at - interval '38 days' where order_id = :'o1';
update public.notifications set created_at = created_at - interval '37 days', read_at = now() - interval '36 days'
where payload ->> 'purchase_order_id' = :'po1' or payload ->> 'invoice_id' = :'inv1';
select public.generate_supplier_statements() = 1;
select (select id from public.supplier_statements) as st1 \gset
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222202", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.record_supplier_payment(:'co', :'w_a', 20000, public.today_myt(), 'IBG 2612-0188', :'st1') is not null;

-- 赊账：Kedai Plastik（A）同意 30 天、额度 RM20,000；之后公司再申请 45 天（等批发商回）；也向 C 申请 14 天
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.request_credit_terms(:'co', :'w_a', 30, 2000000) is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.respond_credit_terms(:'co', :'w_a', true) is not null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222202", "role": "authenticated"}', false) is not null;
select public.request_credit_terms(:'co', :'w_a', 45, 3000000) is not null;
select public.request_credit_terms(:'co', :'w_c', 14, null) is not null;

-- R6（纸巾）：批发商确认、送到；Aisyah 全收；批发商开发票 → 对得上，等 finance 批
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select (select order_id from public.purchase_orders where id = :'po6') as o6 \gset
select public.confirm_order(:'o6') is not null;
select public.set_order_status(:'o6', 'delivering') is null;
select public.set_order_status(:'o6', 'delivered') is null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select public.post_goods_receipt(:'po6', (
  select jsonb_agg(jsonb_build_object('order_item_id', i.id, 'received_qty', i.qty))
  from public.order_items i where i.order_id = :'o6'), 'DO-88213', '{}', null) is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.create_invoice_from_po(:'po6') as inv6 \gset
select public.save_supplier_invoice(:'inv6', null, '{"invoice_no": "SP/2612/0457"}', (
  select jsonb_agg(jsonb_build_object('order_item_id', il.order_item_id, 'qty', il.qty, 'unit_price_sen', il.unit_price_sen) order by il.line_no)
  from public.supplier_invoice_lines il where il.invoice_id = :'inv6')) is not null;
select public.submit_supplier_invoice(:'inv6') is not null;

-- R8：宴会厅的杯和盖（记账 30 天）。批准 → 发采购单 → 批发商确认、送货 → 只到一部分、有一箱压坏了
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select public.create_requisition(:'bq', '宴会厅杯和盖补货', public.today_myt() + 2, null) as r8 \gset
select public.save_requisition_lines(:'r8', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'cup16_a', 'qty', 4),
  jsonb_build_object('kind', 'catalog', 'product_id', :'lid_a', 'qty', 3))) is not null;
select public.submit_requisition(:'r8', (public.get_requisition(:'r8') -> 'quote' ->> 'total_sen')::int) is not null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.approve_requisition(:'r8', (select current_step from public.requisitions where id = :'r8'), null) is not null;
-- 超预算的话还有 finance 那一层
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222202", "role": "authenticated"}', false) is not null;
select public.approve_requisition(:'r8', r.current_step, null) is not null from public.requisitions r
where r.id = :'r8' and r.status = 'pending_approval';
select (select id from public.purchase_orders where requisition_id = :'r8') as po8 \gset
select (select order_id from public.purchase_orders where id = :'po8') as o8 \gset
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.confirm_order(:'o8') is not null;
select public.set_order_status(:'o8', 'delivering') is null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select public.post_goods_receipt(:'po8', jsonb_build_array(
  jsonb_build_object('order_item_id', (select i.id from public.order_items i where i.order_id = :'o8' and i.product_id = :'cup16_a'),
                     'received_qty', 4, 'rejected_qty', 1, 'reject_reason', 'damaged', 'note', '一箱压坏了'),
  jsonb_build_object('order_item_id', (select i.id from public.order_items i where i.order_id = :'o8' and i.product_id = :'lid_a'),
                     'received_qty', 1)), 'DO-20877', '{}', '盖只到 1 箱，其余明天补送') is not null;
-- 批发商的发票：杯照订的 4 箱开、单价也比采购单贵 → 对不上，等 finance 看（盖还没开发票）
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.save_supplier_invoice(null, :'po8', '{"invoice_no": "KP-10702"}', jsonb_build_array(
  jsonb_build_object('order_item_id', i.id, 'qty', 4, 'unit_price_sen', i.unit_price_sen + 300))) as inv8
from public.order_items i where i.order_id = :'o8' and i.product_id = :'cup16_a' \gset
select public.submit_supplier_invoice(:'inv8') is not null;

-- R9：纸巾再补一次（小额自动批准）；批发商确认、在送货 → 等收货
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
select public.create_requisition(:'bq', '纸巾补货', null, null) as r9 \gset
select public.save_requisition_lines(:'r9', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'napkin_c', 'qty', 40))) is not null;
select public.submit_requisition(:'r9', (public.get_requisition(:'r9') -> 'quote' ->> 'total_sen')::int) is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.confirm_order(po.order_id) is not null from public.purchase_orders po where po.requisition_id = :'r9';
select public.set_order_status(po.order_id, 'delivering') is null from public.purchase_orders po where po.requisition_id = :'r9';
-- R10：中央厨房的纸巾（admin 开的，小额自动批准）：采购单刚发出，批发商还没确认
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.create_requisition(:'ck', '中央厨房纸巾', null, null) as r10 \gset
select public.save_requisition_lines(:'r10', jsonb_build_array(
  jsonb_build_object('kind', 'catalog', 'product_id', :'napkin_c', 'qty', 30))) is not null;
select public.submit_requisition(:'r10', (public.get_requisition(:'r10') -> 'quote' ->> 'total_sen')::int) is not null;
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;

-- ---------- 第 4 期：询价、报价、还价、竞价 ----------
-- 批发商没有自己的账号：报价都由客服代做（跟上面的发票一样）。A = 新山包装行（手机 App 批发商示范看的那一家）、B、C
select '00000000-0000-4000-a000-00000000000b'::uuid as w_b \gset
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
-- 小工具（security definer：报价表公司成员读不到）：某张询价第几行的 id；某家现在有效的那一版报价
create function pg_temp.ln(p_rfq uuid, p_no int) returns uuid language sql security definer as $$
  select id from public.rfq_lines where rfq_id = p_rfq and line_no = p_no $$;
create function pg_temp.cur(p_rfq uuid, p_w uuid) returns uuid language sql security definer as $$
  select id from public.rfq_bids where rfq_id = p_rfq and wholesaler_id = p_w and status = 'submitted' $$;
-- 报价：'8200,4350,-'（'-' = 这一行不能供）
create function pg_temp.bid(p_rfq uuid, p_prices text, p_extra jsonb) returns jsonb language sql security definer as $$
  select p_extra || jsonb_build_object('lines', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'rfq_line_id', pg_temp.ln(p_rfq, x.ord::int), 'can_supply', x.v <> '-',
    'unit_price_sen', case when x.v <> '-' then x.v::int end)) order by x.ord))
  from unnest(string_to_array(p_prices, ',')) with ordinality as x(v, ord) $$;
create function pg_temp.alines(p_rfq uuid, p_prices text) returns jsonb language sql security definer as $$
  select jsonb_agg(jsonb_build_object('rfq_line_id', pg_temp.ln(p_rfq, x.ord::int), 'unit_price_sen', x.v::int) order by x.ord)
  from unnest(string_to_array(p_prices, ',')) with ordinality as x(v, ord) $$;

select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;

-- Q1：中央厨房的杯、盖、汤桶（quotation，开着）：三家都报了；B 接受过一次还价；A 有一份还价等他回
select public.create_rfq(:'co', :'ck', 'quotation', '12 月杯、盖和保温汤桶',
  jsonb_build_array(
    jsonb_build_object('description', '16 安士 PP 杯 95 口径', 'spec', '透明，耐热 100°C', 'unit', 'carton', 'pack_qty', 1000, 'qty', 20,
      'target_unit_price_sen', 8300, 'catalog_item_id', (select id from public.catalog_items where code = 'cup_pp_16oz_95')),
    jsonb_build_object('description', '95 平盖', 'unit', 'carton', 'pack_qty', 1000, 'qty', 10, 'target_unit_price_sen', 4400,
      'catalog_item_id', (select id from public.catalog_items where code = 'lid_flat_95')),
    jsonb_build_object('description', '不锈钢保温汤桶 40L', 'spec', '双层，带龙头', 'unit', 'piece', 'qty', 2, 'target_unit_price_sen', 18000)),
  jsonb_build_object('quote_deadline', now() + interval '2 days 3 hours', 'needed_by', public.today_myt() + 7,
    'credit_days_wanted', 30, 'notes', '请报含运费的价钱；汤桶可以报相近的型号')) as q1 \gset
select public.set_rfq_invites(:'q1', array[:'w_a', :'w_b', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q1') is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.submit_bid(public.save_bid_draft(:'q1', :'w_a',
  pg_temp.bid(:'q1', '8200,4350,17500', '{"shipping_fee_sen": 0, "lead_time_days": 1, "credit_days": 30}'))) is not null;
select public.submit_bid(public.save_bid_draft(:'q1', :'w_b',
  pg_temp.bid(:'q1', '8350,4200,-', '{"shipping_fee_sen": 1000, "lead_time_days": 2, "note": "We do not carry soup kettles"}'))) is not null;
select public.submit_bid(public.save_bid_draft(:'q1', :'w_c',
  jsonb_set(pg_temp.bid(:'q1', '7950,4300,19000', '{"shipping_fee_sen": 800, "lead_time_days": 3, "credit_days": 14}'),
            '{lines,2,alt_description}', '"Periuk sup bertebat 36L (dua lapis)"'))) is not null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.send_counter_offer(:'q1', :'w_b', pg_temp.cur(:'q1', :'w_b'),
  jsonb_build_array(jsonb_build_object('rfq_line_id', pg_temp.ln(:'q1', 1), 'unit_price_sen', 8100)), '20 箱一起订，可以 RM81 吗？') is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.accept_counter(c.id) is not null from public.rfq_counters c where c.rfq_id = :'q1' and c.wholesaler_id = :'w_b';
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.send_counter_offer(:'q1', :'w_a', pg_temp.cur(:'q1', :'w_a'),
  jsonb_build_array(jsonb_build_object('rfq_line_id', pg_temp.ln(:'q1', 3), 'unit_price_sen', 16800)), '汤桶别家报 RM168，可以一样吗？') is not null;

-- Q2：清洁用品（sealed，开着）：A 报了，截止前公司看不到价钱
select public.create_rfq(:'co', :'ck', 'sealed', '清洁用品季度合约（密封报价）',
  jsonb_build_array(
    jsonb_build_object('description', '洗碗液 5L', 'unit', 'piece', 'qty', 40, 'target_unit_price_sen', 1800),
    jsonb_build_object('description', '特大垃圾袋 90×120cm', 'unit', 'pack', 'pack_qty', 50, 'qty', 30, 'target_unit_price_sen', 950)),
  jsonb_build_object('quote_deadline', now() + interval '3 days', 'needed_by', public.today_myt() + 14)) as q2 \gset
select public.set_rfq_invites(:'q2', array[:'w_a', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q2') is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.submit_bid(public.save_bid_draft(:'q2', :'w_a',
  pg_temp.bid(:'q2', '1750,900', '{"shipping_fee_sen": 0, "lead_time_days": 2}'))) is not null;

-- Q3：22 安士杯年度合约（限时竞价，进行中）：三家轮流出价，A 现在第 2 名
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.create_rfq(:'co', :'ck', 'reverse_auction', '22 安士杯和盖：明年上半年合约',
  jsonb_build_array(
    jsonb_build_object('description', '22 安士 PP 杯 95 口径', 'unit', 'carton', 'pack_qty', 1000, 'qty', 200, 'target_unit_price_sen', 9200,
      'catalog_item_id', (select id from public.catalog_items where code = 'cup_pp_22oz_95')),
    jsonb_build_object('description', '95 平盖', 'unit', 'carton', 'pack_qty', 1000, 'qty', 100, 'target_unit_price_sen', 4300,
      'catalog_item_id', (select id from public.catalog_items where code = 'lid_flat_95'))),
  jsonb_build_object('auction_starts_at', now() + interval '1 hour', 'auction_ends_at', now() + interval '2 hours',
    'show_best_price', true, 'min_decrement_bp', 50, 'extend_minutes', 2, 'max_extensions', 10,
    'notes', '分 6 个月送，每月一车')) as q3 \gset
select public.set_rfq_invites(:'q3', array[:'w_a', :'w_b', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q3') is not null;
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
-- 20 分钟前开始，还有 25 分钟结束
update public.rfqs set auction_starts_at = now() - interval '20 minutes', auction_ends_at = now() + interval '25 minutes',
  published_at = now() - interval '1 day', created_at = created_at - interval '1 day', starting_notified_at = now() - interval '35 minutes'
where id = :'q3';
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.place_auction_bid(:'q3', :'w_a', pg_temp.alines(:'q3', '9600,4500')) is not null;
select public.place_auction_bid(:'q3', :'w_b', pg_temp.alines(:'q3', '9500,4450')) is not null;
select public.place_auction_bid(:'q3', :'w_c', pg_temp.alines(:'q3', '9450,4400')) is not null;
select public.place_auction_bid(:'q3', :'w_a', pg_temp.alines(:'q3', '9400,4400')) is not null;
select public.place_auction_bid(:'q3', :'w_b', pg_temp.alines(:'q3', '9300,4350')) is not null;
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
-- 出价的时间摊开（看板上才像真的）：18、15、11、7、3 分钟前
update public.rfq_bids b set submitted_at = now() - make_interval(mins => (array[18, 15, 11, 7, 3])[x.n]), created_at = now() - make_interval(mins => (array[18, 15, 11, 7, 3])[x.n])
from (select id, row_number() over (order by submitted_at, id)::int as n from public.rfq_bids where rfq_id = :'q3') x
where b.id = x.id;
update public.rfq_events e set created_at = now() - make_interval(mins => (array[18, 15, 11, 7, 3])[x.n])
from (select id, row_number() over (order by id)::int as n from public.rfq_events where rfq_id = :'q3' and action = 'auction_bid') x
where e.id = x.id;
select public._rfq_live_refresh(:'q3') is null;

-- Q4：宴会厅圣诞餐具（quotation，刚发出，还没有人报）
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.create_rfq(:'co', :'bq', 'quotation', '宴会厅圣诞晚宴餐具',
  jsonb_build_array(
    jsonb_build_object('description', '餐巾纸 2 层 33cm（红色）', 'unit', 'pack', 'pack_qty', 100, 'qty', 50),
    jsonb_build_object('description', '竹签 15cm', 'unit', 'pack', 'pack_qty', 100, 'qty', 20),
    jsonb_build_object('description', '一次性桌布 1.8m（白色）', 'spec', '每卷 10 张', 'unit', 'roll', 'qty', 30)),
  jsonb_build_object('quote_deadline', now() + interval '1 day 20 hours', 'needed_by', public.today_myt() + 10)) as q4 \gset
select public.set_rfq_invites(:'q4', array[:'w_a', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q4') is not null;

-- Q5：草稿
select public.create_rfq(:'co', :'ck', 'quotation', '厨房不锈钢用具',
  jsonb_build_array(
    jsonb_build_object('description', '不锈钢份数盆 1/1 65mm', 'unit', 'piece', 'qty', 12, 'target_unit_price_sen', 3200),
    jsonb_build_object('description', '不锈钢汤勺 12oz', 'unit', 'piece', 'qty', 6))) as q5 \gset

-- Q6：外带纸袋（quotation，昨天截止，等选中标）
select public.create_rfq(:'co', :'ck', 'quotation', '外带牛皮纸袋',
  jsonb_build_array(
    jsonb_build_object('description', '牛皮纸袋（中）28×15×28cm', 'unit', 'bundle', 'pack_qty', 100, 'qty', 40, 'target_unit_price_sen', 3200),
    jsonb_build_object('description', '牛皮纸袋（大）32×18×32cm', 'unit', 'bundle', 'pack_qty', 100, 'qty', 20, 'target_unit_price_sen', 3900)),
  jsonb_build_object('quote_deadline', now() + interval '1 hour', 'needed_by', public.today_myt() + 5)) as q6 \gset
select public.set_rfq_invites(:'q6', array[:'w_a', :'w_b', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q6') is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.submit_bid(public.save_bid_draft(:'q6', :'w_a',
  pg_temp.bid(:'q6', '3100,3850', '{"shipping_fee_sen": 0, "lead_time_days": 2, "credit_days": 30}'))) is not null;
select public.submit_bid(public.save_bid_draft(:'q6', :'w_c',
  pg_temp.bid(:'q6', '3250,3700', '{"shipping_fee_sen": 800, "lead_time_days": 4}'))) is not null;
select public.decline_rfq(:'q6', :'w_b', 'No paper bags in stock this month') is not null;
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
update public.rfqs set quote_deadline = now() - interval '20 hours', published_at = now() - interval '4 days',
  created_at = created_at - interval '4 days' where id = :'q6';
update public.rfq_bids set submitted_at = submitted_at - interval '2 days', created_at = created_at - interval '2 days' where rfq_id = :'q6';
update public.rfq_events set created_at = created_at - interval '2 days' where rfq_id = :'q6';
select (public.run_procurement_minutely() ->> 'synced')::int = 1;
update public.rfqs set closed_at = quote_deadline where id = :'q6';
update public.rfq_events set created_at = now() - interval '20 hours' where rfq_id = :'q6' and action = 'closed';

-- Q7：一次性手套（小额，上星期的事）：选了 A → 中标申请单照「小额自动批准」→ 采购单直接发给 A；C 没中
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
select public.create_rfq(:'co', :'ck', 'quotation', '一次性 PE 手套',
  jsonb_build_array(jsonb_build_object('description', '一次性 PE 手套（透明）', 'unit', 'box', 'pack_qty', 100, 'qty', 30, 'target_unit_price_sen', 600)),
  jsonb_build_object('quote_deadline', now() + interval '1 hour')) as q7 \gset
select public.set_rfq_invites(:'q7', array[:'w_a', :'w_c']::uuid[]) is not null;
select public.publish_rfq(:'q7') is not null;
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
select public.submit_bid(public.save_bid_draft(:'q7', :'w_a', pg_temp.bid(:'q7', '560', '{"shipping_fee_sen": 0, "lead_time_days": 1}'))) is not null;
select public.submit_bid(public.save_bid_draft(:'q7', :'w_c', pg_temp.bid(:'q7', '590', '{"shipping_fee_sen": 800, "lead_time_days": 3}'))) is not null;
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select public.award_rfq(:'q7', jsonb_build_array(jsonb_build_object('rfq_line_id', pg_temp.ln(:'q7', 1), 'bid_id', pg_temp.cur(:'q7', :'w_a'))),
  'A 最便宜、隔天送') ->> 'status' = 'ordered';
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
update public.rfqs set quote_deadline = now() - interval '5 days', published_at = now() - interval '8 days',
  created_at = created_at - interval '8 days', closed_at = now() - interval '6 days', awarded_at = now() - interval '6 days' where id = :'q7';
update public.rfq_bids set submitted_at = submitted_at - interval '7 days', created_at = created_at - interval '7 days' where rfq_id = :'q7';
update public.rfq_events set created_at = created_at - interval '7 days' where rfq_id = :'q7';
update public.rfq_events set created_at = now() - interval '6 days' where rfq_id = :'q7' and action in ('closed', 'award_proposed', 'awarded');
-- WhatsApp 报价（客服后台「WhatsApp 报价」的样本）：B 用 WhatsApp 改 Q1 的价钱、C 报 Q4 的价钱。
-- AI 读出来的结果是照 Edge Function 的格式手写的（示范没有接 AI）；草稿等客服确认后代送
select (public.record_whatsapp_message('60129990002', 'text', 'Hi, revised quote: 16oz PP cup RM80.50/ctn, flat lid RM41.50/ctn. Delivery RM10.',
  null, 'wamid.DEMO-Q1', '{}') ->> 'id')::uuid as wm1 \gset
select 'dddddddd-4444-4000-8000-000000000001'::uuid as wrun1 \gset
select public.reserve_whatsapp_quote(:'wm1', :'wrun1') ->> 'result' = 'queued';
select public.apply_procurement_doc(:'wrun1', '{"supplier_name": "Tebrau Packaging", "shipping_fee_sen": 1000,
  "lines": [{"rfq_line_ref": "L1", "description": "16oz PP cup", "unit": "carton", "unit_price_sen": 8050, "confidence": 0.95},
            {"rfq_line_ref": "L2", "description": "flat lid", "unit": "carton", "unit_price_sen": 4150, "confidence": 0.9}],
  "unreadable": []}', '{"model": "claude-opus-5-5"}') ->> 'result' = 'ok';
select (public.record_whatsapp_message('60129990003', 'text', 'Tisu napkin merah RM6.80 sepek, lidi buluh RM3.20 sepek. Alas meja tiada stok. Hantar percuma.',
  null, 'wamid.DEMO-Q4', '{}') ->> 'id')::uuid as wm2 \gset
select 'dddddddd-4444-4000-8000-000000000002'::uuid as wrun2 \gset
select public.reserve_whatsapp_quote(:'wm2', :'wrun2') ->> 'result' = 'queued';
select public.apply_procurement_doc(:'wrun2', '{"supplier_name": "Skudai Plastik", "shipping_fee_sen": 0,
  "lines": [{"rfq_line_ref": "L1", "description": "Tisu napkin merah 2 lapis", "unit": "pack", "unit_price_sen": 680, "confidence": 0.9},
            {"rfq_line_ref": "L2", "description": "Lidi buluh 15cm", "unit": "pack", "unit_price_sen": 320, "confidence": 0.85},
            {"rfq_line_ref": null, "description": "Sudu plastik (tidak diminta)", "unit": "pack", "unit_price_sen": 420, "confidence": 0.4}],
  "unreadable": []}', '{"model": "claude-opus-5-5"}') ->> 'result' = 'ok';
update public.whatsapp_messages set created_at = now() - interval '25 minutes' where id = :'wm1';
update public.procurement_documents set created_at = now() - interval '25 minutes' where whatsapp_message_id = :'wm1';
update public.whatsapp_messages set created_at = now() - interval '8 minutes' where id = :'wm2';
update public.procurement_documents set created_at = now() - interval '8 minutes' where whatsapp_message_id = :'wm2';
-- 报价是客服代做的（source = admin）：示范里当成批发商自己在 App 报的
update public.rfq_bids set source = 'app' where source = 'admin';
-- 邀请：看过的记下来（客服代看不算）
update public.rfq_invites set status = 'viewed', viewed_at = now() - interval '2 hours'
where status = 'invited' and (rfq_id, wholesaler_id) in ((:'q1', :'w_c'), (:'q2', :'w_c'), (:'q3', :'w_c'));
-- admin 已经看过询价的通知（收件箱里还在，只是不算没看的）
update public.notifications set read_at = now()
where (event_type like 'rfq\_%' or payload ->> 'rfq_id' is not null or event_type in ('pr_approved', 'po_issued'))
  and user_id = '22222222-2222-4222-8222-222222222201';

-- admin 已经打开看过这些申请单的通知（收件箱里还在，只是不算没看的）
update public.notifications set read_at = now()
where (event_type like 'pr\_%' or event_type like 'po\_%' or event_type like 'invoice\_%'
       or event_type in ('statement_issued', 'credit_terms_decided', 'supplier_payment_confirmed'))
  and user_id = '22222222-2222-4222-8222-222222222201';

-- ---------- 导出：公司 admin ----------
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222201", "role": "authenticated"}', false) is not null;
select set_config('role', 'authenticated', false) is not null;
\o :outdir/procure_my_context.json
select jsonb_pretty(public.get_my_context());
\o :outdir/procure_context.json
select jsonb_pretty(public.get_company_context(c.id)) from public.companies c;
\o :outdir/procure_members.json
select jsonb_pretty(public.list_company_members(c.id)) from public.companies c;
\o :outdir/procure_billing.json
select jsonb_pretty(public.get_company_billing(c.id)) from public.companies c;
\o :outdir/procure_inbox.json
select jsonb_pretty(public.list_my_inbox());
\o :outdir/procure_offers.json
select jsonb_pretty(jsonb_agg(to_jsonb(t))) from public.get_offers((select s.id from public.shops s where s.site_code = 'CK')) t;
\o :outdir/procure_requisitions.json
select jsonb_pretty(public.list_requisitions(c.id)) from public.companies c;
\o :outdir/procure_approvals.json
select jsonb_pretty(public.list_my_approvals());
\o :outdir/procure_requisition_details.json
select jsonb_pretty(jsonb_agg(public.get_requisition(r.id) order by r.created_at desc, r.id)) from public.requisitions r;
\o :outdir/procure_purchase_orders.json
select jsonb_pretty(public.list_purchase_orders(c.id)) from public.companies c;
\o :outdir/procure_purchase_order_details.json
select jsonb_pretty(jsonb_agg(public.get_purchase_order(po.id) order by po.issued_at desc, po.id)) from public.purchase_orders po;
\o :outdir/procure_invoices.json
select jsonb_pretty(public.list_supplier_invoices(c.id)) from public.companies c;
\o :outdir/procure_invoice_details.json
select jsonb_pretty(jsonb_agg(public.get_supplier_invoice(v.id) order by v.created_at desc, v.id)) from public.supplier_invoices v;
\o :outdir/procure_statement_details.json
select jsonb_pretty(jsonb_agg(public.get_supplier_statement(st.id) order by st.period_month desc, st.id)) from public.supplier_statements st;
\o :outdir/procure_credit_terms.json
select jsonb_pretty(public.list_credit_terms(c.id)) from public.companies c;
\o :outdir/procure_payments.json
select jsonb_pretty(public.list_supplier_payments(c.id)) from public.companies c;
\o :outdir/procure_rfqs.json
select jsonb_pretty(public.list_rfqs(c.id)) from public.companies c;
\o :outdir/procure_rfq_details.json
select jsonb_pretty(jsonb_agg(public.get_rfq(r.id) order by r.created_at desc, r.id)) from public.rfqs r;
\o :outdir/procure_rfq_comparisons.json
select jsonb_pretty(jsonb_agg(public.get_rfq_comparison(r.id) order by r.created_at desc, r.id))
from public.rfqs r where r.status <> 'draft' and (r.kind <> 'sealed' or r.status in ('closed', 'awarded'));
\o :outdir/procure_rfq_suggestions.json
select jsonb_pretty(public.suggest_rfq_suppliers(r.id)) from public.rfqs r where r.status = 'draft' limit 1;
\o :outdir/procure_rules.json
select jsonb_pretty(public.get_approval_rules(c.id)) from public.companies c;
\o :outdir/procure_budgets.json
select jsonb_pretty(public.get_budget_status(c.id)) from public.companies c;
\o :outdir/procure_zones.json
select jsonb_pretty(jsonb_agg(jsonb_build_object('id', z.id, 'code', z.code, 'name', z.name) order by z.sort_order))
from public.delivery_zones z where z.is_active;
\o :outdir/procure_regions.json
select jsonb_pretty(jsonb_agg(jsonb_build_object('id', r.id, 'code', r.code, 'name', r.name) order by r.code)) from public.regions r;
\o

-- ---------- 导出：requester（只能管宴会厅） ----------
select set_config('request.jwt.claims', '{"sub": "22222222-2222-4222-8222-222222222203", "role": "authenticated"}', false) is not null;
\o :outdir/procure_context_requester.json
select jsonb_pretty(public.get_company_context(c.id)) from public.companies c;
\o

-- ---------- 导出：客服 ----------
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-c000-000000000003", "role": "authenticated"}', false) is not null;
-- 批发商那边看到的采购单订单（订单详情、订单列表多了采购单号）
\o :outdir/procure_po_order.json
select jsonb_pretty(public.get_order(po.order_id)) from public.purchase_orders po where po.rfq_id is null order by po.issued_at desc limit 1;
\o :outdir/procure_po_seller_orders.json
select jsonb_pretty(public.list_seller_orders(po.wholesaler_id)) from public.purchase_orders po where po.rfq_id is null order by po.issued_at desc limit 1;
\o :outdir/procure_seller_home.json
select jsonb_pretty(public.get_seller_procurement_home(po.wholesaler_id)) from public.purchase_orders po
where po.status = 'partially_received' limit 1;
-- 第 4 期：批发商 A 看到的询价（列表三栏、每一张的详情；没有 target、没有别家）
\o :outdir/procure_seller_rfqs.json
select jsonb_pretty(jsonb_build_object(
  'open', public.list_seller_rfqs('00000000-0000-4000-a000-00000000000a', 'open'),
  'submitted', public.list_seller_rfqs('00000000-0000-4000-a000-00000000000a', 'submitted'),
  'closed', public.list_seller_rfqs('00000000-0000-4000-a000-00000000000a', 'closed')));
\o :outdir/procure_seller_rfq_details.json
select jsonb_pretty(jsonb_agg(public.get_seller_rfq(r.id, '00000000-0000-4000-a000-00000000000a') order by r.created_at desc, r.id))
from public.rfqs r join public.rfq_invites i on i.rfq_id = r.id and i.wholesaler_id = '00000000-0000-4000-a000-00000000000a'
where r.status <> 'draft';
\o :outdir/admin_rfqs.json
select jsonb_pretty(public.admin_list_rfqs());
\o :outdir/admin_whatsapp_quotes.json
select jsonb_pretty(public.admin_list_whatsapp_quotes());
\o :outdir/admin_companies.json
select jsonb_pretty(public.admin_list_companies());
\o :outdir/admin_company_detail.json
select jsonb_pretty(public.admin_get_company(c.id)) from public.companies c;
\o

-- ---------- 导出：示范模式的询价资料（原始的表：每张询价的表头、行、邀请、每一版报价、还价、中标、时间线）。
--            示范要两边都能按（公司选中标、批发商出价），所以要整份资料，不能只有某一方看得到的那一半 ----------
select set_config('role', 'none', false) is not null;
select set_config('request.jwt.claims', '', false) is not null;
\o :outdir/procure_rfq_store.json
select jsonb_pretty(jsonb_agg(jsonb_build_object(
  'rfq', to_jsonb(r) || jsonb_build_object(
    'shop_name', s.name, 'site_area', z.name, 'company_name', c.name,
    'pr_no', (select q.pr_no from public.requisitions q where q.id = r.requisition_id),
    'created_by_name', public._person_name(r.created_by)),
  'lines', (select jsonb_agg(to_jsonb(l) order by l.line_no) from public.rfq_lines l where l.rfq_id = r.id),
  'invites', coalesce((select jsonb_agg(to_jsonb(i) || jsonb_build_object('wholesaler_name', w.name, 'rating_avg', w.rating_avg,
                                 'rating_count', w.rating_count) order by w.name)
              from public.rfq_invites i join public.wholesalers w on w.id = i.wholesaler_id where i.rfq_id = r.id), '[]'::jsonb),
  'bids', coalesce((select jsonb_agg(to_jsonb(b) || jsonb_build_object('lines', public._rfq_bid_lines_json(b.id))
                              order by b.submitted_at nulls last, b.id)
            from public.rfq_bids b where b.rfq_id = r.id), '[]'::jsonb),
  'counters', coalesce((select jsonb_agg(to_jsonb(k) order by k.created_at, k.counter_round) from public.rfq_counters k where k.rfq_id = r.id), '[]'::jsonb),
  'awards', coalesce((select jsonb_agg(to_jsonb(a) || jsonb_build_object(
                'wholesaler_name', w.name, 'pr_no', q.pr_no, 'requisition_status', q.status, 'total_sen', q.total_sen,
                'po_no', (select po.po_no from public.purchase_orders po where po.id = a.purchase_order_id),
                'order_id', (select po.order_id from public.purchase_orders po where po.id = a.purchase_order_id),
                'rfq_line_ids', (select jsonb_agg(al.rfq_line_id) from public.rfq_award_lines al where al.award_id = a.id and al.is_active))
                order by a.created_at, w.name)
              from public.rfq_awards a join public.wholesalers w on w.id = a.wholesaler_id
              join public.requisitions q on q.id = a.requisition_id where a.rfq_id = r.id), '[]'::jsonb),
  'events', coalesce((select jsonb_agg(jsonb_build_object('action', e.action, 'actor_name', public._person_name(e.actor_id),
                'wholesaler_id', e.wholesaler_id, 'wholesaler_name', (select w.name from public.wholesalers w where w.id = e.wholesaler_id),
                'data', e.data, 'created_at', e.created_at) order by e.created_at, e.id)
              from public.rfq_events e where e.rfq_id = r.id), '[]'::jsonb)
) order by r.created_at desc, r.id))
from public.rfqs r
join public.companies c on c.id = r.company_id
join public.shops s on s.id = r.shop_id
join public.delivery_zones z on z.id = s.zone_id;
\o
