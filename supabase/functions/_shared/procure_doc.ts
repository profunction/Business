// 读采购文件（发票、送货单、报价单）共用的那一段：拿档案 → 叫 Claude → 写回草稿。
// parse-procurement-doc（App / 网页 / 客服叫）和 whatsapp-webhook（批发商用 WhatsApp 发来的报价，背景跑）都用这里。
// AI 只出草稿：这里没有任何收货、送出发票、送出报价、批准的调用。失败 → fail_procurement_doc（文件标 failed）。

import { encodeBase64 } from "@std/encoding/base64";
import type { SupabaseClient } from "@supabase/supabase-js";
import { classifyClaudeError } from "./claude.ts";
import { whatsappConfig } from "./env.ts";
import { IMAGE_MEDIA_TYPES, isImage, isSpreadsheet, sniffFileType } from "./filetype.ts";
import { errorMessage, log } from "./http.ts";
import { type DocContext, type DocFile, type DocKind, QUOTE_TEXT_MAX, readProcurementDoc } from "./procure_ai.ts";
import { readWorkbook, renderLine, SpreadsheetError, workbookLines } from "./spreadsheet.ts";
import { DbError, rpc } from "./supabase.ts";
import { downloadMedia } from "./whatsapp.ts";
import { ZipGuardError } from "./zipguard.ts";

export const BUCKET = "procurement-docs";
/** 档案最大 10 MB（跟 bucket 的上限一样） */
export const MAX_FILE_BYTES = 10 * 1024 * 1024;
/** Claude 最多等多久（整个请求平台最多 150 秒） */
export const AI_TIMEOUT_MS = 120_000;
const RETRY_LATER = new Set([
  "AI_BUSY",
  "AI_UNAVAILABLE",
  "AI_TIMEOUT",
  "AI_AUTH_FAILED",
  "AI_FAILED",
  "DB_ERROR",
  "AI_NOT_CONFIGURED",
  "WHATSAPP_NOT_CONFIGURED",
]);
const STATUS: Record<string, number> = { FILE_TOO_LARGE: 413, UNSUPPORTED_FILE: 415, INTERNAL_ERROR: 500 };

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

export type Done = { status: number; body: Record<string, unknown> };

async function download(admin: SupabaseClient, path: string): Promise<Uint8Array> {
  const { data, error } = await admin.storage.from(BUCKET).download(path);
  if (error || !data) throw new JobError("FILE_MISSING");
  if (data.size > MAX_FILE_BYTES) throw new JobError("FILE_TOO_LARGE");
  return new Uint8Array(await data.arrayBuffer());
}

/**
 * 档案 → 给 Claude 的 block。看魔术字节，不信档名。
 * 报价单（sheets = true）多收 Excel / CSV：先过 zip 检查，再转成一行一行的文字
 */
export function toDocFile(bytes: Uint8Array, sheets = false): DocFile {
  if (bytes.length === 0) throw new JobError("FILE_MISSING");
  if (bytes.length > MAX_FILE_BYTES) throw new JobError("FILE_TOO_LARGE");
  const kind = sniffFileType(bytes);
  if (isImage(kind)) return { kind: "image", mediaType: IMAGE_MEDIA_TYPES[kind], base64: encodeBase64(bytes) };
  if (kind === "pdf") return { kind: "pdf", base64: encodeBase64(bytes) };
  if (sheets && isSpreadsheet(kind)) {
    const text = workbookLines(readWorkbook(bytes, kind)).map(renderLine).join("\n");
    return { kind: "text", text: text.slice(0, QUOTE_TEXT_MAX) };
  }
  throw new JobError("UNSUPPORTED_FILE");
}

/** 报价单的来源：WhatsApp 的文字 / 媒体（从 Graph 下载），或 Storage 里的档案 */
async function quoteFile(admin: SupabaseClient, ctx: DocContext, filePath: string): Promise<DocFile> {
  const m = ctx.message;
  if (!m) return toDocFile(await download(admin, storagePath(filePath)), true);
  if (m.type === "text") {
    const text = (m.body ?? "").trim();
    if (!text) throw new JobError("FILE_MISSING");
    return { kind: "text", text: text.slice(0, QUOTE_TEXT_MAX) };
  }
  const cfg = whatsappConfig();
  if (!cfg) throw new JobError("WHATSAPP_NOT_CONFIGURED");
  if (!m.media_id) throw new JobError("FILE_MISSING");
  const media = await downloadMedia(cfg, m.media_id, MAX_FILE_BYTES);
  if (!media.ok) throw new JobError(media.code === "MEDIA_TOO_LARGE" ? "FILE_TOO_LARGE" : "FILE_MISSING");
  return toDocFile(media.bytes, true);
}

/**
 * 拿档案、叫 Claude、写回草稿。不丢错：出错把文件标 failed，回传 {status, body: {error}}。
 * apiKey 空的（没设 ANTHROPIC_API_KEY，只有 WhatsApp 那条路会这样进来）→ 文件标 failed（AI_NOT_CONFIGURED），客服手动处理
 */
export async function runProcurementDoc(
  admin: SupabaseClient,
  apiKey: string | null,
  documentId: string,
  kind: DocKind,
  runId: string,
  filePath: string,
): Promise<Done> {
  let code: string;
  try {
    if (!apiKey) throw new JobError("AI_NOT_CONFIGURED");
    // 发票 / 送货单：先拿档案再拿采购单的行；报价单：先拿询价的行（WhatsApp 来的，消息也在里面）
    let file = kind === "quote" ? null : toDocFile(await download(admin, storagePath(filePath)));
    const ctx = await rpc<DocContext & { result?: string }>(admin, "get_procurement_doc_context", {
      p_doc_id: documentId,
    }) ?? {};
    if (ctx.result !== "ok") throw new JobError("FILE_MISSING");
    file ??= await quoteFile(admin, ctx, filePath);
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
      : e instanceof SpreadsheetError || e instanceof ZipGuardError
      ? e.code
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
