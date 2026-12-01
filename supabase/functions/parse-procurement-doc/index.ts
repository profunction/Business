// parse-procurement-doc：AI 读发票、送货单的照片 / PDF（第八步第 3 期）和报价单（第 4 期：照片 / PDF / Excel / CSV，
// 批发商自己上传、公司代传、客服改派 WhatsApp 报价之后再读一次）。WhatsApp 直接发来的报价由 whatsapp-webhook 在背景跑同一段
// （_shared/procure_doc.ts）。
// App / 网页先把档案传到 Storage（bucket procurement-docs）、叫 create_procurement_document 登记，再叫这里：
//   supabase.functions.invoke('parse-procurement-doc', body: {document_id})（自动带用户 JWT）
// 服务器可以用 apikey = secret key 叫。config.toml 里 verify_jwt = false；这里自己验。
//   1. 用用户身份（RLS）读文件记录：看不到 → 404
//   2. reserve_procurement_ai_run（服务器身份）：是不是上传那一方的人、还在 processing、没人在跑、用量 → 占位
//   3. 从 Storage 拿档案，看魔术字节（只收 jpeg / png / webp / gif / pdf，10 MB 以内；报价单多收 xlsx / xls / csv；
//      WhatsApp 来的报价没有档案：文字直接用，照片 / 文件从 Graph 下载）
//   4. get_procurement_doc_context（采购单的行 P1、P2…）→ Claude → 整理（对不到的行、不是正整数的数字 → null）
//   5. apply_procurement_doc：发票 → 发票草稿（要人看过送出才对账）；送货单 → 收货画面的预填（不建收货单）；
//      报价单 → 报价草稿（批发商 / 客服 / 公司看过按送出才算数）
//   AI 只出草稿：这里没有任何收货、送出发票、批准的调用。失败 → fail_procurement_doc（文件标 failed）。
// 回应：200 {status: "review", document}；202 {status: "pending"}（等超过 40 秒：背景继续，画面用 get_procurement_document 再查）；
//       400 INVALID_REQUEST；401 UNAUTHORIZED；403 NOT_ALLOWED；404 DOCUMENT_NOT_FOUND；
//       409 NOT_PROCESSING / ALREADY_RUNNING；413 FILE_TOO_LARGE；415 UNSUPPORTED_FILE；
//       422 AI_REFUSED / AI_TRUNCATED / AI_INVALID_OUTPUT / AI_REQUEST_REJECTED / FILE_MISSING；
//       429 TOO_MANY_AI_RUNS（retry_after 秒）；
//       503 AI_NOT_CONFIGURED / AI_BUSY / AI_UNAVAILABLE / AI_TIMEOUT / AI_AUTH_FAILED / QUOTA_UNAVAILABLE（等一下再试）；
//       500 CONFIG_MISSING / DB_ERROR / INTERNAL_ERROR

import type { SupabaseClient } from "@supabase/supabase-js";
import { anthropicApiKey, intEnv, serviceKeys, type SupabaseEnv, supabaseEnv } from "../_shared/env.ts";
import {
  bearerToken,
  CORS_HEADERS,
  errorMessage,
  json,
  log,
  matchesAny,
  runInBackground,
  UUID_RE,
} from "../_shared/http.ts";
import { DOC_KINDS, type DocKind } from "../_shared/procure_ai.ts";
import { runProcurementDoc } from "../_shared/procure_doc.ts";
import { adminClient, authUnavailable, rpc, userClient } from "../_shared/supabase.ts";

export {
  AI_TIMEOUT_MS,
  BUCKET,
  JobError,
  MAX_FILE_BYTES,
  runProcurementDoc,
  storagePath,
  toDocFile,
} from "../_shared/procure_doc.ts";

/** 同步等多久；超过就回 202，背景继续（PROCURE_DOC_SYNC_MS 可以改，测试用） */
export const SYNC_WAIT_MS = 40_000;

const withCors = (res: Response): Response => {
  for (const [k, v] of Object.entries(CORS_HEADERS)) res.headers.set(k, v);
  return res;
};

interface Reserved {
  result?: string;
  status?: string;
  retry_after_sec?: number;
  kind?: string;
  file_path?: string;
}

export async function handler(req: Request): Promise<Response> {
  if (req.method === "OPTIONS") return withCors(new Response(null, { status: 204 }));
  if (req.method !== "POST") return withCors(json({ error: "METHOD_NOT_ALLOWED" }, 405));

  let env: SupabaseEnv;
  let admin: SupabaseClient;
  try {
    env = supabaseEnv();
    admin = adminClient(env);
  } catch (e) {
    log("error", "procure_doc_not_configured", { error: errorMessage(e) });
    return withCors(json({ error: "CONFIG_MISSING" }, 500));
  }

  try {
    // 身份：apikey = secret key（服务器），不然就要用户 JWT
    let userId: string | null = null;
    let reader: SupabaseClient = admin;
    if (!matchesAny(req.headers.get("apikey"), serviceKeys())) {
      const jwt = bearerToken(req);
      if (!jwt) return withCors(json({ error: "UNAUTHORIZED" }, 401));
      try {
        reader = userClient(jwt, env);
      } catch {
        return withCors(json({ error: "CONFIG_MISSING" }, 500));
      }
      const { data: auth, error: authError } = await reader.auth.getUser(jwt);
      if (authError && authUnavailable(authError)) {
        return withCors(json({ error: "QUOTA_UNAVAILABLE", cause: "AUTH" }, 503));
      }
      if (authError || !auth?.user) return withCors(json({ error: "UNAUTHORIZED" }, 401));
      userId = auth.user.id;
    }

    const body = await req.json().catch(() => null) as { document_id?: unknown } | null;
    if (!body || typeof body !== "object") return withCors(json({ error: "INVALID_REQUEST" }, 400));
    const documentId = typeof body.document_id === "string" ? body.document_id.trim().toLowerCase() : "";
    if (!UUID_RE.test(documentId)) return withCors(json({ error: "INVALID_REQUEST" }, 400));

    // 用用户身份读（RLS）：不是上传那一方的人看不到
    const { data: doc, error: docError } = await reader.from("procurement_documents")
      .select("id, kind, status").eq("id", documentId).maybeSingle();
    if (docError) {
      log("error", "procure_doc_read_failed", { error: docError.message });
      return withCors(json({ error: "DB_ERROR" }, 500));
    }
    if (!doc) return withCors(json({ error: "DOCUMENT_NOT_FOUND" }, 404));
    const kind = String((doc as { kind?: unknown }).kind) as DocKind;
    if (!(DOC_KINDS as readonly string[]).includes(kind)) {
      return withCors(json({ error: "UNSUPPORTED_FILE", kind }, 415));
    }

    // 没设 AI 钥匙：什么都不动（文件还是 processing；画面照样可以手动填）
    const apiKey = anthropicApiKey();
    if (!apiKey) return withCors(json({ error: "AI_NOT_CONFIGURED" }, 503));

    const runId = crypto.randomUUID();
    let r: Reserved;
    try {
      r = await rpc<Reserved>(admin, "reserve_procurement_ai_run", {
        p_kind: kind,
        p_ref_id: documentId,
        p_user_id: userId,
        p_run_id: runId,
      }) ?? {};
    } catch (e) {
      log("error", "procure_doc_reserve_failed", { error: errorMessage(e) });
      return withCors(json({ error: "QUOTA_UNAVAILABLE" }, 503));
    }
    switch (r.result) {
      case "ok":
        break;
      case "not_found":
        return withCors(json({ error: "DOCUMENT_NOT_FOUND" }, 404));
      case "not_member":
        return withCors(json({ error: "NOT_ALLOWED" }, 403));
      case "not_processing":
        return withCors(json({ error: "NOT_PROCESSING", status: r.status ?? null }, 409));
      case "already_running":
        return withCors(json({ error: "ALREADY_RUNNING" }, 409));
      case "quota": {
        const n = Number(r.retry_after_sec);
        const sec = Number.isFinite(n) && n >= 1 ? Math.ceil(n) : 60;
        return withCors(json({ error: "TOO_MANY_AI_RUNS", retry_after: sec }, 429, { "Retry-After": String(sec) }));
      }
      default:
        return withCors(json({ error: "QUOTA_UNAVAILABLE" }, 503));
    }

    // 同步等一下；太久就先回 202，背景做完写进数据库（画面再读 get_procurement_document）
    const work = runProcurementDoc(admin, apiKey, documentId, kind, runId, r.file_path ?? "");
    const waitMs = intEnv("PROCURE_DOC_SYNC_MS", SYNC_WAIT_MS, 1, 140_000);
    let timer: ReturnType<typeof setTimeout> | undefined;
    const late = new Promise<null>((resolve) => (timer = setTimeout(() => resolve(null), waitMs)));
    const done = await Promise.race([work, late]);
    clearTimeout(timer);
    if (done) return withCors(json(done.body, done.status));
    if (!runInBackground(work)) {
      // 没有 EdgeRuntime（本机 / 测试）：等它做完
      const d = await work;
      return withCors(json(d.body, d.status));
    }
    return withCors(json({ status: "pending" }, 202));
  } catch (e) {
    log("error", "procure_doc_error", { error: errorMessage(e) });
    return withCors(json({ error: "INTERNAL_ERROR" }, 500));
  }
}

export default { fetch: handler };
