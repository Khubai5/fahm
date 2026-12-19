// Quran Foundation Content API client, shared by the qf-audio Edge Function
// and the audio smoke test. Runs on the server only: the client secret must
// never ship inside the app (Quran Foundation quickstart, "A browser or
// mobile app must not embed a Content API client_secret").
//
// Audio is streamed straight from Quran Foundation's public CDN. Fahm never
// downloads or rehosts the files (decision D9).

export type QfEnv = "production" | "prelive";

export const QF_HOSTS: Record<QfEnv, { oauth: string; api: string }> = {
  production: {
    oauth: "https://oauth2.quran.foundation",
    api: "https://apis.quran.foundation",
  },
  // Pre-live only serves Surahs 1 and 2, so An-Naas needs production.
  prelive: {
    oauth: "https://prelive-oauth2.quran.foundation",
    api: "https://apis-prelive.quran.foundation",
  },
};

export const VERSE_AUDIO_BASE = "https://verses.quran.foundation/";
export const WORD_AUDIO_BASE = "https://audio.qurancdn.com/";
export const DEFAULT_SCOPE =
  "content.quran.read content.audio.read content.metadata.read";

/** Absolute URLs pass through, `//host/...` gets https, paths join `base`. */
export function resolveAudioUrl(url: string, base: string): string {
  if (/^https?:\/\//i.test(url)) return url.replace(/^http:/i, "https:");
  if (url.startsWith("//")) return `https:${url}`;
  return new URL(url.replace(/^\/+/, ""), base).toString();
}

export interface QfConfig {
  clientId: string;
  clientSecret: string;
  env?: QfEnv;
  scope?: string;
  fetch?: typeof fetch;
  now?: () => number;
}

export class QfError extends Error {
  constructor(message: string, readonly status?: number) {
    super(message);
  }
}

export class QfClient {
  private token?: string;
  private expiresAt = 0;
  private readonly hosts: { oauth: string; api: string };
  private readonly fetchFn: typeof fetch;
  private readonly now: () => number;

  constructor(private readonly cfg: QfConfig) {
    if (!cfg.clientId || !cfg.clientSecret) {
      throw new QfError("Quran Foundation credentials are not configured");
    }
    this.hosts = QF_HOSTS[cfg.env ?? "production"];
    this.fetchFn = cfg.fetch ?? fetch;
    this.now = cfg.now ?? Date.now;
  }

  /** Client-credentials token, cached until a minute before it expires. */
  async accessToken(): Promise<string> {
    if (this.token && this.now() < this.expiresAt) return this.token;
    const id = this.cfg.clientId.trim();
    const secret = this.cfg.clientSecret.trim();
    const form = {
      grant_type: "client_credentials",
      scope: this.cfg.scope ?? DEFAULT_SCOPE,
    };
    // RFC 6749 2.3.1: form-encode id and secret before Basic encoding.
    const enc = (v: string) =>
      encodeURIComponent(v).replace(/%20/g, "+");
    let res = await this.fetchFn(`${this.hosts.oauth}/oauth2/token`, {
      method: "POST",
      headers: {
        Authorization: `Basic ${btoa(`${enc(id)}:${enc(secret)}`)}`,
        "Content-Type": "application/x-www-form-urlencoded",
      },
      body: new URLSearchParams(form).toString(),
    });
    if (res.status === 401) {
      // Some clients are registered for client_secret_post instead.
      await res.body?.cancel();
      res = await this.fetchFn(`${this.hosts.oauth}/oauth2/token`, {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          ...form,
          client_id: id,
          client_secret: secret,
        }).toString(),
      });
    }
    if (!res.ok) {
      // Only the standard OAuth error code is kept (e.g. invalid_client,
      // invalid_scope); never the rest of the body.
      let code = "";
      try {
        const j = await res.json() as { error?: unknown };
        if (typeof j.error === "string" && /^[a-z_]{1,40}$/.test(j.error)) {
          code = ` ${j.error}`;
        }
      } catch { /* not JSON */ }
      throw new QfError(`token request failed (${res.status}${code})`, res.status);
    }
    const j = await res.json() as { access_token: string; expires_in?: number };
    this.token = j.access_token;
    this.expiresAt = this.now() + Math.max((j.expires_in ?? 3600) - 60, 30) * 1000;
    return this.token;
  }

  async get<T>(path: string, params: Record<string, string> = {}): Promise<T> {
    const url = new URL(`${this.hosts.api}/content/api/v4/${path}`);
    for (const [k, v] of Object.entries(params)) url.searchParams.set(k, v);
    for (let attempt = 0; attempt < 2; attempt++) {
      const res = await this.fetchFn(url, {
        headers: {
          "x-auth-token": await this.accessToken(),
          "x-client-id": this.cfg.clientId.trim(),
          Accept: "application/json",
        },
      });
      if (res.status === 401 && attempt === 0) {
        this.token = undefined; // expired early: fetch a new token once
        continue;
      }
      if (!res.ok) throw new QfError(`${path} failed (${res.status})`, res.status);
      return await res.json() as T;
    }
    throw new QfError(`${path} unauthorised`, 401);
  }
}

export interface WordAudio {
  position: number;
  url: string;
}
export interface AyahAudio {
  ayah: number;
  verse_key: string;
  url: string | null;
  words: WordAudio[];
}
export interface SurahAudio {
  surah: number;
  recitation: { id: number; name: string | null };
  ayahs: AyahAudio[];
  source: string;
}

interface QfWord {
  position: number;
  audio_url?: string | null;
  char_type_name?: string;
}
interface QfVerse {
  verse_number: number;
  verse_key: string;
  audio?: { url?: string | null } | null;
  words?: QfWord[];
}
interface QfVersesPage {
  verses: QfVerse[];
  pagination?: { next_page?: number | null };
}
interface QfRecitations {
  recitations: {
    id: number;
    reciter_name?: string;
    style?: string | null;
    translated_name?: { name?: string };
  }[];
}

/** Shapes one Quran Foundation verse into Fahm's audio record. */
export function toAyahAudio(v: QfVerse): AyahAudio {
  const words = (v.words ?? [])
    // "end" entries are the Ayah-number markers, not words of the text.
    .filter((w) => (w.char_type_name ?? "word") === "word" && w.audio_url)
    .map((w, i) => ({
      position: i + 1,
      url: resolveAudioUrl(w.audio_url!, WORD_AUDIO_BASE),
    }));
  return {
    ayah: v.verse_number,
    verse_key: v.verse_key,
    url: v.audio?.url ? resolveAudioUrl(v.audio.url, VERSE_AUDIO_BASE) : null,
    words,
  };
}

export async function recitationName(
  client: QfClient,
  recitationId: number,
): Promise<string | null> {
  const r = await client.get<QfRecitations>("resources/recitations", {
    language: "en",
  });
  const hit = r.recitations.find((x) => x.id === recitationId);
  if (!hit) return null;
  const name = hit.translated_name?.name ?? hit.reciter_name ?? null;
  return hit.style && name ? `${name} (${hit.style})` : name;
}

/** Ayah and word audio URLs for a whole Surah, one API page at a time. */
export async function surahAudio(
  client: QfClient,
  surah: number,
  recitationId: number,
): Promise<SurahAudio> {
  const ayahs: AyahAudio[] = [];
  for (let page = 1; page > 0;) {
    const r = await client.get<QfVersesPage>(`verses/by_chapter/${surah}`, {
      audio: String(recitationId),
      words: "true",
      word_fields: "audio_url",
      per_page: "50",
      page: String(page),
    });
    ayahs.push(...r.verses.map(toAyahAudio));
    page = r.pagination?.next_page ?? 0;
  }
  return {
    surah,
    recitation: { id: recitationId, name: await recitationName(client, recitationId) },
    ayahs,
    source: "Quran Foundation",
  };
}
