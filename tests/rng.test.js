// Phase 27 foundation — first vitest test. Validates the seeded RNG is
// deterministic so daily challenges produce identical runs for everyone.
// This locks the RNG against accidental regressions in the (eventual)
// module split — break determinism, this fails immediately.
//
// Note: imports the RNG inline because index.html isn't yet split into
// modules. When Phase 27b (module split) lands, replace the inline copy
// with `import { mulberry32, hashSeed } from '../src/rng.js'`.

import { describe, it, expect } from 'vitest';

// ---- Inlined from index.html lines ~1444+ (SEEDED RNG section) ----
function mulberry32(a) {
  return function () {
    a |= 0; a = (a + 0x6D2B79F5) | 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hashSeed(s) {
  let h = 1779033703 ^ s.length;
  for (let i = 0; i < s.length; i++) {
    h = Math.imul(h ^ s.charCodeAt(i), 3432918353);
    h = (h << 13) | (h >>> 19);
  }
  return (h ^ (h >>> 16)) >>> 0;
}
// ---- /inlined ----

describe('mulberry32 seeded RNG', () => {
  it('produces deterministic sequences from the same seed', () => {
    const a = mulberry32(12345);
    const b = mulberry32(12345);
    const seqA = Array.from({ length: 10 }, () => a());
    const seqB = Array.from({ length: 10 }, () => b());
    expect(seqA).toEqual(seqB);
  });

  it('produces different sequences for different seeds', () => {
    const a = mulberry32(1);
    const b = mulberry32(2);
    expect(a()).not.toEqual(b());
  });

  it('returns values in [0, 1)', () => {
    const r = mulberry32(99);
    for (let i = 0; i < 100; i++) {
      const v = r();
      expect(v).toBeGreaterThanOrEqual(0);
      expect(v).toBeLessThan(1);
    }
  });
});

describe('hashSeed', () => {
  it('produces stable hashes for the same string', () => {
    expect(hashSeed('tfs_tile_2026-04-30')).toEqual(hashSeed('tfs_tile_2026-04-30'));
  });

  it('produces different hashes for different strings', () => {
    expect(hashSeed('a')).not.toEqual(hashSeed('b'));
  });

  it('returns a 32-bit unsigned integer', () => {
    const h = hashSeed('TFS_TILE');
    expect(Number.isInteger(h)).toBe(true);
    expect(h).toBeGreaterThanOrEqual(0);
    expect(h).toBeLessThanOrEqual(0xFFFFFFFF);
  });
});

describe('mulberry32 + hashSeed integration (daily challenge determinism)', () => {
  it('same daily seed string produces same first wave layout RNG sequence', () => {
    const dailySeed = 'tfs_tile_2026-04-30';
    const r1 = mulberry32(hashSeed(dailySeed));
    const r2 = mulberry32(hashSeed(dailySeed));
    // First 50 RNG calls should match — covers initial enemy/key spawn positions
    for (let i = 0; i < 50; i++) {
      expect(r1()).toEqual(r2());
    }
  });
});
