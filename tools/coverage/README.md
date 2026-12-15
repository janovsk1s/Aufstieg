# Exam opportunity and curriculum map

From the repository root with Python 3.11 or later, run `python -m tools.coverage.report --out reports/brp/current` and `python -m unittest tools.coverage.test_coverage`. The command runs offline. It needs no player file.

- `inventory.csv` contains one row per item, lesson, worked example, open task or generator family. Stable IDs join to the game and journal. DE/EN renderings share an ID. Difficulty is an author estimate by stage. It is not an empirical success rate. `alignment` marks precursors, logistics, optional ungraded work and non-BRP material.
- `competences.csv` links [statutory descriptors](sources.md) to candidate activities and lessons. A mapped activity can cover only one facet of a broad descriptor. A gap means that no direct match was assigned in this crosswalk. It warrants review rather than a conclusion that learning is impossible.
- `topics.csv` covers the 93 game headings. `exam.csv` shows each sampled opportunity, weight and live IDs. `summary.json` contains the separate coverage scores. They are conditional on the route and two sampled papers.
- `overlap.csv` groups exact practice replays and reviewed rephrasings. Treat translations, linked cases and changing numbers in the same example as familiar. Repeatable generators get family rows, never infinitely many questions.

The map is a reviewable editorial crosswalk. Question-level overrides take precedence over catalogue defaults. Broad action tags indicate the opportunity to work on a method, not the quality of a solution. Review changes in the catalogue, marking guide and new sessions before reusing the weights.

## Maths operation review

The primary coverage rule counts matching topics and response classes. Read `math-demand.csv` alongside it. Each of the 84 May and September instructions has a short description of the actual work and a separate judgement. A family must elicit the central operation in that response class. The correct direction, representation and modelling step matter. If the exam requires an extra conversion, diagram, argument or construction absent from the practice prompt, withhold the narrow match. An additional step in a drill is acceptable when the target operation itself is still required. For example, computing an angle from a dot product cannot be learned from the norm alone. A combined displacement task does require the norm. These are judgement calls by one reviewer, sensitive to the grain of the comparison. They are not validated item equating.

The comparison reconstructs the original desk by excluding the new `paper-drill/` bank. This rule assumes the old 35 desk tasks are unchanged. `demands.py` explicitly allows reviewed family and form combinations and their four draws. Adding an operation requires reviewing its wording, marking rule and exemplars against the [sample](sources.md). The programme refuses an entirely new topic and format match until reviewed. The January check keeps its earlier, broader definition.

## Other journal destinations

`activities.csv` is separate from the authored question count. It covers the shared rationale and personal-example prompts for each of the 77 missions, the identifiers for arithmetic, memory and route generators, the reaction choices, manual maths scoring positions and external session markers. An asterisk stands for generated parameters or a parameter hash. The existing project assignment doubles as its completion marker. Session and scoring markers identify a record and never duplicate paper credit. Self-explanations cannot be scored merely for being filled in. The same shared prompts and generators already existed in 2.7.0. Their inclusion in this supplementary index is an audit correction, not an increase in practice coverage.
