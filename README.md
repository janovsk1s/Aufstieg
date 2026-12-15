# FLUX · Windows 2.9.0

FLUX is an offline learning game for Austria’s **Berufsreifeprüfung**. Study maths, German, English and business administration with accounting. Practise writing in German and Latvian, play short games or take the 3D runner for a spin.

**[Download FLUX 2.9.0 for Windows x64](https://github.com/janovsk1s/Aufstieg/releases/download/v2.9.0/FLUX-2.9.0.exe)** · [Release notes and checksum](https://github.com/janovsk1s/Aufstieg/releases/tag/v2.9.0) · [English guide](Quickstart.md) · [Deutsche Anleitung](Aufstieg-Spielprojekt/README.md)

The portable Windows executable is unsigned. Close older versions before launching it. Back up your progress folder at `%APPDATA%\AufstiegBRP` before updating. Saves stay on your device. Learning works offline. Optional AI feedback and update checks require an explicit request.

## Prepare for the BRP

**K → Exam hall → First mocks** opens a sample plan for the VBS summer 2027 route. Choose unseen official material. **K → Q → F3** opens maths practice with marking guides. **F4** at the maths desk opens paired cases. **F8** pauses games. Exam Hall deadlines keep running. Change the controls under **Settings → Game keys**.

[First mocks](reports/brp/final/BASELINE.md) · [Marking and validation](reports/brp/final/SCORING.md) · [Study plan](FLUX-Lernen.md) · [Coverage and limitations](reports/brp/final/RESULTS.md)

The weekly priorities work in the game. For the optional printable reports, download this repository, put the executable in its root folder and use [FLUX-Readiness.cmd](FLUX-Readiness.cmd) with Python. PDF generation uses ReportLab when available. See the [report instructions](tools/readiness/README.md). Exam papers belong to their publishers. Their official links open on request.

## Explore FLUX

[FLUX Mobile](FLUX-Mobile/README.md) is a separate learning edition. This Windows release includes no new mobile builds.

**Open the [Academy](Academy.md) with L.** Search 147 lessons, see what to learn first, experiment with a graph or compare three examples. Try a problem on your own, then apply it. **1** opens Training and **2** opens Play. The original shortcuts still work.

Use **L → F6** to move Academy lessons to or from your phone with a private file. The mobile app focuses on learning and short practice sessions. The runner stays on Windows.

**Try the rescue campaign.** Press **O → 7 → Enter**. Pick a radio call, identify the contact, work out the reading and lock onto their square. Send your reply and fly the delivery. Collect the light cells and use **Space** to cross a storm. Each of the five stops lights up when you reach its target.

**After the fifth delivery, press R.** The stations call back with a change of plans. Use **F1** to revisit the earlier clues and the reasoning. Finish all five calls to light a [constellation](Sternbild.png) and unlock the [Comet aircraft finish](Comet.png). You can earn it after correcting a mistake.

![AURORA in flight](Aurora.png)

**T** suggests the next task. **Y** changes the season and **B** changes the landscape.

![FLUX home in winter](FLUX-2.7.png)

## First session

**F2** changes the shared menus, maths and runner between German and English. **F11** toggles full screen. The default keyboard shortcuts are listed below.

| From home | What you can do |
| --- | --- |
| **L** | Learn a skill from scratch. Use **Ctrl + F** to find a topic or **M** inside a lesson for its prerequisites. |
| **1 · 2** | Open Training or Play. Use **Esc** to close the list. |
| **O** | Fly AURORA. Use **1** to mix subjects, **2–6** to focus, **7** for Beacon Hunt or **B** for light trails. |
| **N** | Rewrite German sentences, check the rule or practise longer writing with **W**. C1–C2 is the target. |
| **A** | Set a personal baseline and try fresh checks after 7, 30 and 90 days. |
| **G** | Investigate a realistic decision, then test one prediction away from the screen. |
| **K** | Work a longer BRP task in math, German, English or business and accounting. |
| **P** | Practise one of 93 syllabus topics, then try the changed case. |
| **C** | Edit Latvian sentences. Press **W** for full writing and revision. |
| **Q** | Fly through mental math. Try **R** for Rush or **C** for Relay. |
| **W · E · R** | Proofread German, handle an English call or manage a market stall. |
| **Enter · I** | Play a five-gate Sprint or the adaptive learning run. |
| **M · S · D** | Remember changing instructions, test key choices or make a decision using numbers. |
| **J** | Plan a route, adapt to a disruption and work out your time margin. |
| **T → V** | Review exam practice and everyday skills separately. |
| **F L U X** | Type the four letters in sequence for FLUX Run. **I** opens Endless, **K** the local league. |

![A winter run in the fjord](FLUX.png)

## What counts as progress

Check what you can do **on another day, without hints, on a fresh task**. Log complete external mocks in the Exam hall. For Latvian, have someone read a new text and point out unclear passages. A personal best in the runner, a quick arithmetic streak or a word count cannot establish exam readiness. See the [practice plan and evidence](FLUX-Lernen.md), the earlier [BRP review](Learning-review.md) and [Lerncheck](Lerncheck.md). The standalone [Praxischeck](Praxischeck.html) and [Zeitbudget](Zeitbudget.html) also work offline.

## Build from source

See [settings and privacy](Quickstart.md#local-data-and-optional-services) for details on local files and optional features. Keep personal notes, progress files, API keys and generated reports private.

Import [project.godot](Aufstieg-Spielprojekt/project.godot) in [Godot 4.5.1 Standard](https://godotengine.org/download/archive/4.5.1-stable/) and press **F5**. To build for Windows, install matching export templates, select the **Windows** preset and choose a new output file.

[Test record](Aufstieg-Spielprojekt/Spieltest.md) · [Visuals and audio](Aufstieg-Spielprojekt/Gestaltung.md) · [Artwork prompts](Aufstieg-Spielprojekt/art/horizon/Artwork.md) · [Third-party notices](Aufstieg-Spielprojekt/Lizenzen.txt)
