// Run with the APK open at the empty join keypad, 1200x540, in the RRR35 test AVD.
import {execFileSync} from 'node:child_process'
import {setTimeout as delay} from 'node:timers/promises'
import assert from 'node:assert/strict'
import {mkdirSync} from 'node:fs'
mkdirSync('build',{recursive:true})
const adb=(...args)=>execFileSync('adb',['-s','emulator-5584',...args],{encoding:'utf8',timeout:15000})
assert.equal(adb('emu','avd','name').split(/\r?\n/)[0].trim(),'RRR35')
const tap=async(x,y)=>{adb('shell','input','tap',String(x),String(y));await delay(900)}
const ws=new WebSocket('wss://road-production-1115a32b.up.railway.app/')
let session,code,seq=0,state
const send=(op,data={})=>ws.send(JSON.stringify({op,session,seq:++seq,...data}))
ws.onopen=()=>send('create',{ver:1})
ws.onmessage=({data})=>{
  const m=JSON.parse(data)
  if(m.session) ({session,code}=m)
  else state=m
}
async function until(test,label){
  for(let i=0;i<160;i++){
    if(test()) return
    await delay(150)
  }
  throw new Error(label)
}
const heartbeat=setInterval(()=>{if(session && ws.readyState===1) send('ping')},2000)
try {
  await until(()=>code,'create')
  for(const digit of code){
    const i=digit==='0'?10:Number(digit)-1
    await tap(100+114*(i%3),167+68*Math.floor(i/3))
  }
  await tap(325,370)
  await until(()=>state?.ready?.length===2,'Android join')
  console.log('Android joined production WSS')
  send('ready')
  await delay(2500)
  await tap(190,300)
  await until(()=>state.ready.every(Boolean),'Android ready')
  send('start')
  await until(()=>state.mode==='run','shared run')
  await delay(4000)
  for(let i=0;i<22;i++){
    send('drive',{w:0,p:1})
    await delay(90)
  }
  assert(state.state.dist>1)
  console.log('Shared ride distance',state.state.dist)
  await delay(3000)
  adb('shell','screencap','-p','/data/local/tmp/ride.png')
  adb('pull','/data/local/tmp/ride.png','build/android-ride.png')
  await delay(3000)
  send('leave')
  await until(()=>state.error==='closed','room cleanup')
} finally {
  clearInterval(heartbeat)
  ws.close()
}
