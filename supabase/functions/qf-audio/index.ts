// POST { "surah": 114 } -> Ayah and word audio URLs for the Surah.
// Signed-in users only (Supabase checks the caller's JWT before this runs).
// Secrets: QF_CLIENT_ID, QF_CLIENT_SECRET; optional QF_ENV, QF_SCOPE,
// QF_RECITATION_ID (an Ayah-by-Ayah recitation id).
import { QfClient, QfEnv, QfError, SurahAudio, surahAudio } from "../_shared/qf.ts";

const recitationId = Number(Deno.env.get("QF_RECITATION_ID") ?? "7");
let client: QfClient | undefined;
const cache = new Map<number, { at: number; data: SurahAudio }>();
const CACHE_MS = 6 * 60 * 60 * 1000;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  let surah: number;
  try {
    surah = Number((await req.json()).surah);
  } catch {
    return json({ error: "bad_request" }, 400);
  }
  if (!Number.isInteger(surah) || surah < 1 || surah > 114) {
    return json({ error: "bad_surah" }, 400);
  }
  const hit = cache.get(surah);
  if (hit && Date.now() - hit.at < CACHE_MS) return json(hit.data);
  try {
    client ??= new QfClient({
      clientId: Deno.env.get("QF_CLIENT_ID") ?? "",
      clientSecret: Deno.env.get("QF_CLIENT_SECRET") ?? "",
      env: (Deno.env.get("QF_ENV") as QfEnv | undefined) ?? "production",
      scope: Deno.env.get("QF_SCOPE") ?? undefined,
    });
    const data = await surahAudio(client, surah, recitationId);
    cache.set(surah, { at: Date.now(), data });
    return json(data);
  } catch (e) {
    const status = e instanceof QfError ? e.status : undefined;
    console.error("qf-audio", e instanceof Error ? e.message : e);
    return json({ error: "audio_unavailable", upstream_status: status ?? null }, 502);
  }
});
