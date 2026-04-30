// Cloudflare Pages Function — /api/challenge
// POST              → store a challenge, returns { id }
// GET ?id=<id>      → retrieve a challenge { challenge: {...} }
//
// Stored payload shape:
// { name, seed, char, asc, score, wave, maxCombo, mode, replay: [[x,y,d,i,w], ...], createdAt }
//
// Uses the same LEADERBOARD KV binding with key prefix "challenge:<id>".
// TTL: 60 days — challenges auto-expire to keep KV tidy.

const TTL_SECONDS = 60 * 24 * 60 * 60; // 60 days
const MAX_REPLAY_SAMPLES = 5000;
const MAX_NAME_LEN = 18;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
  'Access-Control-Max-Age': '86400',
};
const JSON_HEADERS = { 'Content-Type': 'application/json', ...CORS };

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
}
function bad(msg) { return json({ error: msg }, 400); }

function randomId() {
  // 10 chars base36 — roughly 50 bits
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  let out = '';
  for (let i = 0; i < 10; i++) out += chars[Math.floor(Math.random() * chars.length)];
  return out;
}

function sanitizeName(n) {
  return String(n || 'Anonymous').replace(/[^\w\-\.\s]/g, '').trim().slice(0, MAX_NAME_LEN) || 'Anonymous';
}

function validateChallenge(r) {
  if (!r || typeof r !== 'object') return 'body';
  if (!Number.isFinite(r.score) || r.score < 0 || r.score > 1e12) return 'score';
  if (!Number.isInteger(r.wave) || r.wave < 1 || r.wave > 10000) return 'wave';
  if (!Number.isInteger(r.maxCombo) || r.maxCombo < 1 || r.maxCombo > 16) return 'maxCombo';
  if (r.asc != null && (!Number.isInteger(r.asc) || r.asc < 0 || r.asc > 10)) return 'asc';
  if (!r.seed || typeof r.seed !== 'string' || r.seed.length > 128) return 'seed';
  if (r.char && (typeof r.char !== 'string' || r.char.length > 16)) return 'char';
  if (typeof r.mode !== 'string' || r.mode.length > 16) return 'mode';
  if (!Array.isArray(r.replay)) return 'replay';
  if (r.replay.length > MAX_REPLAY_SAMPLES) return 'replay too long';
  // light shape check on a sample
  if (r.replay.length > 0) {
    const s = r.replay[0];
    if (!Array.isArray(s) || s.length < 5) return 'replay shape';
  }
  return null;
}

export async function onRequest(context) {
  const { request, env } = context;
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  if (!env || !env.LEADERBOARD) return json({ error: 'LEADERBOARD binding missing' }, 500);

  const url = new URL(request.url);

  if (request.method === 'GET') {
    const id = url.searchParams.get('id');
    if (!id || !/^[a-z0-9]{6,16}$/.test(id)) return bad('invalid id');
    const raw = await env.LEADERBOARD.get('challenge:' + id);
    if (!raw) return json({ error: 'not found' }, 404);
    try {
      const parsed = JSON.parse(raw);
      return json({ id, challenge: parsed });
    } catch (e) {
      return json({ error: 'corrupt' }, 500);
    }
  }

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch (e) { return bad('invalid JSON'); }
    const err = validateChallenge(body);
    if (err) return bad('invalid ' + err);

    const entry = {
      name: sanitizeName(body.name),
      seed: String(body.seed).slice(0, 128),
      char: body.char ? String(body.char).slice(0, 16) : 'tfs',
      asc: body.asc || 0,
      score: Math.floor(body.score),
      wave: body.wave,
      maxCombo: body.maxCombo,
      mode: String(body.mode).slice(0, 16),
      replay: body.replay.slice(0, MAX_REPLAY_SAMPLES),
      createdAt: Date.now(),
    };

    const id = randomId();
    await env.LEADERBOARD.put('challenge:' + id, JSON.stringify(entry), { expirationTtl: TTL_SECONDS });
    return json({ id, ok: true });
  }

  return new Response('Method Not Allowed', { status: 405, headers: CORS });
}
