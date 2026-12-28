// Exercise the real server clock and a lost connection. Local test only.
import assert from 'node:assert/strict'
import {setTimeout as delay} from 'node:timers/promises'

const url='ws://127.0.0.1:9080'
const clients=[]
function connect(op,data={}){
  const ws=new WebSocket(url)
  const client={ws}
  clients.push(client)
  ws.onopen=()=>ws.send(JSON.stringify({op,ver:2,...data}))
  ws.onmessage=event=>{
    const m=JSON.parse(event.data)
    if(m.session) client.auth=m
    else client.state=m
  }
  ws.onclose=()=>client.closed=true
  return client
}
async function until(predicate,label,ms=5000){
  const start=performance.now()
  while(!predicate()){
    assert(performance.now()-start<ms,label)
    await delay(50)
  }
}
let heartbeat
try {
  const a=connect('create')
  await until(()=>a.auth,'create')
  const {code,session}=a.auth
  const b=connect('join',{code})
  await until(()=>b.auth && a.state?.ready.length===2,'join')
  let seq=0
  heartbeat=setInterval(()=>{
    if(a.ws.readyState===WebSocket.OPEN)
      a.ws.send(JSON.stringify({op:'ping',session,seq:++seq}))
  },1500)
  b.ws.close()
  await until(()=>a.state.wait,'missing partner')
  const since=performance.now()
  await delay(28500)
  assert(!a.closed && a.state.wait,'room removed too soon')
  await until(()=>a.closed,'room did not expire',8000)
  const duration=performance.now()-since
  const old=connect('resume',{code,token:b.auth.token})
  await until(()=>old.closed,'expired resume remained open')
  assert.equal(old.state?.error,'code')
  console.log('PASS room expired and old token rejected, observed ms',Math.round(duration))
} finally {
  clearInterval(heartbeat)
  for(const c of clients) c.ws.close()
}
