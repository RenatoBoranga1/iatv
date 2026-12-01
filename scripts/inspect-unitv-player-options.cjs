// Static ELF metadata only. Does not execute or load the native library.
const fs = require('node:fs');
const crypto = require('node:crypto');
const file = process.argv[2];
if (!file) throw new Error('Provide the extracted ARM64 libijkplayer.so path.');
const b = fs.readFileSync(file);
const sha256=crypto.createHash('sha256').update(b).digest('hex');
if(sha256!=='4e3f9c77ccc6920cc3b079dc985e0252bec8cca7df17d5dcb683b8e51d408d86') throw new Error('Unexpected IJK library hash; field offsets belong to this APK version only.');
if (b[4] !== 2 || b.readUInt16LE(18) !== 183) throw new Error('Expected AArch64 ELF.');
const u64 = i => Number(b.readBigUInt64LE(i));
const phoff=u64(32), phsize=b.readUInt16LE(54), phnum=b.readUInt16LE(56);
const segments=[];
for(let i=0;i<phnum;i++) { const p=phoff+i*phsize; if(b.readUInt32LE(p)===1) segments.push({off:u64(p+8),va:u64(p+16),size:u64(p+32)}); }
const vaToFile = va => { const s=segments.find(s=>va>=s.va&&va<s.va+s.size); return s ? s.off+va-s.va : null; };
const fileToVa = off => { const s=segments.find(s=>off>=s.off&&off<s.off+s.size); return s ? s.va+off-s.off : null; };
const reloc=new Map();
const shoff=u64(40), shsize=b.readUInt16LE(58), shnum=b.readUInt16LE(60);
for(let i=0;i<shnum;i++) {
  const p=shoff+i*shsize;
  if(b.readUInt32LE(p+4)!==4) continue;
  const off=u64(p+24), size=u64(p+32), entry=u64(p+56);
  if(entry!==24 || off+size>b.length) throw new Error('Unexpected relocation section.');
  for(let j=off;j<off+size;j+=entry) if(b.readUInt32LE(j+8)===1027) reloc.set(u64(j),u64(j+16));
}
const targets=new Set([0x688,0x68c,0x6a4,0x6a8,0x6b0,0x6b8,0x6c0,0x6d0]);
const candidates=[];
for(let off=16;off+48<b.length;off+=4) {
  const field=b.readUInt32LE(off);
  if(!targets.has(field)) continue;
  const base=off-16, tableVa=fileToVa(base);
  if(tableVa===null || !reloc.has(tableVa)) continue;
  const stringOff=vaToFile(reloc.get(tableVa));
  if(stringOff===null) continue;
  const end=b.indexOf(0,stringOff);
  if(end<0 || end-stringOff>64) continue;
  const name=b.subarray(stringOff,end).toString('ascii');
  const type=b.readUInt32LE(off+4);
  if(!/^[a-zA-Z][a-zA-Z0-9_.-]{1,63}$/.test(name) || type>18) continue;
  candidates.push({name,fieldOffset:'0x'+field.toString(16),type,tableAddress:'0x'+tableVa.toString(16)});
}
const nativeMethods=[];
const wanted=Buffer.from('_setSharedBuffer\0');
const nameOffset=b.indexOf(wanted), nameAddress=fileToVa(nameOffset);
for(const [tableAddress,target] of reloc) {
  if(target!==nameAddress) continue;
  const sigOffset=vaToFile(reloc.get(tableAddress+8)), fn=reloc.get(tableAddress+16);
  if(sigOffset===null || !fn) continue;
  const end=b.indexOf(0,sigOffset);
  if(end<0 || end-sigOffset>128) continue;
  const descriptor=b.subarray(sigOffset,end).toString('ascii');
  if(!/^\([A-Za-z0-9_/$;\[\]]*\)[A-Za-z0-9_/$;\[\]]+$/.test(descriptor)) continue;
  nativeMethods.push({name:'_setSharedBuffer',descriptor,function:'0x'+fn.toString(16),tableAddress:'0x'+tableAddress.toString(16)});
}
console.log(JSON.stringify({sha256,candidateOptions:candidates,nativeMethods},null,2));
