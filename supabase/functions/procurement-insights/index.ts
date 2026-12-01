// procurement-insights：公司采购的 AI 说明（第八步第 2 期：审批说明；第 5 期加每月开支说明）。
// 审批页打开（或按「重新分析」）时叫：
//   supabase.functions.invoke('procurement-insights', body: {task: 'requisition', requisition_id, force?})（自动带用户 JWT）
// 定时任务 / 服务器可以用 apikey = secret key 叫。config.toml 里 verify_jwt = false；这里自己验。
//   1. get_requisition_ai_input（服务器身份；里面检查这个人看不看得到这张单、公司有没有 ai_insights 功能）
//   2. 同一份警告已经写过说明（hash 一样）→ 直接回快取；没有警告 → 不叫 AI
//   3. reserve_procurement_ai_run（用量：每家公司 10 分钟 10 次……，每张申请单 1 小时 3 次）
//   4. Claude 把数据库查出来的警告写成三语说明 → 整理（code 不在这张单的警告里就丢掉）→ save_requisition_ai_summary
//   AI 只写说明：这里没有任何改申请单状态的调用。
// 回应：200 {status: "ready", summary, cached} / {status: "none", summary: null}（没有警告）；
//       202 {status: "pending"}（等超过 25 秒：背景继续写，画面等一下再读 get_requisition）；
//       400 INVALID_REQUEST / UNSUPPORTED_TASK；401 UNAUTHORIZED；403 NOT_ALLOWED / PLAN_FEATURE_REQUIRED；
//       404 REQUISITION_NOT_FOUND；422 AI_REFUSED / AI_TRUNCATED / AI_INVALID_OUTPUT；
//       429 TOO_MANY_AI_RUNS（retry_after 秒）；
//       503 AI_NOT_CONFIGURED / AI_BUSY / AI_UNAVAILABLE / AI_TIMEOUT / AI_AUTH_FAILED / QUOTA_UNAVAILABLE（等一下再试）；
//       500 CONFIG_MISSING / DB_ERROR / INTERNAL_ERROR

import type { SupabaseClient } from "@supabase/supabase-js";
import { classifyClaudeError } from "../_shared/claude.ts";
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
import { type ApproverBrief, type BriefInput, writeApproverBrief } from "../_shared/procure_ai.ts";
import { adminClient, authUnavailable, DbError, rpc, userClient } from "../_shared/supabase.ts";

/** Claude 最多等多久（整个请求平台最多 150 秒） */
export const AI_TIMEOUT_MS = 110_000;
/** 同步等多久；超过就回 202，背景继续（PROCURE_INSIGHTS_SYNC_MS 可以改，测试用） */
export const SYNC_WAIT_MS = 25_000;

const RETRY_LATER = new Set(["AI_BUSY", "AI_UNAVAILABLE", "AI_TIMEOUT", "AI_AUTH_FAILED", "AI_FAILED", "DB_ERROR"]);

const withCors = (res: Response): Response => {
  for (const [k, v] of Object.entries(CORS_HEADERS)) res.headers.set(k, v);
  return res;
};

interface AiInput {
  result?: string;
  hash?: string;
  flag_count?: number;
  cached?: Record<string, unknown> | null;
  input?: BriefInput;
}

export interface StoredSummary extends ApproverBrief {
  model: string;
  generated_at: string;
}

type Done = { status: number; body: Record<string, unknown> };

/** 叫 Claude、整理、存。不丢错：出错回传 {status, body: {error}} */
async function writeAndSave(admin: SupabaseClient, apiKey: string, requisitionId: string, ctx: AiInput): Promise<Done> {
  let code: string | null = null;
  try {
    const out = await writeApproverBrief(ctx.input ?? {}, { apiKey, timeoutMs: AI_TIMEOUT_MS });
    if (!out.ok) {
      code = out.reason === "refusal"
        ? "AI_REFUSED"
        : out.reason === "max_tokens"
        ? "AI_TRUNCATED"
        : "AI_INVALID_OUTPUT";
      log("warn", "procure_brief_rejected", { requisition_id: requisitionId, code, meta: out.meta });
    } else {
      const summary: StoredSummary = { ...out.data, model: out.meta.model, generated_at: new Date().toISOString() };
      const saved = await rpc<boolean>(admin, "save_requisition_ai_summary", {
        p_requisition_id: requisitionId,
        p_hash: ctx.hash,
        p_summary: summary,
      });
      log("info", "procure_brief_done", {
        requisition_id: requisitionId,
        saved,
        points: summary.points.length,
        usage: out.meta.usage,
      });
      // saved = false：中间重新送出过（警告重算了），这份说明已经旧了；画面会再叫一次
      return { status: 200, body: { status: "ready", summary, cached: false, stale: !saved } };
    }
  } catch (e) {
    code = e instanceof DbError ? "DB_ERROR" : (classifyClaudeError(e) ?? "INTERNAL_ERROR");
    log("warn", "procure_brief_failed", { requisition_id: requisitionId, code, error: errorMessage(e) });
  }
  return { status: code === "INTERNAL_ERROR" ? 500 : RETRY_LATER.has(code!) ? 503 : 422, body: { error: code } };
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
    log("error", "procure_insights_not_configured", { error: errorMessage(e) });
    return withCors(json({ error: "CONFIG_MISSING" }, 500));
  }

  try {
    // 身份：apikey = secret key（定时任务 / 服务器），不然就要用户 JWT
    let userId: string | null = null;
    if (!matchesAny(req.headers.get("apikey"), serviceKeys())) {
      const jwt = bearerToken(req);
      if (!jwt) return withCors(json({ error: "UNAUTHORIZED" }, 401));
      let uc: SupabaseClient;
      try {
        uc = userClient(jwt, env);
      } catch {
        return withCors(json({ error: "CONFIG_MISSING" }, 500));
      }
      const { data: auth, error: authError } = await uc.auth.getUser(jwt);
      if (authError && authUnavailable(authError)) {
        return withCors(json({ error: "QUOTA_UNAVAILABLE", cause: "AUTH" }, 503));
      }
      if (authError || !auth?.user) return withCors(json({ error: "UNAUTHORIZED" }, 401));
      userId = auth.user.id;
    }

    const body = await req.json().catch(() => null) as
      | { task?: unknown; requisition_id?: unknown; force?: unknown }
      | null;
    if (!body || typeof body !== "object") return withCors(json({ error: "INVALID_REQUEST" }, 400));
    if (body.task !== "requisition") return withCors(json({ error: "UNSUPPORTED_TASK" }, 400));
    const requisitionId = typeof body.requisition_id === "string" ? body.requisition_id.trim().toLowerCase() : "";
    if (!UUID_RE.test(requisitionId)) return withCors(json({ error: "INVALID_REQUEST" }, 400));
    const force = body.force === true;

    let ctx: AiInput;
    try {
      ctx = await rpc<AiInput>(admin, "get_requisition_ai_input", {
        p_requisition_id: requisitionId,
        p_user_id: userId,
      }) ?? {};
    } catch (e) {
      log("error", "procure_insights_input_failed", { error: errorMessage(e) });
      return withCors(json({ error: "DB_ERROR" }, 500));
    }
    switch (ctx.result) {
      case "ok":
        break;
      case "not_found":
        return withCors(json({ error: "REQUISITION_NOT_FOUND" }, 404));
      case "not_allowed":
        return withCors(json({ error: "NOT_ALLOWED" }, 403));
      case "no_feature":
        return withCors(json({ error: "PLAN_FEATURE_REQUIRED", feature: "ai_insights" }, 403));
      default:
        return withCors(json({ error: "DB_ERROR" }, 500));
    }
    // 没有警告：不用 AI
    if (!ctx.flag_count) return withCors(json({ status: "none", summary: null }, 200));
    if (ctx.cached && !force) return withCors(json({ status: "ready", summary: ctx.cached, cached: true }, 200));

    const apiKey = anthropicApiKey();
    if (!apiKey) return withCors(json({ error: "AI_NOT_CONFIGURED" }, 503));

    let r: Record<string, unknown>;
    try {
      r = await rpc<Record<string, unknown>>(admin, "reserve_procurement_ai_run", {
        p_kind: "requisition_brief",
        p_ref_id: requisitionId,
        p_user_id: userId,
        p_run_id: crypto.randomUUID(),
      }) ?? {};
    } catch (e) {
      log("error", "procure_insights_reserve_failed", { error: errorMessage(e) });
      return withCors(json({ error: "QUOTA_UNAVAILABLE" }, 503));
    }
    switch (r.result) {
      case "ok":
        break;
      case "not_found":
        return withCors(json({ error: "REQUISITION_NOT_FOUND" }, 404));
      case "not_member":
        return withCors(json({ error: "NOT_ALLOWED" }, 403));
      case "quota": {
        const n = Number(r.retry_after_sec);
        const sec = Number.isFinite(n) && n >= 1 ? Math.ceil(n) : 60;
        return withCors(json({ error: "TOO_MANY_AI_RUNS", retry_after: sec }, 429, { "Retry-After": String(sec) }));
      }
      default:
        return withCors(json({ error: "QUOTA_UNAVAILABLE" }, 503));
    }

    // 同步等一下；太久就先回 202，背景写完存进数据库（画面再读 get_requisition）
    const work = writeAndSave(admin, apiKey, requisitionId, ctx);
    const waitMs = intEnv("PROCURE_INSIGHTS_SYNC_MS", SYNC_WAIT_MS, 1, 120_000);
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
    log("error", "procure_insights_error", { error: errorMessage(e) });
    return withCors(json({ error: "INTERNAL_ERROR" }, 500));
  }
}

export default { fetch: handler };
