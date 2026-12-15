# Existing-game checks

Run from the repository root with Python 3.11 or newer. The first two commands use the standard library only and run in the existing offline checks.

```powershell
python -B -m tools.performance.contract
python -B -m unittest discover -s tools/performance -t .
```

The contract reads the actual Sprint time table, its 324 prompts, controller names, the answer-key ledger and the canonical IDs. It refuses to pass a missing key, retired target, numeric recall deadline or untested template family. Test file presence proves wiring only. Run the Godot suites to exercise generated instances. Run has no curriculum prompts. The stock screens share one ledger. Reaction, route and memory activities use a separate set of diagnostic IDs.

## Local GPU run

Work on a copy of the complete game under a fresh directory, for example `D:\FLUX-bench\before\outputs\Aufstieg-Spielprojekt`. Copy the imported assets too or use a clean Godot import. In that copy alone replace `config/custom_user_dir_name` in project.godot with `"FluxAudit_before"`. Keep custom user directory enabled. For the other build use a separate directory and name. The host checks both the name and the directory structure. The scene refuses to run headless, in exported builds, without the test flag or with a normal profile. Its synthetic answers go into the scratch work directory. Never use a personal save.

```powershell
$godot = 'D:\Godot\Godot_v4.5.1-stable_win64.exe'
$game = 'D:\FLUX-bench\before\outputs\Aufstieg-Spielprojekt'
python -B -m tools.performance.bench --project $game --godot $godot --index 20 --rounds 3 --period 5 --signal-period 43
python -B -m tools.performance.bench --project $game --godot $godot --index 24 --period 5 --signal-period 9 --stock
python -B -m tools.performance.bench --project $game --read --index 20 --rounds 3 --csv run.csv
```

For active desktops add `--no-focus` to both launches. This sets the no-focus window flag only on the synthetic copy. It does not remove any in-game pause behaviour. Record visibility and interruptions. Never mix focus settings when aggregating. Use a new index to avoid overwriting traces. Run only one renderer at a time. For a single scene add `--cases ring`. Native settings here are 3840 × 2160, 8× 3D MSAA, 239 FPS requested, VSync off, hidden window, dummy audio. The stock run retains the application's cap at the same resolution. Set `--size` and `--cap` for a different machine. Compare equivalent conditions. Record heat, overlays, focus interruptions and competing workloads separately.

Each trace is saved under the isolated project's sibling `../../work/bench`. A process without a trace is a failure. A clean run additionally requires samples, no errors and a measurable state change for every attempted key. A known controller may be entered directly to isolate an action. Per-game p95 and p99 use the pooled nearest ranks for successive returned frame submissions after 250 ms of settling. The trace records focus losses handled by the app and pause state on a failed input. Preserve interrupted runs even when a later replay is clean. The CPU sample spans synchronous viewport input, and dispatch spans that same input to the next Godot frame-post-draw callback. The first interval starts inside Godot and excludes keyboard scan time and the OS input queue. Neither metric measures GPU completion, scanout or physical input-to-photon latency. A frame a few microseconds above the cap budget can be limiter jitter. A per-scene load covers controller entry through the first submitted frame from an already running menu, including test setup. It excludes process start and game boot. In a timed Run scene, sampling ends as soon as the active running phase ends. A failed dodge can shorten the run. The score menu and crash animation have different workloads. Recording is a separate workload, never pooled.

## Flow checks and local clips

```powershell
& $godot --headless --path $game --script res://tests/game_flow_tests.gd -- --testlauf
python -B -m tools.performance.bench --project $game --godot $godot --index 40 --size 1600x900 --cap 60 --period 5.3 --record
python -B -m tools.performance.clips --project $game --index 40 --ffmpeg D:\Tools\ffmpeg.exe --out D:\FLUX-bench\clips-before
```

The flow script tests saved mappings, pause and return, typed drafts, keyboard steering and actual journal records. It reports gaps in the frozen build, and requires success once the controls patch exists. For old builds use identical copies of the two test scripts. `clips` is optional and requires an existing FFmpeg executable with H.264. The source frames are captured inside the synthetic game viewport, reduced to 960 × 540 and played at a nominal 15 fps. These silent clips are for checking layout, legibility, state changes and feedback. Do not infer frame timing or human reaction time from them.

Recheck a finished synthetic journal with the real offline report. Leave personal files outside the test directory.

```powershell
$work = Join-Path $game '..\..\work'
$stream = Get-ChildItem -Path "$work\probe-checks-layout-*-flow-brp-evidence-v1\answers-*-0.jsonl" |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
python -B -m tools.performance.contract --flow $stream.FullName
```

This checks all 17 learning and diagnostic contexts, canonical IDs, private field exclusions and handover timing. A speed-play fixture must generate zero exam estimates and transfer successes. Free Run has no assessment answers.
