extends "res://play.gd"

# Nachweise bleiben von Spielfortschritt und Hilfen der Kampagne getrennt.
const MockEvidence=preload("res://learning/mock_evidence.gd")
const Baseline=preload("res://learning/baseline.gd")
const ScoreCheck=preload("res://learning/score_check.gd")
var score_check=ScoreCheck.new()
const MathMarks=preload("res://learning/math_marks.gd")
const GermanOral=preload("res://learning/german_oral.gd")
const ProjectCheck=preload("res://learning/project_review.gd")
const GermanMarking=preload("res://learning/german_rubric.gd")
const H_NAME={"M":"Angewandte Mathematik","D":"Deutsch · Klausur","DM":"Deutsch · mündlich","E":"Englisch · mündlich","B":"BWRW · Projektarbeit","BP":"BWRW · Präsentation","BM":"BWRW · Fachgespräch"}
const H_INFO={
	"M":"270 Min. · Ein ganzer offizieller BRP-Satz, Cluster P, Teil A und B. Auf Papier mit zugelassener Formelsammlung und zulässigem Rechner bzw. GeoGebra im Prüfungsmodus. Kein Netz, keine eigenen Daten, keine KI. Geräte vorher prüfen.",
	"D":"300 Min. · Offizieller BRP-Satz. Aus drei Paketen eines wählen und beide Texte schreiben. Wortgrenzen der Aufgaben beachten. Prüfungsmedium wie beim Antritt, auf Papier wenn vorgeschrieben. Nur zugelassenes Wörterbuch, kein Netz und keine KI.",
	"DM":"VBS · Zur eigenen Probeklausur einen neuen Text samt Auftrag vorbereiten lassen. Kurze Folien erstellen, ca. 5 Min. frei präsentieren. Dann Passagen deiner Klausur diskutieren. Übungszeiten für Vorbereitung und Diskussion sind 20 und 6 Min.",
	"E":"VBS · Zwei frische Themen zur Wahl mit verdeckten Impulsen vorbereiten lassen. Rund 30 Min. Vorbereitung, ca. 4 Min. Monolog zum Material, dann Dialog auf Englisch. 6 Min. Dialog sind eine Trainingsannahme. Eine zweite Person übernimmt die Gesprächsrolle.",
	"B":"VBS · Eigene Projektarbeit und Projekthandbuch gegen die aktuelle Checkliste abgleichen. Erste Handbuchfassung spätestens drei Wochen nach Anmeldung. Für die Schlussprüfung brauchst du auch Abgabeunterlagen und Belege. Hier wird kein Projekttext erzeugt.",
	"BP":"VBS · Präsentiere deine eigene Arbeit frei mit Folien in 5 bis 6 Minuten vor einer anderen Person. Danach 3 Minuten Diskussion als Training. Halte die Belege zum Projekt griffbereit.",
	"BM":"VBS · Eine zweite Person stellt einen neuen fachlichen Ausgangsfall. Bereite die Antwort vor, erläutere deine Entscheidung und diskutiere drei weitere Fragen. Eigene Übungszeiten sind 15 Min. Vorbereitung, 3 Min. Einstieg und 9 Min. Gespräch."
}
const H_RULE={
	"M":"Pro Satz 20 von 42 Punkten für Genügend laut Schlüssel. Eigene Reserve +4 Punkte, also mindestens 24. Dein persönliches Ziel „Gut“ liegt bei 31 von 42. Nur Sätze mit passendem Schlüssel und Format zählen.",
	"D":"Mit offiziellem Raster und Kommentierung des Termins bewerten. Eigene Reserve bei positiver Klausur umfasst sämtliche Arbeitsaufträge, beide Wortgrenzen und sichere Erfüllung in Inhalt, Struktur, Stil und Sprachnormen.",
	"DM":"Trainingsmaßstab nach VBS-Ablauf. Präsentation und Diskussion müssen gelingen. Reserve durch konkrete Textbelege, eine begründete Überarbeitung und spontane Antworten auf neue Einwände.",
	"E":"Trainingsmaßstab nach VBS und GERS B2. Zusammenhängend sprechen und spontan interagieren. Reserve durch präzise Belege, Klärung eines Missverständnisses und begründete Alternativen.",
	"B":"Alle drei Teile einzeln positiv. VBS gewichtet Arbeit mit 20 %, Präsentation mit 20 % und Fachgespräch mit 60 %. Hier zählt eine vollständige, eigenständig erstellte und anhand der VBS-Vorgaben geprüfte Fassung.",
	"BP":"Eigener Maßstab nach VBS. Im Zeitfenster frei und verständlich sprechen, Daten erläutern und Einwände belegt beantworten. Der Nachweis der Arbeit und das Fachgespräch bleiben getrennt.",
	"BM":"Eigener Maßstab nach VBS. Rechnungswesen und Betriebswirtschaft fachlich richtig erklären, den Lösungsweg zeigen und auf eine veränderte Annahme mit einer begründeten Entscheidung reagieren."
}
const H_CHECK={
	"M":["Die Punkte stammen aus der Einzelkorrektur nach dem passenden offiziellen Schlüssel mit 20 / 42 als Positivgrenze."],
	"D":["Beide Texte erfüllen alle Arbeitsaufträge, Textsorten und Wortgrenzen.","Inhalt und Aufbau beider Texte erfüllen das Wesentliche zur Gänze oder besser.","Stil, Ausdruck und normative Sprachrichtigkeit sind laut Raster sicher erfüllt."],
	"DM":["Alle Aufträge mit Textbelegen frei präsentiert.","Klausurpassage und Textsortenentscheidung erklärt.","Einwand beantwortet und konkrete Verbesserung begründet."],
	"E":["Monolog mit Materialbezug, Gliederung und passendem Wortschatz auf B2.","Spontan auf das Gegenüber eingegangen und Missverständnis geklärt.","Verständlich und flüssig gesprochen, Alternative mit Beispiel begründet."],
	"B":["Projekt bestätigt, Handbuch mit Auftrag, Analysen, Struktur, Meilensteinen, Ressourcen und Kosten vollständig.","Eigene Theorie und Praxis, Quellen, Anhänge und Tätigkeitsprotokoll samt Stundensumme geprüft.","Formalia, Eigenständigkeit, Plagiats-/KI-Scan und Abgabe laut VBS-Checkliste geprüft."],
	"BP":["Freier Vortrag mit gut lesbaren Folien und Blickkontakt in 5 bis 6 Minuten.","Daten, Methode und Projektnutzen verständlich belegt.","Grenzen benannt und neue Einwände konkret beantwortet."],
	"BM":["Ausgangsfall und Fachfragen in BW und RW richtig beantwortet.","Rechenweg und betriebliche Folgen nachvollziehbar erläutert.","Neue Annahmen aufgegriffen und eigene Entscheidung verteidigt oder revidiert."]
}
const OpenGuides=preload("res://learning/open_guides.gd")
const H_ASK={
	"E":[
		["I think you promised a guaranteed result. Is that what you meant?","So you're saying there's no risk at all. Could you clarify?","I thought your source covered everyone. Have I got that right?","Sorry, I took that as a firm deadline. Did I misunderstand?"],
		["Who might disagree with your recommendation, and why?","Tell me about one practical example in Vienna.","We have half the budget now. What changes?","How reliable is your evidence? Explain one limitation."],
		["Suggest an alternative and compare its main drawback.","I still disagree. Can we find a compromise?","What would you say to someone worried about fairness?","How would you explain your point to a new colleague?"]
	],
	"DM":[
		["Welche Passage deiner Klausur trägt deine Hauptaussage? Lies sie vor und begründe.","Zeige an deiner Einleitung, wie du die Zielgruppe ansprichst.","Welche Formulierung in deinem Text könnte missverstanden werden?","Zeige eine Stelle, an der du bewusst einen Übergang geschaffen hast."],
		["Welche andere Deutung lässt der Ausgangstext zu?","Welchen Bezug zum Ausgangstext würdest du präzisieren?","Welche Aussage im Material ist am schlechtesten abgesichert?","Wie könntest du eine Wertung von einem belegten Befund trennen?"],
		["Überarbeite eine Passage für eine jüngere Zielgruppe und begründe.","Formuliere deinen Schlusssatz neu. Was verbessert sich?","Was würdest du streichen, wenn du 30 Wörter zu viel hast? Begründe die Kürzung.","Wie würdest du denselben Gedanken in einer anderen Textsorte formulieren?"]
	],
	"BP":[
		["Welche Entscheidung kann der Betrieb jetzt treffen?","Wer profitiert, wer trägt die Kosten?","Was war dein eigener Beitrag?","Welche Annahme ist für dein Ergebnis entscheidend?"],
		["Wie belege ich die zentrale Zahl deiner Präsentation?","Welche alternative Erklärung hast du geprüft?","Wie hast du deine wichtigste Quelle geprüft?","Woran würdest du einen Messfehler erkennen?"],
		["Was würdest du bei halbem Budget ändern?","Welcher Einwand würde deine Empfehlung kippen?","Wie würdest du den Erfolg nach einem Monat überprüfen?","Welche deiner Schlussfolgerungen ist am wenigsten belastbar?"]
	],
	"BM":[
		["Du kaufst eine Maschine um 600 € auf Ziel. Später zahlst du per Bank vom Guthaben. Buche beide Schritte ohne Steuer und erkläre die Bilanzwirkung.","Eine Maschine kostet 6.000 € und hält drei volle Jahre. Erkläre lineare Abschreibung auf null und Zahlungswirkung.","Ein Stück bringt 12 € bei 7 € variablen Kosten. Erkläre die Gewinnschwelle bei 400 € Fixkosten.","Erkläre mit Übungszahlen, warum Brutto, Netto und Personalaufwand verschieden sind."],
		["Die falsche Ware kommt zum vereinbarten Termin. Welche Belege brauchst du und wie reagierst du?","Ein Schlüsselmitarbeiter fällt aus. Wie planst du Aufgaben und Übergaben neu?","Wann ist ein größerer Lagerbestand trotz Mengenrabatt ein Nachteil?","Wie vergleichst du zwei Werbekanäle bei ungleichen Kosten und Kaufzahlen?"],
		["Was ändert sich bei 20 % weniger Nachfrage? Verbinde deine Antwort mit einem Finanzierungsrisiko.","Die Bank verlangt früher Geld zurück. Unterscheide Ergebnis und Liquidität an einem Beispiel.","Ein Konkurrent senkt den Preis. Welche Kosteninformationen fehlen dir für eine Reaktion?","Die Investitionskosten steigen. Was prüfst du vor einer neuen Freigabe?"]
	]
}
const H_DRILLS=[
	["Zeit einteilen",90,"Plane eine Deutschklausur mit zwei Texten von 600 und 300 Wörtern. Verteile 300 Minuten auf Auswahl, Planung, beide Texte und Kontrolle.","Ein möglicher Plan ist 20 Minuten Auswahl, 30 Minuten Planung, 145 und 75 Minuten Schreiben sowie 30 Minuten Kontrolle. Prüfe Summe und Puffer."],
	["Operatoren lesen",60,"Ein Auftrag verlangt „Vergleiche beide Vorschläge und beurteile ihre Eignung für Pendler“. Erkläre laut, welche Leistung über eine Beschreibung hinausgeht.","Beide an denselben Kriterien vergleichen, Unterschiede zeigen und ein Urteil für Pendler mit Belegen begründen."],
	["Genau lesen",45,"Ein Lager umfasst 70 Pakete, davon sind 16 reserviert. Angefragt ist die Zahl der noch frei verfügbaren Pakete. Formuliere eine vollständige Antwort.","54 Pakete sind frei verfügbar. Zahl, Einheit und die Einschränkung „frei verfügbar“ gehören in die Antwort."],
	["Textsorten & Länge",90,"Eine Meinungsrede vor der Schulvertretung soll 405 bis 495 Wörter haben. Du hast 520. Berechne die Mindestkürzung und nenne zwei Merkmale der Rede.","Mindestens 25 Wörter kürzen. Direkte Ansprache und ein begründeter Appell passen. Prüfe nach dem Kürzen alle Arbeitsaufträge."],
	["Rechner & Formeln",120,"Richte dein erlaubtes Gerät nach VBS-Vorgaben ein. Löse 5 + 2x = 17 grafisch und dokumentiere die Eingabe auf Papier.","Prüfungsmodus laut Gerät, zulässige Formelsammlung und keine Kommunikation oder eigenen Daten. Graphen y = 5 + 2x und y = 17 schneiden sich bei (6 | 17)."],
	["Rückfrage auf Zeit",45,"A customer calls your offer misleading. Ask a precise question, clarify the misunderstanding and offer a reasonable next step.","Prüfe, ob du den Streitpunkt eingrenzt, verständlich erklärst und einen konkreten nächsten Schritt anbietest."]
]
var hall_index=0

# A 48-instruction paper predates the 42-point key. Retain the old record
# in the archive, but never include it in the current readiness calculation.
func current_format(r):
	return r.get("key","")!="M" or str(r.get("title",""))>="2024-05"

func hall_results(k):
	var out=[]
	var seen={}
	for r in s.proof:
		if not r is Dictionary or r.get("key","")!=k:continue
		var token=MockEvidence.identity(r)
		if seen.has(token):continue
		seen[token]=true
		if MockEvidence.eligible(r,day):out.push_front(r)
	return out

func counted_mock(record):
	for r in hall_results(record.key):
		if is_same(r,record):return true
	return false

func reserve_label(k):
	var check=ScoreCheck.status(hall_results(k),day)
	if check!="agree":return ScoreCheck.label(check,english)
	var status=verdict(k)
	if status=="bereit":return "Buffer met" if english else "Reserve erreicht"
	if status=="noch nicht bereit":return "Below buffer" if english else "Unter der Reserve"
	return loc(status)

func hall_count(k):
	return 1 if k=="B" else 3

func verdict(key) -> String:
	var data=hall_results(key)
	for i in min(hall_count(key),data.size()):
		if not data[i].get("safe",false) or not data[i].passed:return "noch nicht bereit"
	return "bereit" if data.size()>=hall_count(key) else "zu wenig Evidenz"

# Keep stored results and phase IDs in the original language for old saves,
# timing checks and the question pool. Only translate authored text.
func hall_phase_name(label):
	if label.begins_with("Rückfrage "):
		return loc("Rückfrage ")+label.trim_prefix("Rückfrage ")
	if english and label=="Einstieg":return "Opening"
	return loc(label)

func hall_result_text(record):
	if not current_format(record):return loc("Älteres Format · nur Übung")
	var result_text=str(record.result)
	if not english:return result_text
	var parts=result_text.split(" · ")
	for i in parts.size():
		if parts[i].ends_with(" / 42"):parts[i]=parts[i].replace(",",".")
		else:parts[i]=loc(parts[i])
	return " · ".join(parts)

func hall_color(k):
	if ScoreCheck.status(hall_results(k),day)!="agree":return GOLD
	return {"bereit":GREEN,"noch nicht bereit":RED,"zu wenig Evidenz":GOLD}[verdict(k)]

func hall_select(k):
	exam_id=k
	no_anim=true
	exam_view()

func hall_top(title):
	page("map",.57)
	top(title)
	btn(loc("‹   Prüfsaal"),1320,31,236,57,exam_view,"dark",21,null,"hallhome")

func exam_view():
	page("map",.51)
	top(loc("Prüfsaal   /   Selbstauskunft"))
	if not exam_id in H_NAME:exam_id="M"
	var k=exam_id
	btn("First mocks" if english else "Erste Proben",677,31,207,57,Baseline.show.bind(self,k),"teal",20,null,"baseline")
	btn(loc("Technik üben"),896,31,207,57,hall_drill.bind(0),"dark",21,null,"drill")
	btn(loc("Protokolle"),1115,31,207,57,hall_history,"dark",21,null,"history")
	btn(loc("Vorgaben & Quellen"),1334,31,224,57,go.bind("sources"),"dark",20)
	var l=panel(42,112,451,750)
	tag(loc("Sieben Nachweise"),28,22,392,l)
	var ix=0
	for c in H_NAME:
		var b=btn("",24,69+ix*93,403,83,hall_select.bind(c),"teal" if k==c else "ghost",21,l,"exam"+c)
		txt(loc(H_NAME[c]),18,5,367,38,23,PAPER,"strong",b)
		txt(reserve_label(c)+(loc("   ·   aktiv") if c in s.exam else ""),18,41,367,32,19,hall_color(c),"body",b)
		ix+=1
	var p=panel(513,112,1045,750)
	var dates=loc("Termin offen")
	if k in s.deadlines:
		var left=dnum(s.deadlines[k])-stamp
		dates=nice(s.deadlines[k])+(loc("   ·   14-Tage-Check") if left>=0 and left<=14 else "")
	tag(dates,38,22,614,p)
	txt(loc(H_NAME[k]),38,60,604,55,35,PAPER,"title",p)
	txt(reserve_label(k),643,60,366,55,27,hall_color(k),"strong",p,2)
	var items=hall_results(k)
	var results=[]
	var bad=null
	for i in min(items.size(),hall_count(k)):
		results.append(hall_result_text(items[i]))
		if bad==null and not items[i].get("safe",false):bad=items[i]
	var brief="   /   ".join(results) if results else loc("Noch keine vollständige Auswertung")
	txt(loc("Gewertet  ")+str(min(items.size(),hall_count(k)))+" / "+str(hall_count(k))+"    ·    "+brief,38,126,963,50,21,hall_color(k),"strong",p)
	var reason_text=loc("Schwäche noch offen. Starte die erste vollständige Probe und halte fest, wo du unsicher bist.")
	if items:
		var focus=bad if bad!=null else items[0]
		reason_text=(("Last rehearsal below pass level. " if english else "Letzte Probe negativ. ") if not items[0].passed else "")+loc("Prüfpunkt · ")+str(focus.get("weak","–"))+loc("   /   Nächster Schritt · ")+str(focus.get("action","–"))
	txt(reason_text,38,183,966,96,21,RED if bad!=null else PAPER,"body",p)
	line(38,292,963,p)
	tag(loc("Dein Ablauf"),38,306,938,p)
	txt(loc(H_INFO[k]),38,341,966,105,21,PAPER,"body",p)
	tag(loc("Vorab festgelegt   /   eigener Bereitschaftsmaßstab"),38,461,965,p)
	txt((loc("Die letzten drei gültigen Proben müssen jeweils die Reserve erreichen. ") if k!="B" else "")+loc(H_RULE[k]),38,496,963,121,21,MUTED,"body",p)
	var current=hall_running()
	var next_text=loc("Weiter · ")+loc(H_NAME[current]) if current!="" else (loc("Projekt prüfen") if k=="B" else loc("Probe vorbereiten   ›"))
	if items:
		var first=ScoreCheck.comparison_target(items,day)
		var title=("Check baseline" if english else "Erste Probe abgleichen") if is_same(first,items.back()) else ("Review marks" if english else "Abgleich prüfen")
		btn(title+"   /   "+ScoreCheck.label(ScoreCheck.result(first,day),english),38,644,527,66,score_check.open.bind(self,first),"teal",20,p,"compare")
	else:
		txt("No independent comparison yet. Texts and speech need human assessment." if english else "Noch kein unabhängiger Abgleich. Texte und mündliche Antworten beurteilt eine Person.",38,637,529,80,18,MUTED,"body",p)
	btn(next_text,585,644,419,66,hall_resume,"gold",22,p,"prepare")

func hall_running():
	for c in H_NAME:
		if c in s.exam:return c
	return ""

func hall_resume():
	var k=hall_running()
	if k=="":
		hall_prepare()
		return
	exam_id=k
	if s.exam[k].done:hall_grade()
	else:hall_live()

func hall_input(rec,attr,placeholder,x,y,w,p,max_chars=75):
	var edit=field(x,y,w,53,placeholder,rec.get(attr,""),p)
	edit.max_length=max_chars
	edit.text_changed.connect(func(value):
		rec[attr]=value
		delay_save())
	return edit

func hall_prepare():
	var k=exam_id
	hall_top(loc(H_NAME[k]))
	var p=panel(177,115,1246,744)
	txt(loc("Vor dem Start"),44,23,700,58,40,PAPER,"title",p)
	if k=="DM":btn("Vier Übungstexte   ›",760,20,437,60,GermanOral.choose.bind(self),"teal",23,p,"oral_sources")
	if k=="B":btn("Projektauftrag   ›",760,20,437,60,ProjectCheck.brief.bind(self,hall_prepare),"teal",23,p,"project_brief")
	txt(loc(H_INFO[k]),46,90,1154,85,21,MUTED,"body",p)
	txt(loc(H_RULE[k]),46,182,1155,96,21,PAPER,"body",p)
	line(45,291,1150,p)
	var written=k in ["M","D"]
	var note=loc("Neue Aufgabe und Kennung, zweite Person für Dialog und Feedback. Trainingsfragen ohne Voransicht. Eigene Mindestzeiten für die Wertung sind 10 Sekunden je Antwort")
	note+={"E":loc(" und 3 Minuten Monolog."),"DM":loc(" und 4 Minuten Vortrag."),"BP":loc(" und 5 Minuten Vortrag."),"BM":loc(" und 2 Minuten Einstieg.")}.get(k,"")
	if written:note=loc("Verwende einen anderen vollständigen, ungesehenen offiziellen Satz pro Versuch. Halte den Ausdruck verdeckt, die Lösungen getrennt. Öffne den Satz erst beim Start. Das Spiel lädt keine Aufgaben.")
	if k=="M":note=loc("Ab Mai 2024 · Verwende einen vollständigen, ungesehenen 42-Punkte-Satz für die BRP. Lege den Schlüssel beiseite. Öffne das Heft beim Start. Dokumentiere Ansatz und Geräteeingaben.")
	if k=="B":note=loc("Lege die Fassung, die du selbst erstellt hast, sowie Belege und die VBS-Checkliste bereit. Die Kontrolle hat kein Zeitlimit. Jede neue Fassung bekommt eine eigene Kennung.")
	txt(note,46,305,1150,93,21,GOLD,"body",p)
	tag(loc("Kennung des Materials"),46,412,760,p)
	if not s.exam.has("draft"):s.exam.draft={}
	if not s.exam.draft.has(k):s.exam.draft[k]={}
	var draft=s.exam.draft[k]
	hall_input(draft,"title",loc("Offizieller Termin JJJJ-MM") if written else loc("Thema und Termin oder Versionsname"),46,453,656,p,53)
	txt(loc("Die Uhr läuft nach dem Schließen weiter. Stoppe bei null, danach bleibt Zeit für die Bewertung.") if k!="B" else "Ohne zweite Prüfung nur Übung. Anonyme Kennung verwenden.",730,430,464,86,19,MUTED,"body",p)
	txt(loc("Mit dem Start bestätigst du, dass du diese Bedingungen und die festgelegte Reserve kennst. Auch abgebrochene Klausursätze bleiben als gesehen markiert."),46,531,1151,66,20,PAPER,"body",p)
	msg=txt("",46,609,705,84,20,RED,"strong",p)
	btn(loc("Kontrolle beginnen") if k=="B" else loc("Zeit starten   ›"),775,620,421,73,hall_begin.bind(draft),"gold",24,p,"begin")

func hall_begin(draft):
	var k=exam_id
	var id=str(draft.get("title","")).strip_edges()
	if id.length()<3:
		setmsg(loc("Gib zuerst eine eindeutige Kennung ein."))
		return
	if k in ["M","D"]:
		var parts=id.split("-")
		if parts.size()!=2 or parts[0].length()!=4 or parts[1].length()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or int(parts[0])<2017 or int(parts[1])<1 or int(parts[1])>12 or id>day.substr(0,7) or id!=("%04d-%02d"%[int(parts[0]),int(parts[1])]):
			setmsg(loc("Termin als JJJJ-MM eintragen, z. B. 2026-05. Nimm einen bereits veröffentlichten, passenden Satz."))
			return
	if k=="M" and id<"2024-05":
		setmsg(loc("Der 42-Punkte-Schlüssel gilt ab Mai 2024. Ältere Hefte eignen sich für Einzelaufgaben."))
		return
	for r in s.proof:
		if r.key==k and MockEvidence.identity(r)==MockEvidence.identity({"title":id}):
			setmsg(loc("Diese Kennung ist schon verbraucht. Wähle neues Material."))
			return
	var material=GermanOral.lookup(draft.stimulus) if k=="DM" and draft.has("stimulus") else {}
	var chunks=[]
	match k:
		"M","D":
			chunks.append(["Klausur",16200 if k=="M" else 18000,"Öffne jetzt den bezeichneten Satz und bearbeite ihn vollständig auf deinem Prüfungsmedium. Beende die Arbeit spätestens bei null. Lege danach alle Blätter zur Korrektur bereit."])
		"E":
			chunks.append(["Preparation",1800,"Draw two topics, choose one and open its prompt. Use the material provided to prepare a four-minute presentation and your own position."])
			chunks.append(["Monologue",240,"Speak without interruption. Refer to the material and defend your position."])
		"DM":
			chunks.append(["Vorbereitung",1200,"Öffne den vorbereiteten neuen Text zum Thema deiner schriftlichen Arbeit samt Aufgabe. Erstelle einige Folien."])
			chunks.append(["Präsentation",300,"Präsentiere frei im Stehen. Bearbeite alle Aufträge und nutze deine Folien. Halte danach die eigene Klausur bereit."])
		"BP":
			chunks.append(["Präsentation",360,"Präsentiere deine eigene Arbeit frei mit Folien und Blickkontakt. Wechsle nach fünf bis sechs Minuten zur Diskussion."])
		"BM":
			chunks.append(["Vorbereitung",900,"Öffne den neuen Fall der Prüfungsperson. Bereite deine Lösung mit nachvollziehbarer Begründung vor."])
			chunks.append(["Einstieg",180,"Erläutere deine Lösung und deren betriebliche Folgen."])
	if material:
		for i in 3:
			chunks.append(["Rückfrage "+str(i+1),120,material.questions[i]])
	elif k in H_ASK:
		for i in 3:
			var pool=H_ASK[k][i].duplicate()
			for old in s.proof:
				if old.key==k:
					for j in min(old.get("chunks",[]).size(),int(old.get("index",0))+1):
						pool.erase(old.chunks[j][2])
			var question=pool.pick_random() if pool else ("Ask your partner for a new, unrehearsed follow-up question now." if k=="E" else "Die Prüfungsperson stellt jetzt eine neue, bisher unbekannte Fachfrage zum Thema.")
			chunks.append([("Follow-up " if k=="E" else "Rückfrage ")+str(i+1),{"BP":60,"E":120,"DM":120,"BM":180}[k],question])
	var now=Time.get_unix_time_from_system()
	s.exam[k]={"title":id,"key":k,"day":day,"done":k=="B","index":0,"started":now,"chunks":chunks,"limit":now+chunks[0][1] if chunks else now,"reserve":H_RULE[k],"flags":[false,false,false],"grade":-1,"fair":false,"time_ok":true,"durations":[]}
	if material:s.exam[k].stimulus=material.id
	else:s.exam.draft.erase(k)
	save_game()
	hall_resume()

func hall_live():
	var k=exam_id
	var record=s.exam[k]
	if Time.get_unix_time_from_system()>=record.limit:
		hall_advance(true)
		return
	var index=int(record.index)
	var ch=record.chunks[index]
	hall_top(loc(H_NAME[k]))
	if index==0 and k=="DM" and record.has("stimulus"):
		var material=GermanOral.lookup(record.stimulus)
		if material:
			hall_timer(GermanOral.prepare(self,record,material),record)
			return
	var p=panel(181,115,1238,745)
	tag(record.title+"    /    "+str(index+1)+loc(" von ")+str(record.chunks.size()),44,30,1140,p)
	txt(hall_phase_name(ch[0]),42,78,1154,76,45,PAPER,"title",p,1)
	deadline=record.limit
	clock_lbl=txt("…",60,158,1110,127,81,GOLD,"strong",p,1)
	txt(loc(ch[2]),81,296,1076,170,32,PAPER,"body",p,1)
	if k in H_ASK:
		txt(loc("Die nächste Phase beginnt bei null. Du kannst früher wechseln. Bei einer Unterbrechung läuft die Zeit weiter."),74,484,1090,78,20,MUTED,"body",p,1)
	else:
		txt(loc("Die Klausur endet spätestens bei null. Die Korrektur erfolgt danach ohne Zeitlimit."),74,484,1090,75,21,MUTED,"body",p,1)
	btn(loc("Probe abbrechen"),50,619,320,66,hall_cancel,"ghost",21,p,"abort")
	btn(loc("Arbeit abschließen") if index+1>=record.chunks.size() else loc("Nächste Phase   ›"),741,619,438,66,hall_advance.bind(false),"gold",24,p,"advance")
	hall_timer(p,record)

func hall_timer(p,record):
	var tick=Timer.new()
	p.add_child(tick)
	tick.wait_time=.25
	tick.timeout.connect(func():
		if p.is_visible_in_tree() and Time.get_unix_time_from_system()>=record.limit:
			tick.stop()
			hall_advance(true))
	tick.start()

func hall_advance(expired):
	var r=s.exam[exam_id]
	var item=r.chunks[int(r.index)]
	var now=Time.get_unix_time_from_system()
	if now>=float(r.limit):expired=true
	if now>float(r.limit)+2:r.time_ok=false
	if now<float(r.started):r.time_ok=false
	var used=clampf(float(item[1])+now-float(r.limit),0.0,float(item[1]))
	if exam_id=="DM" and r.has("stimulus"):GermanOral.log_step(self,r,used)
	elif exam_id in H_ASK:
		var step_id=OpenGuides.hall_id(H_ASK,exam_id,item[2])
		if step_id:Journal.mark(self,step_id,null,used,null,{"kind":"open","language":"en" if exam_id=="E" else "de"})
	r.durations.append(roundi(used))
	if item[0]=="Präsentation" and used<(300 if exam_id=="BP" else 240):r.time_ok=false
	if item[0]=="Monologue" and used<180:r.time_ok=false
	if item[0]=="Einstieg" and used<120:r.time_ok=false
	if item[0].begins_with("Rückfrage") or item[0].begins_with("Follow-up"):
		if used<10:r.time_ok=false
	r.index=int(r.index)+1
	r.done=r.index>=r.chunks.size()
	if not r.done:r.limit=(float(r.limit) if expired else now)+float(r.chunks[r.index][1])
	save_game()
	hall_resume()

func hall_cancel():
	hall_top(loc("Probe beenden"))
	var p=panel(300,220,1000,458)
	txt(loc("Probe wirklich abbrechen?"),52,29,885,79,39,PAPER,"title",p)
	txt(loc("Ein Abbruch wird protokolliert und zählt nicht als vollständiger Nachweis. Die Kennung bleibt belegt. Bei einer laufenden Prüfung läuft die Uhr weiter."),52,121,894,143,24,PAPER,"body",p)
	btn(loc("Zurück zur Probe"),56,325,400,70,hall_resume,"teal",22,p,"resume")
	btn(loc("Abbruch bestätigen"),527,325,408,70,hall_commit.bind(true),"bad",22,p,"cancelproof")

func hall_grade():
	var k=exam_id
	var r=s.exam[k]
	hall_top(loc(H_NAME[k]))
	var p=panel(42,111,752,752)
	var q=panel(810,111,748,752)
	tag(loc("Auswertung   /   ")+r.title,33,23,685,p)
	Baseline.after(self,k,r)
	var detailed=k=="M" and not MathMarks.protocol(r.title).is_empty()
	txt(loc("Korrektur & Reserve"),33,65,373 if k=="D" or detailed or k in H_ASK else 677,54,34,PAPER,"title",p)
	if k in H_ASK:
		btn("Key points   ›" if english else "Prüfpunkte   ›",420,64,291,56,hall_points,"teal",22,p,"oral_points")
	if detailed:
		var action=("Edit marks" if english else "Punkte ändern") if r.has("math_marks") else ("42 entries" if english else "42 Einträge")
		btn(action+"   ›",420,64,291,56,MathMarks.show.bind(self),"teal" if r.has("math_marks") else "ghost",22,p,"marks")
	if k=="D":
		var marked=GermanMarking.rated_count(GermanMarking.levels(r))
		btn(loc("Raster   /   %d von 8")%marked,420,64,291,56,GermanMarking.show.bind(self),"teal" if marked==8 else "gold",22,p,"rubric")
	txt(loc(H_RULE[k]),34,125,681,132,21,MUTED,"body",p)
	if k=="M":
		tag(loc("Erreichte Punkte   /   42"),36,280,653,p)
		var score_input=hall_input(r,"score",loc("0 bis 42, halbe Punkte möglich"),35,322,678,p,6)
		var instructions=loc("Prüfe jede Handlungsanweisung mit dem Lösungsschlüssel des Termins. A und B zusammenzählen. Nur dort halbe Punkte geben, wo der Schlüssel sie vorsieht.")
		if detailed and r.has("math_marks"):
			var result= MathMarks.inspect(r.title,r.math_marks)
			if result.has("points"):
				score_input.editable=false
				instructions=MathMarks.summary(self,result)
		txt(instructions,36,398,680,132,21,PAPER,"body",p)
	else:
		tag(loc("Ergebnis des Rasters oder der Probe"),36,270,675,p)
		for j in 2:
			btn([loc("Negativ"),loc("Positiv")][j],35+343*j,311,332,58,hall_toggle.bind("grade",j),"teal" if r.grade==j else "ghost",21,p,"grade"+str(j))
	txt(loc("Hake nur nachweislich erfüllte Merkmale an."),36,530 if k=="M" else 382,669,40,19,GOLD,"strong",p)
	for i in H_CHECK[k].size():
		var on=r.flags[i]
		btn(("✓   " if on else "○   ")+loc(H_CHECK[k][i]),34,(590 if k=="M" else 431)+96*i,680,88,hall_toggle.bind("flags",i),"teal" if on else "ghost",19,p,"check"+str(i))
	var condition=loc("Eigenständig, vollständig, ohne unerlaubte Hilfe und unter den vereinbarten Bedingungen geprüft.")
	if k in ["M","D"]:condition=loc("Ungesehener offizieller Satz, vollständig im richtigen Format, in der Zeit, mit erlaubten Mitteln und nach offiziellem Schlüssel bzw. Raster beurteilt.")
	if k in H_ASK:condition=loc("Gesamte Simulation laut und im Zeitrahmen mit einer zweiten Person durchgeführt. Rückfragen unbekannt. Feedback eingeholt.")
	if k=="DM" and not r.has("stimulus"):
		condition="With a partner, fresh material and discussion of my own written paper under timed conditions." if english else "Mit Gegenüber, neuem Material und Diskussion meiner eigenen Klausur vollständig unter Zeitbedingungen durchgeführt."
	if k in ["BP","BM"]:
		condition="With a partner and an approved company project. Completed under timed conditions with fresh questions and feedback." if english else "Mit Gegenüber und bestätigtem Firmenprojekt im Zeitrahmen durchgeführt. Neue Fragen und Feedback erhalten."
	if k=="B":condition="Approved company project, complete original work and documents reviewed against the current VBS checklist." if english else "Bestätigtes Firmenprojekt, vollständige eigenständige Arbeit und Originalbelege anhand der VBS-Checkliste geprüft."
	tag(loc("Gültigkeit   /   eigene Bestätigung"),33,25,682,q)
	btn(("✓   " if r.fair else "○   ")+condition,32,72,683,120,hall_toggle.bind("fair",0),"teal" if r.fair else "ghost",20,q,"fair")
	var help=loc("Ohne Bestätigung bleibt die Probe als Übung im Protokoll.")
	if k=="DM" and r.has("stimulus"):
		txt("Eigener FLUX-Text. Nur Übungsprotokoll, auch mit Partner.",33,201,677,53,19,GOLD,"body",q)
	elif not MockEvidence.timed(r):
		help=loc("Zeitfenster verpasst oder Mindestdauer unterschritten. Nur Übungsprotokoll.")
		if r.time_ok and k in ["M","D"]:
			help="Practice only. Local check flagged less than a quarter of the paper time." if english else "Nur Übung. Lokaler Plausibilitätscheck unter einem Viertel der Klausurzeit."
		txt(help,33,201,677,53,19,RED,"body",q)
	elif k=="B":
		var reviewed=ProjectCheck.complete(r.get("project_review"))
		var caption="Gegenlesen   /   drei Befunde ändern" if reviewed else "Gegenlesen   /   sonst nur Übung"
		btn(caption,33,201,677,53,ProjectCheck.open.bind(self),"teal" if reviewed else "ghost",19,q,"reader")
	elif k in ["M","D"] and r.fair:
		var checked=r.get("reader_checked",false)
		var reader="A second person checked this work" if english else "Zweite Person hat die Arbeit geprüft"
		btn(("✓   " if checked else "○   ")+reader,33,201,677,53,hall_toggle.bind("reader",0),"teal" if checked else "ghost",19,q,"reader")
	else:txt(help,33,201,677,53,19,MUTED,"body",q)
	tag(loc("Stärkste Unsicherheit oder Prüfschwerpunkt"),35,265,685,q)
	hall_input(r,"weak","Fehlender Textbeleg laut Rückmeldung" if k=="DM" else ("Kritik der zweiten Person ohne Firmendaten" if k=="B" else loc("z. B. Meine Begründung blieb ungenau.")),33,304,681,q,74)
	tag(loc("Dein nächster konkreter Schritt"),35,369,678,q)
	hall_input(r,"action",loc("z. B. Zwei Einwände mit Zahlen beantworten."),33,407,681,q,80)
	tag(loc("Beleg zur späteren Überprüfung"),35,472,670,q)
	hall_input(r,"evidence","Version und Seite der geprüften Entscheidung" if k=="B" else loc("Ablageort, Rasterbefund oder Feedback"),33,511,681,q,98)
	msg=txt("",33,572,676,58,18,RED,"strong",q)
	btn(loc("Abbrechen"),33,642,207,67,hall_cancel,"ghost",21,q)
	btn(loc("Protokoll sichern   ›"),254,642,458,67,hall_commit.bind(false),"gold",22,q,"commit")

func hall_points():
	var r=s.exam[exam_id]
	if not r.done or not r.key in H_ASK:return
	hall_top(loc(H_NAME[r.key]))
	var p=panel(146,118,1308,735)
	txt("Evidence for each answer" if english else "Belege zu jeder Antwort",36,19,1235,78,30,PAPER,"title",p)
	var details=[loc(H_RULE[r.key])]
	for j in r.chunks.size():
		var cue=OpenGuides.hall_note(H_ASK,r,j)
		if cue:details.append(r.chunks[j][2]+"\n→ "+cue)
	for check in H_CHECK[r.key]:details.append(loc(check))
	var box_text=field(37,114,1233,493,"","\n\n".join(details),p,true)
	box_text.editable=false
	btn("‹   Marking" if english else "‹   Auswertung",37,632,341,63,hall_grade,"ghost",22,p,"close_points")

func hall_toggle(kind,num):
	var r=s.exam[exam_id]
	match kind:
		"grade":r.grade=num
		"fair":r.fair=not r.fair
		"reader":
			if exam_id!="B":r.reader_checked=not r.get("reader_checked",false)
		"flags":r.flags[num]=not r.flags[num]
	save_game()
	no_anim=true
	hall_grade()

func hall_commit(aborted):
	var k=exam_id
	var r=s.exam[k]
	if aborted:
		r.valid=false
		r.result="Abgebrochen"
	else:
		for item in ["weak","action","evidence"]:
			if str(r.get(item,"")).strip_edges().length()<3:
				setmsg(loc("Ergänze Prüfpunkt, nächsten Schritt und Beleg."))
				return
		r.valid=r.fair and MockEvidence.timed(r) and current_format(r)
		if k=="M":
			var raw=str(r.get("score","")).replace(",",".").strip_edges()
			var n=MockEvidence.score(raw)
			if n<0:
				setmsg(loc("Punkte in halben Schritten von 0 bis 42 eintragen."))
				return
			if not MathMarks.reconciles(r,n):
				setmsg("Check entries and total." if english else "Einträge und Summe prüfen.")
				return
			r.valid=r.valid and r.flags[0]
			r.passed=n>=20
			r.safe=n>=24
			r.result=str(n).replace(".",",")+" / 42" + (" · Ziel erreicht" if n>=31 else "")
		else:
			if r.grade<0:
				setmsg(loc("Wähle zuerst das Ergebnis der Beurteilung."))
				return
			if k=="D" and (r.fair or r.has("rubric")) and not GermanMarking.consistent(r):
				setmsg(loc("Überprüfe alle acht Rasterwerte, das Ergebnis und einen möglichen Sprachausgleich."))
				return
			if k=="B" and r.fair and r.grade==1 and ProjectCheck.complete(r.get("project_review")) and not ProjectCheck.supports(r):
				setmsg("Klärt offene Befunde und Merkmale. Für einen Übungseintrag Bestätigung entfernen.")
				return
			r.passed=r.grade==1
			r.safe=r.passed and not r.flags.has(false) and (k!="D" or GermanMarking.reserve(r))
			r.result=("positiv" if k=="B" else "mit Reserve") if r.safe else ("ohne Reserve" if r.passed else "negativ")
		r.valid=MockEvidence.eligible(r,day)
		if not r.valid:r.result+=" · nur Training"
	var seconds=0.
	for value in r.get("durations",[]):seconds+=float(value)
	if not aborted and k=="M":MathMarks.log_items(self,r)
	Journal.mark(self,ProjectCheck.ID if k=="B" else "mock/"+k,null,seconds if k!="B" else null,null,{"kind":"abort" if aborted else "open",
		"assessed":not aborted and r.valid,"language":"en" if k=="E" else "de",
		"partner":ProjectCheck.complete(r.get("project_review")) if k=="B" else k in H_ASK and r.fair})
	r.recorded=Time.get_datetime_string_from_system(false,true)
	s.proof.append(r.duplicate(true))
	s.exam.erase(k)
	save_game()
	exam_view()

func hall_history():
	hall_top(loc("Archiv   /   Prüfprotokolle"))
	var p=panel(56,111,1488,749)
	txt(loc("Alle Proben"),37,17,1390,62,38,PAPER,"title",p)
	var h=scrollarea(33,99,1422,617,max(s.proof.size()*198,555),p)
	if not s.proof:txt(loc("Nach deiner ersten Probe findest du hier Ergebnisse, Schwächen und nächste Schritte."),20,20,1310,94,23,MUTED,"body",h)
	for i in s.proof.size():
		var r=s.proof[s.proof.size()-1-i]
		var counts=counted_mock(r)
		var y=i*198
		var b=btn("",2,y+2,1387,183,hall_detail.bind(r),"ghost",20,h,"proof"+str(i))
		tag(nice(r.day)+"    /    "+loc(H_NAME[r.key])+"    /    "+r.title,23,14,1322,b)
		txt(hall_result_text(r)+"    ·    "+(loc("gewertet") if counts else loc("ohne Nachweis"))+"    ›",23,52,1322,48,25,GREEN if counts and r.get("safe",false) else GOLD,"strong",b)
		txt(r.get("weak","")+"    "+r.get("action",""),23,103,1320,64,20,PAPER,"body",b)

func hall_detail(r):
	hall_top(loc("Protokoll   /   ")+loc(H_NAME[r.key]))
	var p=panel(146,118,1308,735)
	txt(r.title+"   ·   "+hall_result_text(r),36,19,1235,78,30,PAPER,"title",p)
	var details=[r.recorded+"   ·   "+(loc("Gewertet") if counted_mock(r) else loc("Kein gültiger Nachweis")),loc("Festgelegte Reserve\n")+loc(r.reserve),loc("Prüfpunkt\n")+r.get("weak","–"),loc("Nächster Schritt\n")+r.get("action","–"),loc("Beleg\n")+r.get("evidence","–")]
	if r.get("reader_checked",false):details.append("Second reader confirmed" if english else "Zweite Korrektur bestätigt")
	if r.key=="M" and r.has("math_marks"):
		var grid=MathMarks.inspect(r.title,r.math_marks)
		if grid.has("points"):
			details.append(MathMarks.summary(self,grid))
			for i in 9:details.append(str(i+1)+"   /   "+r.math_marks[i])
	if r.key=="B" and ProjectCheck.complete(r.get("project_review")):
		var prompts=ProjectCheck.task().checks
		for i in 3:
			var cell=r.project_review[i]
			details.append("%s   ·   S. %d   ·   %s"%[prompts[i][0],int(cell[0]),"belegt" if cell[1]==1 else "überarbeiten"])
	if r.key=="D" and r.has("rubric"):details.append(GermanMarking.report(self,r))
	for j in H_CHECK[r.key].size():
		details.append((loc("Bestätigt · ") if r.flags[j] else loc("Offen · "))+loc(H_CHECK[r.key][j]))
	for j in r.durations.size():
		var ch=r.chunks[j]
		details.append(hall_phase_name(ch[0])+loc("   ·   %d von %d Sekunden\n")%[r.durations[j],ch[1]]+loc(ch[2]))
		var cue=OpenGuides.hall_note(H_ASK,r,j)
		if cue:details.append("→ "+cue)
	if counted_mock(r):
		var history=r.get("score_checks",[])
		if history is Array:
			for mark in history:
				if not ScoreCheck.valid_day(r,mark,day):continue
				var comparison=ScoreCheck.compare(r,mark)
				if comparison.is_empty():continue
				var who=("Reader" if english else "Zweitprüfung") if mark.independent else ("Self" if english else "Selbst")
				var what=("agrees" if english else "Übereinstimmung") if comparison.agree else ("mismatch" if english else "Abweichung")
				var score_text=("    Δ "+str(comparison.delta)) if r.key=="M" else ("    "+("+" if comparison.decision else "−"))
				details.append(mark.day+"    ·    "+who+"    ·    "+what+"    "+str(mark.values)+score_text)
		btn("Compare marking   ›" if english else "Bewertung abgleichen   ›",410,632,510,63,score_check.open.bind(self,r),"teal",21,p,"archive_compare")
	var v=field(37,114,1233,493,"","\n\n".join(details),p,true)
	v.editable=false
	btn(loc("‹   Alle Protokolle"),37,632,341,63,hall_history,"ghost",22,p)

func hall_drill(i,mode=0):
	hall_index=i
	hall_top(loc("Prüfungstechnik   /   Training"))
	var l=panel(43,114,444,741)
	tag(loc("Ohne Prüfungsnachweis"),28,26,390,l)
	for j in H_DRILLS.size():
		btn(loc(H_DRILLS[j][0]),28,91+94*j,386,78,hall_drill.bind(j),"teal" if i==j else "ghost",22,l,"skill"+str(j))
	var p=panel(507,114,1047,741)
	var d=H_DRILLS[i]
	txt(loc(d[0]),43,30,934,73,40,PAPER,"title",p)
	if mode==1:
		deadline=Time.get_unix_time_from_system()+d[1]
		clock_lbl=txt("…",42,118,941,77,43,GOLD,"strong",p)
	else:
		tag(str(d[1])+loc(" Sekunden   /   Eigene Übung"),44,136,938,p)
	txt(loc("Starte die Uhr, antworte dann laut oder auf Papier. Vergleiche erst danach mit den Kriterien.") if mode==0 else loc(d[2]),43,214,947,160,29,PAPER,"body",p)
	if mode==2:txt(loc(d[3]),43,389,945,181,24,GREEN,"body",p)
	btn([loc("Uhr starten"),loc("Mit Lösung vergleichen"),loc("Noch einmal")][mode],43,613,467,74,hall_drill.bind(i,1 if mode!=1 else 2),"gold",23,p,"drillstep")
	btn(loc("Nächste Technik   ›"),551,613,452,74,hall_drill.bind((i+1)%H_DRILLS.size()),"ghost",21,p)

