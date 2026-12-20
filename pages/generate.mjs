import fs from 'node:fs'
import {execFileSync} from 'node:child_process'
import assert from 'node:assert/strict'

const [kernel,out,ref,count,elm] = process.argv.slice(2)
const read = path => fs.readFileSync(path,'utf8')
const repo = 'https://github.com/pmarreck/z7z'
const root = 'https://pmarreck.github.io/z7z/'
const rev = count && ref ? 'r'+count+'-'+ref.slice(0,6) : 'Local preview'
const source = ref || 'yolo'
const md=read('README.md')
const paragraphs=md.split('\n\n')
const lead=paragraphs.find(p=>p.startsWith('Check a 7z archive'))
const evidence=paragraphs.find(p=>p.includes('LZMA2 verification benchmark'))
const example=md.match(/```console\n\$ (.+)\n([\s\S]+?)\n```/)
assert.ok(lead && evidence && example, 'missing README opening, CLI example or measurement')
const wasm=fs.readFileSync(kernel)
const z=new WebAssembly.Instance(new WebAssembly.Module(wasm)).exports
const n=z.create(7,1)
assert.equal(z.verify(),1)
const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('"','&quot;')
const markup=p=>execFileSync('pandoc',['-f','gfm','-t','html5','--wrap=none'],{input:p,encoding:'utf8'})
const sizes = [0,1,2].map(i=>z.lengthOf(i))
const total=sizes.reduce((sum,size)=>sum+size,0)
const icon=name=>read('icons/icons/'+name+'.svg').replace('<svg','<svg aria-hidden="true"')
const svg=source=>'url("data:image/svg+xml;base64,'+Buffer.from(source).toString('base64')+'")'
const icons=['file-text','table','file-json','archive','rotate-ccw','square','files','shield-check','zap','terminal']
const media=icons.map(name=>'.icon-'+name+'{mask-image:'+svg(icon(name))+'}').join('\n')
const metadata={schema:1,kind:'guide',title:'z7z archive lab',revision:ref||null,build:rev,
  sources:[repo+'/blob/'+source+'/README.md'],demo:'archive',language:'en'}
const licenses = [
  'z7z and bzip2z (MIT)\n'+read('LICENSE'),
  'Zig and Ghostty (MIT)\n'+read('LICENSE').replace(/^Copyright.*$/m,'Copyright (c) Zig contributors\nCopyright (c) 2024 Mitchell Hashimoto, Ghostty contributors'),
  'ghostty-web 0.4.0\n'+read('ghostty/LICENSE'),
  'Lucide 0.468.0\n'+read('icons/LICENSE'),
  'Elm packages\n'+read(elm+'/notices')
]
const pieces={
  META:JSON.stringify(metadata).replaceAll('<','\\u003c'),
  ROOT:root,URL:root+'README.html',DESCRIPTION:escape(lead),REPO:repo,REF:source,REV:rev,
  LEAD:markup(lead), EXAMPLE:'Static example · '+total.toLocaleString('en-US')+' B of sample data → '+n+' B with LZMA2. The archive passed verification and all three files matched byte for byte.',
  CONSOLE:escape('$ '+example[1]+'\n'+example[2]),
  EVIDENCE:markup(evidence.replace('](tests/',']('+repo+'/blob/'+source+'/tests/')),
  KERNEL:wasm.toString('base64'),LICENSE:escape(licenses.join('\n')),
  GHOSTTY:read('ghostty/dist/ghostty-web.umd.cjs'),TERMINAL:read('pages/terminal.js'),
  APP:read('pages/app.js'),WORKER:read('pages/worker.js'),CSS:read('pages/style.css'),
  MARK:read('pages/mark.svg'),ART:read('pages/stack.svg'),SIZES:JSON.stringify(sizes),
  MEDIA:media+'\n.stack{background-image:'+svg(read('pages/stack.svg'))+'}',
  ELM:read(elm+'/elm.min.js').replaceAll(/<\/script/gi,'<\\/script')
}
// @big_o {"function":"pages::render","id":"template","n":"template bytes plus inserted bytes","work":"output bytes","model":"O(n)"}
function render(template) {
  return template.replace(/@@([A-Za-z-]+)@@/g,(_,key)=>pieces[key]??icon(key))
}
const html=render(read('pages/page.html'))
for(const file of ['README.html','index.html'])fs.writeFileSync(out+'/'+file,html)
fs.writeFileSync('preview.svg',`<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630">
  <rect width="1200" height="630" fill="#eff8f6"/>
  <g transform="translate(75 95)">${pieces.MARK.replace('<svg','<svg width="90" height="90"')}</g>
  <g font-family="DejaVu Sans" fill="#172735" font-weight="bold">
    <text x="185" y="169" font-size="74">z7z</text>
    <text x="75" y="320" font-size="74">7z archive lab</text>
    <text x="75" y="405" font-size="36" fill="#006d64">Create · Inspect · Verify</text>
    <text x="75" y="482" font-size="32" font-weight="normal">3 files · ${total} B → ${n} B</text>
  </g>
  <g transform="translate(680 120)">${pieces.ART.replace('<svg','<svg width="460" height="370"')}</g>
</svg>`)
