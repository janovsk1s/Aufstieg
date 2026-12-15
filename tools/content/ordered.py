"""Second solution pass for the contextual, free and ordered response banks.

Index positions are 1-based in Unicode-sorted order, never game or storage order.
These references identify one acceptable answer. The bank may list alternatives.
"""
import json

FREE = {
    "de": "sei|deren|darauf|der|wüssten|frisches|angekommenen|ob|denjenigen|habe|fehlender|hätten".split("|"),
    "en": "whether|one|come off|since|up|have misheard|might|by|replace|whose|long|off".split("|"),
    "lv": "kuras|kuram|māsām|gaidām|saraksta|kurām|parādoties|jāreģistrē|saņemto|savu|ieradīšoties|saņēmušas".split("|"),
}
ARRANGE = {
    "de": "1234 1432 1423 1243 1423 1432 1234 1234 1234 1324 1324 1342".split(),
    "en": "1342 1243 2314 1234 1432 1423 1432 2413 1243 1423 1342 1243".split(),
    "lv": "2314 1234 1324 1324 1234 1432 1324 1324 1423 1423 1423 1342".split(),
}
RETURNS = {
    "de": """seien erst am Abend eingelangt
mit dem Emil die leeren Kisten abgeholt hat
auf dessen Deckel
Obwohl die Sternwarte neue Fotoplatten erhalten hat, bleibt das Bild vom See unscharf.
Womit rechnet die Klinik?
sowohl die Lampen an die Talstation als auch die Akkus an die Sternwarte
denen das Team die Briefe anvertraut hat
Während Emil die Pakete sortierte, schrieb Ida die Namen von der Scheibe ab.
brächten die Glocken zur Seilbahn und nähmen die Kiste mit
jeder Karton einzeln gewogen werden musste
einem knusprigen steirischen Weckerl
der Umschlag neu versiegelt worden war
der gestern ins Tal zurückgekehrten Gäste
die Pakete am Kai vertauscht worden seien
ob die Hütte beide Lichtzeichen empfangen hat
Emil den Abholschein entdeckt hatte
diejenigen, denen
hätte Ida den Fahrplan nicht vorlesen müssen
habe den Abzug erst am Abend schicken können
ob der Brief vor der Abfahrt zugestellt werden konnte
des allmählich verblassenden Schriftzugs
an dessen Rahmen der silberne Stern fehlt
hätten die Briefe erst nach Kassaschluss zählen können
Obgleich die Liste berichtigt worden war, durfte sie nicht ausgehängt werden.""".splitlines(),
    "en": """whether the harbour office signed for both cases
Could you tell me where the porter left the parcel?
Do you mean the ones with red straps?
Would you mind spelling the surname on the envelope?
had come off
No, they have not. They are still in the lobby.
for two hours
Could you confirm the guide’s surname before we issue the ticket?
was breaking up
I can confirm the rehearsal, but I cannot confirm the concert yet.
have written down
How about collecting the cases today and returning the straps tomorrow?
might have taken
Can you find out where the archive boxes were stored?
by until
According to the porter, the camera belongs to the observatory. Can you check the register?
Please replace the broken lid with a smaller one.
Had we copied the address, the parcel would have reached the lodge.
Nora, whose folder was found at the clinic, called.
which frames you would send first
Unless the director signs the form, we cannot confirm the seat.
forty fourteen
Please put it off until Friday.
I will send the log as soon as both clerks have signed the release.""".splitlines(),
    "lv": """kurām
Līga, vērojot ezera krastu, pamanīja laivu.
kuriem
atrodoties
jaunajām pētniecēm
Kurjers parakstījās žurnālā, kad dežurante viņam pasniedza aploksni.
lasām dodam
salīdzinādamas
jaunā pielikuma
Viesnīca jautā, vai kurjers jau ir saņēmis sūtījumu.
kuru
Sejas var pazīt, lai gan ūdens ir sabojājis attēlu malas.
attālinoties
Somā atrada gan karti, gan piezīmju grāmatiņu.
jāaizpilda veidlapa
Atgriezušās
atnestajām
Kamēr kurjers pārrakstīja adresi, dispečere salīdzināja zīmējumu ar pasūtījumu.
savā jaunajā
Kurjers Zanei, viesnīcas pārvaldniecei, pasniedza vēstuli.
atgriezīšoties
Klīnika jautā, vai soma, kuru vakar nosūtīja no ostas, jau ir viesnīcā.
pārbaudījuši parakstījuši
būtu ierakstījuši""".splitlines(),
}
CONTACT = """whose
has been found
where it goes
leaving
denen
vorgesehene
Aufgrund
drucken können
seien eingetroffen
derjenigen
verpackt worden
bestellten
ankämen
darauf
nosūtītās
pienākšot
deren
gefunden hätte
had been sent
kept""".splitlines()
HUNT = """Call the company whose paint has peeled off.
have been returned
Do you know when the last car left?
not leaving
deren
einstudierten
Weil die Freigabe verspätet erfolgte, begann die Vorstellung später.
hätten drucken können
habe verlassen
denjenigen
sei geöffnet worden
gedruckten
ob gewesen seien
Wir hatten uns darauf verlassen, dass die Lieferung pünktlich ankommen würde.
nosūtīto
esot ieradies
dessen
geklopft hätte
had been corrected
had not changed""".splitlines()
# Four situations per location. Match a need to each of three clues, in clue order.
NEEDS = "123 123 321 312 132 123 231 321 231 312 231 312 123 321 321 312 312 312 231 231".split()
CALL = "1342 1342 1234 1234 1423 1423 2431 1423 1234 1432 1432 1243".split()
FIELD = "45 23 34 12 15 15 15 23 45 35 35 24 14 12 24".split()


def arrange(parts, code):
    ordered = sorted(parts)
    if len(set(ordered)) != len(ordered) or len(set(code)) != len(code):
        raise ValueError('Ambiguous tile choices or repeated index')
    return [ordered[int(d) - 1] for d in code]


def solutions(base):
    def read(name):
        return json.loads((base/(name+".json")).read_text("utf8"))

    oracles = {}
    packets = {r["id"]: r for r in read("aurora/comms")}
    for lang in FREE:
        group = "aur_" + lang + "_"
        for index,(word,code) in enumerate(zip(FREE[lang],ARRANGE[lang],strict=True), 1):
            oracles["comms/"+group+f"{2*index-1:02d}"] = word
            k = group + f"{2*index:02d}"
            oracles["comms/"+k] = " ".join(arrange(packets[k]["parts"],code))
        family = "return_german" if lang == "de" else "return_radio"
        for index,answer in enumerate(RETURNS[lang],1):
            oracles[f"{family}/{group}{index:02d}"] = answer
    tracks = sorted(read("aurora/contacts"),key=lambda r:r["id"])
    for row,text,follow,code in zip(tracks,CONTACT,HUNT,NEEDS,strict=True):
        k = row["id"]
        oracles["contacts/"+k] = text
        oracles["return_hunt/"+k] = follow
        items = [clue["item"] for clue in row["reports"]]
        for j,item in enumerate(arrange(items,code)):
            oracles[f"report/{k}/{j}"] = item
    for i,(call,code) in enumerate(zip(read("arcade/dialoge"),CALL,strict=True)):
        oracles[f"call/{i}/2"] = " ".join(arrange(call[5],code))
    for row,code in zip(read("learning/fieldwork"),FIELD,strict=True):
        texts = [line[1] for line in row["lines"]]
        oracles['field/'+row['id']+'/lines'] = sorted(texts.index(line) for line in arrange(texts,code))
    return oracles
