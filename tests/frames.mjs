// Only the local, temporary integration server receives synthetic invalid frames.
import assert from 'node:assert/strict'
import {setTimeout as sleep} from 'node:timers/promises'
const url = 'ws://127.0.0.1:9080'
async function rejected(payload, expected) {
  let message
  const closed = await new Promise((resolve,reject)=>{
    const ws=new WebSocket(url)
    const timer=setTimeout(()=>{ws.close();reject(new Error('no policy close'))},4000)
    ws.onopen=()=>ws.send(payload)
    ws.onmessage=event=>{message=JSON.parse(event.data)}
    ws.onclose=event=>{clearTimeout(timer);resolve(event.code)}
    ws.onerror=reject
  })
  assert.equal(closed,1008)
  if(expected) assert.equal(message?.error,expected)
}
await rejected('{')
await rejected('[]')
await rejected(new Uint8Array(5))
await rejected(' '.repeat(770))
await rejected(JSON.stringify({op:'create',ver:1}),'version')
await rejected(JSON.stringify({op:'create',ver:2}),'version')
await rejected(JSON.stringify({op:'create',ver:3}),'version')
await rejected(JSON.stringify({op:'join',ver:4,code:'xx'}),'code')
await rejected(JSON.stringify({op:'join',ver:4,code:[]}),'code')
const ws=new WebSocket(url)
let closed=false
ws.onopen=()=>ws.send(JSON.stringify({op:'create',ver:4}))
ws.onmessage=async ({data})=>{
  const {session}=JSON.parse(data)
  if(session) for(let seq=1;seq<=104 && ws.readyState===1;seq++) {
    ws.send(JSON.stringify({op:'ping',session,seq}))
    if(seq%8===0) await sleep(40)
  }
}
ws.onclose=({code})=>closed=code
for(let i=0;i<50 && !closed;i++) await sleep(100)
ws.close()
assert.equal(closed,1008,'rate limit')
console.log('PASS local malformed, binary, oversized, version, code, rate')
