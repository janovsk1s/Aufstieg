# Phase 0 | 2.7.0 baseline, 14 December 2026

This audit covers the earlier development version. The scope is a VBS Vienna sample route. No individual registration can be inferred from its dates.

## What the starting build can tell us

| Area | Practical interpretation |
|---|---|
| Maths | 8/48 sampled A and 4/36 P instructions match by topic and response class. The 35 desk items span all seven types, yet the 84-instruction sample gives 14.29%. Many free calculations, including right triangles and sequences, lack a match. |
| German | 12/12 offered genre positions have a source and task. One of two oral activities supplies its own prompt. Weighted opportunity 75%. There are four writing packages with eight briefs. Marking requires an outside reader. |
| English | 10/10 topics have a talk and 10/10 have prompts for a partner. This particular format proxy saturates at 100%. It reveals nothing about actual B2 success, independent listening, extended reading or written-route performance. |
| BWRW | All nine oral chapters have changed cases, and a timed presentation has criteria. There is no structured project assignment with recorded reader review. Weighted opportunity 80%. |

A stricter curriculum view has direct candidate activities for 27/29 maths rows, 15/64 German, 12/42 English and 11/13 BWRW. Rows include actions as well as subject matter. The remaining rows include unmapped outcomes, partial precursors and gaps. Sparse assignments for language mean the map may miss indirect exposure. These counts must never be treated as exam weights or demonstrated ability.

## Code, persistence and tests

The Windows game uses Godot 4.5.1. Its main scene inherits through the game hall, runner, hub, shop, planning, post, exam, story, blitz, camp, state and UI scripts. Academy, Sprint, AURORA, mocks, writing and speaking workshops use separate controllers and JSON banks. A change to the shared input or frame loop can affect the runner. Leave physics, timing, input and rendering there unchanged. The phone edition is a separate offline web application and Android wrapper. Its 237 practice cards come from overlapping banks via `FLUX-Mobile/prepare.py`. It keeps its own versioned local profile under `flux.mobile.study.1`.

Windows stores version 1 progress under `%APPDATA%/AufstiegBRP/stand.json`. `state.gd` writes a temporary file, backs up the old one and renames the temporary file. Boot tries the backup if needed. The separate runner uses `flux.json` and `flux2.json` and backups. These files are private. Existing saves may contain free text. Do not commit or export them as research data.

- Story events have local day, time, ID, skill, phase, result, help, a submitted answer, pattern and next review. Some answers are self-checks. The same record can conflate a number with a written claim.
- Academy stores a first result, most recent result, attempts, dates, stage, per-slot flags, help and seconds, with a specific list of delayed checks. It offers 7/30/90 days from first independent solo success, repair on a later day, and no catch-up batch. A correction can bypass the record function. Later windows can skip earlier slots. The offset alone does not establish the true lag.
- Sprint and mini-games retain different bounded histories and aggregates. The existing check bank already has matched variants. Early retrieval, exposure, confidence, hints and elapsed time cannot be recovered uniformly. The code used by each exercise needs explicit instrumentation. No task should infer novelty just because it has not appeared in the latest history.
- The exam hall stores in-progress runs under `exam`, final records under `proof` including timing, flags, manually recorded scores and free-text evidence. It rejects pre-May 2024 maths papers and repeated identifiers. It supplies timers, correction prompts, a German assessment grid and practice questions. External full papers and real speaking partners are needed. An arbitrary identifier or attested mark alone does not prove a supervised sitting.
- 48 headless test scripts passed on an isolated copy using an existing mobile fixture, including installation logic, 5,014 Academy checks and 3,370 Academy layouts. The baseline Windows release export succeeded. Two display or seasonal tests require a window. A live updater test was excluded. The initial import needed the local asset cache. This is functional coverage, not measured line coverage. No phone-device, iOS or user trial was performed.
- Local inspection found three story rows, no Academy items and no exam records. Sprint, Ringflug and Studio have session records, but they lack a comparable denominator for delayed performance or real mocks. Never infer low ability or high ability from missing data.

## Key review

The register contains 3,589 records including 147 lessons, 147 examples, 615 open activities, 171 template entries and 2,509 fixed keyed rows. The latter include 2,115 independent solutions, 24 independent arithmetic scripts, 271 contextually reviewed responses, 62 graded aliases and 37 archived keys. Alternate-language renderings are not extra attempts. The [validator notes](../../tools/content/README.md) explain the checks and limits. No incorrect intended answer key was identified in this pass. This does not certify every distractor, alternative free response, translated sentence, diagram, legal fact, example or procedural draw.

Three English solution strings damaged notation at `ac/16/0`, `ac/24/4`, `ac/40/3`. Six under-specified prompts are listed against their exact IDs in the register of findings. The validator reproduces exactly the three notation defects on this snapshot. No unexplained exact duplicate stem remains after grouping the 93 practice openings reused from Sprint. Ten more computations reappear with altered wording. For a transfer test, withhold an entire independent case and track first exposure separately from later practice.

## Safety and evidence boundary

Backup and recovery were tested on disposable copies. This audit examines software and materials. It cannot establish an effect on learning, cognitive performance or exam results.
