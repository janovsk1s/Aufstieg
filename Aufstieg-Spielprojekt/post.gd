extends "res://exam.gd"

# Jede Zeile enthält drei Satzteile, zwei Reaktionen und eine Frage zur Überarbeitung.
const post_letters=[
	{"f":"de","title":"Der Weg zum Lesesaal","person":"Frau Kern · Leserin","task":"Frau Kern schreibt zum Artikel über den Umbau. „Der Aufzug ist kaputt. Ich komme im Rollstuhl zum Lesesaal. Wie schaffe ich das?“ Gesichert ist nur die Rampe beim Hofeingang. Antworte als Redaktion.","ok":"Danke für den genauen Weg! Könnten Sie auch den Hinweis auf Ihrer Website ändern?","lesson":"Die persönliche Anrede würdigt die Leserin. Der sichere Weg hilft sofort, der Reparaturtermin ist noch offen.","parts":[["Sehr geehrte Frau Kern,","Hallo zusammen,","Na, du,","Meinen Sie mich oder eine ganze Gruppe?","Wir kennen uns noch gar nicht. Können wir beim Sie bleiben?","Eine einzelne Leserin schreibt zum ersten Mal."],["die Rampe am Hofeingang ist zugänglich.","der Lift fährt morgen wieder.","im Gebäude wird gerade gebaut.","Woher wissen Sie, wann der Lift wieder fährt?","Den Umbau kenne ich. Wie komme ich denn nun hinein?","Welche benutzbare Route ist tatsächlich bestätigt?"],["Darf ich Ihnen einen Lageplan schicken?","Melden Sie sich irgendwann wieder.","Sie sollten lieber daheimbleiben.","Ich brauche die Information vor meinem Besuch.","Ich möchte den Lesesaal genauso nutzen wie alle anderen.","Biete Hilfe an, die der Leserin die Entscheidung lässt."]]},
	{"f":"de","title":"Der Weg zum Lesesaal","person":"Otto · Schlussredaktion","task":"Otto braucht einen sachlichen Hinweis für alle Gäste auf der Startseite. Er hat die Rampe bestätigt. Der Aufzug bleibt vorerst gesperrt. Die Reparaturdauer ist unbekannt.","ok":"Der Hinweis ist online. Zwei Gäste haben den Weg durch den Hof schon gefunden.","lesson":"Für einen öffentlichen Hinweis zählen der sichtbare Anlass, eine konkrete Route und die Grenze des Wissens. Die persönliche Anfrage bleibt vertraulich.","parts":[["Zugang zum Lesesaal","Ein Brief an Frau Kern","Was für ein Aufzugschaos!","Die Leserin hat keiner Veröffentlichung zugestimmt.","Das klingt nach Kommentar. Ich brauche eine sachliche Überschrift.","Woran erkennt jede Person sofort das Thema?"],["Der Aufzug ist gesperrt.","Der Lift ist nur morgens gesperrt.","Bald ist alles wieder normal.","Hast du eine Bestätigung für die Tageszeit?","Wann ist bald? Wir wissen noch gar nichts über die Dauer.","Halte dich an den gemeldeten Zustand."],["Bitte nutzen Sie die Rampe im Hof.","Kommen Sie morgen mit dem Lift.","Bitte suchen Sie einen anderen Weg.","Den Lift dürfen wir für morgen noch nicht ankündigen.","Wo genau liegt der alternative Zugang?","Eine Ortsangabe macht den Hinweis praktisch nutzbar."]]},
	{"f":"de","title":"Spätschicht im Stadtbad","person":"Leni · Kollegin","task":"Leni fragt im Teamchat, ob du morgen um 18 Uhr die Kassa übernehmen kannst. Du bist erst ab 19 Uhr frei. Amir könnte die erste Stunde übernehmen, hat aber noch nicht zugesagt.","ok":"Danke! Amir springt ein. Bitte sag der Leitung noch, wer wann an der Kassa sitzt.","lesson":"Die kurze Ansprache passt zu einer Kollegin. Eine klare Grenze und eine offene Anfrage machen aus einer Absage einen lösbaren Engpass.","parts":[["Hallo Leni,","Sehr geehrte Damen und Herren,","Schon wieder du,","Ich bin’s, Leni. Warum so förmlich?","Ich versuche doch nur, die Kassa zu besetzen.","Bleib kollegial, auch wenn der Dienst knapp wird."],["ich kann morgen ab 19 Uhr.","ich übernehme die ganze Schicht.","abends geht es meistens.","Prima, ich trag dich ab 18 Uhr ein. Passt das wirklich?","Ab wann ist die Kassa denn sicher besetzt?","Nenne den frühesten Zeitpunkt, den du halten kannst."],["Soll ich Amir für 18 bis 19 Uhr fragen?","Amir ist von 18 bis 19 Uhr fix da.","Den Rest wirst du schon schaffen.","Wirklich? Mir hat er noch nicht zugesagt.","Mir fehlt noch eine Stunde. Wen könnten wir fragen?","Unterscheide eine Idee von einer verbindlichen Zusage."]]},
	{"f":"de","title":"Spätschicht im Stadtbad","person":"Herr Vogt · Betriebsleitung","task":"Die Leitung erwartet eine verbindliche Übersicht für morgen. Amir hat eben für 18 bis 19 Uhr zugesagt. Du übernimmst danach bis zur Sperrstunde um 21 Uhr. Formuliere die Dienstmeldung.","ok":"Ich habe die Übergabe um 19 Uhr eingetragen. Die Kassa ist bis zur Sperrstunde besetzt.","lesson":"Im Dienstplan brauchen beide Namen eine eindeutige Zeitspanne. Durch die neue Zusage kannst du frühere Vermutungen ersetzen.","parts":[["Sehr geehrter Herr Vogt,","Servus Leni,","An alle Badegäste,","Die Nachricht ist für die Betriebsleitung gedacht.","Warum schicken wir die interne Einteilung an Gäste?","Prüfe, wer diese Meldung verarbeiten soll."],["morgen sitzt Amir von 18 bis 19 Uhr an der Kassa.","Amir überlegt noch.","Amir übernimmt ab 19 Uhr.","Hat er nicht gerade zugesagt?","Wer sitzt dann ab 18 Uhr an der Kassa?","Übernimm die letzte bestätigte Uhrzeit."],["Ich übernehme von 19 bis 21 Uhr.","Ich komme nach dem Essen.","Ich gehe um 19 Uhr heim.","Wann soll ich die Übergabe eintragen?","Dann bleibt die Kassa bis zur Sperrstunde leer.","Die zweite Zeitspanne muss lückenlos anschließen."]]},
	{"f":"de","title":"Der kleine Park","person":"Otto · Nachrichtenchef","task":"Im Park stehen 24 neue Bäume. Zwölf davon wurden privat finanziert. Die Pflegekosten sind noch offen. Otto braucht eine neutrale Kurzmeldung für die Abendseite.","ok":"Passt in die Nachrichtenspalte. Jetzt hat sich der Bezirksrat gemeldet und bittet um deine Position.","lesson":"Eine Meldung ordnet den Anteil der privaten Finanzierung ein und benennt die offene Frage. Wertungen haben in der nächsten Textsorte Platz.","parts":[["Im Park stehen 24 neue Bäume.","Endlich wieder ein richtiger Park!","Im Park stehen zwölf neue Bäume.","Wer urteilt hier über die Qualität des Parks?","Sind zwölf die Gesamtzahl oder ein Teil davon?","Eröffne die Meldung mit dem gesicherten Gesamtwert."],["Private finanzierten zwölf davon.","Alle wurden privat bezahlt.","Die Stadt hat zwölf gefällt.","Im Bericht steht nur die Hälfte.","Wo hast du etwas von Fällungen gelesen?","Was genau sagen die zwölf aus?"],["Die Pflegekosten sind noch offen.","Die Pflege wird teuer.","Die Pflege ist kostenlos.","Ohne Kostenplan kann ich das nicht drucken.","Fehlende Kostenangaben heißen doch nicht null Euro.","Kennzeichne die offene Kostenfrage, ohne eine Richtung zu erfinden."]]},
	{"f":"de","title":"Der kleine Park","person":"Bezirksrat · öffentliche Rede","task":"Der Rat entscheidet heute, ob die Pflegekosten vor weiteren Pflanzungen erhoben werden. Sprich dich dafür aus. Nutze die offene Kostenfrage und schließe mit einem konkreten Appell.","ok":"Der Rat fordert vor der nächsten Bestellung eine Kostenschätzung an.","lesson":"Die direkte Anrede, das begründete Anliegen und ein umsetzbarer Beschluss machen aus der Nachricht einen Redebeitrag.","parts":[["Geschätzte Mitglieder des Bezirksrats,","Lieber Otto,","An die unbekannte Leserschaft,","Otto sitzt in der Redaktion. Wer stimmt hier ab?","Sie sprechen gerade in einer Ratssitzung.","Richte die Rede an die Entscheidenden im Raum."],["ohne Kostenschätzung fehlt uns die Grundlage fürs Budget.","die neuen Bäume sind schön.","das Budget ist nachweislich verbraucht.","Und wie hilft uns das heute beim Finanzplan?","Wir kennen doch die künftigen Kosten noch gar nicht.","Erkläre die Folge fehlender Kostenangaben für die Entscheidung."],["Fordern wir vor dem nächsten Kauf eine Schätzung an!","Kaufen wir gleich noch mehr!","Irgendwer sollte etwas tun.","Sie wollten zuerst die Kosten prüfen lassen.","Worüber sollen wir jetzt abstimmen?","Schließe mit der konkreten Handlung, für die du sprichst."]]},
	{"f":"en","title":"A bicycle on board","person":"Jamie · passenger","task":"Jamie asks, “I have a ticket to Graz. Does my bike need one too?” On this train a separate bike ticket is required. You can check spaces but cannot promise one. Reply at the station desk.","ok":"Thanks for clearing that up. What happens if there’s no space on this train?","lesson":"Die Person hat bereits eine Fahrkarte. Bestätige das und biete nur den Schritt an, den du auch ausführen kannst.","parts":[["Thanks for checking.","You should know this.","Dear management team,","I’m asking because I’m new here.","Are you speaking to me or to your manager?","Empfange die Frage eines Fahrgasts freundlich."],["You need a separate ticket for the bike.","Your ticket includes the bike.","You need a second ticket for yourself.","Then I can take the bike on for free today?","Why do I need two tickets for myself?","Für wen oder was fehlt noch die Karte?"],["Shall I check if there’s space?","Your space is guaranteed.","Just try your luck at the door.","Have you already checked the spaces?","I’d like to know before I board.","Biete die Prüfung an, ohne das Ergebnis vorwegzunehmen."]]},
	{"f":"en","title":"A bicycle on board","person":"Jamie · passenger","task":"You have checked. Today’s 10 am train is full. There is one bike space at noon. A reservation costs €4 extra and needs Jamie’s approval. Offer a solution.","ok":"Noon works for me. Yes, please reserve that space for four euros.","lesson":"Vor einer kostenpflichtigen Buchung braucht der Gast eine echte Wahl. Ein klares Angebot verhindert, dass aus einer Auskunft ein ungefragter Kauf wird.","parts":[["The ten o’clock train is full.","Your whole trip is cancelled.","I haven’t checked yet.","Can’t I take another train today?","I thought you’d just looked it up.","Berichte, was die Abfrage für den früheren Zug ergab."],["There’s a bike space at noon.","There are no spaces today.","You can leave without your bike.","Didn’t the screen show a space at noon?","I need my bike in Graz. What other train can I take?","Nenne die Alternative, die beide ans Ziel bringt."],["Shall I reserve it for an extra €4?","I’ve charged you €4 already.","Would you like it for free?","I haven’t agreed to that charge yet.","Is the reservation really free?","Verbinde Preis und ausdrückliche Zustimmung."]]},
	{"f":"en","title":"A quiet recording","person":"Jo · co-host","task":"Jo wants to record a podcast in the station café at 4 pm. It’s noisy then. Studio B is free at five, but you both have to agree before booking. Make a friendly counteroffer.","ok":"Five works! Can you check whether we can use the studio microphones?","lesson":"Du unterstützt das gemeinsame Ziel, beschreibst das Hindernis und lässt deinem Gegenüber eine Wahl. Eine Buchung kommt erst nach der Einigung.","parts":[["I’d love to record together.","Your plans never work.","I can’t stand podcasts.","Could we talk about this plan rather than every past mistake?","Do you still want to co-host the show?","Zeige, dass dir die Zusammenarbeit wichtig ist."],["The café gets noisy at four.","The café is closed all day.","All the microphones are broken.","It’s open. I’m sitting there now.","Which microphones did you test?","Benenne das tatsächliche Problem am vorgeschlagenen Ort."],["How about Studio B at five?","I’ve booked Studio B without you.","Let’s meet somewhere later.","We agreed to check with each other first.","Where and when should I meet you?","Mach einen konkreten, noch verhandelbaren Vorschlag."]]},
	{"f":"en","title":"A quiet recording","person":"Studio team · booking","task":"Jo has agreed. Ask the studio team for Studio B today from 5 to 6 pm. You need two microphones and want to know whether they cost extra. No booking has been made yet.","ok":"Studio B is yours from five to six. Both microphones are included in the room fee.","lesson":"Konkrete Zeit und Ausstattung machen die Anfrage bearbeitbar. Die offene Kostenfrage wird vor der Buchung geklärt.","parts":[["Hello studio team,","Hey Jo,","Dear listeners,","Jo can’t book the room for you.","The episode hasn’t started. Who needs this request?","Sprich die Personen an, die den Raum vergeben."],["could we book Studio B today from 5 to 6 pm?","we’ve already paid you for Studio B.","can we have a room sometime?","We can’t find a payment. Did you mean to request a room?","Which studio and which time slot do you need?","Stelle eine Anfrage mit Raum, Tag und genauer Dauer."],["Is there an extra fee for two microphones?","We’ll bring our own microphones.","Thanks for the free equipment.","Should we put our microphones away then?","We haven’t confirmed the equipment fee yet.","Frage nach dem Preis für die benötigte Anzahl."]]},
	{"f":"en","title":"A misleading sign","person":"Alex · visitor","task":"Alex points at a sign that says “Free entry” and asks for a workshop place. The exhibition is free, but the workshop costs €6. A place is still available. Clear up the confusion.","ok":"I’ll take the place. Could you change the sign so the next visitor knows too?","lesson":"Du erkennst an, warum der Irrtum entstanden ist, und grenzt die Gratisleistung ab. Erst dann kann der Gast über das Angebot entscheiden.","parts":[["I see why that sign is confusing.","Read it properly next time.","You’re the only one asking.","I did read it. It says free entry.","Does that make my question less important?","Zeige Verständnis für die Mehrdeutigkeit."],["The exhibition is free. The workshop costs €6.","Everything is free today.","The exhibition costs €6.","So there’s no charge for the workshop?","I thought I could see the exhibition for free.","Trenne Eintritt und Zusatzangebot."],["Would you like the remaining place?","I’ve taken your payment.","There are no places left.","I haven’t decided yet.","The screen shows one place left. Is that wrong?","Überlasse die kostenpflichtige Entscheidung dem Gast."]]},
	{"f":"en","title":"A misleading sign","person":"Sam · public notice","task":"Sam needs a clear sign for tomorrow. The exhibition will still be free. Workshops cost €6 per person. Visitors must book at the desk. Write three short lines.","ok":"That’s clear. Visitors now know what’s free and where to book the workshop.","lesson":"Ein öffentlicher Hinweis muss auch ohne das vorige Gespräch funktionieren. Angebot, Preis je Person und Buchungsort stehen deshalb ausdrücklich da.","parts":[["Free exhibition entry","Everything free","Welcome back, Alex!","Will people expect a free workshop again?","Who is Alex? This sign is for everyone.","Grenze die kostenlose Leistung bereits in der Überschrift ein."],["Workshops cost €6 per person.","Groups pay €6 in total.","Some things cost extra.","Would six visitors really pay one fee between them?","How much should a visitor bring?","Nenne Preis und Bezugsgröße ausdrücklich."],["Book at the desk.","Book online only.","No booking needed.","We don’t take online bookings.","Then how will we reserve places?","Prüfe, wo ein Platz gebucht werden muss."]]}
]
const post_keys=[[1,2,0],[2,0,1],[0,2,1],[1,1,2],[2,0,0],[0,1,2],[1,2,0],[2,0,1],[2,1,0],[0,2,2],[1,0,2],[2,1,1]]

func post_init():
	if not s.has("post"):
		s["post"]={"lang":"de","slot":{"de":0,"en":0},"drafts":{},"stamps":{}}
	var po=s["post"]
	var id=post_id()
	if not po.drafts.has(id):
		po.drafts[id]={"part":0,"picked":[-1,-1,-1],"sent":false,"turns":0}

func post_id():
	var po=s["post"]
	return po.lang+str(int(po.slot[po.lang]))

func post_index():
	var po=s["post"]
	return (6 if po.lang=="en" else 0)+int(po.slot[po.lang])*2+int(po.drafts[post_id()].part)

func post_offset(idx,row,col):
	return (int(col)-int(post_keys[idx][row])+3)%3

func post_error(idx,picked):
	for row in 3:
		if int(picked[row])!=post_keys[idx][row]:return row
	return -1

func post_render():
	post_init()
	save_game()
	no_anim=true
	post_view()

func post_lang(f):
	s["post"].lang=f
	post_render()

func post_pick_case(i):
	var po=s["post"]
	po.slot[po.lang]=i
	post_render()

func post_shortcut(code):
	var d=s.post.drafts[post_id()]
	if code in PICK and not d.sent:
		var row=-1
		var focused=keys.owner()
		for i in 3:
			if row==-1 and int(d.picked[i])<0:row=i
			for j in 3:
				if focused==hooks.get("post_"+str(i)+str(j)):row=i
		if row<0:row=0
		post_pick(row,PICK.find(code))
		for offset in range(1,4):
			var next=(row+offset)%3
			if int(d.picked[next])<0:
				keys.select(hooks["post_"+str(next)+"0"])
				return true
		keys.select(hooks.post_send)
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER] and keys.owner()==null:
		for id in ["post_send","post_retry","post_next"]:
			if hooks.has(id) and not hooks[id].disabled:
				hooks[id].pressed.emit()
				return true
	return false

var post_lines=[]
var post_status

func post_pick(row,col):
	var po=s["post"]
	var draft=po.drafts[post_id()]
	if draft.sent:return
	var was=int(draft.picked[row])
	if was==col:return
	draft.picked[row]=col
	var idx=post_index()
	if was>=0:button_state(hooks["post_"+str(row)+str(was)],"ghost")
	button_state(hooks["post_"+str(row)+str(col)],"gold")
	var shown=post_lines[row]
	shown.text=post_letters[idx].parts[row][post_offset(idx,row,col)]
	shown.add_theme_color_override("font_color",INK)
	var count=3-draft.picked.count(-1)
	var en=po.lang=="en"
	post_status.text=("Ready to send" if en else "Bereit zum Abschicken") if count==3 else (str(count)+(" of 3 phrases" if en else " von 3 Bausteinen"))
	if count==3 and hooks.post_send.disabled:button_state(hooks.post_send,"gold")
	delay_save()

func post_send():
	var po=s["post"]
	var draft=po.drafts[post_id()]
	if draft.sent or draft.picked.has(-1):return
	var duration=answer_log.seconds("post-set/"+str(post_index()))
	for row in 3:
		var pos=post_index()
		Journal.mark(self,"post/%d/%d"%[pos,row],int(draft.picked[row])==post_keys[pos][row],duration,
			draft.get("retried",false),{"first":not draft.get("retried",false),"part":row})
	answer_log.clear()
	draft.sent=true
	draft.turns=int(draft.turns)+1
	var good=post_error(post_index(),draft.picked)<0
	if good:
		timing.finish("miss" if draft.get("retried",false) else "hit")
		if int(draft.part)==1:
			po.stamps[post_id()]=true
			if moving and not auto:sparkle=1.65
			play("gate")
		else:play("good")
	else:
		draft.retried=true
		play("think")
	post_render()

func post_retry():
	s["post"].drafts[post_id()].sent=false
	post_render()

func post_next():
	var po=s["post"]
	var draft=po.drafts[post_id()]
	if not draft.sent or post_error(post_index(),draft.picked)>=0:return
	if int(draft.part)==0:
		draft.part=1
		draft.retried=false
		draft.sent=false
		draft.picked=[-1,-1,-1]
	else:
		var base=int(po.slot[po.lang])
		for i in [1,2]:
			var dest=(base+i)%3
			if not po.stamps.has(po.lang+str(dest)):
				po.slot[po.lang]=dest
				post_render()
				return
		var other="de" if po.lang=="en" else "en"
		for i in 3:
			if not po.stamps.has(other+str(i)):
				po.lang=other
				po.slot[other]=i
				post_render()
				return
		go(play_origin)
		return
	post_render()

func post_restart():
	s["post"].drafts.erase(post_id())
	post_render()

func post_view():
	post_init()
	var po=s["post"]
	var en=po.lang=="en"
	var idx=post_index()
	var m=post_letters[idx]
	var draft=po.drafts[post_id()]
	var ds=draft.picked
	var done=draft.sent
	if not done:Journal.begin(self,"post-set/"+str(post_index()))
	var err=post_error(idx,ds)
	var accent=ACC[po.lang]
	page(po.lang,.16)
	btn("‹   "+nav_title(play_origin),35,29,183,56,go.bind(play_origin),"dark",22,null,"post_back")
	btn("Deutsch",235,29,145,56,post_lang.bind("de"),"gold" if not en else "dark",21,null,"post_de")
	btn("English",392,29,146,56,post_lang.bind("en"),"gold" if en else "dark",21,null,"post_en")
	var left=panel(35,108,503,462)
	tag("Sprachpost   /   Freies Training",27,19,449,left,accent)
	txt("Outgoing mail" if en else "Postausgang",26,56,430,54,35,PAPER,"title",left)
	txt(bindings.labels(1)+"   /   "+("Pick one phrase per row. Enter sends your answer." if en else "Pro Zeile einen Baustein wählen. Enter sendet die Antwort."),27,115,443,77,22,MUTED,"body",left)
	for i in 3:
		var id=po.lang+str(i)
		var sel=i==int(po.slot[po.lang])
		var b=btn("",23,203+81*i,457,71,post_pick_case.bind(i),"teal" if sel else "ghost",20,left,"post_case"+str(i))
		var stamp_box=box(12,13,44,44,Color("0c262c"),GREEN if po.stamps.has(id) else accent,20,b,0,2)
		txt("✓" if po.stamps.has(id) else str(i+1),0,0,44,44,23,GREEN if po.stamps.has(id) else accent,"strong",stamp_box,1)
		txt(post_letters[(6 if en else 0)+i*2].title,69,6,365,58,22,PAPER,"strong",b)
	var clock_key="part"+str(int(draft.part))
	if not done:
		timing.mount(draft,clock_key,po.lang,75,Rect2(35,609,503,72),m.title+"   /   "+str(int(draft.part)+1),str(int(po.slot[po.lang])))
	elif draft.get("clocks",{}).has(clock_key):
		var timebox=panel(35,609,503,72)
		txt("Aktiv   "+timing.split(draft.clocks[clock_key]),11,0,481,70,26,PAPER,"title",timebox,1)
	var album=panel(35,733,503,132)
	tag("Stempel   /   "+str(po.stamps.size())+" von 6",25,14,442,album)
	for i in 6:
		var lang="de" if i<3 else "en"
		var hit=po.stamps.has(lang+str(i%3))
		var seal=box(26+i*76,55,63,54,GREEN if hit else Color("123840"),ACC[lang],7,album,0,2)
		txt(lang.to_upper()+str(1+i%3),2,3,59,48,18,INK if hit else ACC[lang],"strong",seal,1)
	var p=panel(564,29,1000,836)
	tag(("Message " if en else "Nachricht ")+str(int(draft.part)+1)+" / 2     ·     "+m.person,35,18,918,p,accent)
	txt(m.task,36,55,924,130,24,PAPER,"body",p)
	post_lines=[]
	var paper=box(32,196,934,203,PAPER,Color("bd9755"),13,p,5,2)
	for r in 3:
		var has=int(ds[r])>=0
		var piece=m.parts[r][post_offset(idx,r,ds[r])] if has else ("Choose a phrase …" if en else "Baustein wählen …")
		var bad=done and err==r
		if bad:box(8,9+r*62,918,58,Color("ffd3b4"),CLEAR,7,paper)
		txt(str(r+1),17,8+62*r,39,58,22,Color("916239"),"strong",paper,1)
		post_lines.append(txt(piece,66,8+62*r,850,58,23,INK if has else Color("667973"),"body",paper))
		if r<2:line(62,68+62*r,849,paper)
	if not done:
		for r in 3:
			txt(str(r+1),21,417+r*97,43,86,24,GOLD,"title",p,1)
			for j in 3:
				var selected=int(ds[r])==j
				var piece=m.parts[r][post_offset(idx,r,j)]
				btn(piece,69+j*301,417+r*97,291,86,post_pick.bind(r,j),"gold" if selected else "ghost",20,p,"post_"+str(r)+str(j))
		var count=0
		for v in ds:
			if int(v)>=0:count+=1
		post_status=txt(("Ready to send" if en else "Bereit zum Abschicken") if count==3 else (str(count)+(" of 3 phrases" if en else " von 3 Bausteinen")),37,728,466,74,22,MUTED,"strong",p)
		btn("Send reply   ›" if en else "Abschicken   ›",527,730,434,71,post_send,"gold" if count==3 else "off",24,p,"post_send")
		return
	var good=err<0
	var result=box(32,420,934,173,Color("124a43") if good else Color("4a3531"),GREEN if good else RED,14,p,4,2)
	tag(("Reply   /   " if en else "Antwort   /   ")+m.person,22,10,880,result,GREEN if good else RED)
	var reaction=m.ok if good else m.parts[err][2+post_offset(idx,err,ds[err])]
	txt("“"+reaction+"”" if en else "„"+reaction+"“",24,45,880,113,26,PAPER,"title",result)
	if moving and not auto:
		result.position.x+=25
		result.modulate.a=.1
		var tw=result.create_tween().set_parallel(true)
		tw.tween_property(result,"position:x",32,.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(result,"modulate:a",1.0,.22)
	tag("Warum es wirkt" if good else "Denkimpuls   /   Zeile "+str(err+1),37,604,915,p,GREEN if good else GOLD)
	txt(m.lesson if good else m.parts[err][5],37,639,921,77,22,PAPER,"body",p)
	if good:
		if int(draft.part)==1:
			btn("Noch einmal",35,731,307,70,post_restart,"ghost",21,p,"post_restart")
		else:
			txt("Teil eins geschafft",37,733,410,67,22,GREEN,"strong",p)
		var label="Nächste Nachricht   ›" if int(draft.part)==0 else (nav_title(play_origin)+"   ›" if po.stamps.size()==6 else "Nächster Auftrag   ›")
		btn(label,460,731,503,70,post_next,"gold",23,p,"post_next")
	else:
		txt("Ändere die markierte Zeile und prüfe den Rest.",37,723,465,89,20,MUTED,"body",p)
		btn("Revise reply   ›" if en else "Überarbeiten   ›",517,731,446,70,post_retry,"gold",23,p,"post_retry")
