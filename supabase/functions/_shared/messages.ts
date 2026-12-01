// 所有给人看的通知文字都在这里（三语：zh / en / ms）：
//   * 推送的标题和内容（每种 event_type）
//   * WhatsApp 模板名字、语言代码、具名参数（模板内文送审版本也在这里，docs/04-whatsapp-templates.md 照抄）
//   * 按钮按下后回的普通文字
//   * 单位、订单状态、钱（RM1,280.00）、日期（马来西亚时间）

export type Locale = "zh" | "en" | "ms";
export const LOCALES: readonly Locale[] = ["zh", "en", "ms"];

export function toLocale(v: unknown): Locale {
  return v === "en" || v === "ms" || v === "zh" ? v : "zh";
}

type Tri = Record<Locale, string>;

/** 跟数据库的 public._unit_label 一样 */
export const UNIT_LABELS: Record<string, Tri> = {
  carton: { zh: "箱", en: "carton", ms: "karton" },
  pack: { zh: "包", en: "pack", ms: "paket" },
  bag: { zh: "袋", en: "bag", ms: "beg" },
  roll: { zh: "卷", en: "roll", ms: "gulung" },
  bundle: { zh: "扎", en: "bundle", ms: "ikat" },
  box: { zh: "盒", en: "box", ms: "kotak" },
  piece: { zh: "个", en: "piece", ms: "biji" },
  dozen: { zh: "打", en: "dozen", ms: "dozen" },
  kg: { zh: "公斤", en: "kg", ms: "kg" },
};

export function unitLabel(unit: string, locale: Locale): string {
  return UNIT_LABELS[unit]?.[locale] ?? unit;
}

export const STATUS_LABELS: Record<string, Tri> = {
  pending: { zh: "待确认", en: "Waiting for confirmation", ms: "Menunggu pengesahan" },
  confirmed: { zh: "已确认", en: "Confirmed", ms: "Disahkan" },
  out_of_stock: { zh: "缺货", en: "Out of stock", ms: "Stok habis" },
  delivering: { zh: "送货中", en: "Out for delivery", ms: "Sedang dihantar" },
  delivered: { zh: "已送达", en: "Delivered", ms: "Telah dihantar" },
  cancelled: { zh: "已取消", en: "Cancelled", ms: "Dibatalkan" },
};

export function statusLabel(status: string, locale: Locale): string {
  return STATUS_LABELS[status]?.[locale] ?? status;
}

// ---------------------------------------------------------------------------
// 钱和日期
// ---------------------------------------------------------------------------

/** 仙 → "RM1,280.00" */
export function formatMoney(sen: unknown): string {
  const n = Math.round(Number(sen) || 0);
  const abs = Math.abs(n);
  const ringgit = Math.floor(abs / 100).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ",");
  const cents = (abs % 100).toString().padStart(2, "0");
  return `${n < 0 ? "-" : ""}RM${ringgit}.${cents}`;
}

const MYT_OFFSET_MS = 8 * 3600 * 1000;

/** "2026-11-26" 或时间戳 → 马来西亚日期的 年、月、日、星期（0 = 星期日）。看不懂 → null。 */
export function mytDateParts(value: unknown): { y: number; m: number; d: number; dow: number } | null {
  if (typeof value !== "string" || value.trim() === "") return null;
  const s = value.trim();
  let t: number;
  const dateOnly = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (dateOnly) {
    t = Date.UTC(Number(dateOnly[1]), Number(dateOnly[2]) - 1, Number(dateOnly[3]));
  } else {
    const parsed = Date.parse(s);
    if (Number.isNaN(parsed)) return null;
    t = parsed + MYT_OFFSET_MS;
  }
  const dt = new Date(t);
  if (Number.isNaN(dt.getTime())) return null;
  return { y: dt.getUTCFullYear(), m: dt.getUTCMonth() + 1, d: dt.getUTCDate(), dow: dt.getUTCDay() };
}

const EN_DOW = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const EN_MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const MS_DOW = ["Ahad", "Isnin", "Selasa", "Rabu", "Khamis", "Jumaat", "Sabtu"];
const MS_MON = ["Jan", "Feb", "Mac", "Apr", "Mei", "Jun", "Jul", "Ogo", "Sep", "Okt", "Nov", "Dis"];
const ZH_DOW = "日一二三四五六";

/** 2026-11-26 → zh「2026年11月26日（星期四）」、en「Thu, 26 Nov 2026」、ms「Khamis, 26 Nov 2026」 */
export function formatDate(value: unknown, locale: Locale): string | null {
  const p = mytDateParts(value);
  if (!p) return null;
  if (locale === "en") return `${EN_DOW[p.dow]}, ${p.d} ${EN_MON[p.m - 1]} ${p.y}`;
  if (locale === "ms") return `${MS_DOW[p.dow]}, ${p.d} ${MS_MON[p.m - 1]} ${p.y}`;
  return `${p.y}年${p.m}月${p.d}日（星期${ZH_DOW[p.dow]}）`;
}

/** 时间戳 → 马来西亚的日期和时间：zh「2026年12月5日（星期六）17:00」、en「Sat, 5 Dec 2026, 5:00 PM」、ms「Sabtu, 5 Dis 2026, 5:00 PTG」 */
export function formatDateTime(value: unknown, locale: Locale): string | null {
  const date = formatDate(value, locale);
  if (!date || typeof value !== "string" || /^\d{4}-\d{2}-\d{2}$/.test(value.trim())) return date;
  const dt = new Date(Date.parse(value.trim()) + MYT_OFFSET_MS);
  const h = dt.getUTCHours(), mm = dt.getUTCMinutes().toString().padStart(2, "0");
  if (locale === "zh") return `${date}${h.toString().padStart(2, "0")}:${mm}`;
  const h12 = h % 12 === 0 ? 12 : h % 12;
  const suffix = locale === "en" ? (h < 12 ? "AM" : "PM") : (h < 12 ? "PG" : "PTG");
  return `${date}, ${h12}:${mm} ${suffix}`;
}

// ---------------------------------------------------------------------------
// 字串整理
// ---------------------------------------------------------------------------

/** 换行、tab、一串空白都变成一个空格（WhatsApp 模板参数不能有） */
export function oneLine(v: unknown): string {
  return (v == null ? "" : String(v)).replace(/\s+/g, " ").trim();
}

export function truncate(s: string, max: number): string {
  const chars = [...s];
  return chars.length <= max ? s : chars.slice(0, Math.max(1, max - 1)).join("") + "…";
}

/** 「a; b; c」太长就截到某一样为止，后面加「; …」 */
export function truncateList(s: string, max: number): string {
  if ([...s].length <= max) return s;
  const parts = s.split("; ");
  let out = "";
  for (const p of parts) {
    const next = out ? `${out}; ${p}` : p;
    if ([...next].length + 3 > max) break;
    out = next;
  }
  return out ? `${out}; …` : truncate(s, max);
}

function str(v: unknown): string | null {
  if (v == null) return null;
  const s = oneLine(v);
  return s === "" ? null : s;
}

function int(v: unknown): number | null {
  const n = Number(v);
  return v != null && v !== "" && Number.isFinite(n) ? Math.trunc(n) : null;
}

// ---------------------------------------------------------------------------
// dispatcher 领到的通知（claim_notifications 回传的每一条）
// ---------------------------------------------------------------------------

export interface PushTarget {
  target: string;
  kind: "token" | "fid";
}

/** _notification_order_details 回传的订单资料 */
export interface OrderDetails {
  order_id?: string;
  order_no?: string;
  status?: string;
  shop_name?: string;
  shop_address?: string | null;
  shop_phone?: string | null;
  wholesaler_name?: string;
  items_text?: string;
  item_count?: number;
  total_sen?: number;
  expected_delivery_date?: string | null;
  out_of_stock_count?: number;
}

export interface NotificationItem {
  id: string;
  event_type: string;
  payload: Record<string, unknown>;
  locale: string | null;
  channel: "push" | "whatsapp" | null;
  push_targets: PushTarget[];
  whatsapp_phone: string | null;
  attempts?: number;
  details: OrderDetails | null;
  /** 收件的批发商（claim_notifications 回传；收件人是店 / 用户时是 null）。推送 data 带着，App 才知道是哪一家 */
  wholesaler_id?: string | null;
  /** 收件的店 */
  shop_id?: string | null;
}

/** 从 payload 和 details 拿值：details（发送时的最新资料）优先，没有再看 payload。 */
function pick(item: NotificationItem, key: string): unknown {
  const d = item.details as Record<string, unknown> | null;
  if (d && d[key] != null && d[key] !== "") return d[key];
  return item.payload?.[key];
}

// ---------------------------------------------------------------------------
// 推送
// ---------------------------------------------------------------------------

export interface PushContent {
  title: string;
  body: string;
  /** FCM data：值全部是字串。App 按 type / order_id 打开页面 */
  data: Record<string, string>;
  ttlSeconds: number;
  /**
   * Android 同一个 tag 的通知会取代旧的（同一张订单的状态更新只留最新一条），iOS 是 apns-collapse-id。
   * 一个人可以是两家批发商的成员：tag 要分开每一家（订单、账单的 id 本来就只属于一家；每日总结加上批发商 id）
   */
  tag: string | null;
}

function tpl(s: string, vars: Record<string, string | number>): string {
  return s.replace(/\{(\w+)\}/g, (_, k: string) => (k in vars ? String(vars[k]) : `{${k}}`));
}

const PUSH = {
  order_new: {
    title: { zh: "新订单 {order_no}", en: "New order {order_no}", ms: "Pesanan baharu {order_no}" },
    body: {
      zh: "{shop_name}，{total}，{date}送货。{items}",
      en: "{shop_name} · {total} · delivery {date}. {items}",
      ms: "{shop_name} · {total} · hantar {date}. {items}",
    },
  },
  order_cancelled: {
    title: { zh: "订单已取消 {order_no}", en: "Order cancelled {order_no}", ms: "Pesanan dibatalkan {order_no}" },
    body: {
      zh: "{shop_name} 的订单已取消，不用送货。原因：{reason}",
      en: "{shop_name}'s order has been cancelled. No delivery needed. Reason: {reason}",
      ms: "Pesanan {shop_name} telah dibatalkan. Tidak perlu dihantar. Sebab: {reason}",
    },
  },
  status: {
    confirmed: {
      title: { zh: "订单已确认", en: "Order confirmed", ms: "Pesanan disahkan" },
      body: {
        zh: "{wholesaler_name} 确认了订单 {order_no}，共 {total}。",
        en: "{wholesaler_name} confirmed order {order_no}. Total {total}.",
        ms: "{wholesaler_name} telah mengesahkan pesanan {order_no}. Jumlah {total}.",
      },
    },
    out_of_stock: {
      title: { zh: "订单缺货", en: "Order out of stock", ms: "Pesanan stok habis" },
      body: {
        zh: "{wholesaler_name} 说订单 {order_no} 的货缺了，这张单不会送。",
        en: "{wholesaler_name} is out of stock for order {order_no}. It will not be delivered.",
        ms: "{wholesaler_name} kehabisan stok untuk pesanan {order_no}. Pesanan ini tidak akan dihantar.",
      },
    },
    delivering: {
      title: { zh: "正在送货", en: "Out for delivery", ms: "Sedang dihantar" },
      body: {
        zh: "{wholesaler_name} 正在送订单 {order_no}。",
        en: "{wholesaler_name} is delivering order {order_no}.",
        ms: "{wholesaler_name} sedang menghantar pesanan {order_no}.",
      },
    },
    delivered: {
      title: { zh: "已送达", en: "Delivered", ms: "Telah dihantar" },
      body: {
        zh: "订单 {order_no} 已送达。记得给批发商评分。",
        en: "Order {order_no} has been delivered. Remember to rate the wholesaler.",
        ms: "Pesanan {order_no} telah dihantar. Jangan lupa beri penilaian kepada pemborong.",
      },
    },
    other: {
      title: { zh: "订单有更新", en: "Order update", ms: "Kemas kini pesanan" },
      body: {
        zh: "订单 {order_no}：{status_text}",
        en: "Order {order_no}: {status_text}",
        ms: "Pesanan {order_no}: {status_text}",
      },
    },
  },
  oos_suffix: {
    zh: "{n} 样缺货，不算钱。",
    en: "{n} item(s) out of stock, not charged.",
    ms: "{n} barang habis stok, tidak dicaj.",
  },
  daily_summary: {
    title: {
      zh: "今天要送 {count} 张单",
      en: "{count} order(s) to deliver today",
      ms: "{count} pesanan untuk dihantar hari ini",
    },
    title_pending_only: {
      zh: "今天还有 {pending} 张单没确认",
      en: "{pending} order(s) for today not confirmed yet",
      ms: "{pending} pesanan hari ini belum disahkan",
    },
    body: { zh: "共 {total}。", en: "Total {total}.", ms: "Jumlah {total}." },
    pending: {
      zh: "还有 {pending} 张没确认。",
      en: "{pending} still waiting for confirmation.",
      ms: "{pending} masih menunggu pengesahan.",
    },
    tap: { zh: "点这里看送货单。", en: "Tap to see the delivery list.", ms: "Tekan untuk lihat senarai penghantaran." },
  },
  order_unconfirmed: {
    title: {
      zh: "订单 {order_no} 等了 {minutes} 分钟还没确认",
      en: "Order {order_no} unconfirmed for {minutes} min",
      ms: "Pesanan {order_no} belum disahkan selama {minutes} minit",
    },
    body: {
      zh: "{wholesaler_name}（{phone}）还没确认 {shop_name} 的订单，请打电话提醒。",
      en: "{wholesaler_name} ({phone}) has not confirmed {shop_name}'s order yet. Please give them a call.",
      ms: "{wholesaler_name} ({phone}) belum mengesahkan pesanan {shop_name}. Sila hubungi mereka.",
    },
  },
  invoice_issued: {
    title: {
      zh: "{month} 佣金账单 {invoice_no}",
      en: "{month} commission invoice {invoice_no}",
      ms: "Invois komisen {month} {invoice_no}",
    },
    body: {
      zh: "佣金 {amount}，请在 {date} 前付款。点这里看明细和付款。",
      en: "Commission {amount}, please pay by {date}. Tap to see details and pay.",
      ms: "Komisen {amount}, sila bayar sebelum {date}. Tekan untuk butiran dan bayaran.",
    },
  },
  invoice_due_soon: {
    title: {
      zh: "账单 {invoice_no} 快到期",
      en: "Invoice {invoice_no} due soon",
      ms: "Invois {invoice_no} hampir tamat tempoh",
    },
    body: {
      zh: "佣金 {amount}，{date} 到期。",
      en: "Commission {amount} is due on {date}.",
      ms: "Komisen {amount} perlu dibayar pada {date}.",
    },
  },
  invoice_overdue: {
    title: {
      zh: "账单 {invoice_no} 逾期了",
      en: "Invoice {invoice_no} is overdue",
      ms: "Invois {invoice_no} telah lewat",
    },
    body: {
      zh: "佣金 {amount} 在 {date} 到期，还没收到。请尽快付款。",
      en: "Commission {amount} was due on {date} and has not been received. Please pay soon.",
      ms: "Komisen {amount} perlu dibayar pada {date} dan belum diterima. Sila bayar segera.",
    },
  },
  subscription_ending: {
    title: { zh: "订阅快到期", en: "Subscription ending soon", ms: "Langganan hampir tamat" },
    trial: {
      zh: "免费试用 {date} 结束。",
      en: "Your free trial ends on {date}.",
      ms: "Percubaan percuma tamat pada {date}.",
    },
    active: {
      zh: "这一期 {date} 结束，续费还是 {amount} 一个月。",
      en: "This period ends on {date}. Renewal stays at {amount} a month.",
      ms: "Tempoh ini tamat pada {date}. Pembaharuan kekal {amount} sebulan.",
    },
  },
  payment_received: {
    title: { zh: "收到付款 {amount}", en: "Payment received {amount}", ms: "Bayaran diterima {amount}" },
    subscription: {
      zh: "谢谢！订阅到 {date}。",
      en: "Thank you! Subscription active until {date}.",
      ms: "Terima kasih! Langganan aktif hingga {date}.",
    },
    company_plan: {
      zh: "谢谢！{company_name} 的方案账单 {invoice_no} 已付，用到 {date}。",
      en: "Thank you! {company_name} plan invoice {invoice_no} is paid, active until {date}.",
      ms: "Terima kasih! Invois pelan {company_name} {invoice_no} telah dibayar, aktif hingga {date}.",
    },
    listing_fee: {
      zh: "谢谢！创始会员上架费已付。",
      en: "Thank you! Founding member listing fee paid.",
      ms: "Terima kasih! Yuran penyenaraian ahli pengasas telah dibayar.",
    },
    commission_invoice: {
      zh: "谢谢！账单 {invoice_no} 已付。",
      en: "Thank you! Invoice {invoice_no} is paid.",
      ms: "Terima kasih! Invois {invoice_no} telah dibayar.",
    },
  },
  // 公司方案（第八步）：收件人是公司的 admin、finance（每个人一条，只用推送 + 网页收件箱）。
  // 手机 App 不卖公司方案，所以文字不叫人去哪里付钱
  company_trial_ending: {
    title: {
      zh: "{company_name} 的试用快结束",
      en: "{company_name} trial ending soon",
      ms: "Percubaan {company_name} hampir tamat",
    },
    chosen: {
      zh: "试用 {date} 结束，之后照你们选的方案继续。",
      en: "The trial ends on {date}; your chosen plan continues after that.",
      ms: "Percubaan tamat pada {date}; pelan pilihan anda diteruskan selepas itu.",
    },
    not_chosen: {
      zh: "试用 {date} 结束，还没有选方案。",
      en: "The trial ends on {date} and no plan has been chosen yet.",
      ms: "Percubaan tamat pada {date} dan pelan belum dipilih.",
    },
  },
  company_invoice_issued: {
    title: {
      zh: "{company_name} 方案账单 {invoice_no}",
      en: "{company_name} plan invoice {invoice_no}",
      ms: "Invois pelan {company_name} {invoice_no}",
    },
    body: {
      zh: "金额 {amount}，{date} 到期。",
      en: "Amount {amount}, due on {date}.",
      ms: "Jumlah {amount}, perlu dibayar pada {date}.",
    },
  },
  company_invoice_overdue: {
    title: {
      zh: "{company_name} 方案账单 {invoice_no} 逾期了",
      en: "{company_name} plan invoice {invoice_no} is overdue",
      ms: "Invois pelan {company_name} {invoice_no} telah lewat",
    },
    body: {
      zh: "金额 {amount} 在 {date} 到期，还没收到。宽限期到 {grace}。",
      en: "Amount {amount} was due on {date} and has not been received. Grace period until {grace}.",
      ms: "Jumlah {amount} perlu dibayar pada {date} dan belum diterima. Tempoh tangguh hingga {grace}.",
    },
  },
  // 公司采购（第八步第 2 期）：收件人是公司员工（每个人一条，只用推送 + 网页收件箱）
  pr_submitted: {
    title: {
      zh: "申请单 {pr_no} 等你审批",
      en: "Requisition {pr_no} needs your approval",
      ms: "Permohonan {pr_no} menunggu kelulusan anda",
    },
    body: {
      zh: "{requester_name}（{shop_name}）申请 {total}。",
      en: "{requester_name} ({shop_name}) requested {total}.",
      ms: "{requester_name} ({shop_name}) memohon {total}.",
    },
    flagged: {
      zh: " 系统查到 {n} 个要留意的地方。",
      en: " The system flagged {n} thing(s) to check.",
      ms: " Sistem menanda {n} perkara untuk disemak.",
    },
  },
  pr_approved: {
    title: {
      zh: "申请单 {pr_no} 批准了",
      en: "Requisition {pr_no} approved",
      ms: "Permohonan {pr_no} diluluskan",
    },
    body: { zh: "总额 {total}。", en: "Total {total}.", ms: "Jumlah {total}." },
  },
  pr_returned: {
    title: {
      zh: "申请单 {pr_no} 退回修改",
      en: "Requisition {pr_no} returned for changes",
      ms: "Permohonan {pr_no} dikembalikan untuk pembetulan",
    },
    body: { zh: "{by_name}：{reason}", en: "{by_name}: {reason}", ms: "{by_name}: {reason}" },
  },
  pr_rejected: {
    title: {
      zh: "申请单 {pr_no} 没有批准",
      en: "Requisition {pr_no} not approved",
      ms: "Permohonan {pr_no} tidak diluluskan",
    },
    body: { zh: "{by_name}：{reason}", en: "{by_name}: {reason}", ms: "{by_name}: {reason}" },
  },
  po_issued: {
    title: {
      zh: "申请单 {pr_no} 的采购单发出了",
      en: "Purchase orders sent for {pr_no}",
      ms: "Pesanan belian dihantar untuk {pr_no}",
    },
    body: {
      zh: "{n} 张采购单：{po_nos}",
      en: "{n} purchase order(s): {po_nos}",
      ms: "{n} pesanan belian: {po_nos}",
    },
  },
  po_issue_blocked: {
    title: {
      zh: "申请单 {pr_no} 有采购单没发出去",
      en: "Requisition {pr_no}: purchase order not sent",
      ms: "Permohonan {pr_no}: pesanan belian tidak dihantar",
    },
    reapproval: {
      zh: "价钱涨了，超过批准的总额，要重新审批。",
      en: "Prices went up beyond the approved total, so it needs approval again.",
      ms: "Harga naik melebihi jumlah yang diluluskan, jadi perlu diluluskan semula.",
    },
    supplier_oos: {
      zh: "{wholesaler_name} 说缺货，采购单 {po_no} 取消了。可以改跟别家买再发。",
      en: "{wholesaler_name} is out of stock, so {po_no} was cancelled. You can switch supplier and send again.",
      ms: "{wholesaler_name} kehabisan stok, jadi {po_no} dibatalkan. Anda boleh tukar pembekal dan hantar semula.",
    },
    skipped: {
      zh: "有 {n} 家批发商没发成（缺货、不到最低消费或不送这一区），请打开申请单看。",
      en: "{n} supplier(s) could not be ordered (out of stock, below minimum or not delivering). Open the requisition.",
      ms: "{n} pembekal tidak dapat dipesan (habis stok, bawah minimum atau tiada penghantaran). Buka permohonan.",
    },
  },
  // 公司采购第 3 期：收货、发票、月结、赊账。给批发商的只用推送；给公司员工的是推送 + 网页收件箱
  grn_posted: {
    title: {
      zh: "{company_name} 收货了：{po_no}",
      en: "{company_name} received goods: {po_no}",
      ms: "{company_name} telah terima barang: {po_no}",
    },
    body: {
      zh: "接受 {accepted} 样，拒收 {rejected} 样。可以开发票了。",
      en: "{accepted} item(s) accepted, {rejected} rejected. You can invoice now.",
      ms: "{accepted} item diterima, {rejected} ditolak. Anda boleh keluarkan invois.",
    },
    auto: {
      zh: "超过收货期限，系统当成全部收到。可以开发票了。",
      en: "The receiving period passed, so everything was treated as received. You can invoice now.",
      ms: "Tempoh penerimaan tamat, jadi semua dianggap diterima. Anda boleh keluarkan invois.",
    },
  },
  po_closed_short: {
    title: {
      zh: "{company_name}：{po_no} 剩下的不要了",
      en: "{company_name}: rest of {po_no} cancelled",
      ms: "{company_name}: baki {po_no} dibatalkan",
    },
    body: { zh: "原因：{reason}", en: "Reason: {reason}", ms: "Sebab: {reason}" },
  },
  po_auto_received: {
    title: {
      zh: "{po_no} 已自动当成收到",
      en: "{po_no} was marked received automatically",
      ms: "{po_no} ditanda diterima secara automatik",
    },
    body: {
      zh: "{shop_name} 超过期限没有开收货单，系统当成全部收到。有问题请联系管理员。",
      en:
        "{shop_name} did not record a receipt in time, so everything was treated as received. Contact your admin if this is wrong.",
      ms:
        "{shop_name} tidak merekod penerimaan dalam tempoh, jadi semua dianggap diterima. Hubungi admin jika tidak betul.",
    },
  },
  invoice_submitted: {
    title: {
      zh: "{wholesaler_name} 的发票 {invoice_no}",
      en: "Invoice {invoice_no} from {wholesaler_name}",
      ms: "Invois {invoice_no} daripada {wholesaler_name}",
    },
    body: {
      zh: "{total}，跟采购单 {po_no} 和收货单对得上，等你批准。",
      en: "{total}. It matches {po_no} and the goods received. Waiting for your approval.",
      ms: "{total}. Sepadan dengan {po_no} dan barang diterima. Menunggu kelulusan anda.",
    },
  },
  invoice_exception: {
    title: {
      zh: "发票 {invoice_no} 对不上",
      en: "Invoice {invoice_no} does not match",
      ms: "Invois {invoice_no} tidak sepadan",
    },
    body: {
      zh: "{wholesaler_name}，{total}。跟采购单 {po_no} 或收货数量不一样，请看一下。",
      en: "{wholesaler_name}, {total}. It differs from {po_no} or the goods received. Please check.",
      ms: "{wholesaler_name}, {total}. Berbeza daripada {po_no} atau barang diterima. Sila semak.",
    },
  },
  invoice_approved: {
    title: {
      zh: "{company_name} 批准了发票 {invoice_no}",
      en: "{company_name} approved invoice {invoice_no}",
      ms: "{company_name} meluluskan invois {invoice_no}",
    },
    body: { zh: "{total}，{date} 到期。", en: "{total}, due {date}.", ms: "{total}, perlu dibayar {date}." },
  },
  invoice_disputed: {
    title: {
      zh: "{company_name} 对发票 {invoice_no} 有疑问",
      en: "{company_name} has a question about invoice {invoice_no}",
      ms: "{company_name} ada pertanyaan tentang invois {invoice_no}",
    },
    body: {
      zh: "{reason}。请作废后重开。",
      en: "{reason}. Please void it and issue a new one.",
      ms: "{reason}. Sila batalkan dan keluarkan semula.",
    },
  },
  supplier_invoice_due: {
    title: {
      zh: "发票 {invoice_no} 快到期了",
      en: "Invoice {invoice_no} is due soon",
      ms: "Invois {invoice_no} hampir tamat tempoh",
    },
    body: {
      zh: "{wholesaler_name}，还欠 {amount}，{date} 到期。",
      en: "{wholesaler_name}: {amount} outstanding, due {date}.",
      ms: "{wholesaler_name}: baki {amount}, perlu dibayar {date}.",
    },
  },
  statement_issued: {
    title: {
      zh: "{month}月结单 {statement_no}",
      en: "{month} statement {statement_no}",
      ms: "Penyata {month} {statement_no}",
    },
    company: {
      zh: "{wholesaler_name}：{n} 张发票，还欠 {amount}。",
      en: "{wholesaler_name}: {n} invoice(s), {amount} outstanding.",
      ms: "{wholesaler_name}: {n} invois, baki {amount}.",
    },
    seller: {
      zh: "{company_name}：{n} 张发票，还欠 {amount}。",
      en: "{company_name}: {n} invoice(s), {amount} outstanding.",
      ms: "{company_name}: {n} invois, baki {amount}.",
    },
  },
  supplier_payment_recorded: {
    title: {
      zh: "{company_name} 说付了 {amount}",
      en: "{company_name} recorded a payment of {amount}",
      ms: "{company_name} merekod bayaran {amount}",
    },
    body: {
      zh: "付款日期 {date}，参考号 {reference}。收到了请按「确认收到」。",
      en: "Paid on {date}, reference {reference}. Please confirm when you have received it.",
      ms: "Dibayar pada {date}, rujukan {reference}. Sila sahkan apabila diterima.",
    },
  },
  supplier_payment_confirmed: {
    title: {
      zh: "{wholesaler_name} 确认收到 {amount}",
      en: "{wholesaler_name} confirmed {amount}",
      ms: "{wholesaler_name} mengesahkan {amount}",
    },
    body: { zh: "付款日期 {date}。", en: "Paid on {date}.", ms: "Dibayar pada {date}." },
  },
  supplier_payment_disputed: {
    title: {
      zh: "{wholesaler_name} 说没收到 {amount}",
      en: "{wholesaler_name} has not received {amount}",
      ms: "{wholesaler_name} belum terima {amount}",
    },
    body: { zh: "{reason}", en: "{reason}", ms: "{reason}" },
  },
  credit_terms_requested: {
    title: {
      zh: "{company_name} 申请记账",
      en: "{company_name} asked for credit terms",
      ms: "{company_name} memohon terma kredit",
    },
    body: {
      zh: "{days} 天，额度 {limit}。请按「同意」或「不同意」。",
      en: "{days} days, limit {limit}. Please agree or decline.",
      ms: "{days} hari, had {limit}. Sila setuju atau tolak.",
    },
  },
  credit_terms_decided: {
    title: {
      zh: "{wholesaler_name} 回复了记账申请",
      en: "{wholesaler_name} replied to your credit request",
      ms: "{wholesaler_name} membalas permohonan kredit",
    },
    approved: {
      zh: "同意：{days} 天，额度 {limit}。之后发的采购单生效。",
      en: "Agreed: {days} days, limit {limit}. Applies to purchase orders sent from now on.",
      ms: "Setuju: {days} hari, had {limit}. Terpakai untuk pesanan belian selepas ini.",
    },
    declined: {
      zh: "不同意。照原来的条件。",
      en: "Declined. The previous terms stay.",
      ms: "Ditolak. Terma sebelum ini kekal.",
    },
    revoked: {
      zh: "取消了记账，之后的采购单货到付款。",
      en: "Credit terms were withdrawn. New purchase orders are cash on delivery.",
      ms: "Terma kredit ditarik balik. Pesanan belian baharu bayar semasa terima.",
    },
  },
  // 第八步第 4 期：询价、报价、还价、竞价
  rfq_invite: {
    title: {
      zh: "{company_name} 邀请您报价",
      en: "{company_name} invites you to quote",
      ms: "{company_name} menjemput anda menyebut harga",
    },
    body: {
      zh: "{rfq_no}：{items}。截止 {deadline}。",
      en: "{rfq_no}: {items}. Closes {deadline}.",
      ms: "{rfq_no}: {items}. Tutup {deadline}.",
    },
    auction: {
      zh: "{rfq_no} 限时竞价：{items}。{deadline} 开始。",
      en: "{rfq_no} timed auction: {items}. Starts {deadline}.",
      ms: "{rfq_no} lelongan bermasa: {items}. Mula {deadline}.",
    },
  },
  rfq_bid_received: {
    title: {
      zh: "{rfq_no} 收到报价",
      en: "{rfq_no}: quote received",
      ms: "{rfq_no}: sebut harga diterima",
    },
    body: {
      zh: "{wholesaler_name} 报价 {total}。",
      en: "{wholesaler_name} quoted {total}.",
      ms: "{wholesaler_name} menyebut harga {total}.",
    },
    // sealed：截止前不说价钱
    sealed: {
      zh: "{wholesaler_name} 报价了。截止后一起打开。",
      en: "{wholesaler_name} has quoted. Quotes open together at the deadline.",
      ms: "{wholesaler_name} telah menyebut harga. Semua dibuka serentak selepas tarikh tutup.",
    },
    counter_accepted: {
      zh: "{wholesaler_name} 接受了还价，新总额 {total}。",
      en: "{wholesaler_name} accepted your counter-offer. New total {total}.",
      ms: "{wholesaler_name} menerima tawaran balas anda. Jumlah baharu {total}.",
    },
    counter_rejected: {
      zh: "{wholesaler_name} 不接受还价，原来的报价照旧。",
      en: "{wholesaler_name} declined your counter-offer. The original quote stands.",
      ms: "{wholesaler_name} menolak tawaran balas anda. Sebut harga asal kekal.",
    },
  },
  rfq_counter: {
    title: {
      zh: "{company_name} 还价了",
      en: "{company_name} sent a counter-offer",
      ms: "{company_name} menghantar tawaran balas",
    },
    body: {
      zh: "{rfq_no}：请在 48 小时内按「接受」或「不接受」。",
      en: "{rfq_no}: please accept or decline within 48 hours.",
      ms: "{rfq_no}: sila terima atau tolak dalam masa 48 jam.",
    },
  },
  auction_starting: {
    title: {
      zh: "竞价快开始了 {rfq_no}",
      en: "Auction starting soon {rfq_no}",
      ms: "Lelongan hampir bermula {rfq_no}",
    },
    body: {
      zh: "{company_name}：{deadline} 开始。",
      en: "{company_name}: starts {deadline}.",
      ms: "{company_name}: mula {deadline}.",
    },
  },
  auction_extended: {
    title: {
      zh: "竞价延长了 {rfq_no}",
      en: "Auction extended {rfq_no}",
      ms: "Lelongan dilanjutkan {rfq_no}",
    },
    body: {
      zh: "有人在最后几分钟出价，新的结束时间 {deadline}。",
      en: "A bid came in during the last minutes. New end time {deadline}.",
      ms: "Ada bidaan pada minit akhir. Masa tamat baharu {deadline}.",
    },
  },
  auction_outbid: {
    title: {
      zh: "有人出了更低的价 {rfq_no}",
      en: "Someone bid lower {rfq_no}",
      ms: "Ada bidaan lebih rendah {rfq_no}",
    },
    body: {
      zh: "您现在第 {rank} 名。要不要出更低的价？",
      en: "You are now ranked {rank}. Would you like to bid lower?",
      ms: "Kedudukan anda kini {rank}. Mahu bida lebih rendah?",
    },
    no_rank: {
      zh: "您的名次掉了。要不要出更低的价？",
      en: "Your rank has dropped. Would you like to bid lower?",
      ms: "Kedudukan anda telah jatuh. Mahu bida lebih rendah?",
    },
  },
  rfq_closed: {
    title: {
      zh: "{rfq_no} 截止了",
      en: "{rfq_no} has closed",
      ms: "{rfq_no} telah ditutup",
    },
    body: {
      zh: "收到 {n} 份报价，可以比较、选中标了。",
      en: "{n} quote(s) received. You can compare and award now.",
      ms: "{n} sebut harga diterima. Anda boleh banding dan pilih sekarang.",
    },
    award_rejected: {
      zh: "中标申请单 {pr_no} 没有批准，可以重新选。",
      en: "Award requisition {pr_no} was not approved. You can choose again.",
      ms: "Permohonan anugerah {pr_no} tidak diluluskan. Anda boleh pilih semula.",
    },
  },
  rfq_result: {
    title: {
      zh: "{rfq_no} 有结果了",
      en: "{rfq_no}: result",
      ms: "{rfq_no}: keputusan",
    },
    won: {
      zh: "{company_name} 选了您的报价，采购单已经发给您。",
      en: "{company_name} chose your quote. The purchase order has been sent to you.",
      ms: "{company_name} memilih sebut harga anda. Pesanan belian telah dihantar kepada anda.",
    },
    lost: {
      zh: "{company_name} 这次没有选您的报价。谢谢您的报价。",
      en: "{company_name} did not choose your quote this time. Thank you for quoting.",
      ms: "{company_name} tidak memilih sebut harga anda kali ini. Terima kasih.",
    },
    cancelled: {
      zh: "{company_name} 取消了这张询价。",
      en: "{company_name} cancelled this request.",
      ms: "{company_name} membatalkan permintaan ini.",
    },
  },
  generic: {
    title: { zh: "新通知", en: "New notification", ms: "Pemberitahuan baharu" },
    body: {
      zh: "请打开 App 查看。",
      en: "Open the app to see the details.",
      ms: "Buka aplikasi untuk melihat butiran.",
    },
  },
};

const FALLBACK = {
  reason: { zh: "没有说明", en: "Not stated", ms: "Tiada sebab diberi" },
  date: { zh: "待定", en: "to be confirmed", ms: "belum ditetapkan" },
  address: { zh: "（没有填写）", en: "(not provided)", ms: "(tiada)" },
  unknown: { zh: "-", en: "-", ms: "-" },
} satisfies Record<string, Tri>;

const PUSH_TITLE_MAX = 80;
const PUSH_BODY_MAX = 300;

/** 账单的月份：2026-10-01 → 「2026年10月」/ Oct 2026 / Okt 2026 */
export function monthLabel(value: unknown, locale: Locale): string {
  const m = typeof value === "string" ? /^(\d{4})-(\d{2})/.exec(value) : null;
  if (!m) return "";
  const y = Number(m[1]), mo = Number(m[2]);
  if (mo < 1 || mo > 12) return "";
  return locale === "zh" ? `${y}年${mo}月` : `${(locale === "en" ? EN_MON : MS_MON)[mo - 1]} ${y}`;
}

export function pushContent(item: NotificationItem): PushContent {
  const loc = toLocale(item.locale);
  const orderId = str(pick(item, "order_id"));
  const orderNo = str(pick(item, "order_no")) ?? "";
  const data: Record<string, string> = { type: item.event_type, notification_id: item.id };
  // 收件人是批发商：每一种通知都带 wholesaler_id（App 的 PushNavigator 先换到那一家，再打开页面）
  const recipientWid = str(item.wholesaler_id);
  if (recipientWid) data.wholesaler_id = recipientWid;
  // 公司的通知（第八步）：带 company_id（网页 / App 先换到那一家公司）
  const companyId = str(item.payload?.company_id);
  if (companyId) data.company_id = companyId;
  if (orderId) data.order_id = orderId;
  if (orderNo) data.order_no = orderNo;
  let title: string;
  let body: string;
  let ttl = 86400;
  let tag: string | null = orderId ? `order-${orderId}` : null;

  switch (item.event_type) {
    case "order_new": {
      const vars = {
        order_no: orderNo,
        shop_name: str(pick(item, "shop_name")) ?? "",
        total: formatMoney(pick(item, "total_sen")),
        date: formatDate(pick(item, "expected_delivery_date"), loc) ?? FALLBACK.date[loc],
        items: str(item.details?.items_text) ?? "",
      };
      title = tpl(PUSH.order_new.title[loc], vars);
      body = tpl(PUSH.order_new.body[loc], vars);
      break;
    }
    case "order_cancelled": {
      const vars = {
        order_no: orderNo,
        shop_name: str(pick(item, "shop_name")) ?? "",
        reason: str(item.payload?.reason) ?? FALLBACK.reason[loc],
      };
      title = tpl(PUSH.order_cancelled.title[loc], vars);
      body = tpl(PUSH.order_cancelled.body[loc], vars);
      break;
    }
    case "order_status_changed": {
      // payload.status 是这次通知说的状态（details.status 可能已经又变了）
      const status = str(item.payload?.status) ?? str(item.details?.status) ?? "";
      const key = (status in PUSH.status ? status : "other") as keyof typeof PUSH.status;
      const vars = {
        order_no: orderNo,
        wholesaler_name: str(pick(item, "wholesaler_name")) ?? "",
        total: formatMoney(pick(item, "total_sen")),
        status_text: statusLabel(status, loc),
      };
      title = tpl(PUSH.status[key].title[loc], vars);
      body = tpl(PUSH.status[key].body[loc], vars);
      const oos = int(pick(item, "out_of_stock_count")) ?? 0;
      if (status === "confirmed" && oos > 0) body += (loc === "zh" ? "" : " ") + tpl(PUSH.oos_suffix[loc], { n: oos });
      break;
    }
    case "daily_summary": {
      const count = int(item.payload?.order_count) ?? 0;
      const pending = int(item.payload?.pending_count) ?? 0;
      const vars = { count, pending, total: formatMoney(item.payload?.total_sen) };
      title = count === 0 && pending > 0
        ? tpl(PUSH.daily_summary.title_pending_only[loc], vars)
        : tpl(PUSH.daily_summary.title[loc], vars);
      const sep = loc === "zh" ? "" : " ";
      const parts = [count > 0 ? tpl(PUSH.daily_summary.body[loc], vars) : null];
      if (pending > 0) parts.push(tpl(PUSH.daily_summary.pending[loc], vars));
      parts.push(PUSH.daily_summary.tap[loc]);
      body = parts.filter(Boolean).join(sep);
      const date = str(item.payload?.date);
      if (date) data.date = date;
      ttl = 12 * 3600;
      // 两家批发商的每日总结不要互相取代
      tag = recipientWid ? `daily-summary-${recipientWid}` : "daily-summary";
      break;
    }
    case "order_unconfirmed": {
      const vars = {
        order_no: orderNo,
        minutes: int(item.payload?.pending_minutes) ?? 0,
        wholesaler_name: str(item.payload?.wholesaler_name) ?? "",
        phone: str(item.payload?.wholesaler_phone) ?? "-",
        shop_name: str(pick(item, "shop_name")) ?? "",
      };
      title = tpl(PUSH.order_unconfirmed.title[loc], vars);
      body = tpl(PUSH.order_unconfirmed.body[loc], vars);
      const wid = str(item.payload?.wholesaler_id);
      if (wid && !recipientWid) data.wholesaler_id = wid;
      ttl = 3600;
      break;
    }
    case "invoice_issued":
    case "invoice_due_soon":
    case "invoice_overdue": {
      const key = item.event_type as "invoice_issued" | "invoice_due_soon" | "invoice_overdue";
      const vars = {
        invoice_no: str(item.payload?.invoice_no) ?? "",
        month: monthLabel(item.payload?.period_month, loc),
        amount: formatMoney(item.payload?.commission_sen),
        date: formatDate(item.payload?.due_date, loc) ?? FALLBACK.date[loc],
      };
      title = tpl(PUSH[key].title[loc], vars);
      body = tpl(PUSH[key].body[loc], vars);
      const invoiceId = str(item.payload?.invoice_id);
      if (invoiceId) data.invoice_id = invoiceId;
      tag = invoiceId ? `invoice-${invoiceId}` : null;
      break;
    }
    case "subscription_ending": {
      const vars = {
        date: formatDate(item.payload?.ends_at, loc) ?? FALLBACK.date[loc],
        amount: formatMoney(item.payload?.locked_price_sen),
      };
      title = PUSH.subscription_ending.title[loc];
      body = tpl(PUSH.subscription_ending[item.payload?.status === "trialing" ? "trial" : "active"][loc], vars);
      tag = "subscription";
      break;
    }
    case "payment_received": {
      const purpose = str(item.payload?.purpose);
      const key = purpose === "listing_fee" || purpose === "commission_invoice" || purpose === "company_plan"
        ? purpose
        : "subscription";
      const vars = {
        amount: formatMoney(item.payload?.amount_sen),
        date: formatDate(item.payload?.period_end, loc) ?? FALLBACK.date[loc],
        invoice_no: str(item.payload?.invoice_no) ?? "",
        company_name: str(item.payload?.company_name) ?? "",
      };
      title = tpl(PUSH.payment_received.title[loc], vars);
      body = tpl(PUSH.payment_received[key][loc], vars);
      const paymentId = str(item.payload?.payment_id);
      if (paymentId) data.payment_id = paymentId;
      const invoiceId = str(item.payload?.invoice_id);
      if (invoiceId) data.invoice_id = invoiceId;
      break;
    }
    case "company_trial_ending": {
      const vars = {
        company_name: str(item.payload?.company_name) ?? "",
        date: formatDate(item.payload?.trial_ends_at, loc) ?? FALLBACK.date[loc],
      };
      title = tpl(PUSH.company_trial_ending.title[loc], vars);
      body = tpl(PUSH.company_trial_ending[item.payload?.plan_chosen === true ? "chosen" : "not_chosen"][loc], vars);
      tag = `company-trial-${str(item.payload?.company_id) ?? ""}`;
      break;
    }
    case "company_invoice_issued":
    case "company_invoice_overdue": {
      const key = item.event_type as "company_invoice_issued" | "company_invoice_overdue";
      const vars = {
        company_name: str(item.payload?.company_name) ?? "",
        invoice_no: str(item.payload?.invoice_no) ?? "",
        amount: formatMoney(item.payload?.amount_sen),
        date: formatDate(item.payload?.due_date, loc) ?? FALLBACK.date[loc],
        grace: formatDate(item.payload?.grace_until, loc) ?? FALLBACK.date[loc],
      };
      title = tpl(PUSH[key].title[loc], vars);
      body = tpl(PUSH[key].body[loc], vars);
      const invoiceId = str(item.payload?.invoice_id);
      if (invoiceId) data.company_invoice_id = invoiceId;
      tag = invoiceId ? `company-invoice-${invoiceId}` : null;
      break;
    }
    case "pr_submitted":
    case "pr_approved":
    case "pr_returned":
    case "pr_rejected":
    case "po_issued":
    case "po_issue_blocked": {
      const p = item.payload ?? {};
      const poNos = Array.isArray(p.po_nos) ? p.po_nos.map((x) => oneLine(x)).filter(Boolean) : [];
      const skipped = Array.isArray(p.skipped) ? p.skipped.length : 0;
      const vars = {
        pr_no: str(p.pr_no) ?? "",
        requester_name: str(p.requester_name) ?? FALLBACK.unknown[loc],
        shop_name: str(p.shop_name) ?? FALLBACK.unknown[loc],
        total: formatMoney(p.total_sen),
        by_name: str(p.by_name) ?? FALLBACK.unknown[loc],
        reason: str(p.reason) ?? FALLBACK.reason[loc],
        po_nos: poNos.join(", "),
        po_no: str(p.po_no) ?? "",
        wholesaler_name: str(p.wholesaler_name) ?? FALLBACK.unknown[loc],
        n: item.event_type === "po_issued"
          ? (poNos.length || int(p.po_count) || 1)
          : item.event_type === "pr_submitted"
          ? (int(p.high_flag_count) ?? 0)
          : Math.max(skipped, 1),
      };
      title = tpl(PUSH[item.event_type].title[loc], vars);
      if (item.event_type === "pr_submitted") {
        body = tpl(PUSH.pr_submitted.body[loc], vars) + (vars.n > 0 ? tpl(PUSH.pr_submitted.flagged[loc], vars) : "");
      } else if (item.event_type === "po_issue_blocked") {
        const key = p.reason === "REAPPROVAL_REQUIRED"
          ? "reapproval"
          : p.reason === "OUT_OF_STOCK" && vars.po_no
          ? "supplier_oos"
          : "skipped";
        body = tpl(PUSH.po_issue_blocked[key][loc], vars);
      } else {
        body = tpl(PUSH[item.event_type].body[loc], vars);
      }
      const reqId = str(p.requisition_id);
      if (reqId) data.requisition_id = reqId;
      tag = reqId ? `pr-${reqId}` : null;
      break;
    }
    case "grn_posted":
    case "po_closed_short":
    case "po_auto_received":
    case "invoice_submitted":
    case "invoice_exception":
    case "invoice_approved":
    case "invoice_disputed":
    case "supplier_invoice_due":
    case "statement_issued":
    case "supplier_payment_recorded":
    case "supplier_payment_confirmed":
    case "supplier_payment_disputed":
    case "credit_terms_requested":
    case "credit_terms_decided": {
      const p = item.payload ?? {};
      const noLimit = { zh: "不限", en: "none", ms: "tiada" }[loc];
      const vars = {
        company_name: str(p.company_name) ?? FALLBACK.unknown[loc],
        wholesaler_name: str(p.wholesaler_name) ?? FALLBACK.unknown[loc],
        shop_name: str(p.shop_name) ?? FALLBACK.unknown[loc],
        po_no: str(p.po_no) ?? "",
        invoice_no: str(p.invoice_no) ?? "",
        statement_no: str(p.statement_no) ?? "",
        accepted: int(p.accepted_lines) ?? 0,
        rejected: int(p.rejected_lines) ?? 0,
        total: formatMoney(p.total_sen),
        amount: formatMoney(p.amount_sen ?? p.due_sen),
        date: formatDate(p.due_date ?? p.paid_on, loc) ?? FALLBACK.date[loc],
        month: monthLabel(p.period_month, loc),
        n: int(p.invoice_count) ?? 0,
        reason: str(p.reason) ?? FALLBACK.reason[loc],
        reference: str(p.reference) ?? "-",
        days: int(p.credit_days) ?? 0,
        limit: p.credit_limit_sen == null ? noLimit : formatMoney(p.credit_limit_sen),
      };
      const t = PUSH[item.event_type];
      title = tpl(t.title[loc], vars);
      switch (item.event_type) {
        case "grn_posted":
          body = tpl(PUSH.grn_posted[p.is_auto === true ? "auto" : "body"][loc], vars);
          break;
        case "statement_issued":
          // 给批发商的没有 wholesaler_name（payload 只有公司）
          body = tpl(PUSH.statement_issued[str(p.wholesaler_name) ? "company" : "seller"][loc], vars);
          break;
        case "credit_terms_decided": {
          const key = p.status === "revoked" ? "revoked" : p.approved === true ? "approved" : "declined";
          body = tpl(PUSH.credit_terms_decided[key][loc], vars);
          break;
        }
        default:
          body = tpl(PUSH[item.event_type].body[loc], vars);
      }
      for (const k of ["purchase_order_id", "invoice_id", "statement_id", "payment_id", "order_id"]) {
        const v = str(p[k]);
        if (v) data[k] = v;
      }
      const ref = data.invoice_id ?? data.statement_id ?? data.payment_id ?? data.purchase_order_id;
      tag = ref ? `procure-${ref}` : null;
      break;
    }
    case "rfq_invite":
    case "rfq_bid_received":
    case "rfq_counter":
    case "auction_starting":
    case "auction_extended":
    case "auction_outbid":
    case "rfq_closed":
    case "rfq_result": {
      const p = item.payload ?? {};
      const vars = {
        company_name: str(p.company_name) ?? FALLBACK.unknown[loc],
        wholesaler_name: str(p.wholesaler_name) ?? FALLBACK.unknown[loc],
        rfq_no: str(p.rfq_no) ?? "",
        pr_no: str(p.pr_no) ?? "",
        items: str(p.items) ?? str(p.title) ?? FALLBACK.unknown[loc],
        deadline: formatDateTime(p.deadline ?? p.starts_at ?? p.ends_at, loc) ?? FALLBACK.date[loc],
        total: formatMoney(p.total_sen),
        n: int(p.bid_count) ?? 0,
        rank: int(p.rank) ?? 0,
      };
      const t = PUSH[item.event_type];
      title = tpl(t.title[loc], vars);
      switch (item.event_type) {
        case "rfq_invite":
          body = tpl(PUSH.rfq_invite[p.kind === "reverse_auction" ? "auction" : "body"][loc], vars);
          break;
        case "rfq_bid_received": {
          // 没有 total_sen = sealed（数据库不给价钱）：不写金额
          const key = p.counter === "accepted"
            ? "counter_accepted"
            : p.counter === "rejected"
            ? "counter_rejected"
            : p.total_sen == null
            ? "sealed"
            : "body";
          body = tpl(PUSH.rfq_bid_received[key][loc], vars);
          break;
        }
        case "auction_outbid":
          body = tpl(PUSH.auction_outbid[vars.rank > 0 ? "body" : "no_rank"][loc], vars);
          break;
        case "rfq_closed":
          body = tpl(PUSH.rfq_closed[p.award_rejected === true ? "award_rejected" : "body"][loc], vars);
          break;
        case "rfq_result": {
          const key = p.result === "won" ? "won" : p.result === "cancelled" ? "cancelled" : "lost";
          body = tpl(PUSH.rfq_result[key][loc], vars);
          break;
        }
        default:
          body = tpl(PUSH[item.event_type].body[loc], vars);
      }
      const rfqId = str(p.rfq_id);
      if (rfqId) data.rfq_id = rfqId;
      // 竞价的通知很快就过时
      if (item.event_type.startsWith("auction_")) ttl = 900;
      tag = rfqId ? `rfq-${rfqId}${item.event_type === "rfq_result" ? "-result" : ""}` : null;
      break;
    }
    default: {
      title = PUSH.generic.title[loc];
      body = str(item.payload?.message) ?? PUSH.generic.body[loc];
    }
  }
  return {
    title: truncate(oneLine(title), PUSH_TITLE_MAX),
    body: truncate(oneLine(body), PUSH_BODY_MAX),
    data,
    ttlSeconds: ttl,
    tag,
  };
}

// ---------------------------------------------------------------------------
// WhatsApp 模板（送审的内文；docs/04-whatsapp-templates.md 必须一字不差）
// ---------------------------------------------------------------------------

export const WHATSAPP_LANGUAGE: Record<Locale, string> = { zh: "zh_CN", en: "en", ms: "ms" };

export interface TemplateDefinition {
  name: string;
  /** 变量顺序（具名参数；送审时每个都要给例子） */
  params: readonly string[];
  examples: Record<string, Tri>;
  body: Tri;
  /** quick reply 按钮（index 0, 1, ...），每个 ≤ 25 字 */
  buttons: readonly Tri[];
  /** 每个参数的长度上限（模板内文连变量最多 1024 字） */
  maxLen: Record<string, number>;
}

export const WHATSAPP_TEMPLATES = {
  order_new_v1: {
    name: "order_new_v1",
    params: ["order_no", "shop_name", "items", "total", "delivery_date", "address"],
    examples: {
      order_no: { zh: "JHB261126-00012", en: "JHB261126-00012", ms: "JHB261126-00012" },
      shop_name: { zh: "阿成茶室", en: "Kedai Kopi Ah Seng", ms: "Kedai Kopi Ah Seng" },
      items: {
        zh: "16安士 PP杯 95口径 x2 箱; 95 平盖 x1 箱",
        en: "16oz PP cup 95mm x2 carton; 95mm flat lid x1 carton",
        ms: "Cawan PP 16oz 95mm x2 karton; Penutup rata 95mm x1 karton",
      },
      total: { zh: "RM178.00", en: "RM178.00", ms: "RM178.00" },
      delivery_date: { zh: "2026年11月26日（星期四）", en: "Thu, 26 Nov 2026", ms: "Khamis, 26 Nov 2026" },
      address: {
        zh: "12, Jalan Kuning 2, Taman Pelangi, 80400 Johor Bahru",
        en: "12, Jalan Kuning 2, Taman Pelangi, 80400 Johor Bahru",
        ms: "12, Jalan Kuning 2, Taman Pelangi, 80400 Johor Bahru",
      },
    },
    body: {
      zh:
        "您有一张新订单 {{order_no}}。\n店铺：{{shop_name}}\n货品：{{items}}\n总额：{{total}}\n送货日期：{{delivery_date}}\n地址：{{address}}\n请按下面的按钮确认订单，或告诉我们缺货。",
      en:
        "You have a new order {{order_no}}.\nShop: {{shop_name}}\nItems: {{items}}\nTotal: {{total}}\nDelivery date: {{delivery_date}}\nAddress: {{address}}\nPlease tap a button below to confirm the order or tell us it is out of stock.",
      ms:
        "Anda menerima pesanan baharu {{order_no}}.\nKedai: {{shop_name}}\nBarangan: {{items}}\nJumlah: {{total}}\nTarikh hantar: {{delivery_date}}\nAlamat: {{address}}\nSila tekan butang di bawah untuk mengesahkan pesanan atau memaklumkan stok habis.",
    },
    buttons: [
      { zh: "确认订单", en: "Confirm order", ms: "Sahkan pesanan" },
      { zh: "缺货", en: "Out of stock", ms: "Stok habis" },
    ],
    maxLen: { order_no: 40, shop_name: 80, items: 600, total: 20, delivery_date: 40, address: 160 },
  },
  order_status_v1: {
    name: "order_status_v1",
    params: ["order_no", "wholesaler_name", "status_text", "total"],
    examples: {
      order_no: { zh: "JHB261126-00012", en: "JHB261126-00012", ms: "JHB261126-00012" },
      wholesaler_name: { zh: "新山包装批发", en: "JB Packaging Supply", ms: "JB Packaging Supply" },
      status_text: {
        zh: "已确认（1 样缺货，不算钱）",
        en: "Confirmed (1 item out of stock, not charged)",
        ms: "Disahkan (1 barang habis stok, tidak dicaj)",
      },
      total: { zh: "RM178.00", en: "RM178.00", ms: "RM178.00" },
    },
    body: {
      zh:
        "您的订单 {{order_no}} 有更新。\n批发商：{{wholesaler_name}}\n状态：{{status_text}}\n总额：{{total}}\n如有问题，请直接回复这条消息。",
      en:
        "Your order {{order_no}} has been updated.\nWholesaler: {{wholesaler_name}}\nStatus: {{status_text}}\nTotal: {{total}}\nIf you have any questions, just reply to this message.",
      ms:
        "Pesanan anda {{order_no}} telah dikemas kini.\nPemborong: {{wholesaler_name}}\nStatus: {{status_text}}\nJumlah: {{total}}\nJika ada sebarang pertanyaan, balas sahaja mesej ini.",
    },
    buttons: [],
    maxLen: { order_no: 40, wholesaler_name: 80, status_text: 120, total: 20 },
  },
  order_cancelled_v1: {
    name: "order_cancelled_v1",
    params: ["order_no", "shop_name", "reason"],
    examples: {
      order_no: { zh: "JHB261126-00012", en: "JHB261126-00012", ms: "JHB261126-00012" },
      shop_name: { zh: "阿成茶室", en: "Kedai Kopi Ah Seng", ms: "Kedai Kopi Ah Seng" },
      reason: { zh: "下错单了", en: "Ordered by mistake", ms: "Tersalah pesan" },
    },
    body: {
      zh: "订单 {{order_no}} 已取消。\n店铺：{{shop_name}}\n原因：{{reason}}\n这张订单不用再送货，谢谢。",
      en:
        "Order {{order_no}} has been cancelled.\nShop: {{shop_name}}\nReason: {{reason}}\nThis order no longer needs to be delivered. Thank you.",
      ms:
        "Pesanan {{order_no}} telah dibatalkan.\nKedai: {{shop_name}}\nSebab: {{reason}}\nPesanan ini tidak perlu dihantar lagi. Terima kasih.",
    },
    buttons: [],
    maxLen: { order_no: 40, shop_name: 80, reason: 200 },
  },
  // 第八步第 4 期：邀请报价（发给没装 App 的批发商；两个按钮「我会报价」「不报价」）
  rfq_invite_v1: {
    name: "rfq_invite_v1",
    params: ["company_name", "rfq_no", "items", "deadline", "site_area"],
    examples: {
      company_name: { zh: "新山大酒店", en: "Grand Hotel JB", ms: "Grand Hotel JB" },
      rfq_no: { zh: "RFQ2612-0012", en: "RFQ2612-0012", ms: "RFQ2612-0012" },
      items: {
        zh: "不锈钢汤桶 40L x3, 定制围裙 x10",
        en: "Stainless steel stock pot 40L x3, Custom apron x10",
        ms: "Periuk sup keluli tahan karat 40L x3, Apron tempahan x10",
      },
      deadline: {
        zh: "2026年12月5日（星期六）17:00",
        en: "Sat, 5 Dec 2026, 5:00 PM",
        ms: "Sabtu, 5 Dis 2026, 5:00 PTG",
      },
      site_area: { zh: "新山市区", en: "JB City Centre", ms: "Pusat Bandar JB" },
    },
    body: {
      zh:
        "您收到一张询价单。\n公司：{{company_name}}\n询价单号：{{rfq_no}}\n货品：{{items}}\n报价截止：{{deadline}}\n送货地区：{{site_area}}\n请按下面的按钮告诉我们您要不要报价。",
      en:
        "You have received a request for quotation.\nCompany: {{company_name}}\nRequest no.: {{rfq_no}}\nItems: {{items}}\nQuote by: {{deadline}}\nDelivery area: {{site_area}}\nPlease tap a button below to tell us whether you will quote.",
      ms:
        "Anda menerima permintaan sebut harga.\nSyarikat: {{company_name}}\nNo. permintaan: {{rfq_no}}\nBarangan: {{items}}\nTarikh tutup: {{deadline}}\nKawasan penghantaran: {{site_area}}\nSila tekan butang di bawah untuk memaklumkan sama ada anda akan menyebut harga.",
    },
    buttons: [
      { zh: "我会报价", en: "I will quote", ms: "Saya akan sebut harga" },
      { zh: "不报价", en: "Not quoting", ms: "Tidak sebut harga" },
    ],
    maxLen: { company_name: 80, rfq_no: 20, items: 400, deadline: 60, site_area: 60 },
  },
  // 询价结果（中 / 没中 / 取消）
  rfq_result_v1: {
    name: "rfq_result_v1",
    params: ["rfq_no", "result_text"],
    examples: {
      rfq_no: { zh: "RFQ2612-0012", en: "RFQ2612-0012", ms: "RFQ2612-0012" },
      result_text: {
        zh: "新山大酒店 选了您的报价，采购单会另外发给您",
        en: "Grand Hotel JB chose your quote; the purchase order will be sent to you separately",
        ms: "Grand Hotel JB memilih sebut harga anda; pesanan belian akan dihantar berasingan",
      },
    },
    body: {
      zh: "询价单 {{rfq_no}} 有结果了。\n结果：{{result_text}}\n谢谢您的报价。如有问题，请直接回复这条消息。",
      en:
        "There is a result for request {{rfq_no}}.\nResult: {{result_text}}\nThank you for quoting. If you have any questions, just reply to this message.",
      ms:
        "Permintaan {{rfq_no}} sudah ada keputusan.\nKeputusan: {{result_text}}\nTerima kasih atas sebut harga anda. Jika ada sebarang pertanyaan, balas sahaja mesej ini.",
    },
    buttons: [],
    maxLen: { rfq_no: 20, result_text: 200 },
  },
} as const satisfies Record<string, TemplateDefinition>;

export type TemplateName = keyof typeof WHATSAPP_TEMPLATES;

export interface TemplateMessage {
  name: TemplateName;
  languageCode: string;
  /** 具名参数（值已经整理过：一行、不空、不太长） */
  params: Record<string, string>;
  /** quick reply 按钮的 payload（index 跟模板一样：0 = 确认，1 = 缺货） */
  buttons: { index: number; payload: string }[];
}

export const WHATSAPP_BODY_MAX = 1024;

/** 模板内文（变量换成值）的长度，用来检查 ≤ 1024 */
export function renderTemplate(name: TemplateName, locale: Locale, params: Record<string, string>): string {
  return WHATSAPP_TEMPLATES[name].body[locale].replace(/\{\{(\w+)\}\}/g, (_, k: string) => params[k] ?? "");
}

function param(v: unknown, max: number, fallback: string): string {
  const s = oneLine(v);
  return s === "" ? fallback : truncate(s, max);
}

function statusText(status: string, oosCount: number, loc: Locale): string {
  if (status === "confirmed" && oosCount > 0) {
    return {
      zh: `已确认（${oosCount} 样缺货，不算钱）`,
      en: `Confirmed (${oosCount} item(s) out of stock, not charged)`,
      ms: `Disahkan (${oosCount} barang habis stok, tidak dicaj)`,
    }[loc];
  }
  if (status === "out_of_stock") {
    return {
      zh: "缺货，这张订单不会送",
      en: "Out of stock, this order will not be delivered",
      ms: "Stok habis, pesanan ini tidak akan dihantar",
    }[loc];
  }
  return statusLabel(status, loc);
}

/** 数据库给的三语名字（{zh, en, ms}，例如送货区）→ 这个语言的字；本来就是字串就照用 */
function triText(v: unknown, loc: Locale): unknown {
  if (v && typeof v === "object" && !Array.isArray(v)) {
    const o = v as Record<string, unknown>;
    return o[loc] ?? o.en ?? o.zh ?? o.ms ?? null;
  }
  return v;
}

/** rfq_result_v1 的 result_text（变量里不能有换行，句尾不加句号：模板内文已经有） */
const RFQ_RESULT_TEXT = {
  won: {
    zh: "{company_name} 选了您的报价，采购单会另外发给您",
    en: "{company_name} chose your quote; the purchase order will be sent to you separately",
    ms: "{company_name} memilih sebut harga anda; pesanan belian akan dihantar berasingan",
  },
  lost: {
    zh: "{company_name} 这次没有选您的报价",
    en: "{company_name} did not choose your quote this time",
    ms: "{company_name} tidak memilih sebut harga anda kali ini",
  },
  cancelled: {
    zh: "{company_name} 取消了这张询价",
    en: "{company_name} cancelled this request",
    ms: "{company_name} membatalkan permintaan ini",
  },
} satisfies Record<string, Tri>;

/** 每种事件用哪个 WhatsApp 模板；没有模板的事件回传 null（dispatcher 标 skipped）。 */
export function whatsappTemplate(item: NotificationItem): TemplateMessage | null {
  const loc = toLocale(item.locale);
  const orderNo = pick(item, "order_no");
  const dash = FALLBACK.unknown[loc];
  let name: TemplateName;
  let raw: Record<string, string>;
  let buttons: { index: number; payload: string }[] = [];

  switch (item.event_type) {
    case "order_new": {
      name = "order_new_v1";
      const max = WHATSAPP_TEMPLATES[name].maxLen;
      raw = {
        order_no: param(orderNo, max.order_no, dash),
        shop_name: param(pick(item, "shop_name"), max.shop_name, dash),
        items: truncateList(param(item.details?.items_text, 100000, dash), max.items),
        total: formatMoney(pick(item, "total_sen")),
        delivery_date: formatDate(pick(item, "expected_delivery_date"), loc) ?? FALLBACK.date[loc],
        address: param(item.details?.shop_address, max.address, FALLBACK.address[loc]),
      };
      const orderId = str(pick(item, "order_id"));
      if (!orderId) return null; // 没有订单 id 就没办法放按钮
      buttons = [{ index: 0, payload: `CONFIRM:${orderId}` }, { index: 1, payload: `OOS:${orderId}` }];
      break;
    }
    case "order_status_changed": {
      name = "order_status_v1";
      const max = WHATSAPP_TEMPLATES[name].maxLen;
      const status = str(item.payload?.status) ?? str(item.details?.status) ?? "";
      raw = {
        order_no: param(orderNo, max.order_no, dash),
        wholesaler_name: param(pick(item, "wholesaler_name"), max.wholesaler_name, dash),
        status_text: param(statusText(status, int(pick(item, "out_of_stock_count")) ?? 0, loc), max.status_text, dash),
        total: formatMoney(pick(item, "total_sen")),
      };
      break;
    }
    case "order_cancelled": {
      name = "order_cancelled_v1";
      const max = WHATSAPP_TEMPLATES[name].maxLen;
      raw = {
        order_no: param(orderNo, max.order_no, dash),
        shop_name: param(pick(item, "shop_name"), max.shop_name, dash),
        reason: param(item.payload?.reason, max.reason, FALLBACK.reason[loc]),
      };
      break;
    }
    case "rfq_invite": {
      name = "rfq_invite_v1";
      const max = WHATSAPP_TEMPLATES[name].maxLen;
      const p = item.payload ?? {};
      const rfqId = str(p.rfq_id);
      if (!rfqId) return null; // 没有询价 id 就没办法放按钮
      raw = {
        company_name: param(p.company_name, max.company_name, dash),
        rfq_no: param(p.rfq_no, max.rfq_no, dash),
        items: truncateList(param(p.items ?? p.title, 100000, dash), max.items),
        deadline: formatDateTime(p.deadline, loc) ?? FALLBACK.date[loc],
        site_area: param(triText(p.site_area, loc), max.site_area, dash),
      };
      buttons = [{ index: 0, payload: `RFQQ:${rfqId}` }, { index: 1, payload: `RFQD:${rfqId}` }];
      break;
    }
    case "rfq_result": {
      name = "rfq_result_v1";
      const max = WHATSAPP_TEMPLATES[name].maxLen;
      const p = item.payload ?? {};
      const company = param(p.company_name, 80, dash);
      const key = p.result === "won" ? "won" : p.result === "cancelled" ? "cancelled" : "lost";
      raw = {
        rfq_no: param(p.rfq_no, max.rfq_no, dash),
        result_text: param(tpl(RFQ_RESULT_TEXT[key][loc], { company_name: company }), max.result_text, dash),
      };
      break;
    }
    default:
      return null;
  }

  // 整段内文最多 1024 字：太长就再缩短货品清单
  const over = [...renderTemplate(name, loc, raw)].length - WHATSAPP_BODY_MAX;
  if (over > 0 && raw.items) raw.items = truncateList(raw.items, Math.max(20, [...raw.items].length - over));

  return { name, languageCode: WHATSAPP_LANGUAGE[loc], params: raw, buttons };
}

// ---------------------------------------------------------------------------
// 按钮按下之后回的普通文字（客户刚发消息，24 小时内可以回普通文字，每月前 1,000 条免费）
// ---------------------------------------------------------------------------

const REPLY = {
  confirmed: {
    zh: "✅ 已确认订单 {order_no}。谢谢！请按时送货。",
    en: "✅ Order {order_no} confirmed. Thank you! Please deliver on time.",
    ms: "✅ Pesanan {order_no} telah disahkan. Terima kasih! Sila hantar mengikut jadual.",
  },
  out_of_stock: {
    zh: "已记录订单 {order_no} 缺货，我们会通知买家。谢谢！",
    en: "Noted: order {order_no} is out of stock. We will let the buyer know. Thank you!",
    ms: "Baik, pesanan {order_no} ditanda stok habis. Kami akan maklumkan kepada pembeli. Terima kasih!",
  },
  already_confirmed: {
    zh: "订单 {order_no} 之前已经确认了，不用再按。",
    en: "Order {order_no} was already confirmed. No need to tap again.",
    ms: "Pesanan {order_no} sudah disahkan sebelum ini. Tidak perlu tekan lagi.",
  },
  already_out_of_stock: {
    zh: "订单 {order_no} 之前已经标记缺货了。",
    en: "Order {order_no} was already marked as out of stock.",
    ms: "Pesanan {order_no} sudah ditanda stok habis sebelum ini.",
  },
  already_cancelled: {
    zh: "订单 {order_no} 已经取消了，不用送货。",
    en: "Order {order_no} has already been cancelled. No delivery needed.",
    ms: "Pesanan {order_no} sudah dibatalkan. Tidak perlu dihantar.",
  },
  already_other: {
    zh: "订单 {order_no} 现在是「{status}」，这次没有改动。",
    en: 'Order {order_no} is already "{status}". Nothing was changed.',
    ms: 'Pesanan {order_no} kini berstatus "{status}". Tiada perubahan dibuat.',
  },
  not_authorized: {
    zh: "这个号码不能处理这张订单。如果有问题，请联系客服。",
    en: "This number is not allowed to update this order. Please contact our support team if this is a mistake.",
    ms:
      "Nombor ini tidak dibenarkan mengemas kini pesanan ini. Sila hubungi khidmat pelanggan jika ini satu kesilapan.",
  },
  // 询价的两个按钮（order_no 那一格放询价单号）
  rfq_quote_requested: {
    zh: "好的。请直接回复 {order_no} 的报价：文字、照片、PDF 都可以（每样货的单价、运费、几天送到）。",
    en:
      "Great. Please reply here with your quote for {order_no}: text, a photo or a PDF all work (unit price per item, delivery fee, lead time).",
    ms:
      "Baik. Sila balas di sini dengan sebut harga anda untuk {order_no}: teks, gambar atau PDF (harga seunit setiap barang, caj penghantaran, tempoh hantar).",
  },
  rfq_auction_requested: {
    zh: "好的。{order_no} 是限时竞价，请在 App 里出价；需要帮忙请联系客服。",
    en: "Noted. {order_no} is a timed auction, so please bid in the app. Contact our support team if you need help.",
    ms:
      "Baik. {order_no} ialah lelongan bermasa, sila bida dalam aplikasi. Hubungi khidmat pelanggan jika perlukan bantuan.",
  },
  rfq_declined: {
    zh: "已记录：{order_no} 这次不报价。谢谢！",
    en: "Noted: you are not quoting for {order_no} this time. Thank you!",
    ms: "Baik, anda tidak menyebut harga untuk {order_no} kali ini. Terima kasih!",
  },
  rfq_already_quoted: {
    zh: "{order_no} 您已经报价了。要撤回请打开 App，或联系客服。",
    en: "You have already quoted for {order_no}. To withdraw it, open the app or contact our support team.",
    ms:
      "Anda sudah menyebut harga untuk {order_no}. Untuk menarik balik, buka aplikasi atau hubungi khidmat pelanggan.",
  },
  rfq_not_open: {
    zh: "{order_no} 已经截止了，这次没有改动。",
    en: "{order_no} has already closed. Nothing was changed.",
    ms: "{order_no} sudah ditutup. Tiada perubahan dibuat.",
  },
  rfq_not_found: {
    zh: "找不到这张询价单。请打开 App 查看，或联系客服。",
    en: "We could not find this request. Please check in the app or contact our support team.",
    ms: "Permintaan ini tidak dijumpai. Sila semak dalam aplikasi atau hubungi khidmat pelanggan.",
  },
  not_found: {
    zh: "找不到这张订单。请打开 App 查看，或联系客服。",
    en: "We could not find this order. Please check in the app or contact our support team.",
    ms: "Pesanan ini tidak dijumpai. Sila semak dalam aplikasi atau hubungi khidmat pelanggan.",
  },
} satisfies Record<string, Tri>;

/**
 * handle_whatsapp_button 的 result → 回给按按钮的人的一句话。
 * duplicate（Meta 重送）和看不懂的结果 → null（不回）。
 */
export function buttonReplyText(result: string, orderNo: string | null, locale: Locale): string | null {
  const vars = { order_no: orderNo ?? "", status: "" };
  let t: Tri | null = null;
  if (result === "confirmed") t = REPLY.confirmed;
  else if (result === "out_of_stock") t = REPLY.out_of_stock;
  else if (result === "already_confirmed") t = REPLY.already_confirmed;
  else if (result === "already_out_of_stock") t = REPLY.already_out_of_stock;
  else if (result === "already_cancelled") t = REPLY.already_cancelled;
  else if (result.startsWith("already_")) {
    t = REPLY.already_other;
    vars.status = statusLabel(result.slice("already_".length), locale);
  } else if (result in REPLY && result.startsWith("rfq_")) t = REPLY[result as keyof typeof REPLY];
  else if (result === "not_authorized") t = REPLY.not_authorized;
  else if (result === "order_not_found" || result === "invalid_payload") t = REPLY.not_found;
  if (!t) return null;
  return tpl(t[locale], vars).replace(/\s{2,}/g, " ");
}

// ---------------------------------------------------------------------------
// WhatsApp 下单（第六步）：收到消息后马上回的一句话（对方刚发消息来，在 24 小时客服窗口内，可以发普通文字）
// ---------------------------------------------------------------------------

const ORDER_REPLY = {
  received: {
    zh: "收到您的订单（{n} 样）。客服确认后会帮您下单，请稍等。",
    en: "We got your order ({n} item(s)). Our team will check it and place it for you shortly.",
    ms: "Pesanan anda diterima ({n} barang). Pasukan kami akan menyemak dan membuat pesanan untuk anda.",
  },
  received_unclear: {
    zh: "收到您的消息。客服会看一下，需要的话会联系您。",
    en: "We got your message. Our team will take a look and contact you if needed.",
    ms: "Mesej anda diterima. Pasukan kami akan menyemak dan menghubungi anda jika perlu.",
  },
  unsupported: {
    zh: "请用文字或语音告诉我们要订什么（例如：两箱 16oz 杯）。",
    en: "Please tell us what you need by text or voice message (for example: 2 cartons of 16oz cups).",
    ms: "Sila beritahu kami apa yang anda perlukan melalui teks atau mesej suara (contoh: 2 karton cawan 16oz).",
  },
} satisfies Record<string, Tri>;

/** 批发商用 WhatsApp 发报价来（第八步第 4 期）：马上回的一句话 */
const QUOTE_REPLY = {
  received: {
    zh: "收到您对 {rfq_no} 的报价，我们整理好会请您确认。",
    en: "We got your quote for {rfq_no}. We will tidy it up and ask you to confirm it.",
    ms: "Sebut harga anda untuk {rfq_no} diterima. Kami akan menyusunnya dan minta anda sahkan.",
  },
  unsupported: {
    zh: "要报 {rfq_no} 的价，请发文字、照片或 PDF（语音暂时不行）。",
    en: "To quote for {rfq_no}, please send text, a photo or a PDF (voice messages are not supported yet).",
    ms: "Untuk sebut harga {rfq_no}, sila hantar teks, gambar atau PDF (mesej suara belum disokong).",
  },
} satisfies Record<string, Tri>;

export type QuoteReplyKind = keyof typeof QUOTE_REPLY;

export function quoteReplyText(kind: QuoteReplyKind, locale: Locale, rfqNo: string | null): string {
  return QUOTE_REPLY[kind][locale].replace("{rfq_no}", rfqNo ?? "");
}

/** 不认识的号码：不知道他用什么语言，三种一起写 */
export const REGISTER_REPLY = [
  "您好！这个号码还没有注册。请先下载 App 注册店铺，或回复您的店名和地址，客服会帮您开户。",
  "Hello! This number is not registered yet. Please download our app to register your shop, or reply with your shop name and address and our team will set it up for you.",
  "Hai! Nombor ini belum didaftarkan. Sila muat turun aplikasi kami untuk mendaftar kedai anda, atau balas dengan nama dan alamat kedai anda dan pasukan kami akan membantu.",
].join("\n\n");

export type OrderReplyKind = keyof typeof ORDER_REPLY;

export function orderReplyText(kind: OrderReplyKind, locale: Locale, vars: { n?: number } = {}): string {
  return ORDER_REPLY[kind][locale].replace("{n}", String(vars.n ?? 0));
}
