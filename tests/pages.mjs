import assert from 'node:assert/strict'
import {readFileSync, existsSync, writeFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {join} from 'node:path'
import {runInNewContext} from 'node:vm'

const [site, scratch] = process.argv.slice(2)
assert.ok(existsSync(join(site, 'README.html')), 'missing interactive README')
const html = readFileSync(join(site, 'README.html'), 'utf8')
assert.ok(html.includes('xattr_stream LineEditor v1\nMIT License\n\nCopyright (c) 2025 Peter Marreck'), 'missing shared editor notice')
const footer = html.match(/<footer>([\s\S]*?)<\/footer>/)?.[1] ?? ''
assert.ok(footer.includes('<a href="https://usgraphics.com/products/berkeley-mono">Berkeley Mono</a> by U.S. Graphics Company.'), 'missing font credit')
const mono = html.match(/--mono:\s*([^;}]+)/)?.[1]
assert.equal(mono,'"Berkeley Mono", ui-monospace, monospace')
// Ghostty focuses an absolutely positioned textarea on mouse down. Without a
// local containing block that scrolls the page to the origin mid-selection.
assert.ok(/#tty\s*\{[^}]*\bposition\s*:\s*relative\b/.test(html), 'anchor the keyboard input to the prompt')

// Supply a controlled clock and inspect the color sent to the cursor pass.
const window = new EventTarget()
const document = new EventTarget()
let active=true, inside=true, now=0, Host, color
const motion = new EventTarget()
document.hasFocus=()=>active
class Terminal {
  constructor(config) {
    this.cols=config.cols
    this.rows=config.rows
    this.options=config
    this.renderer={
      getMetrics:()=>({width:9}), metrics:{width:9,height:15},
      isInSelection:()=>false, currentBuffer:{getLine:()=>[]},
      ctx:{save(){},restore(){},fillRect(){color=this.fillStyle}}
    }
  }
  open() {this.focus();queueMicrotask(()=>this.focus())}
  onData() {}
  write(frame) { this.frame=frame }
  dispose() {}
}
const scripts=Array.from(html.matchAll(/<script>([\s\S]*?)<\/script>/g),m=>m[1])
const prompt=scripts.find(s=>s.includes("class ArchiveTerminal"))
assert.ok(prompt, 'missing terminal adapter')
runInNewContext(prompt, {
  window, document, performance:{now:()=>now}, AbortController,
  getComputedStyle:()=>({getPropertyValue:name=>name==='--mono'?mono:''}),
  HTMLElement:EventTarget, customElements:{define:(_,ctor)=>{Host=ctor}},
  GhosttyWeb:{init:async()=>{}, Terminal}, matchMedia:()=>motion,
  ResizeObserver:class { observe() {} disconnect() {} }
})
const host = new Host()
host.matches = selector => selector === ':focus-within' && inside
host.querySelector = () => null
host.clientWidth = 288
host.isConnected=true
host.screen={prefix:'7z > ',columns:32,command:'verify',lines:['OK'],input:'verfy',row:0,column:8,failed:false}
await host.start()
assert.equal(host.term.options.fontFamily,mono)
assert.equal(host.term.options.cursorBlink,false,'no competing Ghostty timer')
assert.ok(host.term.frame.endsWith('\x1b[3;9H'),'paint the real insertion cell')
function sample(offset,x=8){
  now+=offset
  host.term.renderer.renderCursor(x,2)
  return color
}
const full='rgb(249,200,89)', half='rgb(137,127,81)', bare='rgb(25,53,73)'
assert.deepEqual([0,250,250,250,250].map(t=>sample(t)),[full,half,bare,half,full])
assert.equal(sample(500),bare)
for(const [target,event,focused,within] of [
  [window,'blur',false,true], [window,'focus',true,true],
  [host,'focusout',true,false], [window,'focus',true,false],
  [host,'focusin',true,true], [window,'blur',false,true],
  [host,'focusin',false,true], [window,'focus',true,true],
]){
  active=focused
  inside=within
  target.dispatchEvent(new Event(event))
  assert.equal(sample(0),full,event)
  assert.equal(sample(500),active && inside ? bare : full,event)
}
assert.equal(sample(0,9),full,'movement restarts the pulse')
document.hidden=true
document.dispatchEvent(new Event('visibilitychange'))
assert.equal(sample(500,9),full)
document.hidden=false
document.dispatchEvent(new Event('visibilitychange'))
assert.equal(sample(500,9),bare)
motion.matches=true
motion.dispatchEvent(new Event('change'))
assert.equal(sample(500,9),full)
host.dispose()
console.log('PASS: insertion cell, pulse, focus, visibility and reduced motion')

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
