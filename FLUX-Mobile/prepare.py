"""Assemble the phone curriculum from the shared, authored desktop sources."""
import json
from pathlib import Path
from shutil import copyfile

ROOT = Path(__file__).resolve().parent
GAME = ROOT.parent / "Aufstieg-Spielprojekt"
WEB = ROOT / "www"


def read(name):
    return json.loads((GAME / (name + ".json")).read_text("utf-8-sig"))


def create():
    index = read("stoff")
    quiz = read("academy/practice")
    graphs = read("academy/labs")
    lessons = read("academy/math") + read("academy/text")
    ids = set()
    for r in lessons:
        k = r["id"]
        assert k not in ids and all(p in ids for p in r["prev"]), k
        ids.add(k)
        if k.isdecimal():
            topic = index[int(k)]
            r.update(area=topic["f"], topic=topic["topic"])
        else:
            r["area"] = dict(m="ma", b="bw", d="de", e="en", g="gr", v="lv", l="lv")[k[0]]
        assert (r["area"] == "ma") == (k in graphs)
        assert all(len(q) == 5 for q in quiz[k].values())
    assert len(lessons) == 147 and ids == set(quiz)
    assert sum(len(g["states"]) for g in graphs.values()) == 541
    orig = read("sprint/fragen")
    hints = read("sprint/irrwege")
    english = read("i18n/gates.en")
    follow = read("praxis")
    follow_en = read("i18n/practice.en")
    cards = {}
    for i, subject in enumerate(index):
        code = subject["f"] + "-" + str(i)
        detail = follow[code]
        group = detail["id"]
        idx = detail["variant"]
        key = group + "." + str(idx)
        row = orig[group][idx]
        numeric = len(row) == 6
        card = {"id": str(i), "type": "number" if numeric else "choice"}
        if numeric:
            card["value"] = row[5]
        if "number" in detail:
            card["result"] = detail["number"]
        for lang in (["native", "en"] if subject["f"] == "ma" else ["native"]):
            q = row[:5] + hints[key] if lang == "native" else english[key]
            ext = detail if lang == "native" else follow_en[code]
            assert len(q) == 7 and len(set(q[1:4])) == 3, (code, lang)
            card[lang] = dict(prompt=q[0], options=q[1:4], why=q[4:7],
                              change=ext["change"], reason=ext["reason"])
            if lang == "en":
                next(r for r in lessons if r["id"] == str(i))["topicEn"] = ext["topic"]
        cards["p" + str(i)] = card
    # Keep the separate German delayed assessment forms out of routine practice.
    grammar = read("learning/de_precision") + read("learning/de_style")
    for n, skill in enumerate(grammar):
        for j, c in enumerate(skill["cases"][:4]):
            cards["g%d-%d" % (n, j)] = {
                "id": "g%d" % n, "type": "edit",
                "native": dict(prompt=c["cue"], text=c["source"], answers=c["answers"], why=c["why"])
            }
    for n, skill in enumerate(read("learning/latvian")):
        for j, c in enumerate(skill["cases"]):
            cards["l%d-%d" % (n, j)] = {
                "id": "l%d" % n, "type": "edit" if skill["edit"] else "word",
                "native": dict(prompt=skill["action"], text=c["task"], answers=[c["answer"]], why=c["why"])
            }
    assert len(cards) == 237 and all(c["id"] in ids for c in cards.values())
    assert sum("result" in c for c in cards.values()) == 46
    sealed = {c[0] for q in quiz.values() for series in q.values() for c in series[2:]}
    for c in cards.values():
        for k in ("native", "en"):
            if k in c:
                assert c[k]["prompt"] not in sealed and c[k].get("text") not in sealed
    sets = {key: read("learning/" + name) for key, name in (
        ("de", "de_writing"), ("lv", "latvian_writing"), ("en", "speaking"), ("bw", "cases"))}
    return dict(lessons=lessons, quiz=quiz, graphs=graphs, cards=cards, sets=sets)


def main():
    WEB.mkdir(exist_ok=True)
    data = create()
    for name in ("Barlow-Medium.ttf", "Barlow-Bold.ttf", "BarlowCondensed-BlackItalic.ttf",
                 "BarlowCondensed-Bold.ttf", "barlow-OFL.txt", "barlowcondensed-OFL.txt"):
        copyfile(GAME / "art/fonts" / name, WEB / name)
    copyfile(GAME / "art/horizon/winter.png", WEB / "winter.png")
    copyfile(GAME / "art/flux.svg", WEB / "flux.svg")
    source = json.dumps(data, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    (WEB / "lessons.js").write_text("window.FLUX_DATA=" + source + ";\n", "utf-8", newline="\n")
    print("147 lessons, 735 Academy questions, 237 practice cards, 93 changed cases, 73 workshops")


if __name__ == "__main__":
    main()
