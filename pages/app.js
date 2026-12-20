// Elm owns the UI. This adapter only marshals worker messages and lifetimes.
{
  const byId = id => document.getElementById(id)
  const app = Elm.Main.init({node:byId('app'), flags:JSON.parse(byId('sizes').textContent)})
  let worker
  function stop() {
    worker?.terminate()
    worker = null
  }
  function dispatch(request) {
    const {id,action} = request
    const fail = () => {
      stop()
      app.ports.response.send({kind:'error',id,message:'Archive engine unavailable.'})
    }
    try {
      if (action==='reset' || action==='cancel') stop()
      if (action==='cancel') return
      if (action==='reset') {
        if (typeof WebAssembly==='undefined') return fail()
        const url=URL.createObjectURL(new Blob([byId('worker').textContent],{type:'text/javascript'}))
        try {worker=new Worker(url)} finally {URL.revokeObjectURL(url)}
        const current = worker
        current.onmessage = ({data})=>{
          if (worker===current) app.ports.response.send(data)
        }
        const bytes=Uint8Array.from(atob(byId('kernel').textContent), c=>c.charCodeAt(0))
        worker.postMessage({...request,bytes},[bytes.buffer])
      } else {
        worker.postMessage(request)
      }
      const current=worker
      current.onerror=current.onmessageerror=()=>{ if(current===worker) fail() }
    } catch {fail()}
  }
  app.ports.request.subscribe(dispatch)
  window.addEventListener('pagehide',event=>{
    if (!event.persisted) {
      app.ports.request.unsubscribe(dispatch)
      stop()
      document.getElementById('tty')?.dispose()
    }
  })
}
