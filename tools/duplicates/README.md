# Canonical exercise audit

Run `python -B -m tools.duplicates` and `python -B -m unittest tools.duplicates.test_groups` in the repository root. CI and the content validator check the same index. Use `--write` after reviewing new source links or semantic pairs to update only the packaged crosswalk.

The detector compares normalised visible tasks, follows practice references and verifies the ten reviewed rewordings against independent numerical results. Equal numbers alone never authorise a merge. Unreviewed semantic paraphrases may remain. A conflict, cycle, orphan, source mismatch or unapproved identical prompt fails the check. The original 103 links form 100 groups with 203 variants. Three groups span three different presentations.

Each canonical exercise retains the source variant, language, response shape and scoring key for every appearance. The runtime journal adds the canonical ID while retaining the historical ID, event identity, cancellations and exact display joins. The reader always derives group membership from the checked map. This also migrates v1 saves and earlier journal lines in memory without writing back. A duplicate display under another name cannot be a new independent result or establish an unseen transfer anchor. A later repeat is still useful for recall. Full-paper results use a separate material identity rule.

`inventory.csv` lists the original presentations for traceability. `canonical.csv` has the merged exercises and all variants. `overlap.csv` is the permanent crosswalk, including resolved links. Unique IDs count once within each competence. The same item can exercise more than one competence.

## Release check

Immediately after the maths changes, 4,235 live presentations became 4,132 distinct live records. These counts include references and templates. Of 3,000 live fixed keys, 2,928 are distinct. The 37 archived keys remain separate. Direct item-to-competence links fell from 5,330 to 5,321. Sampled format coverage remained 100% in each route, including 84/84 maths operations. Coverage counts do not measure mastery.
