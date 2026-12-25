// Fetches only the web part of Godot's official export templates: about 10 MB instead of 1.3 GB.
// Run from the project root: node tools/web/get_template.mjs
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { crc32, inflateRawSync } from 'node:zlib';

const VERSION = '4.8';
const NAME = 'web_nothreads_release.zip';
const url = `https://github.com/godotengine/godot/releases/download/${VERSION}-stable/Godot_v${VERSION}-stable_export_templates.tpz`;
const folder = `tools/godot/editor_data/export_templates/${VERSION}.stable`;

if (existsSync(`${folder}/${NAME}`)) process.exit();
const part = async (from, to) => {
  const reply = await fetch(url, { headers: { range: `bytes=${from}-${to}` } });
  if (reply.status !== 206) throw new Error(`The download answered ${reply.status}`);
  return Buffer.from(await reply.arrayBuffer());
};
// A .tpz is a zip: the list of files is at its end.
const size = Number((await fetch(url, { method: 'HEAD' })).headers.get('content-length'));
const tail = await part(size - 65_557, size - 1);
const end = tail.lastIndexOf(Buffer.from('504b0506', 'hex'));
const list = await part(tail.readUInt32LE(end + 16), tail.readUInt32LE(end + 16) + tail.readUInt32LE(end + 12) - 1);
for (let at = 0; at < list.length; ) {
  const [method, crc, packed] = [list.readUInt16LE(at + 10), list.readUInt32LE(at + 16), list.readUInt32LE(at + 20)];
  const [name, extra, comment] = [list.readUInt16LE(at + 28), list.readUInt16LE(at + 30), list.readUInt16LE(at + 32)];
  const start = list.readUInt32LE(at + 42);
  if (list.toString('utf8', at + 46, at + 46 + name).endsWith('/' + NAME)) {
    const head = await part(start, start + 29);
    const from = start + 30 + head.readUInt16LE(26) + head.readUInt16LE(28);
    const raw = await part(from, from + packed - 1);
    const file = method === 8 ? inflateRawSync(raw) : raw;
    if (crc32(file) !== crc) throw new Error('The download is damaged. Try again.');
    mkdirSync(folder, { recursive: true });
    writeFileSync(`${folder}/${NAME}`, file);
    console.log(`Saved ${NAME}, ${Math.round(file.length / 1e6)} MB`);
    process.exit();
  }
  at += 46 + name + extra + comment;
}
throw new Error(`${NAME} is not in the templates`);
