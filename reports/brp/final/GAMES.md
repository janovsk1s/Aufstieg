# Existing games under test

FLUX Windows · 15 December 2026 · offline synthetic profiles · All values in this table are milliseconds, except counts. A dash means no sample.

| Game | Controller checks missed before → after | Crash-free before → after | Frame p95 | Frame p99 | Key p95 | Load median |
|---|---:|---:|---:|---:|---:|---:|
| Ring Flight | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.26 | 4.69 → 4.70 | 4.20 → 4.21 | 96.2 → 111.2 |
| Everyday example | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.39 → 4.45 | 4.22 → 4.21 | 119.2 → 133.0 |
| Relay | 2 → 0 | 3/3 → 3/3 | 4.27 → 4.26 | 5.47 → 5.51 | 4.28 → 4.21 | 115.2 → 116.4 |
| Equation workshop | 1 → 0 | 3/3 → 3/3 | 4.26 → 4.26 | 4.41 → 4.52 | 4.21 → 4.21 | 54.0 → 51.3 |
| Sprint running | 1 → 0 | 3/3 → 3/3 | 5.93 → 5.84 | 7.45 → 6.88 | 6.29 → 5.88 | 765.3 → 590.1 |
| Sprint gate | 1 → 0 | 3/3 → 3/3 | 5.19 → 4.96 | 6.97 → 5.90 | 6.04 → 5.45 | 822.8 → 615.9 |
| Continuous Sprint | 1 → 0 | 3/3 → 3/3 | 6.35 → 5.80 | 7.68 → 7.41 | 6.92 → 6.25 | 531.0 → 574.0 |
| AURORA flight | 1 → 0 | 3/3 → 3/3 | 4.50 → 4.90 | 6.39 → 6.03 | 5.11 → 5.09 | 654.0 → 519.3 |
| AURORA answer | 2 → 0 | 3/3 → 3/3 | 4.46 → 4.25 | 6.19 → 4.47 | 5.06 → 4.65 | 649.3 → 493.3 |
| AURORA hunt | 2 → 0 | 3/3 → 3/3 | 6.85 → 6.47 | 8.41 → 7.62 | 7.03 → 6.63 | 497.0 → 529.9 |
| Druckschluss | 1 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.41 → 4.31 | 4.23 → 4.21 | 59.9 → 59.5 |
| Funkverkehr | 1 → 0 | 3/3 → 3/3 | 7.31 → 4.25 | 12.58 → 4.37 | 14.13 → 4.41 | 51.5 → 56.1 |
| German grammar | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.35 → 4.39 | 4.21 → 4.22 | 35.8 → 35.8 |
| Latvian | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.40 → 4.37 | 4.21 → 4.21 | 33.7 → 34.7 |
| Stadtpost | 1 → 0 | 3/3 → 3/3 | 11.27 → 4.25 | 18.47 → 4.37 | 19.47 → 4.20 | 26.9 → 32.3 |
| Nachtmarkt | 2 → 0 | 3/3 → 3/3 | 4.24 → 4.25 | 4.26 → 4.28 | 4.21 → 4.21 | 57.8 → 77.0 |
| Mein Laden | 1 → 0 | 3/3 → 3/3 | 15.14 → 4.26 | 26.37 → 4.59 | 30.32 → 4.76 | 40.0 → 40.8 |
| Handover | 3 → 0 | 3/3 → 3/3 | 4.25 → 4.26 | 4.40 → 4.44 | 4.22 → 4.21 | 23.5 → 24.1 |
| Signals | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.26 | 4.46 → 4.45 | 5.14 → 4.63 | 20.0 → 21.2 |
| Daily route | 2 → 0 | 3/3 → 3/3 | 4.26 → 4.26 | 4.47 → 4.46 | 4.21 → 4.20 | 29.9 → 32.5 |
| Decisions | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.41 → 4.37 | 4.21 → 4.20 | 29.6 → 38.3 |
| FLUX Run course | 1 → 0 | 3/3 → 3/3 | 6.57 → 6.37 | 8.04 → 7.82 | 7.56 → 6.37 | 1244.7 → 1632.5 |
| FLUX Run endless | 1 → 0 | 3/3 → 3/3 | 6.36 → 6.26 | 7.66 → 7.56 | 6.37 → 6.44 | 1260.5 → 1366.7 |

## What changed in the measurements

At the same 239 FPS cap, the clearest changes were on screens that rebuilt controls while the player was still choosing. The p95 from key dispatch to a submitted frame was **30.32 → 4.76 ms** for the shop price, **19.47 → 4.20 ms** for a Stadtpost phrase, and **14.13 → 4.41 ms** for the radio view. Their controls now update in place. The other results were mixed. AURORA flight had a slightly higher frame p95 (4.50 → 4.90 ms). The endless runner key p95 was 6.37 → 6.44 ms. FLUX Run course opening measured 1,245 → 1,632 ms in the three matched trials. Nachtmarkt rose from 58 to 77 ms. See below for the separate menu and retry check. No constant 239 FPS or improvement in every screen is established.

**Same cap, paired.** All 69 runs on each version completed without a crash or a failed input. The original build supplied 98,870 frame intervals and 4,018 processed test keys. The revised build supplied 100,427 intervals and 4,026 processed keys. Before replacing the interrupted market pair, the revised build had 68 clean runs out of 69 and 3,984 responses to 4,026 attempts. A focus loss paused the clock after 20 market inputs. The other 42 inputs were sent against the pause. The original pair is retained along with both uninterrupted replays.

**Ordinary cap.** All 23 scenes on each side completed with project VSync requested. The application cap changed from 120 to 239 FPS during play. In the Ring Flight editor, the median frame interval was 8.33 → 4.22 ms. The dispatch-only measure went the other way, from 1.09 to 4.21 ms at p95. The timing callback occurs at a different point in the frame when the engine limiter changes. Dispatch alone can leave out most of the wait.

**Wait for the next input tick.** A separate diagnostic scheduled inputs at irregular intervals of about 66–85 ms on an independent clock, then injected each on the first applicable game tick. Signals used 160 ms after cue onset. The [arrival test](games/arrivals.csv) reports the time from the scheduled instant through submission, including the wait to dispatch, on each build's ordinary cap. There were 1,403 input events per build across 23 uninterrupted pairs. Four pairs with focus changes were repeated. Scheduled p95 was lower in all 23 comparisons in this single pass. Ring entry measured 8.98 → 8.13 ms, Sprint 10.15 → 8.02 ms, the course 9.50 → 8.05 ms and shop price 23.79 → 8.29 ms. The 28.51 ms reading on the earlier German editor was an outlier compared with the matched series. The irregular schedule models an arrival time. It does not capture physical input.

**Display conditions.** GPU and desktop load varied while the paired series ran. In one Run course sample, frame p95 ranged from 4.25 to 7.77 ms across the original launches and 4.26 to 6.82 ms across the revised launches. The paired series has no continuous record of the display’s power state. During the separate ordinary-cap test, 419 one-second NVIDIA samples reported display output disabled and GPU usage ranging from 0 to 52%, including gaps between sessions. The renderer still reported the screen mode. GPU temperature ranged from 36.88 to 51.47 °C. These measurements do not show whether adaptive sync or a physical screen would have displayed those frames.

### Frame spikes

Intervals above 16.67 ms dropped from 141 of 98,870 to 3 of 100,427 in the matched scenes. On the earlier build, 91 of those events came from price changes and 47 from Stadtpost. The three remaining intervals occurred in the shop (one, 26.13 ms) and Signals (two, up to 22.42 ms). No matched short run exceeded 33.33 ms. The longest key-to-frame time recorded in this set went from 33.00 ms in Mein Laden to 9.00 ms in Continuous Sprint. A low p95 can hide individual hitches. These observations describe launches on this PC.

### Related scenes together

Values are milliseconds except counts. The detailed table at the top separates flight from typing and course from endless. The equal-cap runs are the same in both tables.

| Game | Controller checks missed before → after | Crash-free before → after | Frame p95 | Frame p99 | Key p95 | Load median |
|---|---:|---:|---:|---:|---:|---:|
| Ring Flight, examples, Relay, workshop | 7 → 0 | 12/12 → 12/12 | 4.26 → 4.25 | 4.64 → 4.81 | 4.21 → 4.21 | 107.7 → 111.3 |
| Sprint | 3 → 0 | 9/9 → 9/9 | 6.07 → 5.67 | 7.39 → 6.77 | 6.33 → 5.74 | 765.3 → 590.1 |
| AURORA | 5 → 0 | 9/9 → 9/9 | 6.49 → 5.85 | 6.99 → 6.59 | 6.79 → 6.17 | 649.3 → 519.3 |
| Druckschluss | 1 → 0 | 3/3 → 3/3 | 4.25 → 4.25 | 4.41 → 4.31 | 4.23 → 4.21 | 59.9 → 59.5 |
| Funkverkehr | 1 → 0 | 3/3 → 3/3 | 7.31 → 4.25 | 12.58 → 4.37 | 14.13 → 4.41 | 51.5 → 56.1 |
| German and Latvian | 4 → 0 | 6/6 → 6/6 | 4.25 → 4.25 | 4.37 → 4.38 | 4.21 → 4.21 | 34.8 → 35.0 |
| Stadtpost | 1 → 0 | 3/3 → 3/3 | 11.27 → 4.25 | 18.47 → 4.37 | 19.47 → 4.20 | 26.9 → 32.3 |
| Nachtmarkt | 2 → 0 | 3/3 → 3/3 | 4.24 → 4.25 | 4.26 → 4.28 | 4.21 → 4.21 | 57.8 → 77.0 |
| Mein Laden | 1 → 0 | 3/3 → 3/3 | 15.14 → 4.26 | 26.37 → 4.59 | 30.32 → 4.76 | 40.0 → 40.8 |
| Handover | 3 → 0 | 3/3 → 3/3 | 4.25 → 4.26 | 4.40 → 4.44 | 4.22 → 4.21 | 23.5 → 24.1 |
| Signals | 2 → 0 | 3/3 → 3/3 | 4.25 → 4.26 | 4.46 → 4.45 | 5.14 → 4.63 | 20.0 → 21.2 |
| Route and decisions | 4 → 0 | 6/6 → 6/6 | 4.25 → 4.26 | 4.46 → 4.42 | 4.21 → 4.20 | 29.8 → 35.5 |
| FLUX Run | 2 → 0 | 6/6 → 6/6 | 6.43 → 6.34 | 7.94 → 7.67 | 7.13 → 6.41 | 1252.6 → 1499.6 |

### Whole answers and rapid corrections

The main table alternates typing and erasing. A [separate check](games/answers.csv) completed entire equations with true scoring and local disk writes. Every group contained 60 final answers and six deliberate extra digits immediately after a hit. Each extra digit retracted the preceding hit and restored the original question. Backspace then produced the correct answer again. Across 21 groups the journal reader retained exactly **1,260** valid answers after **126** cancellations. Every accepted answer advanced the question synchronously. The altered history contained no transfer credit. All updated rows carried the expected game and time-pressure flags.

| Last digit to next submitted frame | Before p95 / p99 | After p95 / p99 | Samples per build |
|---|---:|---:|---:|
| Ring Flight with about 160 ms between submissions | 6.46 / 9.76 ms | 7.93 / 11.37 ms | 180 |
| Relay with about 160 ms between submissions | 4.55 / 6.12 ms | 4.22 / 5.17 ms | 180 |
| Ring Flight at varying intervals of 260–680 ms | 6.37 / 9.98 ms | 6.43 / 9.92 ms | 120 |
| Same varying intervals with motion disabled | — | 6.35 / 8.22 ms | 120 on the updated build |

Rapid Ring Flight timing was worse in the stress run. The same gap was absent at a more varied pace. The small difference with movement effects turned off does not establish a cause, so the visual settings stay as chosen. The old Relay test reported outstanding resources on exit after recording its first successful group. The next launches freed the test nodes and closed audio before exit. The first varied set had a focus change and was repeated across all three conditions. The CSV retains all attempts. The table uses sets 31–32 and 41–42 for the varied comparisons.

### Opening Run and retrying

The main table combines level selection with immediate start. The [stage breakdown](games/menu.csv) separately timed five fresh launches per build, including a comparison of rendered 4K frames to check that the viewport changed during play. The median cold menu cost was **1,211 → 1,208 ms**. Starting from the open menu took **48.62 → 46.20 ms**. Returning to the menu in the same process took **11.97 → 12.35 ms**. Across 25 restarts per build the median was **22.70 → 22.93 ms** and p95 was **26.90 → 25.32 ms**. The slow first opening remains. The second sample did not reproduce a consistent new slowdown. No asset, track, movement or collision changes were justified.

## Longer runs on the ordinary application settings

The existing live test flows also ran separately in real time at 3840 × 2160. These timings are intervals at the game's process callback during active running, after half a second in a segment. They omit pauses, still-image capture and score screens. They have a different boundary from the frame-submission series above.

| Scripted run | Result | Frame p95 | Frame p99 | Slowest observed |
|---|---|---:|---:|---:|
| Sprint, 76.32 → 76.55 s | All five gates solved in each, results page and music state correct | 8.37 → 4.26 ms | 8.41 → 4.30 ms | 9.36 → 6.58 ms |
| FLUX Run finale, 85.86 → 85.93 s | No hits, all three final challenges, 160 actions, 4 counters and 71 dodges in each | 8.36 → 4.25 ms | 8.40 → 4.31 ms | 36.01 → 32.41 ms |

Both live runs finished without focus pauses. The course timer gave 82,062 and 82,065 ms. A **32.41 ms hitch** remains in the updated finale. The script completed both sequences, which is insufficient to evaluate a person's ability to read a cue or recover from a miss. The independent, accelerated endless test reached 32,001 m at wave 90, 842 of 842 scripted obstacle responses with a 225 ms response setting. It tests a long sequence. It supplies no human performance data. An old runner archive survived a load and resave in a separate disposable profile.

A [4× antialiasing test](games/after-4x.csv) ran twice in six scenes, with 665 of 665 scripted keys processed. Frame p95 was 4.23–4.26 ms in the same hidden-window setup. The 8× measurements had varied with desktop conditions, including stretches just as fast. The result does not justify reducing the player's 8× setting. The same applies to the resolution and sharpness settings. The audio checks verify player state and transitions. Audible music, headphones and speech quality still require a listener.

## What changed in play

In Settings or the F1 guide choose **Spieltasten / Game keys**. There are five movement keys, three answer keys, four signal keys and one alternative pause key. Select an action, press a key and watch the label change. Reusing an assigned key in a group swaps the two. Esc cancels a pending change. The prompt lists allowed keys. H remains available for hints. Menus, editing shortcuts, arrows and the other fixed commands keep their normal behaviour. The map is saved locally.

**F8 pauses from any game screen.** Some games already paused on Esc or by clicking the clock. Where a task has its own pause menu FLUX uses that menu. Other screens hide behind a resume button. A paused or interrupted attempt cannot silently become an independent transfer result. Full timed papers have a different rule. The Exam Hall deadline continues during a break.

| Game | What the audit found and what to check on your next play |
|---|---|
| Ring Flight, everyday examples, Relay | The answer screens and example had different pause behaviour. F8 works across them. Correct final digits still advance immediately. If another digit arrives within the original 115 ms correction window, the earlier hit is retracted. Check the original equation and the corrected answer before concluding that your typing was slow. |
| Equation workshop | The answer context was missing. The practice clock, answer and game now travel together. The worked solution stays available after an error. |
| Sprint and Continuous Sprint | A common time allowance treated short arithmetic and linked calculations alike. The budget now follows the task. Choice keys are the same on the overlay and on the cached 3D signs. An old resume test skipped the Training menu. Its updated path verifies that the response draft and history survive. |
| AURORA and beacon hunt | Steering, route choices and their hints honour remapping. Hazard crosses differ in shape from the pickup marks. Pause and return work for the search grid, the answer field and flight. A timed flight is separate from the untimed answer on the ground. |
| Druckschluss | A correction logs the choice and whether help was used. The correction panel uses the mapped keys. H is reserved so the hint stays reachable. |
| Funkverkehr | Toggling the spoken attempt and revealing choices rebuilt the page. It now reuses the visible controls and removes hidden choices from keyboard navigation. The game checks the choice or assembled message. No speech quality is scored. |
| German grammar and Latvian | Pause and return keep the text. Text entry takes precedence over game bindings. A fixed key may reject another valid construction. Keep the original sentence for review in that case. |
| Stadtpost | Phrase selection used to rebuild the page. It now updates the phrase, count and Send control in place. The three logged decisions share one elapsed time. |
| Nachtmarkt and Mein Laden | A missing start marker left one market duration empty. Price or stock changes could also rebuild the panel or save synchronously. The controls now update in place. Preview changes use the existing short save delay. Transactions and answer entries still commit immediately. A trade has no single correct answer. |
| Handover | A pause during recall could lose typed fields or send the player back to reading. FLUX preserves the phase, text, focus, cursor and elapsed time. All submitted fields get one time reading. OK and arrows distinguish correct entries and corrections without colour. |
| Signals | The on-screen letters follow your mapping. Practice history uses the same layout for comparisons. A personal assessment stays on its initial layout. Examine errors and early presses with the median. A scripted run says nothing about your reaction time. |
| Daily route and Decisions | Deadline misses have an exclamation mark, the fastest valid route has a star. The stop names Q, W and E stay on the map even if the answer keys change. Both controllers keep their answer context. |
| FLUX Run, course and endless | Pause, key assignments and prompts are consistent. The timing cap follows the monitor during play. The level, movement, collision, enemy, scoring and progression rules are unchanged. Run creates no exam answers. |

### Timing and integrity

The active-play frame ceiling follows the detected display refresh, rounded down, between 120 and 240 FPS. An unavailable rate falls back to 120. Menus retain their earlier ceiling. This sets an upper bound. Hardware, load, VSync and frame pacing determine actual throughput. No image setting, resolution or saved quality preference was lowered.

The 324 Sprint tasks have four workload classes. The default soft targets are local starting points. Slow answers can continue, and practice time can be turned off. There is no evidence that one target is optimal for a particular learner. The classes are shared between the German and English views.

| Subject | Retrieve or read | Calculate | Link steps | Model or use a tool |
|---|---:|---:|---:|---:|
| Maths | 18 s | 20 s | 32 s | 48 s |
| BWRW | 25 s | 32 s | 45 s | 60 s |
| Languages | 30 s | 35 s | 45 s | 60 s |
| Assigned tasks | 137 | 98 | 79 | 10 |

The contract checks 1,031 distinct learning resource IDs across the games, including verified generator families. The two stock views share one model. Memory, signal and route tasks use a further 16 diagnostic identifiers. Curriculum responses retain the display and canonical IDs. The journal adds a known game name and a pressure flag when the player is answering inside a game. A blocked or timed response uses up novelty without raising transfer or mock results. Separate untimed grammar checks remain distinguishable. Confidence is optional and is left unknown on screens without the control. No raw text, name, key or individual movement is collected in that journal.

The [controller results](games/flows.csv) cover 23 scenes plus Settings. The earlier build missed 37 checks across 118 assertions. Of those, 18 were missing activity or pressure context, 16 concerned a consistent F8 shortcut, one concerned a missing duration, one a lost handover draft and one the absence of remapping. These counts include a shared issue seen in several scenes. They are not 37 separate crashes. All 162 assertions passed on the updated version. New tests caught mismatched gate signs and a hint-key collision during development. A separate 151-check focus suite covers the first input after resuming. In a synthetic journal, 27 events from 17 game contexts survived reading, with zero exam estimates and zero transfer credits.

Use the [ten-minute playtests](PLAYTEST.md) to judge fun, fairness and legibility. A route cleared by automation proves that particular sequence can be played. It cannot rule out every difficulty spike, hitch or unfair-looking collision a person might encounter. Flag the scene and the exact input or moment. Keep the runner rules frozen pending approval of a side-by-side comparison.

## Reading the numbers

A low time is better. A frame at 239 Hz has about 4.18 ms. Each result here describes this Windows PC and this workload. Treat tenths of a millisecond and one-off loading changes cautiously. For individual trials and frame spikes see [runs.csv](games/runs.csv) and [pacing.csv](games/pacing.csv). The latter gives all three paired differences, new minus old, rather than a significance claim.

- **Frame p95 and p99** use successive Godot frame submissions after 250 ms of settling. The nearest rank is computed over the frames in a scene, without averaging the three percentiles. The [results summary](RESULTS.md) reports each tested situation. The grouped table above pools the underlying samples for related scenes. A p95 of 6 ms means at least 95% of observed intervals were at most 6 ms.
- **Key p95** starts just before a synthetic keyboard event enters Godot. It ends at the next frame-post-draw callback, provided the expected controller response happened. The [before](games/before-controlled.csv) and [after](games/after-controlled.csv) files also include median and p99 submission, the time spent inside the input handler and the event counts. Handlers can return before the frame is ready. This setup cannot time keyboard scanning, the operating-system queue, display scanout, a physical pixel change or a person's response.
- **Load** is the median interval from controller entry in an already running game to the first submitted frame, including scene construction and any scripted setup. It excludes process startup. A Sprint gate needs a longer setup than a blank editor. Reopening a cached screen can take less time.
- **Crash-free** means the process produced its trace and closed without a crash. A missed input, pause or layout problem is also reported as a failed check, even if the process exited normally. A controller failure count describes which tests missed a requirement in one scripted pass. One shared issue can affect several games.
- **Workload** is 4K native, 8× 3D MSAA, no recording, Godot 4.5.1, OpenGL compatibility renderer, NVIDIA GeForce RTX 5070, 239.991 Hz reported. Each scene used a separate hidden window and dummy audio. The comparison fixes the cap at 239 FPS on both builds with VSync off. The old ordinary cap was 120. The main table compares the cost at the same requested update rate. A separate [before](games/before-stock.csv) and [after](games/after-stock.csv) pass asks each build to use its own cap with project VSync on. A hidden window cannot prove what a monitor presents. Other desktop activity, drivers, temperature, cache state and the small number of runs can affect results.
- **Builds.** The reference is local commit `8a34f9f`, immediately before the game changes. It already includes the other seven priorities. Both isolated copies used the same timing script and a fresh test-save prefix. There is no claim of an instrumented comparison against a published 2.8 binary. The complete app was also exercised separately. No timed run touched the player's files.

### What the scripts did

| Screens | Action timed |
|---|---|
| Ring Flight, everyday example, Relay, equation workshop, AURORA answer | Type and erase in the actual field. The extra complete-answer test below includes scoring and saving. |
| Sprint, Continuous Sprint, Run | Change lane. For the gate, change selection after verifying that the choice screen is open. For Run, stop measurement when the active running phase ends. |
| AURORA flight and hunt | Alternate steering or move keyboard focus between beacons. |
| Druckschluss, Funkverkehr, Stadtpost | Move the cursor, switch between the spoken and choice views, or toggle a phrase. |
| German grammar, Latvian, handover, decision explanation | Enter a character and delete it in the active editor. |
| Nachtmarkt and Mein Laden | Adjust the requested amount or change the price before a transaction. |
| Signals | Respond to a live cue with a scripted delay above 160 ms. Only the subsequent processing is timed. |
| Daily route | Cycle stops. |

Each short series targets five seconds per scene. A collision that ends the run stops active sampling early. Signal timing runs for 43 seconds in the paired series to gather more cues. Presses are about 75 ms apart where the controller accepts them. This is synthetic stress. The long scenario tests, correction windows, pause tests, recordings and human checklists answer different questions.

### Matching and exclusions

The primary series alternates build order, before then after, after then before, before then after. Runs 80–82 were scheduled for every scene. When either side had an app focus-loss event the **pair** was replaced in order with the next uninterrupted pair for the same scene. A hotkey lost without the focus flag would stay in the comparison. The cap and VSync check uses run 60 and the same paired replacement rule. The original, unfiltered observations remain in the [raw before](games/before-raw.csv), [raw after](games/after-raw.csv), [VSync before](games/before-sync.csv) and [VSync after](games/after-sync.csv) files. A separate forced focus-loss test verifies the intended pause and resumption. The game still pauses when an active timed window loses focus.

Exploratory runs 20–22 and 24 first revealed intermittent misses. Several occurred before there was a focus counter, so their cause remains unknown. The pilot also included the end screen in some Run timings. Early Sprint gate runs did not prove the choice phase had started. Their replacements assert that phase. Files ending in `pilot`, `cap` or `repeat` describe those diagnostics, outside the primary series. The initial renderer setup also logged four resource warnings at shutdown. The updated harness closes its test audio and frees its nodes before quitting. These were test-process diagnostics.

### Local evidence

The [harness instructions](../../../tools/performance/README.md) include commands for isolated profiles. The [clip manifest](games/clips.csv) contains the run numbers, events that interrupted recordings and hashes. The first shop capture on the old build missed a key. The first captures of the gate and course on the new build registered focus losses. The three replacements were checked again. The local `output/recordings/BRP-Final` folder contains before and after clips named with the scene IDs and a `samples.zip` of 476 timing and 49 capture traces. Final clips were decoded and sampled for inspection. The CSV retains the three original capture attempts with an empty file field. The in-game render was 1600 × 900, encoded as silent 960 × 540 previews at a nominal 15 fps. No personal desktop footage. The capture workload is excluded from all latency comparisons.
