# When would revisiting the schedule be worth the time?

**FLUX 2.9 keeps the existing intervals.** Practise normally. Repeated attempts to increase a counter have no transfer value. Never deliberately answer incorrectly to balance the data.

Use **FLUX-Readiness.cmd** to see counts and the status. The report can say **eligible for offline comparison** only when every condition below is met.

| Condition | Minimum | Reason for this local decision |
|---|---:|---|
| Comparable same-item reviews | 1,000 | Reserve 800 for a possible fit and 200 for a genuinely later check |
| Distinct canonical items | 200 | Avoid a long log built from a handful of familiar examples |
| Elapsed time between first and last eligible review | 90 days | Observe a full long-review horizon |
| Review gaps below 30 days and at least 30 days | 100 in each group | A stream of only short intervals says little about extended retention |
| Older portion | 800 reviews, including 80 successes and 80 failures | Cover both outcomes across many items |
| Newest whole study dates | At least 200 reviews, including 20 successes and 20 failures | Check calibration on newer days without splitting one session or selecting dates by outcome |

This is a **proposed FLUX threshold**. The [Anki manual](https://docs.ankiweb.net/manual/deck-options) warns about sparse data and inconsistent grading. The [open benchmark](https://github.com/open-spaced-repetition/srs-benchmark) uses earlier training and later evaluation data. Neither establishes these exact counts for individual learners. At 80% recall, 200 independent Bernoulli attempts give a rough 95% half-width of 5.5 percentage points. Repeated items and common study days can make the effective precision worse.

## What counts

Compare consecutive attempts on the same canonical **and** original fixed item in the same language, on different local dates at least 12 hours apart. Use direct, objectively scored, timed observations with known absence of hints. Stop a sequence on an intervening reveal, assisted attempt, interruption, immediate auto-check, pressure game, ungraded item or ambiguous record. A changed item from the 7/30/90-day sequence has a different identity. It can supply transfer evidence without being a repeat for this purpose. Different labels for one duplicate never create additional cards. Confidence is not an FSRS rating.

The counter describes the available history only. No package is installed, no parameters are fitted and no due date changes. Some curricula will never yield this many identical repeats. That is a reason to keep the current approach.

## What would follow a positive signal

Review these criteria before testing any scheduler on local data. Define how a binary result would be mapped, guard the later dates from tuning and compare forecasts with a simple empirical baseline by gap and prior outcome on the same held-out items. Check log loss, calibration by gap and uncertainty across items. Reject any apparent advantage confined to short lags or repeated easy items.

A forecast advantage on the old schedule cannot establish that a different schedule improves retention or reduces work. A separate, pre-agreed comparison would need unseen transfer, new timed papers and minutes of practice. Do not disturb the exam period to run it.
