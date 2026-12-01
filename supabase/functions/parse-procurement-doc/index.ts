// parse-procurement-doc：AI 读发票和送货单的照片 / PDF（第八步第 3 期；第 4 期加报价单）。
// App / 网页先把档案传到 Storage（bucket procurement-docs）、叫 create_procurement_document 登记，再叫这里：
//   supabase.functions.invoke('parse-procurement-doc', body: {document_id})（自动带用户 JWT）
// 服务器可以用 apikey = secret key 叫。config.toml 里 verify_jwt = false；这里自己验。
//   1. 用用户身份（RLS）读文件记录：看不到 → 404
//   2. reserve_procurement_ai_run（服务器身份）：是不是上传那一方的人、还在 processing、没人在跑、用量 → 占位
//   3. 从 Storage 拿档案，看魔术字节（只收 jpeg / png / webp / gif / pdf，10 MB 以内）
//   4. get_procurement_doc_context（采购单的行 P1、P2…）→ Claude → 整理（对不到的行、不是正整数的数字 → null）
//   5. apply_procurement_doc：发票 → 发票草稿（要人看过送出才对账）；送货单 → 收货画面的预填（不建收货单）
//   AI 只出草稿：这里没有任何收货、送出发票、批准的调用。失败 → fail_procurement_doc（文件标 failed）。
// 回应：200 {status: "review", document}；202 {status: "pending"}（等超过 40 秒：背景继续，画面用 get_procurement_document 再查）；
//       400 INVALID_REQUEST；401 UNAUTHORIZED；403 NOT_ALLOWED；404 DOCUMENT_NOT_FOUND；
//       409 NOT_PROCESSING / ALREADY_RUNNING；413 FILE_TOO_LARGE；415 UNSUPPORTED_FILE；
//       422 AI_REFUSED / AI_TRUNCATED / AI_INVALID_OUTPUT / AI_REQUEST_REJECTED / FILE_MISSING；
//       429 TOO_MANY_AI_RUNS（retry_after 秒）；
//       503 AI_NOT_CONFIGURED / AI_BUSY / AI_UNAVAILABLE / AI_TIMEOUT / AI_AUTH_FAILED / QUOTA_UNAVAILABLE（等一下再试）；
//       500 CONFIG_MISSING / DB_ERROR / INTERNAL_ERROR

import { encodeBase64 } from "@std/encoding/base64";
import type { SupabaseClient } from "@supabase/supabase-js";
import { classifyClaudeError } from "../_shared/claude.ts";
import { anthropicApiKey, intEnv, serviceKeys, type SupabaseEnv, supabaseEnv } from "../_shared/env.ts";
import { IMAGE_MEDIA_TYPES, isImage, sniffFileType } from "../_shared/filetype.ts";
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
import { DOC_KINDS, type DocContext, type DocFile, type DocKind, readProcurementDoc } from "../_shared/procure_ai.ts";
import { adminClient, authUnavailable, DbError, rpc, userClient } from "../_shared/supabase.ts";

export const BUCKET = "procurement-docs";
/** 档案最大 10 MB（跟 bucket 的上限一样） */
export const MAX_FILE_BYTES = 10 * 1024 * 1024;
/** Claude 最多等多久（整个请求平台最多 150 秒） */
export const AI_TIMEOUT_MS = 120_000;
/** 同步等多久；超过就回 202，背景继续（PROCURE_DOC_SYNC_MS 可以改，测试用） */
export const SYNC_WAIT_MS = 40_000;

const RETRY_LATER = new Set(["AI_BUSY", "AI_UNAVAILABLE", "AI_TIMEOUT", "AI_AUTH_FAILED", "AI_FAILED", "DB_ERROR"]);
const STATUS: Record<string, number> = { FILE_TOO_LARGE: 413, UNSUPPORTED_FILE: 415, INTERNAL_ERROR: 500 };

const withCors = (res: Response): Response => {
  for (const [k, v] of Object.entries(CORS_HEADERS)) res.headers.set(k, v);
  return res;
};

/** 只接受自己那一方的资料夹：company/<uuid>/<kind>/… 或 wholesaler/<uuid>/<kind>/…（不能有 ..） */
export function storagePath(filePath: string): string {
  const p = filePath.replace(/^\/+/, "").replace(/^procurement-docs\//, "");
  if (
    p.includes("..") || p.includes("\\") ||
    !/^(company|wholesaler)\/[0-9a-f-]{36}\/(invoice|delivery_order|quote)\/[^/]+$/i.test(p)
  ) {
    throw new JobError("FILE_MISSING");
  }
  return p;
}

export class JobError extends Error {
  constructor(public readonly code: string) {
    super(code);
    this.name = "JobError";
  }
}

interface Reserved {
  result?: string;
  status?: string;
  retry_after_sec?: number;
  kind?: string;
  file_path?: string;
}

type Done = { status: number; body: Record<string, unknown> };

async function download(admin: SupabaseClient, path: string): Promise<Uint8Array> {
  const { data, error } = await admin.storage.from(BUCKET).download(path);
  if (error || !data) throw new JobError("FILE_MISSING");
  if (data.size > MAX_FILE_BYTES) throw new JobError("FILE_TOO_LARGE");
  return new Uint8Array(await data.arrayBuffer());
}

/** 档案 → 给 Claude 的 block。看魔术字节，不信档名 */
export function toDocFile(bytes: Uint8Array): DocFile {
  if (bytes.length === 0) throw new JobError("FILE_MISSING");
  if (bytes.length > MAX_FILE_BYTES) throw new JobError("FILE_TOO_LARGE");
  const kind = sniffFileType(bytes);
  if (isImage(kind)) return { kind: "image", mediaType: IMAGE_MEDIA_TYPES[kind], base64: encodeBase64(bytes) };
  if (kind === "pdf") return { kind: "pdf", base64: encodeBase64(bytes) };
  throw new JobError("UNSUPPORTED_FILE");
}

/** 拿档案、叫 Claude、写回草稿。不丢错：出错把文件标 failed，回传 {status, body: {error}} */
async function readAndApply(
  admin: SupabaseClient,
  apiKey: string,
  documentId: string,
  kind: DocKind,
  runId: string,
  filePath: string,
): Promise<Done> {
  let code: string;
  try {
    const file = toDocFile(await download(admin, storagePath(filePath)));
    const ctx = await rpc<DocContext & { result?: string }>(admin, "get_procurement_doc_context", {
      p_doc_id: documentId,
    }) ?? {};
    if (ctx.result !== "ok") throw new JobError("FILE_MISSING");
    const out = await readProcurementDoc(kind, file, ctx, { apiKey, timeoutMs: AI_TIMEOUT_MS });
    if (out.ok) {
      const applied = await rpc<{ result?: string; document?: Record<string, unknown> }>(
        admin,
        "apply_procurement_doc",
        { p_run_id: runId, p_result: out.data, p_ai_meta: out.meta },
      ) ?? {};
      log("info", "procure_doc_done", {
        document_id: documentId,
        kind,
        result: applied.result,
        lines: out.data.lines.length,
        usage: out.meta.usage,
      });
      // stale：中间被别的执行接手 / 标失败了，这一次的结果不用
      return {
        status: 200,
        body: { status: applied.result === "ok" ? "review" : "stale", document: applied.document },
      };
    }
    code = out.reason === "refusal" ? "AI_REFUSED" : out.reason === "max_tokens" ? "AI_TRUNCATED" : "AI_INVALID_OUTPUT";
    log("warn", "procure_doc_rejected", { document_id: documentId, code, meta: out.meta });
  } catch (e) {
    code = e instanceof JobError
      ? e.code
      : e instanceof DbError
      ? "DB_ERROR"
      : (classifyClaudeError(e) ?? "INTERNAL_ERROR");
    log("warn", "procure_doc_failed", { document_id: documentId, code, error: errorMessage(e) });
  }
  try {
    await rpc<boolean>(admin, "fail_procurement_doc", { p_run_id: runId, p_error_code: code });
  } catch (e) {
    log("error", "procure_doc_fail_mark_failed", { document_id: documentId, error: errorMessage(e) });
  }
  return { status: STATUS[code] ?? (RETRY_LATER.has(code) ? 503 : 422), body: { error: code } };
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
    const work = readAndApply(admin, apiKey, documentId, kind, runId, r.file_path ?? "");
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
