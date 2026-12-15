| Known gap | Before · FLUX 2.8 | After · FLUX 2.9 for Windows |
|---|---|---|
| Maths topic and format, two papers | 45/84 (53.57%) | 84/84 (100%). All 48 A and 36 P instructions have a marked opportunity. |
| Same operation and response format | 11/84 (13.10%) | 84/84 on those same two papers. The new two-of-five format has 20 extra exercises outside this sample. |
| Probability and statistics | 9/21 by format, 4/21 by operation | 21/21 each. 128 sheets. Individual performance needs separate assessment. |
| Duplicates | 103 unresolved links | All 103 grouped into 100 canonical exercises with 203 forms. 4,235 live records count as 4,132 distinct records after merging. |
| Unreviewed material | 2,621 of 3,736 records had fixed-key checks | 3,037 fixed-key records checked, 770 open tasks reviewed, 294 lesson/example records and 171 generator definitions classified. 22 open-task instructions or models repaired. One extra draft probability question with two equivalent options was corrected before release. |
| Scoring | No comparison against a reference | Eight A + P scoring grids, 39 maths scoring trials on three papers and checks for the other six components. Human agreement requires independently marked work. |
| Full baselines and readiness | No independent comparison | All seven components have a comparison procedure. Subjects remain unvalidated until agreement on the required components. |
| Sample route | Summer 2027 | Written exams in May and oral exams in June. Confirm individual dates and project arrangements with the school. |

| Game | Bugs fixed | Frame p95 before → after (ms) | Input p95 before → after (ms) | Notes |
|---|---|---:|---:|---|
| Ring Flight | F8 and answer context | 4.25 → 4.26 | 4.20 → 4.21 | Final digit still commits synchronously. See the separate whole-answer test. |
| Everyday example | F8 and answer context | 4.25 → 4.25 | 4.22 → 4.21 | Practice with a new set of values. |
| Relay | F8 and answer context | 4.27 → 4.26 | 4.28 → 4.21 | Rapid corrections preserve one net hit. |
| Equation workshop | Answer context | 4.26 → 4.26 | 4.21 → 4.21 | Working and correction remain visible. |
| Sprint running | F8 during the run | 5.93 → 5.84 | 6.29 → 5.88 | Movement unchanged. |
| Sprint gate | Answer context and mapped gate signs | 5.19 → 4.96 | 6.04 → 5.45 | Four target bands. Extra time remains available. |
| Continuous Sprint | Consistent F8 pause | 6.35 → 5.80 | 6.92 → 6.25 | Checked return to a saved question. |
| AURORA flight | F8 during flight | 4.50 → 4.90 | 5.11 → 5.09 | Distinct hazard marks. Slightly higher p95. |
| AURORA answer | F8 and answer context | 4.46 → 4.25 | 5.06 → 4.65 | Keeps the draft. |
| AURORA hunt | F8 and answer context | 6.85 → 6.47 | 7.03 → 6.63 | Keyboard search grid. |
| Druckschluss | Answer context | 4.25 → 4.25 | 4.23 → 4.21 | Mapped corrections keep H for hints. |
| Funkverkehr | Rebuilt reply panel and missing context | 7.31 → 4.25 | 14.13 → 4.41 | Speech quality needs a listener. |
| German grammar | F8 and answer context | 4.25 → 4.25 | 4.21 → 4.22 | Normal text entry. |
| Latvian | F8 and answer context | 4.25 → 4.25 | 4.21 → 4.21 | Auxiliary practice. |
| Stadtpost | Repeated panel rebuilding and missing context | 11.27 → 4.25 | 19.47 → 4.20 | One time across the three decisions. |
| Nachtmarkt | Missing duration and context | 4.24 → 4.25 | 4.21 → 4.21 | Cold opening took longer. |
| Mein Laden | Price rebuilds and missing context | 15.14 → 4.26 | 30.32 → 4.76 | Transactions still commit immediately. |
| Handover | Lost draft, pause and missing context | 4.25 → 4.26 | 4.22 → 4.21 | Also fixed unequal response times on a single submission. |
| Signals | F8 and answer context | 4.25 → 4.26 | 5.14 → 4.63 | Compare only the same key layout. |
| Daily route | F8 and answer context | 4.26 → 4.26 | 4.21 → 4.20 | Late arrival has a separate symbol. |
| Decisions | F8 and answer context | 4.25 → 4.25 | 4.21 → 4.20 | Number entry and choice stay distinct. |
| FLUX Run course | F8 during the run | 6.57 → 6.37 | 7.56 → 6.37 | First load varied. Runner rules unchanged. |
| FLUX Run endless | F8 during the run | 6.36 → 6.26 | 6.37 → 6.44 | Input p95 slightly higher. Movement unchanged. |

All times in the games table are milliseconds, measured at 3840 × 2160 with a 239 FPS ceiling on both versions. Key time is p95 from injected event to the next returned Godot frame. Misses count failed controller assertions, including shared checks seen in several games. The Settings check for remapping is separate. The [game report](GAMES.md) gives individual scenes, p99, load times, interruptions, recording locations and limits.

## What still blocks an honest readiness estimate

A new profile has no qualifying full mocks. Without evidence the full 0–100% range is still possible. Historical problems are prompts for diagnosis. No measured improvement in exam results, reaction time outside the game or general cognition follows from the coverage numbers or hardware tests.

- **Collect the first result before optimising.** Work through an unseen full paper under the correct time limit. Mark all required working. Preserve even a poor result. Obtain a second, independent assessment, then use **Erste Probe abgleichen / Check baseline**. Repeat the process for both German components, the English oral and each BWRW component. FLUX cannot authenticate a reader or score the quality of an argument or a spoken response.
- **Look for transfer.** After a miss, correct the first failing step and try a different case later without the model. Compare a later unseen full performance with the first, on the same route and under similar conditions. Inspect the specific missed criteria and the working behind each total. One easier paper, a second attempt at the same question or a change of marker can mimic progress.
- **Protect study time.** If the same misconception costs marks again on new work, use the relevant worked task and a second independent check. If a practice score rises while the matching exam criterion still fails, spend that block on real tasks with feedback. Keep FLUX stable between observations. A reproducible error affecting records or marking warrants correction immediately.

The [evidence report](../../../tools/readiness/README.md) shows the weakest required component, including uncertainty across distinct observations. It separates the quality of agreement from the actual score. Even perfect agreement on one script cannot establish a probability of passing.

## Kept changes

| Priority | What to use | Why it matters for this route |
|---|---|---|
| 1 · Maths | **K → Q → F3** opens [536 bilingual practice sheets](MATHS.md). Start with a new problem, show working, then compare against its guide. | 134 templates cover the operations in the sample and all 51 descriptors separately. There are 416 numerical or selection checks and 120 manually assessed constructions or arguments. Missing working still matters. |
| 2 · Duplicates | [Identity index](canonical.csv) and [resolved links](overlap.csv). V1 history is mapped when read. Old IDs, variants, corrections and timestamps are retained. | Repeating a familiar idea or changing interface language cannot supply a new transfer observation. Mocks are deduplicated separately by component and material. |
| 3 · Open tasks | [Review](OPEN.md), [individual guides](open-review.csv) and [older wording](../../../tools/open_items/retired.json). Try the task before opening these files. | 388 task-specific guides and 22 corrected instructions or models. No additional open task needed disabling. Difficulty is an editorial judgement. The 37 earlier archived records remain inactive. |
| 4 · Scoring | [What was replayed](SCORING.md). Use **42 Einträge** for maths and **Raster** for the two German texts. In the first comparison enter the separate reader's judgement after they have marked independently. | A right number with missing documentation can earn zero. A weak German text can block the whole written paper. Each BWRW component must pass. A disagreement remains visible. |
| 5 · Baseline | [First appointments and alternate materials](BASELINE.md) in **Prüfsaal → Erste Proben**. The 55 publisher documents are linked separately. | Rehearse a whole sitting. Only a genuine free day can hold a full written mock. Oral and project rehearsals depend on people and original work. |
| 6 · To May | [Lernplan → Wochenfokus](WEEKS.md) and **FLUX-Readiness.cmd** refresh three priorities per subject and 25 printable weekly pages. | Spend a short block on the first priority. A point loss or adverse reader observation takes precedence over a question to diagnose. Full written sittings recur about every 4–6 weeks per subject with time to mark and repair errors. |
| 7 · Retention | [Eligibility for comparing schedules](FSRS.md) is visible in the report. 0 of 1,000 comparable reviews. | The existing 7/30/90-day reviews continue. Later data must also span enough time, items, errors and successes to compare a prediction on genuinely later days. |
| 8 · Games | [Controls and timings](GAMES.md) and [ten-minute checks](PLAYTEST.md). Use F8 to pause a game or change game keys under Settings. | Running, timed answers, instant acceptance, assisted work and game points cannot make a full mock pass. Correct input and deliberate solving are different measures. |

### Coverage after merging

| Route | Exam opportunities before → after | Direct links to preparation curriculum before → after |
|---|---|---|
| Maths, A + P | 45/84 → 84/84 | 27/29 → 29/29 |
| German, writing and speaking | 12 written and 2 oral slots → same | 21/64 → 21/64 |
| English, oral | 10 talks and 10 interactions → same | 17/42 → 17/42, one further precursor |
| BWRW, project | Paper, presentation and 9 chapter prompts → same | 11/13 → 11/13 |

An opportunity requires a suitable activity for a sampled demand. The 100% figures do not mean the whole [preparation curriculum](https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=20006670) is covered. The [competence map](competences.csv) shows gaps, including the written English route outside the assumed oral path. The [sample](exam.csv) and [operation map](math-demand.csv) identify each match. The [January comparison](holdout.csv) remains frozen at 12/42 for the prior bank. The designers have seen that paper, so it cannot serve as new evidence for the revised bank. See the [earlier report](../RESULTS.md) and [source list](../../../tools/coverage/sources.md).

The merge reduced direct item-to-competence links from 5,330 to 5,321. Later editorial corrections brought the count to 5,328. There are 3,000 live fixed-key presentations, 2,928 independent IDs after merging, plus 37 archived keys. Neither the sampled percentages nor the absence of mock evidence changed during the merge. The [inventory](inventory.csv) retains each form. [Key checks](validation.csv) and the [open-item review](open-review.csv) have different standards. A checked model is no guarantee of future performance.

## Rejected decisions

- No pass percentage derived from XP, activity, repeated exercises or a correct choice. The sample would exaggerate ability on new material.
- No automatic essay, speech or project grade. The official solutions support checking marks and conditions. They do not provide matched, independently rated VBS performances for these local rehearsals.
- No new scheduler or dependency. An offline comparison first needs enough evidence. No changes to the runner rules or blanket reduction in graphics quality.
- No packed exam weekends, completed baseline for an unapproved project or assumption of a speaking partner. These would overstate what has actually been tested.

## Tools and audit trail

The [duplicate merger](../../../tools/duplicates/README.md), [open-task checks](../../../tools/open_items/README.md), [scoring harness](../../../tools/calibration/README.md) and [game checks](../../../tools/performance/README.md) have tests. They extend the [existing offline validator](../../../tools/content/README.md). Local checks mirror the [CI commands](../../../.github/workflows/brp.yml). GPU timings require a live renderer and remain a local measurement. [Generator checks](../../../tools/variants/README.md) use the existing tool. See [PLAN.md](../../../PLAN.md) for the development process and scope.

### Windows build and checks

[Download FLUX 2.9.0](https://github.com/janovsk1s/Aufstieg/releases/download/v2.9.0/FLUX-2.9.0.exe) for Windows x64. The standalone build is unsigned. Close older copies and back up your progress folder before launching. The mobile edition is distributed separately as source.

- [Report and weekly sheets](../../../tools/readiness/README.md) require the repository files and Python. PDF generation uses ReportLab. The game itself runs without them. The 25 individual pages matched the combined document.
- Recovery from a damaged primary save, reload and history mapping were tested on disposable copies. Missing comparison records are read as missing. Existing logs need no rewrite.
- Progress and the answer journal stay on the PC. AI feedback is optional, off by default and separate from measurement. Opening an external source, explicitly requesting AI or checking for updates can use the network.
- The full local checks covered 110 Python tests, all 69 Godot test suites including rendering, updates and installer checks, and 56 full-app paths on isolated profiles. The seven-component simulation exercised the actual hall controls, stored records and report reader with artificial elapsed time. All seven preserved an independent mismatch and later agreement. The tests verify program behaviour only.
- The journal replay checked 5,473 synthetic events across 48 streams. All IDs resolved, three cancelled hits were recognised, and tagged game responses contributed no transfer. A separate controller exercise covered 17 game contexts and generated zero mock estimates.
- The exported game passed 14 headless paths plus three rendered paths with 56 captures at 3840 × 2160. The archive and executable installer tests ran on disposable targets. The corrected maths bank, weekly calendar, marking layouts, document index, duplicate map and open-answer guides were compared byte for byte with the executable. The [game timings](GAMES.md) compare the builds immediately before and after the games work.

Windows file size is 162,942,416 bytes. SHA-256 is `d065a785884f9d65664954b40f74d505a1e54d99fbf5be78b9beacfe5fd3244a`.


## Planning a first mock

Use the [baseline schedule](BASELINE.md) as an example. Check the [VBS timetable](https://externisten.vbs.ac.at/richtung/berufsreifepruefung/berufsreifepruefungtermine/) and eligibility with the school. The written exams and later oral appointments are separate. A project requires approval and a reviewer. Oral assessments require a partner.
