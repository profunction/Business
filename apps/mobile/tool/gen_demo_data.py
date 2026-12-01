#!/usr/bin/env python3
"""把 packages/core/test/fixtures/*.json（本机数据库真实返回的样本）变成示范模式用的 Dart 文件。
用法：python3 tool/gen_demo_data.py（在 apps/mobile 里跑）"""
import json, pathlib
src = pathlib.Path(__file__).resolve().parents[3] / 'packages/core/test/fixtures'
out = pathlib.Path(__file__).resolve().parents[1] / 'lib/demo/demo_data.dart'
lines = ['// 自动生成：python3 tool/gen_demo_data.py。不要手改。', '// 来源：packages/core/test/fixtures（本机数据库真实返回的 JSON）', '', 'const demoFixtures = <String, String>{']
# admin_*.json 是客服后台的；procure_*.json 是公司采购网页的（App 只要公司员工用得到的：我是谁、申请单、采购单、
# 审批规则（示范送出时选规则）、分店能买的商品、批发商那边看到的采购单订单）
PROCURE = {'procure_my_context', 'procure_requisition_details', 'procure_purchase_order_details', 'procure_rules',
           'procure_offers', 'procure_po_order', 'procure_po_seller_orders',
           # 第 3 期：收货、发票、月结单、赊账、付款（公司员工和批发商的示范共用）
           'procure_invoice_details', 'procure_statement_details', 'procure_credit_terms', 'procure_payments',
           # 第 4 期：询价、报价、竞价（公司员工和批发商的示范共用同一份原始资料）
           'procure_rfq_store'}
def wanted(p):
    return not p.name.startswith('admin_') and (not p.name.startswith('procure_') or p.stem in PROCURE)
for f in sorted(p for p in src.glob('*.json') if wanted(p)):
    text = json.dumps(json.loads(f.read_text()), ensure_ascii=False, separators=(',', ':'))
    assert "'''" not in text
    lines.append(f"  '{f.stem}': r'''{text}''',")
lines += ['};', '']
out.write_text('\n'.join(lines))
print(f"wrote {out}")
