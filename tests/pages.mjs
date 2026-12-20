import assert from 'node:assert/strict'
import {readFileSync, existsSync, writeFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {join} from 'node:path'

const [site, scratch] = process.argv.slice(2)
assert.ok(existsSync(join(site, 'README.html')), 'missing interactive README')
const html = readFileSync(join(site, 'README.html'), 'utf8')
const kernel = html.match(/<script type="application\/octet-stream" id="kernel">([A-Za-z0-9+/=]+)<\/script>/)
assert.ok(kernel, 'a real archive kernel must ship with the page')
const wasm = new WebAssembly.Module(Buffer.from(kernel[1], 'base64'))
assert.deepEqual(WebAssembly.Module.imports(wasm), [], 'no system access')
const z = new WebAssembly.Instance(wasm).exports
const bytes = (p,n) => Buffer.from(z.memory.buffer, p,n)
const archive = join(scratch,'lab.7z')
const sources = ['notes.txt','readings.csv','station.json']
const sizes = sources.map((name,i) => z.lengthOf(i))
assert.ok(sizes.every(n => n>0 && n<=4096))
assert.equal(z.verify(),0)
for (const [mask,method] of [[0,0],[8,1],[7,2]]) assert.equal(z.create(mask,method),0)
for(let mask=1;mask<=7;mask++) {
  for(let method=0;method<2;method++) {
    const n = z.create(mask,method)
    assert.ok(n>32 && n<=16384)
    const names = sources.filter((_,i) => mask & (1<<i))
    assert.equal(z.inspect(),names.length)
    assert.equal(z.verify(),1)
    writeFileSync(archive, bytes(z.address(),n))
    const listing = execFileSync('7zz',['l','-slt',archive],{encoding:'utf8'})
    assert.match(listing,method?/Method = LZMA2/:/Method = Copy/)
    assert.deepEqual([...listing.matchAll(/^Path = (.+)$/gm)].slice(1).map(m=>m[1]), names)
    for (const name of names) {
      const i = sources.indexOf(name)
      const actual = execFileSync('7zz',['x','-so',archive,name])
      assert.deepEqual(actual,bytes(z.source(i),sizes[i]))
    }
    z.flip()
    assert.equal(z.verify(),-1,'must detect deliberate damage')
    z.flip()
    assert.equal(z.verify(),1)
  }
}
z.reset()
assert.equal(z.verify(),0)
assert.equal(z.inspect(),0)
assert.ok(html.includes('278528        a.bin'))
assert.ok(!html.includes('@@'))
assert.ok(!html.includes('/nix/store/'))
console.log('PASS: 14 archive combinations, independent 7zz extraction, damage and reset')
