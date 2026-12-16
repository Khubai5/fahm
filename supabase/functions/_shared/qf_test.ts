import { QfClient, resolveAudioUrl, surahAudio, toAyahAudio, VERSE_AUDIO_BASE, WORD_AUDIO_BASE } from "./qf.ts";

function eq(a: unknown, b: unknown, msg = "") {
  const x = JSON.stringify(a), y = JSON.stringify(b);
  if (x !== y) throw new Error(`${msg}\n  got:  ${x}\n  want: ${y}`);
}

Deno.test("audio URLs resolve the way the docs describe", () => {
  eq(resolveAudioUrl("Alafasy/mp3/114001.mp3", VERSE_AUDIO_BASE),
    "https://verses.quran.foundation/Alafasy/mp3/114001.mp3");
  eq(resolveAudioUrl("//mirrors.quranicaudio.com/a.mp3", VERSE_AUDIO_BASE),
    "https://mirrors.quranicaudio.com/a.mp3");
  eq(resolveAudioUrl("https://x.example/a.mp3", VERSE_AUDIO_BASE), "https://x.example/a.mp3");
  eq(resolveAudioUrl("wbw/114_001_001.mp3", WORD_AUDIO_BASE),
    "https://audio.qurancdn.com/wbw/114_001_001.mp3");
});

Deno.test("Ayah-number markers are not counted as words", () => {
  const a = toAyahAudio({
    verse_number: 2,
    verse_key: "114:2",
    audio: { url: "Alafasy/mp3/114002.mp3" },
    words: [
      { position: 1, audio_url: "wbw/114_002_001.mp3", char_type_name: "word" },
      { position: 2, audio_url: "wbw/114_002_002.mp3", char_type_name: "word" },
      { position: 3, audio_url: null, char_type_name: "end" },
    ],
  });
  eq(a.words.map((w) => w.position), [1, 2]);
  eq(a.url, "https://verses.quran.foundation/Alafasy/mp3/114002.mp3");
});

Deno.test("client sends the documented auth and caches the token", async () => {
  const calls: { url: string; headers: Record<string, string>; body?: string }[] = [];
  let t = 0;
  const fake = (async (input: string | URL, init?: RequestInit) => {
    const url = String(input);
    calls.push({ url, headers: (init?.headers ?? {}) as Record<string, string>, body: init?.body as string });
    if (url.endsWith("/oauth2/token")) {
      return Response.json({ access_token: `tok${calls.length}`, expires_in: 3600 });
    }
    if (url.includes("resources/recitations")) {
      return Response.json({ recitations: [{ id: 7, reciter_name: "Reciter", style: "Murattal" }] });
    }
    return Response.json({
      verses: [1, 2].map((n) => ({
        verse_number: n,
        verse_key: `114:${n}`,
        audio: { url: `R/mp3/11400${n}.mp3` },
        words: [{ position: 1, audio_url: `wbw/114_00${n}_001.mp3`, char_type_name: "word" }],
      })),
      pagination: { next_page: null },
    });
  }) as typeof fetch;
  const client = new QfClient({ clientId: "id", clientSecret: "secret", fetch: fake, now: () => t });
  const s = await surahAudio(client, 114, 7);
  eq(s.ayahs.length, 2);
  eq(s.recitation, { id: 7, name: "Reciter (Murattal)" });
  const tokenCalls = calls.filter((c) => c.url.endsWith("/oauth2/token"));
  eq(tokenCalls.length, 1, "token reused");
  eq(tokenCalls[0].url, "https://oauth2.quran.foundation/oauth2/token");
  eq(tokenCalls[0].headers.Authorization, `Basic ${btoa("id:secret")}`);
  eq(new URLSearchParams(tokenCalls[0].body).get("grant_type"), "client_credentials");
  const api = calls.find((c) => c.url.includes("verses/by_chapter/114"))!;
  eq(api.headers["x-client-id"], "id");
  eq(api.headers["x-auth-token"], "tok1");
  const q = new URL(api.url).searchParams;
  eq([q.get("audio"), q.get("words"), q.get("word_fields")], ["7", "true", "audio_url"]);
  t = 3600 * 1000; // past expiry minus the safety minute
  await client.accessToken();
  eq(calls.filter((c) => c.url.endsWith("/oauth2/token")).length, 2, "token refreshed");
});

Deno.test("missing credentials fail before any network call", () => {
  let threw = false;
  try {
    new QfClient({ clientId: "", clientSecret: "" });
  } catch {
    threw = true;
  }
  eq(threw, true);
});

Deno.test("Basic auth form-encodes, then falls back to client_secret_post", async () => {
  const seen: { auth?: string; body: string }[] = [];
  const fake = (async (_u: string | URL, init?: RequestInit) => {
    const h = (init?.headers ?? {}) as Record<string, string>;
    seen.push({ auth: h.Authorization, body: String(init?.body) });
    if (h.Authorization) return Response.json({ error: "invalid_client" }, { status: 401 });
    return Response.json({ access_token: "t", expires_in: 3600 });
  }) as typeof fetch;
  const c = new QfClient({ clientId: " a b ", clientSecret: "s:+/~\n", fetch: fake });
  eq(await c.accessToken(), "t");
  eq(seen[0].auth, `Basic ${btoa("a+b:s%3A%2B%2F~")}`);
  const post = new URLSearchParams(seen[1].body);
  eq([post.get("client_id"), post.get("client_secret")], ["a b", "s:+/~"]);
});

Deno.test("token errors keep only the OAuth error code", async () => {
  const fake = (async () =>
    Response.json({ error: "invalid_client", error_description: "secret-ish detail" }, { status: 401 })) as typeof fetch;
  try {
    await new QfClient({ clientId: "a", clientSecret: "b", fetch: fake }).accessToken();
    throw new Error("should fail");
  } catch (e) {
    eq((e as Error).message, "token request failed (401 invalid_client)");
  }
});
