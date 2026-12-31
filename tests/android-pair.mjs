// Run with the APK open at the empty join keypad, 1200x540, in the RRR35 test AVD.
import {execFileSync} from 'node:child_process'
import {setTimeout as delay} from 'node:timers/promises'
import assert from 'node:assert/strict'
import {mkdirSync} from 'node:fs'
mkdirSync('build',{recursive:true})
const adb=(...args)=>execFileSync('adb',['-s','emulator-5584',...args],{encoding:'utf8',timeout:15000})
assert.equal(adb('emu','avd','name').split(/\r?\n/)[0].trim(),'RRR35')
const tap=async(x,y)=>{adb('shell','input','tap',String(x),String(y));await delay(900)}
const ws=new WebSocket('wss://road-rc4-candidate.up.railway.app/')
let session,code,seq=0,state
const send=(op,data={})=>ws.send(JSON.stringify({op,session,seq:++seq,...data}))
ws.onopen=()=>send('create',{ver:4})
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
    await tap(105+124*(i%3),177+70*Math.floor(i/3))
  }
  await tap(352,384)
  await until(()=>state?.ready?.length===2,'Android join')
  console.log('Android joined v4 public WSS')
  send('ready')
  await delay(2500)
  await tap(190,315)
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
  adb('pull','/data/local/tmp/ride.png','build/040rc2-android-ride.png')
  if(process.argv.includes('--resume')){
    await tap(620,360)
    await tap(1140,216)
    adb('shell','input','swipe','820','280','735','240','420')
    await delay(600)
    adb('shell','screencap','-p','/data/local/tmp/map.png')
    adb('pull','/data/local/tmp/map.png','build/040rc2-android-map.png')
    adb('shell','input','keyevent','BACK')
    await delay(1100)
    assert(!state.paused[1])
    await tap(80,414)
    await until(()=>state.warn==='left','navigator message')
    const pid=adb('shell','pidof','games.rrr.right.preview040rc2').trim()
    adb('shell','input','keyevent','HOME')
    await until(()=>state.paused?.[1] || state.wait,'background pause')
    const tick=state.state.tick
    await delay(12500)
    assert.equal(state.state.tick,tick)
    const disconnected=state.wait
    adb('shell','am','start','-W','-n','games.rrr.right.preview040rc2/com.godot.game.GodotAppLauncher')
    await until(()=>!state.wait && state.paused?.[1],'return paused')
    assert.equal(adb('shell','pidof','games.rrr.right.preview040rc2').trim(),pid)
    await delay(1800)
    adb('shell','screencap','-p','/data/local/tmp/return.png')
    adb('pull','/data/local/tmp/return.png','build/040rc2-android-return.png')
    await tap(600,221)
    await until(()=>!state.paused[1] && state.state.tick>tick,'resume shared run')
    console.log('PASS manual warning, Home, frozen tick, same process, resume. Socket dropped:',disconnected)
  }
  await delay(3000)
  send('leave')
  await until(()=>state.error==='closed','room cleanup')
} finally {
  clearInterval(heartbeat)
  ws.close()
}
