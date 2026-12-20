// One volatile archive per worker. Only file masks and the method cross the input boundary.
let z, archive
onmessage = async ({data}) => {
  if (data.module) {
    z = (await WebAssembly.instantiate(data.module, {})).exports
  }
  const {command, mask, method} = data
  switch (command) {
    case 'create': {
      const size = z.create(mask, method)
      if (!size) throw Error('Archive creation failed')
      archive = {size, mask, method, damaged:false, result:0}
      if (data.module) archive.result = z.verify()
      break
    }
    case 'flip':
      z.flip()
      archive.damaged = !archive.damaged
      archive.result = 0
      break
    case 'inspect':
      archive.count = z.inspect()
      break
    case 'verify':
      archive.result = z.verify()
      break
    default: throw Error('Invalid demo operation')
  }
  const header = new Uint8Array(z.memory.buffer,z.address(),16)
  postMessage({...archive, command, header})
}
