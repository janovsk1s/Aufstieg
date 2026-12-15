# Paired maths cases

From the repository root use `python -B -m tools.variants` to check the packaged data and `python -B -m unittest tools.variants.test_variants` to run the tests. `--write` replaces **only** the generated maths bank after the second solver passes. It never writes to the player's profile. The content review ledger still requires a separate human review of any change.

The two forms per family need different quantities or models. Each form has four parameter sets, shared between German and English. The first independent changed form can count as local near transfer after a base attempt. Viewing a solution, leaving mid-question or trying an equivalent draw consumes its novelty. Repeating the same mathematical structure with new numbers keeps it in practice. Counts are conservative across languages. There are at most 14 such probes.

The solver uses enumeration, mass propagation, quadrature or other independent calculations. It cannot certify wording, the quality of a learner's method or equivalence to a real exam point. Open workings still need a reader. These are original cases, never copied exam questions.

The generated file also contains one candidate error per numeric case when unambiguous. A separate computation in `verify.alternative` checks the value. In `paper-21-1-2` the minimum slope equals the time requested. The alternative is suppressed. Text asks which quantity to check. The learner's intention cannot be inferred. No hint appears before a committed answer.

## Three sets

The extra Cluster P family uses four element placements and a second task requiring a set expression to be drawn. Click anywhere in a region or press 1 through 8. The exterior of the three circles is inside the universal set. Use Backspace or Undo to remove the latest placement. Toggle shaded regions directly. Press Ctrl+Enter to check the full answer. The solution shows the correct diagram alongside the submitted region numbers. No praise or signal is given for a partial selection.

The authoring code encodes membership with three bits. A second solution uses an explicit partition and set operations. A 2-to-4 matching question and inference about unknown counts are still separate tasks. The broad format proxy gives a match for diagram completion by topic, even when the exact unknown is different.

## Direct modelling

The A 2.8 modelling family has its own IDs, independent of the existing numerical three-variable cases. In each of three lines enter one direct equation for the requested condition. Use the specified variables, linear terms and constants, + or −, optional coefficient multiplication by * or · and =. Expand brackets and clear denominators first. Use up to six integer and four decimal digits per coefficient, including a leading zero if needed. The input caps are 96 characters per line and 300 in total. Invalid syntax leaves the exercise open. Expressions never run as code.

The checker compares each constraint separately in scaled integer arithmetic. Order, swapping sides and non-zero proportional rewrites are permitted. Arbitrary combinations of rows or just the final values can be equivalent as a system, but do not answer the request for the three original constraints. A missing match identifies the condition to check. The result is a measure on this structured task only. The reader still has to assess free reasoning on an actual paper.

## Maths desk worksheets, round two

Run `python -B -m tools.variants` from the repository root. The command checks both the earlier 112 cases and the new 536 sheets. Use `--write` only after reviewing a generator change. The normal content validator runs the independent checks and rejects an unnoticed bank edit.

`sheets.py` assigns immutable exercise numbers. Each has four precomputed draws. The same draw is used for both languages. Response shape, printed data, labels and point guidance are part of the task. IDs 001–084 each train one previously coded operation in printing order. Items 085–130 add missing descriptors, complementary methods, more statistics and May 2027 two-of-five work. 131–134 cover course extensions and receive no extra sample weight. A second solution in `proofs.py` checks numeric keys and choice text, including recurrences, regression residuals, cumulative probabilities and inverse substitutions. The checks include diagram geometry and some formula identities. They cannot establish natural-language equivalence, the difficulty of a prompt or the quality of a learner's proof.

In FLUX use **K → Q → F3**, then Page Up or Page Down. F3 on the list toggles the chosen response format. F6 confirms that work was done on paper. Use Ctrl+Enter to check a response and separate multiple numbers with a semicolon. F7 in the English interface shows the German task. Commit before reading the marking point. A reader should inspect the actual steps and mark the page 0 or 1. A matching number alone cannot certify a written solution. No independent examination, transfer or ability claim is attached to a draw.

Run `python -B -m unittest tools.variants.test_sheets` and the isolated Godot suite `tests/work_pages_tests.gd`. Its optional desktop `--capture` check verifies actual hatching pixels on a 1600 × 900 viewport.

### Check the other choices

The same validator calls `alternatives.check_options` on all 100 generated choice sheets (492 options per language). It checks the full set of possible answers, including deliberately false statements. It compares both languages, the order seen by the player and the saved key. The checks use the printed probability expressions, plotted data, membership sets and task-specific arithmetic. Textual statements use a reviewed interpretation per template. An option can have different wording and still give exactly the same probability as the key.

[The disabled draft](retired.json) of w009-1 is a regression case. With independent fault probabilities 0.3 and 0.7, “at least one” and “not both” each had probability 0.79. Two different options were therefore correct in that draw. The replacement distractor evaluates to 0.51. Original task IDs and correct positions are unchanged. The exercise never shipped in the ambiguous form.
