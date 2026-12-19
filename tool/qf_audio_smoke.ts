// Live check that every An-Naas Ayah (and each of its words) has playable
// Quran Foundation audio. Needs QF_CLIENT_ID and QF_CLIENT_SECRET in the
// environment; optional QF_ENV, QF_SCOPE, QF_RECITATION_ID.
//   deno run --allow-net --allow-env tool/qf_audio_smoke.ts [surah] [expected word counts]
import { QfClient, QfConfig, QfEnv, QfError, surahAudio } from "../supabase/functions/_shared/qf.ts";

const surah = Number(Deno.args[0] ?? "114");
// Word counts per Ayah in Fahm's imported An-Naas text (Tanzil Simple 1.1).
const expected = (Deno.args[1] ?? "4,2,2,4,5,3").split(",").map(Number);
const base: QfConfig = {
  clientId: Deno.env.get("QF_CLIENT_ID") ?? "",
  clientSecret: Deno.env.get("QF_CLIENT_SECRET") ?? "",
  env: (Deno.env.get("QF_ENV") as QfEnv | undefined) ?? "production",
  scope: Deno.env.get("QF_SCOPE") || undefined,
};
const client = new QfClient(base);
const recitation = Number(Deno.env.get("QF_RECITATION_ID") ?? "7");

async function playable(url: string): Promise<string | null> {
  // A ranged GET reads the first bytes only: enough to prove it streams.
  const res = await fetch(url, { headers: { Range: "bytes=0-1023" } });
  const type = res.headers.get("content-type") ?? "";
  const bytes = (await res.arrayBuffer()).byteLength;
  if (![200, 206].includes(res.status)) return `HTTP ${res.status}`;
  if (!/audio|octet-stream/.test(type)) return `content-type ${type}`;
  if (bytes < 256) return `only ${bytes} bytes`;
  return null;
}

async function diagnose(e: unknown): Promise<never> {
  console.log(`FAIL authentication: ${e instanceof Error ? e.message : e}`);
  const env = (Deno.env.get("QF_ENV") as QfEnv | undefined) ?? "production";
  const other: QfEnv = env === "production" ? "prelive" : "production";
  // Shape only, never the values: GitHub masks secrets, but not their form.
  const id = base.clientId, sec = base.clientSecret;
  const shape = (v: string) =>
    `${v.trim().length} chars` +
    (v !== v.trim() ? ", leading/trailing whitespace" : "") +
    (/^["']|["']$/.test(v.trim()) ? ", wrapped in quotes" : "") +
    (/\s/.test(v.trim()) ? ", contains spaces" : "");
  console.log(`     client id: ${shape(id)}${/^[0-9a-f-]{36}$/i.test(id.trim()) ? ", UUID format" : ""}`);
  console.log(`     client secret: ${shape(sec)}`);
  // Short one-way fingerprints show whether stored values changed between
  // runs without revealing them.
  const fp = async (v: string) =>
    Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(v.trim()))))
      .slice(0, 3).map((b) => b.toString(16).padStart(2, "0")).join("");
  console.log(`     fingerprints: id ${await fp(id)}, secret ${await fp(sec)}`);
  // Raw Basic auth without RFC 6749 form-encoding, as some servers expect.
  const oauth = env === "production" ? "https://oauth2.quran.foundation" : "https://prelive-oauth2.quran.foundation";
  for (const [label, a, b] of [["unencoded Basic", id, sec], ["ID and secret swapped", sec, id]] as const) {
    const r = await fetch(`${oauth}/oauth2/token`, {
      method: "POST",
      headers: {
        Authorization: `Basic ${btoa(`${a.trim()}:${b.trim()}`)}`,
        "Content-Type": "application/x-www-form-urlencoded",
      },
      body: "grant_type=client_credentials&scope=content.quran.read",
    });
    let code = "";
    try { code = String((await r.json()).error ?? ""); } catch { /* */ }
    console.log(r.ok ? `HINT a token IS issued with ${label}` : `     ${label}: ${r.status} ${/^[a-z_]{1,40}$/.test(code) ? code : ""}`);
  }
  const tries: [string, QfConfig][] = [
    [`${other} hosts`, { ...base, env: other }],
    ["scope=content", { ...base, scope: "content" }],
    ["scope=content.quran.read", { ...base, scope: "content.quran.read" }],
  ];
  for (const [label, cfg] of tries) {
    try {
      await new QfClient(cfg).accessToken();
      console.log(`HINT a token IS issued with ${label}`);
    } catch (err) {
      console.log(`     ${label}: ${err instanceof Error ? err.message : err}`);
    }
  }
  Deno.exit(1);
}

const data = await surahAudio(client, surah, recitation).catch(diagnose);
console.log(`Recitation ${data.recitation.id}: ${data.recitation.name ?? "(name not listed)"}`);
let failures = 0;
if (data.ayahs.length !== expected.length) {
  console.log(`FAIL expected ${expected.length} Ayahs, got ${data.ayahs.length}`);
  failures++;
}
for (const a of data.ayahs) {
  const want = expected[a.ayah - 1];
  const ayahProblem = a.url ? await playable(a.url) : "no audio url";
  const wordProblems: string[] = [];
  if (a.words.length !== want) wordProblems.push(`${a.words.length} words, Fahm has ${want}`);
  for (const w of a.words) {
    const p = await playable(w.url);
    if (p) wordProblems.push(`word ${w.position}: ${p}`);
  }
  const ok = !ayahProblem && wordProblems.length === 0;
  if (!ok) failures++;
  console.log(`     ${a.url}`);
  console.log(
    `${ok ? "PASS" : "FAIL"} ${a.verse_key} ayah audio ${ayahProblem ?? "plays"}; ` +
      `${a.words.length} word clips ${wordProblems.length ? wordProblems.join(", ") : "play"}`,
  );
}
// Error handling: a wrong secret must be refused cleanly, without the
// response body (which could echo request details) reaching the log.
try {
  await new QfClient({
    clientId: Deno.env.get("QF_CLIENT_ID") ?? "",
    clientSecret: "deliberately-wrong",
    env: (Deno.env.get("QF_ENV") as QfEnv | undefined) ?? "production",
    scope: Deno.env.get("QF_SCOPE") || undefined,
  }).accessToken();
  console.log("FAIL a wrong secret was accepted");
  failures++;
} catch (e) {
  const ok = e instanceof QfError && (e.status === 400 || e.status === 401);
  if (!ok) failures++;
  console.log(`${ok ? "PASS" : "FAIL"} wrong secret refused: ${e instanceof Error ? e.message : e}`);
}
// A missing Ayah audio file must be reported, not played.
const missing = await playable("https://verses.quran.foundation/does-not-exist/000000.mp3");
if (missing) {
  console.log(`PASS missing file detected: ${missing}`);
} else {
  console.log("FAIL a missing file looked playable");
  failures++;
}
if (failures) {
  console.log(`${failures} problem(s)`);
  Deno.exit(1);
}
console.log(`ALL ${data.ayahs.length} AYAHS OF SURAH ${surah} PLAY`);
