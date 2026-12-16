// Live check that every An-Naas Ayah (and each of its words) has playable
// Quran Foundation audio. Needs QF_CLIENT_ID and QF_CLIENT_SECRET in the
// environment; optional QF_ENV, QF_SCOPE, QF_RECITATION_ID.
//   deno run --allow-net --allow-env tool/qf_audio_smoke.ts [surah] [expected word counts]
import { QfClient, QfEnv, surahAudio } from "../supabase/functions/_shared/qf.ts";

const surah = Number(Deno.args[0] ?? "114");
// Word counts per Ayah in Fahm's imported An-Naas text (Tanzil Simple 1.1).
const expected = (Deno.args[1] ?? "4,2,2,4,5,3").split(",").map(Number);
const client = new QfClient({
  clientId: Deno.env.get("QF_CLIENT_ID") ?? "",
  clientSecret: Deno.env.get("QF_CLIENT_SECRET") ?? "",
  env: (Deno.env.get("QF_ENV") as QfEnv | undefined) ?? "production",
  scope: Deno.env.get("QF_SCOPE") || undefined,
});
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

const data = await surahAudio(client, surah, recitation);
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
  console.log(
    `${ok ? "PASS" : "FAIL"} ${a.verse_key} ayah audio ${ayahProblem ?? "plays"}; ` +
      `${a.words.length} word clips ${wordProblems.length ? wordProblems.join(", ") : "play"}`,
  );
}
if (failures) {
  console.log(`${failures} problem(s)`);
  Deno.exit(1);
}
console.log(`ALL ${data.ayahs.length} AYAHS OF SURAH ${surah} PLAY`);
