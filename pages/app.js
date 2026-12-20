const byId = id => document.getElementById(id)
const inputs = Array.from(document.querySelectorAll('#files input'))
const methods = Array.from(document.querySelectorAll('[data-method]'))
const commands = ['create','inspect','verify','flip','reset']
const fmt = n => n.toLocaleString('en-US')+' B'
let worker, promptUI, module7z, current, pending, method=1
const mask = () => inputs.reduce((m,input,i)=>m|(Number(input.checked)<<i),0)
const selected = m => inputs.filter((_,i)=>m&(1<<i))
const total = m => selected(m).reduce((s,input)=>s+Number(input.dataset.size),0)

function refresh() {
  const changed = current?.mask!==mask() || current?.method!==method
  for(const btn of methods) btn.setAttribute('aria-pressed',Number(btn.dataset.method)===method)
  byId('create').disabled = pending || !mask()
  for(const id of ['flip','verify','inspect']) byId(id).disabled = pending || changed
  byId('state').textContent = pending?'Working…':!mask()?'Select a file':changed?'Create to apply changes':'Local WebAssembly'
}
function show(lines) {
  promptUI.paint(lines)
  byId('text').textContent = lines.map(line=>line[1]).join('\n')
}
function receive({data:a}) {
  current=a
  pending=false
  const unpacked=total(a.mask)
  const change=(1-a.size/unpacked)*100
  const name=a.method?'LZMA2':'Copy'
  byId('size').textContent=fmt(a.size)
  byId('ratio').textContent=Math.abs(change).toFixed(1)+'% '+(change>=0?'smaller':'larger')
  byId('method').textContent=name
  document.querySelector('.bar span').style.width=Math.min(100,100-change)+'%'
  byId('summary').textContent=fmt(unpacked)+' input  →  '+fmt(a.size)+' archive'
  byId('flip').querySelector('span').textContent=a.damaged?'Undo flip':'Flip bit'
  const status=byId('verdict')
  status.dataset.kind=a.result<0?'bad':a.result===1?'ok':'wait'
  status.textContent=({'-2':'Read failed','-1':'CRC mismatch',1:'Verified',0:a.damaged?'Bit flipped':'Unchecked'})[a.result]
  const lines=[[33,'7z > '+a.command]]
  if(a.command==='inspect'){
    if(a.count){
      lines.push([32,a.count+' entries · '+name])
      for(const f of selected(a.mask))lines.push([0,f.value.padEnd(15)+fmt(Number(f.dataset.size))])
    }else lines.push([31,'Header rejected'])
  }else if(a.command==='flip'){
    lines.push([0,'Byte 12 · offset bit 0'],[0,'Now 0x'+a.header[12].toString(16).padStart(2,'0')],[33,'Run verify to check the CRC.'])
  }else{
    lines.push([0,'sample.7z · '+name+' · '+fmt(a.size)])
    if(a.result===1)lines.push([32,'CRC checks passed'],[32,'All names and bytes match.'])
    else if(a.result===-1)lines.push([31,'Start header CRC mismatch.'],[0,'Undo flip to repair.'])
    else if(a.result<0)lines.push([31,'Cannot read archive.'])
    else lines.push([0,'Try inspect or verify.'])
  }
  show(lines)
  refresh()
}
function fallback() {
  worker?.terminate()
  byId('workspace').hidden=true
  byId('fallback').hidden=false
  byId('state').textContent='Static example'
}
function reset() {
  worker?.terminate()
  inputs.forEach(f=>f.checked=true)
  method=1
  current=null
  pending=true
  refresh()
  const url=URL.createObjectURL(new Blob([byId('worker').textContent],{type:'text/javascript'}))
  try{ worker=new Worker(url) }finally{ URL.revokeObjectURL(url) }
  worker.onmessage=receive
  worker.onerror=fallback
  worker.postMessage({module:module7z,command:'create',mask:mask(),method})
}
function run(command) {
  if(command==='reset'){reset();return}
  if(!commands.includes(command)){show([[33,'Try create, inspect, verify,'],[33,'flip or reset.']]);return}
  if(byId(command).disabled){
    show([[33,pending?'Working…':!mask()?'Select a source file.':'Create the archive first.']])
    return
  }
  pending=true
  refresh()
  worker.postMessage({command,mask:mask(),method})
}
async function load() {
  const bytes=Uint8Array.from(atob(byId('kernel').textContent),c=>c.charCodeAt(0))
  module7z=await WebAssembly.compile(bytes)
  promptUI=await openPrompt(byId('tty'),run)
  for(const button of methods)button.onclick=()=>{method=Number(button.dataset.method);refresh()}
  for(const input of inputs)input.onchange=refresh
  for(const id of commands)byId(id).onclick=()=>run(id)
  byId('workspace').hidden=false
  byId('fallback').hidden=true
  reset()
  if(matchMedia('(min-width: 900px) and (pointer:fine)').matches && !location.hash && document.activeElement===document.body){
    promptUI.focus()
  }
}
load().catch(fallback)
