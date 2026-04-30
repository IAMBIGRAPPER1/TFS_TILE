// Cloudflare Pages Function — /api/overlay?player=<name>[&format=html|json]
// Returns a minimal live-stats widget for a given player, pulled from the
// alltime leaderboard. Designed for OBS Browser Source capture.
//
// Optional: if a POST arrives with { name, score, wave, maxCombo, char, asc },
// it's cached in KV for 90 seconds as a "live" state. Subsequent GETs prefer
// the live state over the leaderboard snapshot.

const LIVE_TTL = 90; // seconds
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

function sanitizeName(n) {
  return String(n || '').replace(/[^\w\-\.\s]/g, '').trim().slice(0, 18);
}
function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}

function renderHtml(state) {
  const safeName = escapeHtml(state.name);
  const score = (state.score || 0).toLocaleString();
  const wave = state.wave || 0;
  const combo = state.maxCombo || 0;
  const charAsc = ((state.char || 'tfs') + (state.asc ? ' A' + state.asc : '')).toUpperCase();
  const live = state.live ? '<span style="color:#b6ff6b;">● LIVE</span>' : '<span style="color:#888;">BEST</span>';
  return `<!DOCTYPE html>
<html><head><meta charset="UTF-8"><style>
  * { margin:0; padding:0; box-sizing:border-box; }
  body { background: transparent; color:#e8e8f0; font-family:'Courier New',monospace; padding:20px; }
  .w { display:inline-flex; flex-direction:column; gap:6px; padding:14px 20px;
       background: rgba(5,5,16,0.85); border:2px solid #2a2a4a;
       box-shadow: 0 0 40px rgba(120,200,255,0.35); }
  .name { font-size:18px; letter-spacing:3px; color:#7ae6ff; }
  .meta { font-size:10px; letter-spacing:2px; color:#888; }
  .stats { display:flex; gap:18px; margin-top:4px; }
  .stat { display:flex; flex-direction:column; align-items:flex-start; }
  .v { font-size:22px; color:#ffd86b; letter-spacing:2px; }
  .l { font-size:9px; color:#888; letter-spacing:2px; }
</style></head>
<body>
  <div class="w">
    <div class="name">${safeName}</div>
    <div class="meta">${charAsc} &nbsp;—&nbsp; ${live}</div>
    <div class="stats">
      <div class="stat"><div class="v">W${wave}</div><div class="l">WAVE</div></div>
      <div class="stat"><div class="v">${score}</div><div class="l">SCORE</div></div>
      <div class="stat"><div class="v">x${combo}</div><div class="l">COMBO</div></div>
    </div>
  </div>
</body></html>`;
}

export async function onRequest({ request, env }) {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  if (!env || !env.LEADERBOARD) {
    return new Response(JSON.stringify({ error: 'LEADERBOARD binding missing' }), {
      status: 500, headers: { 'Content-Type': 'application/json', ...CORS },
    });
  }
  const url = new URL(request.url);

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch(e) {
      return new Response(JSON.stringify({ error: 'invalid JSON' }), { status: 400, headers: { 'Content-Type': 'application/json', ...CORS } });
    }
    const name = sanitizeName(body.name);
    if (!name) return new Response(JSON.stringify({ error: 'name required' }), { status: 400, headers: { 'Content-Type': 'application/json', ...CORS } });
    const state = {
      name,
      score: Math.floor(body.score || 0),
      wave: Math.floor(body.wave || 0),
      maxCombo: Math.floor(body.maxCombo || 0),
      char: String(body.char || 'tfs').slice(0, 16),
      asc: Math.floor(body.asc || 0),
      ts: Date.now(),
      live: true,
    };
    await env.LEADERBOARD.put('overlay:' + name.toLowerCase(), JSON.stringify(state), { expirationTtl: LIVE_TTL });
    return new Response(JSON.stringify({ ok: true }), { status: 200, headers: { 'Content-Type': 'application/json', ...CORS } });
  }

  // GET
  const player = sanitizeName(url.searchParams.get('player') || '');
  const format = (url.searchParams.get('format') || 'html').toLowerCase();
  if (!player) {
    return new Response('missing ?player=<name>', { status: 400, headers: { 'Content-Type': 'text/plain', ...CORS } });
  }

  let state = null;
  // Prefer live overlay state if present
  try {
    const raw = await env.LEADERBOARD.get('overlay:' + player.toLowerCase());
    if (raw) state = JSON.parse(raw);
  } catch(e) {}

  // Fallback: find the player's best alltime entry
  if (!state) {
    try {
      const raw = await env.LEADERBOARD.get('alltime:top');
      if (raw) {
        const entries = JSON.parse(raw);
        const best = entries.find(e => e.name && e.name.toLowerCase() === player.toLowerCase());
        if (best) state = { ...best, live: false };
      }
    } catch(e) {}
  }
  if (!state) {
    state = { name: player, score: 0, wave: 0, maxCombo: 0, char: 'tfs', asc: 0, live: false };
  }

  if (format === 'json') {
    return new Response(JSON.stringify(state), { status: 200, headers: { 'Content-Type': 'application/json', ...CORS } });
  }
  return new Response(renderHtml(state), { status: 200, headers: { 'Content-Type': 'text/html; charset=utf-8', ...CORS } });
}
