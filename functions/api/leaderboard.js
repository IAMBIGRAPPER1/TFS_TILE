// Cloudflare Pages Function — /api/leaderboard
// GET  ?mode=daily|alltime[&date=YYYY-MM-DD]  → returns { entries: [...], max: 100 }
// POST { name, score, wave, maxCombo, char, asc, seed, mode } → inserts entry, returns { rank, total }

const MAX_ENTRIES = 100;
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

function isString(x, max = 200) {
  return typeof x === 'string' && x.length > 0 && x.length <= max;
}

function sanitizeName(name) {
  return String(name || 'Anonymous').replace(/[^\w\-\.\s]/g, '').trim().slice(0, MAX_NAME_LEN) || 'Anonymous';
}

function todayDate() {
  const d = new Date();
  return `${d.getFullYear()}-${(d.getMonth() + 1).toString().padStart(2, '0')}-${d.getDate().toString().padStart(2, '0')}`;
}

function keyFor(mode, date) {
  if (mode === 'daily') return `daily:${date || todayDate()}`;
  return 'alltime:top';
}

// Basic value-range sanity check to deter obvious garbage submissions
function validateRun(r) {
  if (!r || typeof r !== 'object') return 'body';
  if (!Number.isFinite(r.score) || r.score < 0 || r.score > 1e12) return 'score';
  if (!Number.isInteger(r.wave) || r.wave < 1 || r.wave > 10000) return 'wave';
  if (!Number.isInteger(r.maxCombo) || r.maxCombo < 1 || r.maxCombo > 16) return 'maxCombo';
  if (r.asc != null && (!Number.isInteger(r.asc) || r.asc < 0 || r.asc > 10)) return 'asc';
  if (r.char && !isString(r.char, 16)) return 'char';
  if (r.seed && !isString(r.seed, 128)) return 'seed';
  if (r.mode !== 'daily' && r.mode !== 'endless') return 'mode';
  return null;
}

async function loadEntries(env, key) {
  try {
    const raw = await env.LEADERBOARD.get(key);
    if (!raw) return [];
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed : [];
  } catch (e) {
    return [];
  }
}

async function saveEntries(env, key, entries) {
  const trimmed = entries.slice(0, MAX_ENTRIES);
  await env.LEADERBOARD.put(key, JSON.stringify(trimmed));
  return trimmed;
}

export async function onRequest(context) {
  const { request, env } = context;

  if (request.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS });
  }

  if (!env || !env.LEADERBOARD) {
    return json({ error: 'LEADERBOARD binding missing' }, 500);
  }

  const url = new URL(request.url);

  if (request.method === 'GET') {
    const mode = url.searchParams.get('mode') || 'alltime';
    const date = url.searchParams.get('date') || todayDate();
    if (mode !== 'daily' && mode !== 'alltime') return bad('mode must be daily or alltime');
    const entries = await loadEntries(env, keyFor(mode, date));
    return json({ mode, date: mode === 'daily' ? date : null, entries, max: MAX_ENTRIES });
  }

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch(e) { return bad('invalid JSON'); }

    const err = validateRun(body);
    if (err) return bad('invalid ' + err);

    const entry = {
      name: sanitizeName(body.name),
      score: Math.floor(body.score),
      wave: body.wave,
      maxCombo: body.maxCombo,
      char: (body.char || 'tfs').slice(0, 16),
      asc: body.asc || 0,
      seed: body.seed ? String(body.seed).slice(0, 128) : null,
      mode: body.mode,
      date: todayDate(),
      ts: Date.now(),
    };

    // Always append to alltime
    const allKey = keyFor('alltime');
    const allEntries = await loadEntries(env, allKey);
    allEntries.push(entry);
    allEntries.sort((a, b) => b.score - a.score);
    const savedAll = await saveEntries(env, allKey, allEntries);
    const allRank = savedAll.findIndex(e => e.ts === entry.ts && e.name === entry.name && e.score === entry.score);

    // If daily, also append to the dated key
    let dailyRank = null;
    if (body.mode === 'daily') {
      const dKey = keyFor('daily', entry.date);
      const dEntries = await loadEntries(env, dKey);
      dEntries.push(entry);
      dEntries.sort((a, b) => b.score - a.score);
      const savedDaily = await saveEntries(env, dKey, dEntries);
      dailyRank = savedDaily.findIndex(e => e.ts === entry.ts && e.name === entry.name && e.score === entry.score);
    }

    return json({
      ok: true,
      entry,
      alltimeRank: allRank >= 0 ? allRank + 1 : null,
      dailyRank: dailyRank != null && dailyRank >= 0 ? dailyRank + 1 : null,
      alltimeTotal: savedAll.length,
    });
  }

  return new Response('Method Not Allowed', { status: 405, headers: CORS });
}
