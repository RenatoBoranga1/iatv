const { execFileSync } = require('node:child_process');
const [adb, serial] = process.argv.slice(2);
if (!adb || !serial) throw new Error('ADB and device serial required.');
for (const file of ['column_data_10001', 'column_data_10002', 'column_data_10006', 'cache_key_recommend', 'slb', '76160']) {
  const bytes = execFileSync(adb, ['-s', serial, 'exec-out', 'cat',
    '/sdcard/Android/data/com.global.unitviptv/files/Documents/' + file],
    { maxBuffer: 4 * 1024 * 1024, timeout: 10000, windowsHide: true });
  try {
    let text = bytes.toString('utf8');
    const hexText = /^(?:[A-Fa-f0-9]{2})+$/.test(text.trim());
    const base64Text = /^[A-Za-z0-9+/=\r\n]+$/.test(text.trim());
    let decoded = null;
    if (hexText || base64Text) { decoded = Buffer.from(text.trim(), hexText ? 'hex' : 'base64'); text = decoded.toString('utf8'); }
    const layers = hexText ? ['hex'] : base64Text ? ['base64'] : [];
    for (let depth=0; depth<3; depth++) {
      if (!decoded || !/^[A-Za-z0-9+/=\r\n]+$/.test(text.trim()) || text.trim().length % 4 !== 0) break;
      const next=Buffer.from(text.trim(), 'base64');
      decoded.fill(0); decoded=next; text=decoded.toString('utf8'); layers.push('base64');
    }
    let shape = null;
    try {
      const parsed = JSON.parse(text);
      shape = Array.isArray(parsed) ? { type: 'array', length: parsed.length }
        : { type: typeof parsed, keys: Object.keys(parsed ?? {}) };
    } catch {}
    const keys = [...new Set([...text.matchAll(/"([A-Za-z][A-Za-z0-9_]{1,45})"\s*:/g)].map(m => m[1]))].slice(0, 60);
    console.log(JSON.stringify({ file, bytes: bytes.length, shape, keys,
      javaSerialized: bytes.subarray(0,4).equals(Buffer.from([0xac,0xed,0,5])),
      gzip: bytes[0] === 0x1f && bytes[1] === 0x8b,
      hexText, base64Text, layers, decodedBytes: decoded?.length ?? null,
      decodedLengthMultipleOf16: decoded ? decoded.length % 16 === 0 : null,
      decodedGzip: decoded ? decoded[0] === 0x1f && decoded[1] === 0x8b : null,
      decodedBase64Text: decoded ? /^[A-Za-z0-9+/=\r\n]+$/.test(text.trim()) : null,
      decodedPrintablePercent: decoded ? Math.round(100 * decoded.reduce((n,b) => n + (b >= 32 && b <= 126 ? 1 : 0), 0) / decoded.length) : null,
      decodedZeroPercent: decoded ? Math.round(100 * decoded.reduce((n,b) => n + (b === 0 ? 1 : 0), 0) / decoded.length) : null,
      decodedUtf8Valid: decoded ? !text.includes('\ufffd') : null }));
    decoded?.fill(0);
  } finally { bytes.fill(0); }
}
