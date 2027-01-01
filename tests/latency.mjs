// Local, dependency-free transport and rendering check.
// GODOT=<console binary> node tests/latency.mjs [--headless]
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { createWriteStream, mkdirSync, mkdtempSync, writeFileSync } from 'node:fs'
import { createConnection, createServer } from 'node:net'
import { resolve } from 'node:path'
import { createInterface } from 'node:readline'
import { setTimeout as sleep } from 'node:timers/promises'

const loopback = '127.0.0.1'
const headless = process.argv.includes('--headless')
const profiles = (process.env.RRR_NET_RTT || '50,150,300').split(',').map(Number)
assert(profiles.every(ms => [50, 150, 300].includes(ms)))
const godot = process.env.GODOT || 'godot'
mkdirSync('build', { recursive: true })
const scratch = mkdtempSync(resolve('build/network-latency-'))

function listen(server) {
  return new Promise((port, reject) => {
    server.once('error', reject)
    server.listen(0, loopback, () => port(server.address().port))
  })
}

async function relay(upstreamPort, rtt, phase) {
  const connections = new Set()
  const observations = { up: [], down: [], closed: [] }
  let unavailableUntil = 0
  let serial = 0
  const server = createServer(front => {
    front.setNoDelay(true)
    front.pause()
    const connection = ++serial
    let back
    let disposed = false
    const timers = new Set()
    const dispose = () => {
      if (disposed) return
      disposed = true
      connections.delete(dispose)
      for (const timer of timers) clearTimeout(timer)
      front.destroy()
      back?.destroy()
    }
    function later(fn, ms) {
      const timer = setTimeout(() => {
        timers.delete(timer)
        fn()
      }, ms)
      timers.add(timer)
    }
    function forward(source, target, direction, base, jitter) {
      const queue = []
      let index = phase + connection
      function flush() {
        if (target.destroyed) return
        const now = performance.now()
        while (queue.length && queue[0].due <= now) {
          const sample = queue.shift()
          observations[direction].push(now - sample.received)
          target.write(sample.buffer)
        }
        if (queue.length) later(flush, Math.ceil(queue[0].due - now))
      }
      source.on('data', buffer => {
        const now = performance.now()
        // One timer per direction preserves byte order at equal deadlines.
        const due = Math.max(queue.at(-1)?.due ?? 0, now + base + jitter[index++ % jitter.length])
        queue.push({ received: now, due, buffer })
        if (queue.length === 1) later(flush, Math.ceil(due - now))
      })
    }
    function reportClose(endpoint, error) {
      if (disposed) return
      observations.closed.push({ connection, endpoint, error: error?.code ?? null })
      dispose()
    }
    connections.add(dispose)
    front.on('error', error => reportClose('client', error))
    front.on('close', () => reportClose('client'))
    const connect = () => {
      back = createConnection({ host: loopback, port: upstreamPort })
      back.setNoDelay(true)
      back.on('error', error => reportClose('server', error))
      back.on('close', () => reportClose('server'))
      forward(front, back, 'up', Math.round(rtt * 0.36), [0, 7, -4, 3, -6])
      forward(back, front, 'down', Math.round(rtt * 0.64), [9, -7, 2, -10, 5])
      front.resume()
    }
    const wait = unavailableUntil - performance.now()
    if (wait > 0) later(connect, Math.ceil(wait))
    else connect()
  })
  const port = await listen(server)
  return {
    port, observations,
    disconnect() {
      unavailableUntil = performance.now() + 900
      for (const dispose of connections) dispose()
    },
    close() {
      for (const dispose of connections) dispose()
      server.close()
    },
  }
}

function runGodot(label, rtt, script, options, extraEnv) {
  const appdata = resolve(scratch, `${rtt}-${label}`)
  mkdirSync(appdata)
  const child = spawn(godot, [
    ...options,
    '--path', 'game', '--script', `../tests/${script}`,
  ], {
    env: {
      ...process.env, APPDATA: appdata, LOCALAPPDATA: appdata,
      XDG_DATA_HOME: appdata, XDG_CONFIG_HOME: appdata, XDG_CACHE_HOME: appdata, ...extraEnv,
    },
    windowsHide: options.includes('--headless'),
  })
  const result = { child, label, errors: [], events: new Map(), code: null }
  const log = createWriteStream(resolve(appdata, 'process.log'))
  child.on('error', error => result.errors.push(String(error)))
  child.on('close', code => {
    log.end()
    result.code = code === null ? -1 : code
  })
  for (const stream of [child.stdout, child.stderr]) {
    createInterface({ input: stream }).on('line', line => {
      log.write(line + '\n')
      const mark = /^NET trace (\d) (\w+) (\d+) (\d+)$/.exec(line)
      if (mark) {
        const key = `${mark[1]}-${mark[2]}`
        if (result.events.has(key)) result.errors.push(`Duplicate trace ${key}`)
        result.events.set(key, { wall: Number(mark[3]), mono: Number(mark[4]) })
      } else if (line.startsWith('NET room ')) {
        result.room = line.slice('NET room '.length)
      } else if (line === 'NET client ready') {
        result.clientReady = true
      } else if (line === 'NET drop ready') {
        result.dropReady = true
      } else if (/^NET recovery \d+ \d+$/.test(line)) {
        result.recovered = true
        console.log(label, line)
      } else if (line.startsWith('NET finish ')) {
        result.finish = line.slice('NET finish '.length)
        console.log(label, line)
      } else if (line.startsWith('NET pass ')) {
        result.pass = true
        console.log(line)
      } else if (line.startsWith('Listening ')) {
        result.listening = true
      } else if (line.startsWith('NET ')) {
        console.log(label, line)
      } else if (line === 'ERROR: Failed to read the root certificate store.') {
        // The managed Windows test shell can deny certificate-store access.
        // This test uses only plain ws:// loopback sockets.
        console.log(label, line)
      } else if (/^\s*(SCRIPT ERROR|ERROR:|FAIL )/.test(line)) {
        result.errors.push(line)
      }
    })
  }
  return result
}

async function waitFor(children, ready, label, seconds) {
  const deadline = performance.now() + seconds * 1000
  while (performance.now() < deadline) {
    for (const proc of children) {
      assert.deepEqual(proc.errors, [], proc.label)
      assert(proc.code === null || proc.code === 0, `${proc.label} exit ${proc.code}`)
    }
    if (ready()) return
    await sleep(20)
  }
  assert.fail(`Timed out waiting for ${label}`)
}

function transition(from, to, sameProcess = false) {
  assert(from && to, 'missing trace event')
  const delta = (to.wall - from.wall) / 1000
  assert(delta >= 0, `non-monotonic wall clock or trace: ${delta}ms`)
  if (sameProcess) {
    const monotonic = (to.mono - from.mono) / 1000
    assert(Math.abs(delta - monotonic) < 5, 'wall and monotonic clocks diverged')
    return Math.round(monotonic * 10) / 10
  }
  return Math.round(delta * 10) / 10
}

function report(rtt, run, server, driver, navigator) {
  const event = (proc, name) => proc.events.get(`${run}-${name}`)
  const input = event(driver, 'input')
  const send = event(driver, 'send')
  const sim = event(server, 'simulation')
  const select = proc => {
    const receive = event(proc, 'receive')
    const frame = event(proc, 'frame')
    return {
      sim_to_receive_ms: transition(sim, receive),
      receive_to_frame_ms: headless ? null : transition(receive, frame, true),
      input_to_frame_ms: headless ? null : transition(input, frame, proc === driver),
    }
  }
  console.log(JSON.stringify({
    rtt_target_ms: rtt, run, driver: driver.label, renderer: headless ? 'headless' : 'window',
    input_to_send_ms: transition(input, send, true),
    send_to_sim_ms: transition(send, sim),
    driver_trace: select(driver), navigator_trace: select(navigator),
  }))
}

function describe(samples) {
  assert(samples.length > 0, 'empty transport sample')
  samples.sort((a, b) => a - b)
  return {
    n: samples.length,
    p50_ms: Math.round(samples[Math.floor(samples.length * 0.5)] * 10) / 10,
    p95_ms: Math.round(samples[Math.floor(samples.length * 0.95)] * 10) / 10,
  }
}

async function runProfile(rtt) {
  const children = []
  const relays = []
  const probe = createServer()
  const serverPort = await listen(probe)
  await new Promise(done => probe.close(done))
  try {
    const finishSignal = resolve(scratch, `${rtt}-finish`)
    const server = runGodot('server', rtt, 'latency_server.gd', ['--headless'], {
      GAME_PORT: String(serverPort), RRR_NET_FINISH_SIGNAL: finishSignal,
    })
    children.push(server)
    await waitFor(children, () => server.listening, 'server', 10)
    relays.push(await relay(serverPort, rtt, 0), await relay(serverPort, rtt, 2))
    function client(role, route, code = '') {
      const options = headless
        ? ['--headless']
        : ['--resolution', '768x360', '--position', role === 'host' ? '25,65' : '810,65']
      const proc = runGodot(role, rtt, 'latency_client.gd', options, {
        RRR_NET_ROLE: role, RRR_NET_ROOM: code, RRR_NET_URL: `ws://${loopback}:${route.port}/`,
      })
      children.push(proc)
      return proc
    }
    const host = client('host', relays[0])
    await waitFor(children, () => host.clientReady, 'host startup and renderer warmup', 75)
    await waitFor(children, () => host.room, 'host lobby', 20)
    const guest = client('guest', relays[1], host.room)
    await waitFor(children, () => guest.clientReady, 'guest startup and renderer warmup', 75)
    await waitFor(children, () => host.dropReady && guest.dropReady, 'both clients to enter disconnect check', 35)
    relays[1].disconnect()
    // The collision fixture can run only after both clients see a newer live
    // simulation tick. A wall-clock delay can expire before either peer sees it.
    await waitFor(children, () => host.recovered && guest.recovered, 'both clients to observe resumed play', 20)
    writeFileSync(finishSignal, '')
    await waitFor(children, () => host.code === 0 && guest.code === 0, 'both clients to exit', 45)
    assert(host.pass && guest.pass, 'missing client completion markers')
    assert(host.finish && host.finish === guest.finish, 'clients disagree on authoritative result')
    report(rtt, 1, server, host, guest)
    report(rtt, 2, server, guest, host)
    for (const [index, route] of relays.entries()) {
      console.log(JSON.stringify({
        rtt_target_ms: rtt, relay: index === 0 ? 'host' : 'guest',
        upstream: describe(route.observations.up), downstream: describe(route.observations.down),
      }))
    }
  } catch (error) {
    console.error(JSON.stringify({ rtt_target_ms: rtt, relay_closes: relays.map(route => route.observations.closed) }))
    throw error
  } finally {
    for (const proc of children) {
      if (proc.code === null) proc.child.kill()
    }
    for (const route of relays) route.close()
  }
}

console.log('Network latency logs', scratch)
for (const rtt of profiles) await runProfile(rtt)
console.log(`PASS two game clients, latency profiles ${profiles.join(',')}, rendered=${!headless}, reconnect, results, role swap, rematch`)
