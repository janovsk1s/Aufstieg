"""Place members from descriptions. Then work in the other direction from sets."""
MEMBERS = (("AB", "C", "", "ABC"), ("AC", "B", "BC", "A"),
           ("B", "ABC", "A", "BC"), ("", "AC", "AB", "C"))
# The second stage needs two or more regions, never a default single click.
EXPRESSIONS = (
    ("(A ∪ B) ∖ C", [1,2,3], "A oder B reicht. Auch A und B zusammen zählen. Streiche danach alle Felder in C.",
     "A or B is enough. Include their overlap. Then remove every region in C."),
    ("C ∩ (A ∪ B)", [5,6,7], "Beginne in C. Behalte nur die Teile, die auch in A oder B liegen. Die Mitte gehört dazu.",
     "Start in C. Keep the parts also in A or B, including the centre."),
    ("(A ∩ C) ∪ (B ∖ A)", [2,5,6,7], "Markiere die Schnittmenge von A und C mit der Mitte. Ergänze alle Teile von B außerhalb von A.",
     "Take the overlap of A and C, including the centre. Add every part of B outside A."),
    ("U ∖ (B ∪ C)", [1,8], "Entferne B und C vollständig. Es bleiben der Teil nur in A und die Fläche außerhalb aller drei Kreise.",
     "Remove all of B and C. Keep the A-only region and the area outside all three circles."),
)


def case(form,draw):
    if not form:
        names = MEMBERS[draw]
        key = [sum(2**"ABC".index(c) for c in name) or 8 for name in names]
        def people(de):
            def groups(name):
                return (" + ".join(name) if name else ("kein Kurs" if de else "no course"))
            return "\n".join(f"{letter}    {groups(name)}" for letter,name in zip("PQRS",names))
        de = ["Kurslisten", "Trage vier Personen ein. Alle besuchten Kurse sind angegeben.\n"+people(True),
              "Ein Kurs bedeutet genau einen Kreis. Zwei Kurse treffen sich außerhalb des dritten. Alle drei führen in die Mitte. Wer keinen Kurs besucht, bleibt außerhalb der Kreise.", "Felder"]
        en = ["Course lists", "Place four people. All courses attended are listed.\n"+people(False),
              "One course means only that circle. Two courses meet outside the third. All three meet in the centre. Anyone taking no course goes outside the circles.", "Regions"]
        params=list(names)
    else:
        expression, key, why_de, why_en = EXPRESSIONS[draw]
        de = ["Wer ist eingeladen?", "U enthält alle Personen. A, B und C sind Kursgruppen. Markiere alle Bereiche dieser Menge.\n\n"+expression,
              why_de,"Felder"]
        en = ["Who is invited?", "U contains everyone. A, B and C are course groups. Shade every region in this set.\n\n"+expression,
              why_en,"Regions"]
        params=[expression]
    return dict(id=f"paper-42-{form}-{draw}",catalogue=42,kind="plot" if form else "short",
                diagram=True,form=form,draw=draw,params=params,key=key,diagnostic={},de=de,en=en)
