// The Elm element owns the text and insertion cell. Only the canvas and
// Ghostty's keyboard input live inside this custom element.
const paper = [25,53,73]
const gold = [249,200,89]
const prefix = '7z > '
const mix = (a,b,t) => a.map((v,i)=>Math.round(v+(b[i]-v)*t))

class ArchiveTerminal extends HTMLElement {
  set screen(next) {
    this.model=next
    if (this.term) this.paint()
  }

  emit(type,detail) {
    this.dispatchEvent(new CustomEvent('terminal-'+type,{detail}))
  }

  connectedCallback() {
    this.start().catch(()=>{
      this.dispose()
      this.emit('error','The terminal could not start. The static example is still available.')
    })
  }

  async start() {
    await GhosttyWeb.init()
    await document.fonts?.ready
    if (!this.isConnected) return
    // Ghostty's default focus() also schedules a second focus. Only the page
    // may request initial focus; canvas clicks still target the keyboard.
    class Terminal extends GhosttyWeb.Terminal {
      focus() {}
    }
    const term=new Terminal({
      cols:32, rows:9, fontSize:14, scrollback:0, cursorBlink:false,
      fontFamily:getComputedStyle(this).getPropertyValue('--mono').trim(),
      theme:{background:'#193549',foreground:'#fff',green:'#9eff80',yellow:'#ffdc61',red:'#ff9784',cursor:'#f9c859'}
    })
    term.open(this)
    this.term=term
    this.querySelector('textarea')?.setAttribute('aria-label','Archive demo command')
    const controller=new AbortController()
    this.listeners=controller
    const {signal}=controller
    this.addEventListener('paste',event=>{
      event.preventDefault()
      event.stopImmediatePropagation()
      this.emit('paste',(event.clipboardData?.getData('text/plain')??'').slice(0,96))
    },{capture:true,signal})
    this.input=term.onData(data=>this.emit('keys',data.slice(0,256)))
    const motion=matchMedia('(prefers-reduced-motion: reduce)')
    const sync=()=>{
      this.pulsing=!motion.matches && !document.hidden && document.hasFocus() && this.matches(':focus-within')
      this.epoch=performance.now()
    }
    this.addEventListener('focusin',sync,{signal})
    this.addEventListener('focusout',sync,{signal})
    window.addEventListener('focus',sync,{signal})
    window.addEventListener('blur',sync,{signal})
    document.addEventListener('visibilitychange',sync,{signal})
    motion.addEventListener('change',sync,{signal})
    sync()
    // Ghostty Web 0.4 paints on every animation frame. Replace only the
    // cursor pass, not the canvas or selection, and never start its timer.
    term.renderer.renderCursor=(x,y)=>this.cell(x,y)
    this.observer=new ResizeObserver(()=>this.fit())
    this.observer.observe(this)
    this.fit()
    if (matchMedia('(min-width: 900px) and (pointer:fine)').matches &&
        !location.hash && document.activeElement===document.body) this.focus({preventScroll:true})
  }

  cell(x,y) {
    const renderer=this.term.renderer
    if (renderer.isInSelection(x,y)) return
    const now=performance.now()
    if (x!==this.x || y!==this.y) {
      this.x=x
      this.y=y
      this.epoch=now
    }
    const u=this.pulsing ? Math.abs(1-((now-this.epoch)%1000)/500) : 1
    const strength=u*u*(3-2*u)
    const {ctx,metrics}=renderer
    ctx.save()
    ctx.fillStyle='rgb('+mix(paper,gold,strength).join(',')+')'
    ctx.fillRect(x*metrics.width,y*metrics.height,metrics.width,metrics.height)
    const cell=renderer.currentBuffer.getLine(y)?.[x]
    if (cell?.codepoint>32) {
      const [fg_r,fg_g,fg_b]=mix([255,255,255],paper,strength)
      renderer.renderCellText({...cell,fg_r,fg_g,fg_b},x,y)
    }
    ctx.restore()
  }

  fit() {
    const width=this.term.renderer.getMetrics().width
    const columns=Math.max(20,Math.min(300,Math.floor(this.clientWidth/width)))
    if (this.model.columns!==columns) this.emit('fit',columns)
    else this.paint()
  }

  paint() {
    const {columns,command,lines,input,row,column,failed}=this.model
    const term=this.term
    if (term.cols!==columns) term.resize(columns,term.rows)
    const output=[]
    const append=(line,color)=>{
      for(let i=0;i<line.length;i+=columns) {
        output.push('\x1b['+color+'m'+line.slice(i,i+columns)+'\x1b[0m')
      }
    }
    append(prefix+command,33)
    for(const message of lines) append(message,failed?31:32)
    const inputRows=1+Math.floor((input.length+prefix.length)/columns)
    const visible=output.slice(-(term.rows-inputRows))
    const text=[...visible,'\x1b[33m'+prefix+'\x1b[0m'+input].join('\r\n')
    const frame='\x1b[2J\x1b[H'+text+'\x1b['+(1+visible.length+row)+';'+(column+1)+'H'
    if (frame===this.last && columns===this.cols) return
    this.last=frame
    this.cols=columns
    this.epoch=performance.now()
    term.write(frame)
  }

  disconnectedCallback() {this.dispose()}

  dispose() {
    this.observer?.disconnect()
    this.listeners?.abort()
    this.input?.dispose()
    this.term?.dispose()
    this.term=null
  }
}
customElements.define('archive-terminal',ArchiveTerminal)
