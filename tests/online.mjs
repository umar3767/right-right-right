import { fork } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { setTimeout as sleep } from 'node:timers/promises'
import assert from 'node:assert/strict'
const url = process.env.ROAD_URL || 'wss://road-production-1115a32b.up.railway.app/'
if (process.send) {
  let ws, session, token, code, seq=0
  process.on('message', async ({op, ...data}) => {
    if (op==='drop') return ws.close()
    if (['create','resume','join'].includes(op)) {
      ws=new WebSocket(url)
      ws.onopen=()=>ws.send(JSON.stringify({op,ver:1,code,token,...data}))
      ws.onerror=e=>process.send({error:e.message})
      ws.onmessage=({data})=>{
        const m=JSON.parse(data)
        if (m.session) ({session,token,code}=m)
        else process.send(m)
      }
    } else {
      await sleep(85)
      ws.send(JSON.stringify({session,seq:++seq,op,...data}))
    }
  })
} else {
  const children=[]
  function client(){
    const p=fork(fileURLToPath(import.meta.url))
    children.push(p)
    p.on('message',m=>p.state=m)
    return p
  }
  async function until(p, f, label){
    for (let i=0;i<180;i++){
      if(p.state && f(p.state)) return p.state
      if(p.state?.error) throw new Error(label+' '+p.state.error)
      await sleep(60)
    }
    throw new Error('timeout '+label)
  }
  try {
    const a=client(), b=client(), c=client()
    a.send({op:'create'})
    const {code}=await until(a,m=>m.mode==='lobby','create')
    b.send({op:'join',code})
    await until(b,m=>m.slot===1,'join')
    c.send({op:'join',code})
    await until(c,m=>m.error==='full','third')
    a.send({op:'ready'})
    b.send({op:'ready'})
    await until(a,m=>m.ready.every(Boolean),'ready')
    a.send({op:'start'})
    await until(a,m=>m.mode==='run','driver start')
    await until(b,m=>m.mode==='run','start')
    assert.equal(a.state.state.seed,b.state.state.seed)
    b.send({op:'drive',w:1,p:1})
    await sleep(450)
    assert.equal(a.state.state.dist,0)
    for(let i=0;i<7;i++){a.send({op:'drive',w:0,p:1});await sleep(80)}
    await until(b,m=>m.state.dist>0.3,'movement')
    b.send({op:'drop'})
    const stop=await until(a,m=>m.wait,'freeze')
    await sleep(550)
    assert.equal(a.state.state.tick,stop.state.tick)
    b.state=null
    b.send({op:'resume'})
    await until(b,m=>!m.wait && m.state.tick>stop.state.tick,'resume')
    assert.equal(b.state.slot,1)
    assert.equal(b.state.state.seed,stop.state.seed)
    a.send({op:'leave'})
    await until(b,m=>m.error==='closed','cleanup')
    console.log('PASS separate clients, 85ms command delay, role isolation, third denied, motion, disconnect, freeze, resume, cleanup')
  } finally {
    for (const c of children) c.kill()
  }
}
