# Open-response release check

From the repository root run `python -B -m tools.open_items.audit`. The integrated command
`python -B -m tools.content.validate --out reports/brp/final` writes `open-review.csv`.
Run `python -B -m unittest tools.open_items.test_open_items` and the isolated Godot
`open_guides_tests.gd` suite when editing a task or model.

The check separates noninteractive references and procedural definitions from learner responses.
It enforces a one-to-one response/guide map, prompt and guide review hashes, full German
pair targets, seven genres, ten oral areas with charts, nine business chapters and the external project checklist.
The surrounding validator also locks source articles, translations and calculation checks.
Read the prompt, its source, expected performance and guide together before changing a digest.
Retain the previous wording with the issue in `retired.json`. Never regenerate the manifest blindly.

Demand is a judgement about a task, with no learner difficulty measurement. For English, a
listener still checks communication. In German, a reader checks both texts and the actual
oral response. In BWRW, use the company's approved evidence and the school criteria.
A guide can illustrate one valid approach. It cannot certify a language level, a project,
a proof, an oral performance or a pass. Open responses have no machine score.
