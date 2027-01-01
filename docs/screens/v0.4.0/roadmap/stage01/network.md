# Stage 01 local response and recovery

The rendered run used two independent Godot 4.8.stable.official.6b1d9928d client processes and an isolated matching Godot server on Windows. Both client windows requested 768 × 360 at Low quality, 0.6 render scale and a 60 FPS cap. Godot reported OpenGL 3.3 Compatibility on the GeForce RTX 2050 with NVIDIA 617.42. The measured code was the stage 01 working tree descended from `ca97d858361fbb45e50c115b8744115fae47cce2`. The later spotlight warmup adjustment can affect time before joining. The samples begin after startup and warmup.

## Rendered response

All three profiles passed. Each profile started with the host driving, then changed the driver to the guest for a rematch. The harness severed the navigator's loopback transport once for each profile, verified that both clients saw a frozen run, restored the same seed and roles, and checked results, rematch motion, and room cleanup. A test-only authoritative collision ended the first round to make the results and rematch steps repeatable. Seeds were 1448573458 and 1688543889. The fixtures use the existing client, server and renderer paths. The command acts on an isolated server and independent profiles under `build/`.

| Nominal RTT (ms) | Driver | Input → send (ms) | Send → simulation (ms) | Simulation → receive, driver / navigator (ms) | Receive → drawn frame, driver / navigator (ms) | Input → drawn frame, driver / navigator (ms) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 50 | Host | 49.6 | 48 | 52 / 38 | 2.0 / 2.7 | 151.8 / 138 |
| 50 | Guest | 49.6 | 64 | 85 / 88 | 1.9 / 2.7 | 201.6 / 205 |
| 150 | Host | 49.5 | 68 | 132 / 133 | 2.3 / 2.9 | 252.0 / 253 |
| 150 | Guest | 49.5 | 87 | 114 / 116 | 2.3 / 2.6 | 251.9 / 255 |
| 300 | Host | 49.6 | 139 | 210 / 229 | 2.4 / 3.1 | 402.2 / 422 |
| 300 | Guest | 49.5 | 136 | 213 / 212 | 2.1 / 2.9 | 401.8 / 401 |

The input marker is a scripted throttle key in the production keyboard path, followed by the application send and the first server step observed with positive throttle and motion. Each client traces the first corresponding authoritative snapshot and the first Godot `frame_post_draw` with changed world position. Cross-process timings use the same host wall clock. Within a process the trace uses monotonic deltas, with a wall-clock consistency assertion. The frame callback measures the engine render boundary. Display scan-out and hardware input latency were unavailable. The harness suppresses desktop focus switching so both windows stay active. The separate client suite covers the game's focus pause behavior.

The TCP relay adds 36% upstream and 64% downstream delay with different deterministic jitter sequences, retains byte order, and records actual per-buffer queue times. Windows scheduling raised the observed leg medians above the nominal profile. These medians are reported separately from the application timings.

| Nominal RTT (ms) | Host upstream p50 / p95 (ms) | Host downstream p50 / p95 (ms) | Guest upstream p50 / p95 (ms) | Guest downstream p50 / p95 (ms) |
| --- | ---: | ---: | ---: | ---: |
| 50 | 25.0 / 35.0 | 42.3 / 50.1 | 25.1 / 36.2 | 41.6 / 50.0 |
| 150 | 60.2 / 70.8 | 100.5 / 116.4 | 60.6 / 70.5 | 100.3 / 115.9 |
| 300 | 114.0 / 127.8 | 200.0 / 213.4 | 114.8 / 124.2 | 199.8 / 214.2 |

Most additional response time appeared before the authoritative snapshot was received. The stage keeps server authority and existing online interpolation. These six response samples cover Windows loopback. The relay simulates directional latency, jitter and a temporary interruption. Individual packet loss, exported network clients, two physical devices and two independent WAN connections remain **NOT RUN** for this harness.

## Reproduce

```powershell
$env:GODOT="$HOME/GameDev/Godot/Godot_v4.8-stable_win64_console.exe"
node tests/latency.mjs
node tests/latency.mjs --headless
```

The rendered run completed with `PASS two game clients, latency profiles 50,150,300, rendered=true, reconnect, results, role swap, rematch`. Its local process traces are under `build/network-latency-uKao7J`. The Windows sandbox reported inaccessible root certificates, which this plain loopback WebSocket test does not use. All other Godot errors fail the run.

The baseline source also passed the functional headless 50 ms profile using isolated source and user data under `build/stage01-baseline/source`. A headless pass measures input, send, simulation and receipt.

A concurrent headless suite run exposed a harness race. The timed collision finished the run at tick 55, the host's frozen tick. The guest had frozen at tick 49 and reached the swap check through the results page. The fixture now waits for both clients to confirm a newer tick while still in a live round. This trigger runs after the measured first response, with the same authoritative collision and rematch paths.

The synchronized harness passed all three headless profiles against candidate source `b096ddb906f6fbf388ebbf11cd2dab5ee78e0164`. It exited 0 with `PASS two game clients, latency profiles 50,150,300, rendered=false, reconnect, results, role swap, rematch`. The new runner verifies identical result markers from both clients. The host observed live ticks 78, 83 and 96 after freezing at ticks 75, 80 and 95 respectively. The two result markers then agreed at ticks 83, 93 and 112. Summary and process logs are in `build/stage01-suite/latency-synchronized.log` and `build/network-latency-QCKOnS`.

## Final rendered verification

The final fixture uses a FIFO per relay direction, so equal timer deadlines preserve TCP byte order. It waits for a separate renderer-ready marker before checking lobby entry. The original 20-second lobby budget expired during cold renderer warmup before the relay received a connection. An earlier busy-host run also lost its guest before lobby entry. The available logs do not identify the cause of that earlier disconnect.

The final rendered matrix ran against the game and server sources in `8192074967a543c7fd101929b0b7d5c69f31de2f` on Windows with NVIDIA 621.47. All three profiles passed with both clients frozen on disconnect, resumed in the same run, agreeing on results, swapping roles and completing the rematch. The controller exited 0. The trace samples below start after startup and warmup.

| Nominal RTT (ms) | Driver | Input → send (ms) | Send → simulation (ms) | Simulation → receive, driver / navigator (ms) | Receive → drawn frame, driver / navigator (ms) | Input → drawn frame, driver / navigator (ms) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 50 | Host | 48.2 | 47 | 53 / 44 | 6.8 / 10.3 | 155.5 / 150 |
| 50 | Guest | 48.2 | 75 | 75 / 79 | 6.9 / 10.2 | 205.9 / 213 |
| 150 | Host | 47.8 | 84 | 116 / 105 | 6.7 / 4.9 | 254.8 / 242 |
| 150 | Guest | 32.6 | 79 | 121 / 127 | 3.6 / 3.7 | 236.4 / 242 |
| 300 | Host | 49.0 | 156 | 227 / 224 | 3.5 / 5.8 | 436.1 / 436 |
| 300 | Guest | 33.0 | 152 | 214 / 206 | 3.3 / 5.1 | 402.8 / 397 |

The output marker was `PASS two game clients, latency profiles 50,150,300, rendered=true, reconnect, results, role swap, rematch`. Local summary and per-process traces are in `build/stage01-final/latency-final-rendered.log` and `build/network-latency-AeNBpw/`.
