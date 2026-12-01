import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { importChannels, parseCsv } from './import-observed-channels.mjs';
const csv = readFileSync(new URL('../docs/research/unitv-visible-channels.csv', import.meta.url), 'utf8');
test('all 358 observed records preserve exact labels, with no invented sources or EPG', () => {
  const channels = importChannels(csv);
  assert.equal(channels.length, 358);
  assert.equal(new Set(channels.map(c => c.id)).size, 358);
  const rows = parseCsv(csv).slice(1);
  assert.deepEqual(channels.map(c => [c.displayNumber, c.title]), rows.map(r => r.slice(0, 2)));
  assert.equal(channels.filter(c => !c.displayNumber).length, 1);
  assert.ok(channels.every(c => !c.playable && c.epgStatus === 'unknown' && !('url' in c)));
});
test('only exact duplicate tuples collapse; IDs do not depend on row order', () => {
  const [header, ...rows] = csv.trimEnd().split(/\r?\n/);
  assert.deepEqual(importChannels([header, ...rows, rows[0]].join('\n')), importChannels(csv));
  assert.deepEqual(importChannels([header, ...rows.reverse()].join('\n')).reverse(), importChannels(csv));
  const variant = '"999","007 Coleção","visible_ui","",""';
  assert.equal(importChannels([csv.trimEnd(), variant].join('\n')).length, 359);
});
test('quoted commas and escaped quotes remain intact; malformed or credential-bearing rows fail', () => {
  assert.deepEqual(parseCsv('"a,b","c""d"\n'), [['a,b', 'c"d']]);
  assert.throws(() => parseCsv('"unclosed'));
  assert.throws(() => importChannels(csv.replace('"visible_ui","",""', '"visible_ui","token",""')));
});
test('checked-in artifact matches deterministic import', () => {
  const source = readFileSync(new URL('../apps/backend/src/providers/observed-channels.generated.ts', import.meta.url), 'utf8');
  assert.deepEqual(JSON.parse(source.slice(source.indexOf(' = ') + 3).trim().replace(/;$/, '')), importChannels(csv));
});
