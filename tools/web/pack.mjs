// Copies the exported web game to server/web, made small for the download. build-web.bat runs it.
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { brotliCompressSync, constants } from 'node:zlib';

const from = 'build/web', to = 'server/web';
rmSync(to, { recursive: true, force: true });
mkdirSync(to, { recursive: true });
let all = 0;
for (const name of readdirSync(from)) {
  const file = readFileSync(`${from}/${name}`);
  const small = name.endsWith('.png') ? file : brotliCompressSync(file, { params: { [constants.BROTLI_PARAM_QUALITY]: 9, [constants.BROTLI_PARAM_LGWIN]: 24, [constants.BROTLI_PARAM_SIZE_HINT]: file.length } });
  writeFileSync(`${to}/${name}${name.endsWith('.png') ? '' : '.br'}`, small);
  all += small.length;
}
console.log(`server/web: ${(all / 1e6).toFixed(1)} MB to download`);
