// The only writable file is the bounded archive inside the Wasm instance.
let z, size, damaged, result
onmessage = async ({data:{id,action,mask,method,bytes}}) => {
  try {
    if (!Number.isSafeInteger(id) || !Number.isInteger(mask) || mask<1 || mask>7 || ![0,1].includes(method)) {
      throw Error('Invalid archive parameters')
    }
    let detail = 0
    switch(action) {
      case 'reset':
        z = (await WebAssembly.instantiate(bytes,{})).instance.exports
        // Fall through to create the first archive using the same operation.
      case 'create':
        size = z.create(mask,method)
        if (!size) throw Error('Archive creation failed')
        damaged = false
        result = action==='reset' ? z.verify() : 0
        break
      case 'flip':
        z.flip()
        damaged = !damaged
        result = 0
        detail = new Uint8Array(z.memory.buffer,z.address()+12,1)[0]
        break
      case 'inspect':
        detail = z.inspect()
        break
      case 'verify':
        result = z.verify()
        break
      default:
        throw Error('Unknown archive operation')
    }
    postMessage({id,kind:'result',size,damaged,result,detail})
  } catch {
    postMessage({id,kind:'error',message:'Archive engine failed.'})
  }
}
