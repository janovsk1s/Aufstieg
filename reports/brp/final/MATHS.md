# Maths coverage and marking

Use **K → Q → F3** in the Windows build. The first page starts with probability, because the old evidence is thin and these are common in the two papers examined. Work in German for at least one attempt on each unfamiliar operation. In the English interface **F7** shows the German task. Language changes and retries remain practice.

1. Choose one task. Write the model, units and calculator or graphing input, even if you can see the number immediately. Use **F6** if the working is on paper. Otherwise enter the working in the box. Separate several numerical answers with `;`.
2. Commit with **Ctrl+Enter** before checking the solution. For a drawing, use the displayed axes and scale. Compare your working with the point guide. Full credit depends on the specified steps. FLUX checks the numerical field or selected alternatives, while the written work remains a human judgement.
3. On a miss, identify the first incorrect step, solve a variant, then try a different method on another day. A right answer after seeing the key and another draw of a familiar template cannot establish transfer.
4. Save the May 2025 paper for the [baseline](BASELINE.md) if it is still unseen. Use the complete official key and an independent comparison for [score checks](SCORING.md).

## What the percentages mean

One opportunity means an active question requiring the relevant response, with a scoring key or an explicit criterion a reader can use. The primary metric from the earlier round credits a matching topic and format. The narrower audit additionally requires the sampled mathematical operation. Both are counts of opportunities, never marks earned.

| Metric | Windows 2.8 | This round |
|---|---:|---:|
| A, 24 points per sitting | 25/48 | 48/48 |
| Cluster P, 18 points per sitting | 20/36 | 36/36 |
| Topic and format | 45/84 · 53.57% | 84/84 · 100% |
| Operation and format | 11/84 · 13.10% | 84/84 · 100% |
| Statistics and probability, topic and format | 9/21 | 21/21 |
| Statistics and probability, operation and format | 4/21 | 21/21 |
| Maths preparation curriculum links | 27/29 | 29/29 |

The two paper samples are May and September 2026. Each scored instruction has one vote, so A accounts for 24/42 and P for 18/42 of each sample. A topic that happens to occur five times in those papers has five opportunities in the metric, even if the exercises share context. The 21 statistics and probability observations cover the A 5 and B_P 5 sections. The weighting comes from the two papers only. It cannot predict the 2027 distribution. The question booklets and corresponding keys are published separately for [A tasks](https://www.matura.gv.at/index.php?eID=dumpFile&f=7088&t=f&token=dbfed3d4c3f378e5552c7ee668d6a88bfc6a3bdf), [A solutions](https://www.matura.gv.at/index.php?eID=dumpFile&f=7089&t=f&token=d97334b02208a01d0effa05d72b6215298374ae5), [P tasks](https://www.matura.gv.at/index.php?eID=dumpFile&f=7094&t=f&token=e34fbdd32f3f41fdc2d2a2458af0d2549934a329) and [P solutions](https://www.matura.gv.at/index.php?eID=dumpFile&f=7095&t=f&token=a709cb98c5f367e5e4b6a2da5c7307ff982bc2d1).

| Response | Old topic/format coverage | Now | New exercises |
|---|---:|---:|---:|
| Open calculation, reasoning or interpretation | 32/43 | 43/43 | 284 |
| Short or half-open | 9/18 | 18/18 | 108 |
| Construct or draw | 3/6 | 6/6 | 44 |
| Choose one of five | 1/8 | 8/8 | 32 |
| Match two to four | 0/6 | 6/6 | 28 |
| Complete two gaps | 0/3 | 3/3 | 20 |
| Choose two of five | Outside this sample | Practised separately | 20 |

The [2027 change](https://www.matura.gv.at/index.php?eID=dumpFile&f=12870&t=f&token=79f3a1758f3e2e8f4e2521efc75e346c8cf63d6b) adds a format with no observed frequency in the earlier two terms. Each of the 42 [Teil A descriptors](https://www.matura.gv.at/index.php?eID=dumpFile&f=4484&t=f&token=044fcdf214f745850b93d0130e904acde131d75d) and nine [P descriptors](https://www.matura.gv.at/index.php?eID=dumpFile&f=1269&t=f&token=b46424379c0647c32e5bb40706248c44a65b4f58) has at least one dedicated method and marking exercise. This covers all named response types and descriptors separately. There is no assumption that every cross-product of method, context and format is appropriate or covered.

**What changed**
134 templates produce four stable draws each, in both languages. These are 536 presentations, including 128 on the eight statistics and probability descriptors. Numerical and selection checks cover 416 of the 536. The other 120 require manual interpretation or a drawing. The [generator and tests](../../../tools/variants/README.md) include a second derivation of the results. Tasks 001–084 target the sampled operations in printing order. 085–130 add other descriptors, methods and formats. 131–134 extend the [course curriculum](https://www.ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Anlage=3&Artikel=&Gesetzesnummer=20006670&Paragraf=&Uebergangsrecht=) with complex numbers, inference, matrices and an inequality. These earn no extra sample weight.

**What remains unknown**
A shorter guided task cannot establish full-paper stamina, independent strategy selection, tool use or marking quality. The 0/1 point cues are local practice guides. Only a full official paper uses its own permitted half points. The January 2026 comparison in [holdout.csv](holdout.csv) remains frozen at 12/42 for the prior bank. January is now known to the designers. No fresh holdout score is available. The [operation map](math-demand.csv), [exam opportunities](exam.csv), [curriculum links](competences.csv) and [topic list](topics.csv) make the denominators inspectable.


### Final audit

The last pass recomputed the meaning of all 984 displayed alternatives across 100 choice-based sheets in the two interface languages. It caught an ambiguity on the second draw of task 009. With probabilities of 0.3 and 0.7, two different expressions gave 0.79. The [retired draft](../../../tools/variants/retired.json) records the first version. Only one alternative now matches that result. Both languages show the calculations, and the exercise keeps its ID. Tests now reject a second mathematically valid option even when the answer index still looks right.
