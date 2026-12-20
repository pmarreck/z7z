// A small line editor for a closed command vocabulary. No shell or command expansion.
async function openPrompt(container, onLine) {
  await GhosttyWeb.init()
  // Ghostty's open() calls focus twice, including a deferred call. The page
  // owns initial focus so a phone or a deep link keeps its scroll position.
  class PromptTerminal extends GhosttyWeb.Terminal {
    focus() {
      if (this.opened) container.focus({preventScroll:true})
    }
  }
  const term = new PromptTerminal({
    cols:32, rows:6, fontSize:14, scrollback:0,
    fontFamily:'"Berkeley Mono", "DejaVu Sans Mono", monospace',
    theme:{background:'#193549',foreground:'#fff',green:'#9eff80',yellow:'#ffdc61',red:'#ff9784',cursor:'#f9c859'}
  })
  term.open(container)
  term.opened=true
  // Ghostty accepts keys on either the host or its internal textarea.
  function syncCursor() {
    term.options.cursorBlink = document.hasFocus() && container.matches(':focus-within')
  }
  container.addEventListener('focusin',syncCursor)
  container.addEventListener('focusout',syncCursor)
  window.addEventListener('focus',syncCursor)
  window.addEventListener('blur',syncCursor)
  syncCursor()
  container.setAttribute('aria-label','Archive demo prompt')
  container.querySelector('textarea')?.setAttribute('aria-label','Archive demo command')
  let line='', last=[]
  function paint(lines) {
    last=lines
    line=''
    term.clear()
    term.write('\x1b[2J\x1b[H')
    for(const [color,message] of lines) term.writeln('\x1b['+color+'m'+message+'\x1b[0m')
    term.write('\x1b[33m7z > \x1b[0m')
  }
  function fit() {
    const cols=Math.max(24,Math.floor(container.clientWidth/9))
    if(cols!==term.cols){term.resize(cols,6);paint(last)}
  }
  fit()
  new ResizeObserver(fit).observe(container)
  term.onData(data=>{
    if(data.includes('\x1b'))return
    for(const c of data.slice(0,32)){
      if(c==='\r'||c==='\n'){
        const command=line.trim().toLowerCase()
        line=''
        onLine(command)
        return
      }
      if(c==='\x7f'||c==='\b'){
        if(line){line=line.slice(0,-1);term.write('\b \b')}
      }else if(/[ -~]/.test(c)&&line.length<16){line+=c;term.write(c)}
    }
  })
  return {paint, focus:()=>term.focus()}
}
