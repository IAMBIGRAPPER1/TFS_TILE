// Cloudflare Pages Function — /api/cloud-save (Phase 24)
// Cross-device meta sync via opt-in name + 6-digit PIN. No email, no OAuth.
//
// POST { name, pin, meta, version } → { ok, mergedMeta }
//   First call for a name claims it (any pin you supply becomes the name's pin).
//   Subsequent POSTs require the same pin. Server max-merges existing+incoming
//   meta so the same player on two browsers converges to highest-stats per field.
//
// GET ?name=...&pin=... → { meta, version, lastSavedAt }
//   401 if pin doesn't match. 404 if name not registered.
//
// Storage: KV namespace CLOUDSAVE, key `save:<name>`. PIN stored as
// SHA-256(name + ':' + pin) so a server breach doesn't expose plaintext PINs.

const MAX_NAME = 24;
const MAX_PIN = 12;
const MAX_META_BYTES = 32 * 1024;  // 32 KB per save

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
function bad(msg, status = 400) { return json({ error: msg }, status); }

function sanitizeName(name) {
  return String(name || '').replace(/[^\w\-\.\s]/g, '').trim().slice(0, MAX_NAME);
}

async function hashPin(name, pin) {
  const data = new TextEncoder().encode(name + ':' + pin);
  const hash = await crypto.subtle.digest('SHA-256', data);
  return Array.from(new Uint8Array(hash)).map(b => b.toString(16).padStart(2, '0')).join('');
}

// Max-merge two meta objects field-by-field. Numeric fields → max. Nested objects
// → recurse. Strings/arrays/scalars → prefer the newer value (b). This converges
// two devices to the strongest progress without losing history.
function mergeMetaMax(a, b) {
  if (typeof a !== 'object' || a === null) return b;
  if (typeof b !== 'object' || b === null) return a;
  if (Array.isArray(a) || Array.isArray(b)) return b;  // newer wins for arrays
  const out = { ...a };
  for (const k of Object.keys(b)) {
    const av = a[k], bv = b[k];
    if (typeof av === 'number' && typeof bv === 'number') {
      out[k] = Math.max(av, bv);
    } else if (typeof av === 'object' && av !== null && typeof bv === 'object' && bv !== null && !Array.isArray(av) && !Array.isArray(bv)) {
      out[k] = mergeMetaMax(av, bv);
    } else {
      out[k] = bv;
    }
  }
  return out;
}

export async function onRequest(context) {
  const { request, env } = context;
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  if (!env || !env.CLOUDSAVE) return json({ error: 'CLOUDSAVE binding missing' }, 500);

  const url = new URL(request.url);

  if (request.method === 'GET') {
    const name = sanitizeName(url.searchParams.get('name'));
    const pin = String(url.searchParams.get('pin') || '').slice(0, MAX_PIN);
    if (!name) return bad('name required');
    if (!pin) return bad('pin required');
    const key = `save:${name}`;
    const raw = await env.CLOUDSAVE.get(key);
    if (!raw) return bad('not found', 404);
    let parsed;
    try { parsed = JSON.parse(raw); } catch (_) { return bad('save corrupted', 500); }
    const expectedHash = await hashPin(name, pin);
    if (parsed.pinHash !== expectedHash) return bad('pin invalid', 401);
    return json({
      meta: parsed.meta,
      version: parsed.version || 1,
      lastSavedAt: parsed.lastSavedAt || null,
    });
  }

  if (request.method === 'POST') {
    let body;
    try { body = await request.json(); } catch (e) { return bad('invalid JSON'); }
    const name = sanitizeName(body.name);
    const pin = String(body.pin || '').slice(0, MAX_PIN);
    const meta = body.meta;
    if (!name) return bad('name required');
    if (!pin) return bad('pin required');
    if (typeof meta !== 'object' || meta === null) return bad('meta must be object');
    const metaJson = JSON.stringify(meta);
    if (metaJson.length > MAX_META_BYTES) return bad('meta too large (32KB max)');

    const key = `save:${name}`;
    const expectedHash = await hashPin(name, pin);
    let existing = null;
    const raw = await env.CLOUDSAVE.get(key);
    if (raw) {
      try { existing = JSON.parse(raw); } catch (_) {}
      if (existing && existing.pinHash !== expectedHash) {
        return bad('pin invalid', 401);
      }
    }

    const merged = existing ? mergeMetaMax(existing.meta, meta) : meta;
    const payload = {
      pinHash: expectedHash,
      meta: merged,
      version: Number.isInteger(body.version) ? body.version : 1,
      lastSavedAt: Date.now(),
    };
    await env.CLOUDSAVE.put(key, JSON.stringify(payload));
    return json({ ok: true, mergedMeta: merged, lastSavedAt: payload.lastSavedAt });
  }

  return new Response('Method Not Allowed', { status: 405, headers: CORS });
}
