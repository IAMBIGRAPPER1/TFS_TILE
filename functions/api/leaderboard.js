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

// Phase 23: ISO-week-ish key (matches client weekKey() in index.html). Used for the
// WEEKLY leaderboard mode + the Weekly Modifier (Glass Cannon Week, etc.) rotation.
function weekKey() {
  const d = new Date();
  d.setUTCHours(0, 0, 0, 0);
  d.setUTCDate(d.getUTCDate() + 4 - (d.getUTCDay() || 7));
  const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
  const weekNum = Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
  return `${d.getUTCFullYear()}-W${weekNum.toString().padStart(2, '0')}`;
}

function keyFor(mode, dateOrWeek) {
  if (mode === 'daily') return `daily:${dateOrWeek || todayDate()}`;
  if (mode === 'weekly') return `weekly:${dateOrWeek || weekKey()}`;
  return 'alltime:top';
}

// Phase 22: per-wave plausible-score ceiling. Web's scoring tops out around
// (key_pickups * 100 * combo16 * scoreMul) + (boss_hits * 500 * combo16) +
// (wave_clear_bonus * 500 * wave). With maxed cards (scoreMul ~5x) and ascension
// XP boost, ~500k/wave is a reasonable top of the bell curve. Ascension scales
// linearly. Anything above this for a given wave/ascension is rejected.
function maxPlausibleScore(wave, asc) {
  const PER_WAVE = 500000;
  const ascBoost = 1 + 0.5 * (asc || 0);  // 1x at asc 0, 6x at asc 10
  return PER_WAVE * wave * ascBoost;
}

// Phase 22: bounds + plausibility validation. Used to be a 1e12 ceiling which
// allowed obvious 1-billion-in-2-waves cheats to sit at the top.
function validateRun(r) {
  if (!r || typeof r !== 'object') return 'body';
  if (!Number.isFinite(r.score) || r.score < 0 || r.score > 1e10) return 'score';
  if (!Number.isInteger(r.wave) || r.wave < 1 || r.wave > 10000) return 'wave';
  if (!Number.isInteger(r.maxCombo) || r.maxCombo < 1 || r.maxCombo > 16) return 'maxCombo';
  if (r.asc != null && (!Number.isInteger(r.asc) || r.asc < 0 || r.asc > 10)) return 'asc';
  if (r.char && !isString(r.char, 16)) return 'char';
  if (r.seed && !isString(r.seed, 128)) return 'seed';
  if (r.mode !== 'daily' && r.mode !== 'endless') return 'mode';
  // Phase 22: plausibility — score must be reachable from this wave/ascension combo
  if (r.score > maxPlausibleScore(r.wave, r.asc)) return 'score-implausible';
  return null;
}

// Phase 22: simple per-IP rate limit. KV key `ratelimit:<ip>` holds a JSON array
// of recent submission timestamps (ms). Reject if 5+ submissions in the last 60s.
async function checkRateLimit(env, ip) {
  if (!ip) return true;  // can't enforce without IP, fail-open
  const key = `ratelimit:${ip}`;
  let stamps = [];
  try {
    const raw = await env.LEADERBOARD.get(key);
    if (raw) {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) stamps = parsed;
    }
  } catch (_) {}
  const now = Date.now();
  const cutoff = now - 60_000;
  stamps = stamps.filter(t => t > cutoff);
  if (stamps.length >= 5) return false;
  stamps.push(now);
  try {
    // KV expirationTtl=120 keeps the key around just long enough for the next minute window
    await env.LEADERBOARD.put(key, JSON.stringify(stamps), { expirationTtl: 120 });
  } catch (_) {}
  return true;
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
    const week = url.searchParams.get('week') || weekKey();
    if (mode !== 'daily' && mode !== 'alltime' && mode !== 'weekly') return bad('mode must be daily, weekly, or alltime');
    const dateOrWeek = mode === 'weekly' ? week : (mode === 'daily' ? date : null);
    const entries = await loadEntries(env, keyFor(mode, dateOrWeek));
    const extra = mode === 'weekly' ? { week } : (mode === 'daily' ? { date } : {});
    return json({ mode, ...extra, entries, max: MAX_ENTRIES });
  }

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch(e) { return bad('invalid JSON'); }

    const err = validateRun(body);
    if (err) return bad('invalid ' + err);

    // Phase 22: per-IP rate limit. CF-Connecting-IP is set by Cloudflare's edge.
    const ip = request.headers.get('CF-Connecting-IP') || request.headers.get('X-Forwarded-For') || '';
    const ipFirst = ip.split(',')[0].trim();
    const allowed = await checkRateLimit(env, ipFirst);
    if (!allowed) return json({ error: 'rate-limited (5 submissions per minute)' }, 429);

    const entry = {
      name: sanitizeName(body.name),
      score: Math.floor(body.score),
      wave: body.wave,
      maxCombo: body.maxCombo,
      char: (body.char || 'tfs').slice(0, 16),
      asc: body.asc || 0,
      seed: body.seed ? String(body.seed).slice(0, 128) : null,
      mode: body.mode,
      // Phase 25: optional challengeId — if the client also POSTed the replay to
      // /api/challenge before submitting, this is the returned ID so leaderboard
      // viewers can click the row to spectate the run.
      challengeId: body.challengeId && typeof body.challengeId === 'string' ? body.challengeId.slice(0, 32) : null,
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

    // Phase 23: ALWAYS also append to the current ISO-week leaderboard. Weekly competes
    // across all run modes (endless and daily), filtered by the active Weekly Modifier.
    const wKey = keyFor('weekly', weekKey());
    const wEntries = await loadEntries(env, wKey);
    wEntries.push(entry);
    wEntries.sort((a, b) => b.score - a.score);
    const savedWeekly = await saveEntries(env, wKey, wEntries);
    const weeklyRank = savedWeekly.findIndex(e => e.ts === entry.ts && e.name === entry.name && e.score === entry.score);

    return json({
      ok: true,
      entry,
      alltimeRank: allRank >= 0 ? allRank + 1 : null,
      dailyRank: dailyRank != null && dailyRank >= 0 ? dailyRank + 1 : null,
      weeklyRank: weeklyRank >= 0 ? weeklyRank + 1 : null,
      alltimeTotal: savedAll.length,
      weeklyKey: weekKey(),
    });
  }

  return new Response('Method Not Allowed', { status: 405, headers: CORS });
}
