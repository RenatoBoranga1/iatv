// Read only the app-owned live database into RAM. Never persist the raw database.
const { execFileSync } = require('node:child_process');
const { DatabaseSync } = require('node:sqlite');
const [adb, serial] = process.argv.slice(2);
if (!adb || !serial) throw new Error('Usage: node inspect-unitv-live-db.cjs <adb> <serial>');
const buffer = execFileSync(adb, ['-s', serial, 'exec-out', 'cat',
  '/sdcard/Android/data/com.global.unitviptv/files/Documents/xxl-live.db'],
  { maxBuffer: 40 * 1024 * 1024, timeout: 30000, windowsHide: true });
if (!buffer.subarray(0, 16).equals(Buffer.from('SQLite format 3\0'))) {
  throw new Error('Not a plaintext SQLite database; no raw data saved.');
}
const db = new DatabaseSync(':memory:');
try {
  db.deserialize(buffer);
  db.exec('PRAGMA query_only = ON; PRAGMA trusted_schema = OFF;');
  const quickCheckOk = db.prepare('PRAGMA quick_check').all().every(row => Object.values(row)[0] === 'ok');
  if (!quickCheckOk) throw new Error('In-memory database integrity check failed; no data exported.');
  const tables = db.prepare("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").all();
  const schema = tables.map(({ name }) => {
    const quoted = '"' + name.replaceAll('"', '""') + '"';
    return { table: name, columns: db.prepare(`PRAGMA table_info(${quoted})`).all()
      .map(({ name, type }) => ({ name, type })) };
  });
  const counts = db.prepare('SELECT count(*) AS epgRows, count(DISTINCT channel_code) AS distinctChannelCodes FROM channel_epg').get();
  const codeKinds = db.prepare('SELECT channel_code FROM channel_epg GROUP BY channel_code LIMIT 5').all()
    .map(({channel_code}) => ({length: channel_code.length, numeric: /^\d+$/.test(channel_code),
      uuid: /^[a-f0-9-]{36}$/i.test(channel_code), humanName: /\s/.test(channel_code)}));
  const sample = db.prepare('SELECT epg_json FROM channel_epg LIMIT 1').get();
  let epgShape = 'not_json';
  try {
    const parsed = JSON.parse(sample.epg_json);
    epgShape = Array.isArray(parsed)
      ? { type: 'array', sampleLength: parsed.length, itemKeys: parsed[0] && typeof parsed[0] === 'object' ? Object.keys(parsed[0]) : [] }
      : { type: typeof parsed, keys: parsed && typeof parsed === 'object' ? Object.keys(parsed) : [] };
  } catch {}
  console.log(JSON.stringify({ byteLength: buffer.length, quickCheckOk, schema, counts, codeKinds, epgShape }, null, 2));
} finally {
  db.close();
  buffer.fill(0);
}
