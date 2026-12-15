extends RefCounted

## Procedural radio calls. The controller owns the RNG and the seed.
## All quantities are game data. Money and fractional results use integer
## hundredths until display, so none of the keys depend on float rounding.
static func count(subject:String)->int:
	return 12 if subject in ["ma","bw"] else 0

static func make(subject:String,family:int,rank:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	if family<0 or family>=count(subject) or rng==null:return {}
	var r=clampi(rank,0,4)
	var card=_math(family,r,en,rng) if subject=="ma" else _business(family,r,en,rng)
	card.domain=subject
	card.id="aur_"+subject+"_"+card.id
	return card

static func _pick(rng:RandomNumberGenerator,values:Array):
	return values[rng.randi_range(0,values.size()-1)]

static func _decimal(hundredths:int,en:bool)->String:
	var amount=absi(hundredths)
	var label=("-" if hundredths<0 else "")+str(int(amount/100))
	if amount%100:
		label+=("." if en else ",")+("%02d"%(amount%100)).trim_suffix("0")
	return label

# Each line has German, English and optionally the same operands for both.
static func _line(pair:Array,en:bool)->String:
	var value=pair[int(en)]
	return value%pair[2] if pair.size()==3 else value

static func _card(id:String,answer,en:bool,title:Array,prompt:Array,ask:Array,hint:Array,why:Array,payoff:Array)->Dictionary:
	return {"id":id,"kind":"number","answers":[str(answer)],
		"title":_line(title,en),"prompt":_line(prompt,en),"ask":_line(ask,en),
		"hint":_line(hint,en),"why":_line(why,en),"payoff":_line(payoff,en)}

static func _math(f:int,r:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	match f:
		0:
			var boxes=rng.randi_range(2,5+r)
			var each=rng.randi_range(4,8+2*r)
			var need=rng.randi_range(2,14+7*r)
			var stock=boxes*each
			var total=stock+need
			return _card("pier",need,en,
				["Eine Spur aus Licht","A trail of lights"],
				["Der Steg liegt im Dunkeln. Für die blaue Lichtspur braucht der Hafen %d Lampen. Am Kai stehen schon %d Kisten mit je %d Lampen. Du fliegst den Rest einzeln ein.",
				 "The pier is dark. The port needs %d lamps for its blue light trail. The dock crew already has %d crates of %d lamps each. You fly in the rest loose.",[total,boxes,each]],
				["Wie viele einzelne Lampen lädst du zu?","How many loose lamps do you load?"],
				["Zähle zuerst die Lampen in allen Kisten am Kai.","Count the lamps in all the crates on the dock first."],
				["Am Kai stehen %d × %d = %d Lampen. Es fehlen %d − %d = %d.",
				 "The dock has %d × %d = %d lamps. The gap is %d − %d = %d.",[boxes,each,stock,total,stock,need]],
				["Deine %d Lampen schließen die Lücke. Die blaue Spur reicht bis zum Schiff.",
				 "Your %d lamps close the gap. A blue trail runs all the way to the boat.",[need]])
		1:
			var cap=rng.randi_range(4,8+2*r)
			var full=rng.randi_range(2,7+2*r)
			var last=rng.randi_range(1,cap-1)
			var total=full*cap+last
			return _card("blankets",full+1,en,
				["Die letzte Decke","One last blanket"],
				["In der Skihütte warten Gäste auf %d Decken. Deine Frachtkapseln fassen jeweils höchstens %d Decken. Die letzte Kapsel muss nicht voll sein.",
				 "Guests at the ski lodge are waiting for %d blankets. Each cargo pod can hold at most %d blankets. The last pod may go partly empty.",[total,cap]],
				["Wie viele Kapseln musst du mindestens losschicken?","What is the smallest number of pods you must send?"],
				["Auch für einen Rest brauchst du eine ganze Kapsel.","Even a small remainder needs a whole pod."],
				["%d volle Kapseln fassen %d × %d = %d Decken. Für die übrigen %d brauchst du noch eine. Das sind %d Kapseln.",
				 "%d full pods hold %d × %d = %d blankets. The remaining %d need one more pod, making %d in all.",[full,full,cap,full*cap,last,full+1]],
				["Alle %d Kapseln sind oben. In der Hütte werden die Decken verteilt.",
				 "All %d pods reach the lodge. The night crew hands out the blankets.",[full+1]])
		2:
			var clinic=rng.randi_range(2,4+r)
			var lodge=clinic+rng.randi_range(1,3+r)
			var units=rng.randi_range(4,12+2*r)
			var parts=clinic+lodge
			var total=parts*units
			return _card("lanterns",lodge*units,en,
				["Zwei Funksprüche, eine Ladung","Two calls, one cargo hold"],
				["Du hast %d Laternen an Bord. Für je %d Laternen, die vor der Klinik bleiben, bekommt die Skihütte %d. Alle Laternen werden verteilt.",
				 "You have %d lanterns aboard. For every %d left at the clinic, the ski lodge gets %d. Every lantern must go to one of the two stops.",[total,clinic,lodge]],
				["Wie viele Laternen fliegst du zur Skihütte?","How many lanterns do you fly to the lodge?"],
				["Addiere beide Teile des Verhältnisses, bevor du die Ladung aufteilst.","Add the two parts of the ratio before you split the load."],
				["%d + %d = %d Teile. Ein Teil enthält %d ÷ %d = %d Laternen. Die Hütte erhält %d × %d = %d.",
				 "%d + %d = %d shares. One share is %d ÷ %d = %d lanterns. The lodge gets %d × %d = %d.",[clinic,lodge,parts,total,parts,units,lodge,units,lodge*units]],
				["%d Laternen leuchten vor der Hütte, %d vor der Klinik.",
				 "%d lanterns glow at the lodge and %d outside the clinic.",[lodge*units,clinic*units]])
		3:
			var first=rng.randi_range(2,12+3*r)
			var gap=rng.randi_range(3,7+r)
			var rate=rng.randi_range(1,5+2*r)*_pick(rng,[-1,1])
			var before=rng.randi_range(8,28+3*r)+maxi(0,-gap*rate)
			var after=before+gap*rate
			var payoff=["Im Schnitt %d Personen mehr pro Minute. Dein Funkspruch holt Verstärkung zum Lift.",
				"An average rise of %d per minute. Your call brings another crew to the lift.",[absi(rate)]]
			if rate<0:
				payoff=["Im Schnitt %d Personen weniger pro Minute. Das zweite Team fliegt zur Hütte.",
					"An average drop of %d per minute. The second crew flies on to the lodge.",[absi(rate)]]
			return _card("queue",rate,en,
				["Funk vom Sessellift","Chairlift radio"],
				["Zwei Bilder der Talstation kommen durch. In Minute %d warten %d Personen, in Minute %d sind es %d. Die Einsatzleitung will wissen, ob die Schlange wächst oder schrumpft.",
				 "Two images arrive from the lift base. At minute %d there are %d people in line. At minute %d there are %d. Dispatch needs to know whether the queue is growing or shrinking.",[first,before,first+gap,after]],
				["Mittlere Änderung in Personen pro Minute? Bei Abnahme mit Minuszeichen.","Mean change in people per minute? Use a minus sign for a decrease."],
				["Endstand minus Anfangsstand, geteilt durch die verstrichenen Minuten.","Subtract the initial count from the final count, then divide by elapsed minutes."],
				["%d − %d = %d Personen in %d − %d = %d min. Die Steigung ist %d ÷ %d = %d Personen/min.",
				 "%d − %d = %d people in %d − %d = %d min. The slope is %d ÷ %d = %d people/min.",[after,before,after-before,first+gap,first,gap,after-before,gap,rate]],payoff)
		4:
			var triple=_pick(rng,[[3,4,5],[5,12,13],[8,15,17],[7,24,25],[20,21,29]])
			var scale=rng.randi_range(1,2+r)
			var x=triple[0]*scale
			var y=triple[1]*scale
			var c=triple[2]*scale
			var metres=10*rng.randi_range(2,5+r)
			return _card("chart",c*metres,en,
				["Eine Linie über den See","A line across the lake"],
				["Auf deiner ebenen Karte liegt das Funkfeuer %d Kästchen östlich und %d Kästchen nördlich des Hafens. Eine Kästchenseite entspricht %d m. Zeichne die direkte Verbindung ein.",
				 "On your flat map, the beacon is %d squares east and %d squares north of the port. Each side of a square represents %d m. Draw the direct link.",[x,y,metres]],
				["Wie lang ist die direkte Verbindung in Metern?","What is the direct distance in metres?"],
				["Ost und Nord stehen im rechten Winkel. Berechne die Diagonale zuerst in Kästchen.","East and north meet at a right angle. Find the diagonal in grid squares first."],
				["Der Satz des Pythagoras liefert √(%d² + %d²) = √%d = %d Kästchen. Das sind %d × %d = %d m.",
				 "Pythagoras gives √(%d² + %d²) = √%d = %d squares. That is %d × %d = %d m.",[x,y,c*c,c,c,metres,c*metres]],
				["Der %d m lange Lichtstrich verbindet das Funkfeuer mit dem Hafen.",
				 "A %d m streak of light joins the beacon to the port.",[c*metres]])
		5:
			var setup=rng.randi_range(2,5+r)
			var left=rng.randi_range(4,9+2*r)
			var right=rng.randi_range(4,10+2*r)
			var incoming=rng.randi_range(1,mini(left,right)-1)
			var net=left+right-incoming
			var minutes=rng.randi_range(4,11+3*r)
			var waiting=net*minutes
			return _card("backlog",setup+minutes,en,
				["Das Postfach der Klinik","Clinic inbox"],
				["In der Klinik warten %d Nachrichten. Beim Starten des Netzes bleibt die Zahl %d min gleich. Danach senden zwei Kanäle gleichzeitig %d und %d Nachrichten pro Minute. Zugleich kommen %d neue pro Minute dazu.",
				 "The clinic has %d messages waiting. The queue stays unchanged for %d min during startup. Then two channels send %d and %d messages per minute at the same time, while %d new messages arrive each minute.",[waiting,setup,left,right,incoming]],
				["Wie viele Minuten ab jetzt, bis die Warteschlange erstmals leer ist?","How many minutes from now until the queue first empties?"],
				["Ziehe die neuen Nachrichten von der gemeinsamen Senderate ab. Zähle die Startzeit extra.","Subtract arrivals from the combined sending rate. Include startup time separately."],
				["Die Schlange schrumpft um %d + %d − %d = %d pro Minute. Senden dauert %d ÷ %d = %d min. Mit Startzeit sind es %d + %d = %d min.",
				 "The queue shrinks by %d + %d − %d = %d per minute. Sending takes %d ÷ %d = %d min. With startup, that is %d + %d = %d min.",[left,right,incoming,net,waiting,net,minutes,setup,minutes,setup+minutes]],
				["Nach %d Minuten kommt die erste Live-Nachricht von der Klinik durch.",
				 "Minute %d brings the first live message from the clinic.",[setup+minutes]])
		6:
			var first=_pick(rng,[2,4,5])
			var second=_pick(rng,[2,4,5])
			var units=rng.randi_range(3,13+3*r)
			var total=units*first*second
			var middle=units*(first-1)*second
			var final=units*(first-1)*(second-1)
			var a=int(100/first)
			var b=int(100/second)
			return _card("cascade",total,en,
				["Drei Landeplätze","Three landing pads"],
				["Am Hafen gehen %d %% deiner Lichtmodule von Bord. Der Lift bekommt anschließend %d %% des Restes. Für die Sternwarte müssen danach genau %d Module übrig bleiben.",
				 "The port takes %d%% of your light modules. The lift then takes %d%% of what remains. Exactly %d modules must still be aboard for the observatory.",[a,b,final]],
				["Wie viele Module lädst du beim Start?","How many modules must you load at the start?"],
				["Rechne vom letzten Stopp zurück. Teile jeweils durch den Anteil, der an Bord bleibt.","Work backwards from the last stop. Divide by the fraction left aboard each time."],
				["Vor dem Lift waren es %d × 100 ÷ %d = %d Module. Vor dem Hafen waren es %d × 100 ÷ %d = %d. Die Prozente haben verschiedene Grundwerte.",
				 "Before the lift there were %d × 100 ÷ %d = %d modules. Before the port there were %d × 100 ÷ %d = %d. Each percentage has a different base.",[final,100-b,middle,middle,100-a,total]],
				["Von %d Modulen erreichen die letzten %d die Kuppel der Sternwarte.",
				 "Of %d modules loaded, the final %d reach the observatory dome.",[total,final]])
		7:
			var weights=_pick(rng,[[1,3],[3,1],[2,3],[3,2],[4,1],[1,4],[7,3],[3,7]])
			var groups=rng.randi_range(1,3+r)
			var a=groups*weights[0]
			var b=groups*weights[1]
			var fast=rng.randi_range(6,12+r)
			var slow=fast+rng.randi_range(2,10+2*r)
			var total=a*fast+b*slow
			var mean=int(100*total/(a+b))
			var label=_decimal(mean,en)
			return _card("turnaround",_decimal(mean,true),en,
				["Die Taktung der Luftbrücke","Shuttle rhythm"],
				["Das Logbuch ist wieder da. %d Hafenflüge dauerten im Schnitt %d min. %d Flüge zur Hütte dauerten im Schnitt %d min. Die Zentrale plant die nächste Schicht mit allen Flügen zusammen.",
				 "The log is back online. The %d port flights averaged %d min. The %d lodge flights averaged %d min. Dispatch needs one figure for the entire shift.",[a,fast,b,slow]],
				["Mittlere Dauer aller Flüge in Minuten, ohne Runden?","Mean duration of all flights in minutes, without rounding?"],
				["Jeder Flug zählt gleich viel. Rekonstruiere zuerst die gesamten Flugminuten.","Each flight gets equal weight. Reconstruct the total flight minutes first."],
				["%d × %d + %d × %d = %d Flugminuten. Es waren %d Flüge, also %d ÷ %d = %s min pro Flug.",
				 "%d × %d + %d × %d = %d flight minutes. Across %d flights that gives %d ÷ %d = %s min per flight.",[a,fast,b,slow,total,a+b,total,a+b,label]],
				["Mit %s Minuten pro Flug steht der Schichtplan. Das nächste Team steigt ein.",
				 "The roster uses %s minutes per flight. The next team boards.",[label]])
		8:
			var start=rng.randi_range(3,12+2*r)
			var period=rng.randi_range(2,6+r)
			var pulses=rng.randi_range(2,4+r)
			var prior=start*(1<<(pulses-1))
			var goal=prior+rng.randi_range(1,prior-1)
			return _card("echo",pulses*period,en,
				["Das Echo am Gipfel","Echo at the summit"],
				["Beim Start leuchten %d Punkte auf der Gipfelkarte. Ein Impuls verdoppelt ihre Zahl nach jeweils %d Minuten. Dazwischen ändert sich nichts. Bei mindestens %d Punkten wird die Wetterkarte sichtbar.",
				 "The summit map starts with %d glowing dots. After each interval of %d minutes a pulse doubles the number of glowing dots. Nothing changes between pulses. At least %d dots reveal the weather map.",[start,period,goal]],
				["Nach wie vielen Minuten ist die Wetterkarte erstmals sichtbar?","After how many minutes does the weather map first appear?"],
				["Verdopple schrittweise bis zur Schwelle. Der jetzige Bestand ist der Startwert.","Double the count until it reaches the threshold. The current count is the starting value."],
				["%d × 2^%d = %d liegt noch unter %d. Der nächste Impuls bringt %d Punkte. Nach %d × %d = %d min ist die Karte da.",
				 "%d × 2^%d = %d is still below %d. The next pulse reaches %d dots. The map appears after %d × %d = %d min.",[start,pulses-1,prior,goal,2*prior,pulses,period,pulses*period]],
				["Nach %d Minuten erscheint das erste Wolkenbild über dem See.",
				 "After %d minutes the first cloud image appears over the lake.",[pulses*period]])
		9:
			var a=rng.randi_range(11,18)*5 if r>0 else rng.randi_range(5,9)*10
			var b=rng.randi_range(43,93) if r>=3 else rng.randi_range(9,18)*5
			var lost=(100-a)*(100-b)
			var result=10000-lost
			var label=_decimal(result,en)
			return _card("uplink",_decimal(result,true),en,
				["Eine Meldung reicht","One message gets through"],
				["Die Wetterstation schickt dieselbe Meldung über zwei unabhängige Kanäle. Im Modell kommt sie auf Kanal A mit %d %% und auf B mit %d %% Wahrscheinlichkeit an. Eine Kopie genügt.",
				 "The weather station sends the same update over two independent channels. In the model, A delivers it with %d%% probability and B with %d%%. One copy is enough.",[a,b]],
				["Wahrscheinlichkeit für mindestens eine Kopie in Prozent, ohne Runden?","Chance of receiving at least one copy, in percent without rounding?"],
				["Nur wenn beide Kanäle ausfallen, kommt nichts an. Nutze das Gegenereignis.","Only two failures together lose the update. Start with that opposite event."],
				["Beide fallen mit %d %% × %d %% = %s %% aus. Mindestens eine Kopie kommt mit 100 %% − %s %% = %s %% an.",
				 "Both fail with probability %d%% × %d%% = %s%%. At least one copy arrives with probability 100%% − %s%% = %s%%.",[100-a,100-b,_decimal(lost,en),_decimal(lost,en),label]],
				["%s %% Empfangschance. Die Wetterstation pulsiert auf deiner Karte.",
				 "%s%% delivery chance. The weather station pulses on your map.",[label]])
		10:
			var peak=rng.randi_range(3,8+2*r)
			var base=rng.randi_range(5,18+5*r)
			var high=base+peak*peak
			return _card("crest",high,en,
				["Die Lichtwelle am Hafen","Harbour light wave"],
				["Zur Wiedereröffnung läuft eine Lichtwelle über den Kai. Nach t ganzen Sekunden leuchten L(t) = −t² + %dt + %d Felder. Die Show geht von Sekunde 0 bis %d. Jedes leuchtende Feld braucht ein eigenes Modul.",
				 "A wave of light sweeps the quay for reopening night. At whole seconds t, the number of glowing tiles is L(t) = −t² + %dt + %d. The show runs from second 0 through %d. Each lit tile needs one module.",[2*peak,base,2*peak]],
				["Wie viele Module werden in der Spitze gleichzeitig gebraucht?","How many modules are needed at once at the peak?"],
				["Die Parabel öffnet sich nach unten. Suche den Scheitel und lies dort den Funktionswert ab.","The parabola opens downwards. Find the vertex, then evaluate the function there."],
				["Quadratisch ergänzt ist L(t) = %d + %d² − (t − %d)². Bei t = %d fällt das Quadrat weg. Das Maximum ist %d + %d = %d.",
				 "Complete the square to get L(t) = %d + %d² − (t − %d)². At t = %d the square vanishes. The maximum is %d + %d = %d.",[base,peak,peak,peak,base,peak*peak,high]],
				["Alle %d Module strahlen gleichzeitig auf. Vom See kommt ein langer Pfiff.",
				 "All %d modules flash together. A long whistle rises from the lake.",[high]])
		11:
			var a=rng.randi_range(7,14+2*r)
			var b=a+2*rng.randi_range(4,11+3*r)
			var duplicate=rng.randi_range(1,a-2)
			var span=rng.randi_range(4,9+3*r)
			var average=int((a+b)/2)
			var recovered=(average-duplicate)*span
			var missing=rng.randi_range(12,99+30*r)
			var total=missing+recovered
			return _card("archive",missing,en,
				["Lücken im Sternenatlas","Holes in the star atlas"],
				["Der Sternwarte fehlen %d Datenblöcke. Der Eingang steigt in den nächsten %d min linear von %d auf %d Blöcke/min. Davon sind konstant %d Blöcke/min unbrauchbare Duplikate. Der Rest schließt Lücken im Atlas.",
				 "The observatory is missing %d data blocks. Over the next %d min, the incoming rate rises linearly from %d to %d blocks/min. A constant %d blocks/min are useless duplicates. Every other block fills one gap.",[total,span,a,b,duplicate]],
				["Wie viele fehlende Blöcke muss dein Flug danach noch liefern?","How many missing blocks must your flight still deliver afterwards?"],
				["Bei linearer Änderung ist die mittlere Rate der Mittelwert der Endraten. Ziehe die Duplikatrate ab.","For a linear change, average the two endpoint rates. Subtract the duplicate rate."],
				["Im Mittel kommen (%d + %d) ÷ 2 = %d Blöcke/min an. Davon sind (%d − %d) × %d = %d nutzbar. Es fehlen %d − %d = %d.",
				 "Mean input is (%d + %d) ÷ 2 = %d blocks/min. That yields (%d − %d) × %d = %d useful blocks. The gap is %d − %d = %d.",[a,b,average,average,duplicate,span,recovered,total,recovered,missing]],
				["Deine %d Blöcke füllen die letzten Lücken. Die Kuppel zeigt wieder den Winterhimmel.",
				 "Your %d blocks fill the last gaps. The winter sky returns to the dome.",[missing]])
	return {}

static func _business(f:int,r:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	match f:
		0:
			var opening=rng.randi_range(3,10+r)*10
			var tickets=rng.randi_range(3,8+4*r)
			var price=rng.randi_range(3,8+r)
			var spent=rng.randi_range(7,opening-5)
			var sales=tickets*price
			var balance=opening+sales-spent
			return _card("float",balance,en,
				["Die Hafenkassa","Harbour till"],
				["Am Schalter liegen anfangs %d €. Für die erste Fahrt verkauft die Crew %d Karten zu je %d € bar. Dann bezahlt sie %d € für Ersatzrollen aus der Kassa. Sonst bewegt sich kein Geld.",
				 "The harbour till opens with €%d. The crew sells %d tickets at €%d each for cash, then spends €%d from the till on ticket rolls. No other cash moves.",[opening,tickets,price,spent]],
				["Wie viel Bargeld liegt jetzt in der Kassa, in Euro?","How much cash is now in the till, in euros?"],
				["Zähle die Einnahmen zum Anfangsbestand und ziehe die Barausgabe ab.","Add ticket receipts to the opening float and subtract the cash expense."],
				["Die Karten bringen %d × %d = %d €. In der Kassa sind %d + %d − %d = %d €.",
				 "Tickets bring in %d × %d = €%d. The till holds %d + %d − %d = €%d.",[tickets,price,sales,opening,sales,spent,balance]],
				["Der Beutel mit %d € ist an Bord. Am Kai ertönt die Glocke zur zweiten Fahrt.",
				 "The €%d pouch is aboard. The bell rings for the second crossing.",[balance]])
		1:
			var pieces=rng.randi_range(7,15+4*r)
			var price=rng.randi_range(4,9+3*r)*100+_pick(rng,[25,50,75])
			var returns=rng.randi_range(1,mini(6,pieces-2))
			var freight=rng.randi_range(4,12+2*r)
			var due=price*(pieces-returns)+100*freight
			var unit=_decimal(price,en)
			var label=_decimal(due,en)
			return _card("returns",_decimal(due,true),en,
				["Scherben in der Lieferung","Broken on arrival"],
				["Die Hütte bestellt %d Becher zu je %s €. Für %d zerbrochene Becher entfällt der volle Stückpreis. Die einmalige Fracht von %d € bleibt. Sonst fallen keine Kosten an.",
				 "The lodge orders %d mugs at €%s each. The supplier credits the full price of %d broken mugs. The one-off €%d freight charge stays. There are no other costs.",[pieces,unit,returns,freight]],
				["Welcher Rechnungsbetrag bleibt in Euro? Gib den genauen Wert ein.","What is the exact remaining invoice amount in euros?"],
				["Berechne zuerst die Stückzahl, die du bezahlst. Die Fracht fällt nur einmal an.","First count the mugs you pay for. Add freight only once."],
				["Zu zahlen sind %d − %d = %d Becher. Mit Fracht ergibt das %d × %s + %d = %s €.",
				 "Pay for %d − %d = %d mugs. With freight that gives %d × %s + %d = €%s.",[pieces,returns,pieces-returns,pieces-returns,unit,freight,label]],
				["Die Rechnung über %s € stimmt. In der Hütte gibt es wieder heißen Tee.",
				 "The €%s invoice checks out. Hot tea is back at the lodge.",[label]])
		2:
			var opening=rng.randi_range(10,26+4*r)
			var delivery=rng.randi_range(10,24+5*r)
			var given=rng.randi_range(5,opening)
			var shortage=rng.randi_range(1,8+r)
			var book=opening+delivery-given
			var counted=book-shortage
			var cost=rng.randi_range(3,11+3*r)
			return _card("stocktake",shortage*cost,en,
				["Spur der verschwundenen Pakete","The missing parcels"],
				["Im Liftlager lagen %d Stirnbänder. %d kamen dazu, %d wurden ausgegeben. Die Crew zählt jetzt %d Stück. Für den Lagervergleich gilt der Einstandspreis von %d € je Stück.",
				 "The lift store started with %d headbands. It received %d and handed out %d. The crew now counts %d. Use the original cost of €%d per headband for the stock check.",[opening,delivery,given,counted,cost]],
				["Wie hoch ist der Wert des Fehlbestands in Euro? Positiver Betrag.","What is the value of the shortage in euros? Enter a positive amount."],
				["Vergleiche den rechnerischen Sollbestand mit der Zählung. Bewerte nur die Differenz.","Compare book stock with the physical count. Value only the difference."],
				["Laut Buch sind es %d + %d − %d = %d Stück. Es fehlen %d − %d = %d. Das sind %d × %d = %d €.",
				 "Book stock is %d + %d − %d = %d units. Missing units are %d − %d = %d. Their value is %d × %d = €%d.",[opening,delivery,given,book,book,counted,shortage,shortage,cost,shortage*cost]],
				["Eine Lücke von %d €. Die Crew zählt die Kisten im Liftlager noch einmal nach.",
				 "A €%d gap triggers a second count at the lift store.",[shortage*cost]])
		3:
			var daily=rng.randi_range(4,12+3*r)
			var delay=rng.randi_range(2,5+r)
			var safety=rng.randi_range(3,16+3*r)
			var trigger=daily*delay+safety
			return _card("reorder",trigger,en,
				["Nachschub für die Rezeption","The front desk calls"],
				["Die Klinikrezeption nutzt täglich %d Papierrollen. Von der Bestellung bis zur Lieferung vergehen %d volle Verbrauchstage. Dann sollen vor dem Entladen noch genau %d Rollen als Reserve da sein.",
				 "The clinic front desk uses %d paper rolls a day. Delivery takes %d full days of use after ordering. The crew wants exactly %d rolls left as a buffer just before unloading.",[daily,delay,safety]],
				["Bei welchem Lagerstand in Rollen löst du die Bestellung aus?","At what stock level, in rolls, do you place the order?"],
				["Der Meldebestand deckt den Verbrauch während der Lieferzeit und die Reserve.","The reorder point covers use during delivery time plus the buffer."],
				["Bis zur Lieferung werden %d × %d = %d Rollen verbraucht. Der Meldebestand ist %d + %d = %d Rollen.",
				 "The desk uses %d × %d = %d rolls before delivery. The reorder point is %d + %d = %d rolls.",[daily,delay,daily*delay,daily*delay,safety,trigger]],
				["Bei %d Rollen geht der Funkspruch raus. Ein Platz im Frachtraum ist reserviert.",
				 "At %d rolls the call goes out. A cargo slot is reserved.",[trigger]])
		4:
			var list_price=20*rng.randi_range(8,24+10*r)
			var trade=5*rng.randi_range(1,5)
			var cash=rng.randi_range(2,4+r)
			var freight=rng.randi_range(10,35+5*r)
			var reduced=int(list_price*(100-trade)/100)
			var goods=reduced*(100-cash)
			var amount=goods+100*freight
			var label=_decimal(amount,en)
			return _card("discount",_decimal(amount,true),en,
				["Das Angebot läuft aus","Last call on the offer"],
				["Für die Lichtshow kostet die Ware laut Liste %d €. Laut Angebot gibt es %d %% Rabatt, danach bei Sofortzahlung %d %% Skonto auf die reduzierte Ware. %d € Fracht kommen ungekürzt dazu. Keine weiteren Posten.",
				 "Light show supplies list at €%d. The offer gives %d%% off, then a %d%% cash discount on the reduced goods for paying now. Add the full €%d freight charge. No other items.",[list_price,trade,cash,freight]],
				["Wie viel überweist du jetzt in Euro? Gib den genauen Betrag ein.","How much do you transfer now in euros? Give the exact amount."],
				["Wende beide Nachlässe nacheinander an. Die Fracht steht außerhalb der Skontobasis.","Apply the discounts in order. Freight is outside the cash discount base."],
				["Nach Rabatt bleiben %d × %d %% = %d €. Nach Skonto bleiben %d × %d %% = %s €. Mit %d € Fracht zahlst du %s €.",
				 "After the first discount, %d × %d%% = €%d. Paying now leaves %d × %d%% = €%s. With €%d freight you pay €%s.",[list_price,100-trade,reduced,reduced,100-cash,_decimal(goods,en),freight,label]],
				["Die %s € sind gebucht. Am Hafen wird die Lichtshow verladen.",
				 "The €%s payment clears. The light show kit is loaded at the port.",[label]])
		5:
			var batches=rng.randi_range(9,20+6*r)
			var food=rng.randi_range(2,5+r)
			var wrap=rng.randi_range(1,3+r)
			var unit=rng.randi_range(2,7+2*r)
			var price=food+wrap+unit
			var rent=rng.randi_range(15,35+5*r)
			return _card("margin",batches*unit,en,
				["Nachtküche auf der Alm","Mountain night kitchen"],
				["Die Hütte verkauft %d Jausenpakete zu je %d €. Pro Paket kosten Zutaten %d € und Verpackung %d €. Der Stand kostet unabhängig vom Absatz %d € Miete pro Abend. Das sind alle Kosten.",
				 "The lodge sells %d packed meals at €%d each. Each costs €%d for ingredients and €%d for packaging. The stall costs €%d per evening regardless of sales. These are all the costs.",[batches,price,food,wrap,rent]],
				["Wie hoch ist der gesamte Deckungsbeitrag vor Fixkosten in Euro?","What is the total contribution margin before fixed costs, in euros?"],
				["Ziehe je Paket nur die mengenabhängigen Kosten ab. Die Abendmiete ist fix.","Subtract only costs that vary with the number of meals. Evening rent is fixed."],
				["Pro Paket bleiben %d − %d − %d = %d €. Für alle Pakete sind es %d × %d = %d € Deckungsbeitrag. Die Miete mindert erst den Gewinn.",
				 "Each meal contributes %d − %d − %d = €%d. Total contribution is %d × %d = €%d. Rent is deducted later to find profit.",[price,food,wrap,unit,batches,unit,batches*unit]],
				["Die Jausen bringen %d € zur Deckung der Fixkosten. Der letzte Korb ist leer.",
				 "The meals contribute €%d towards fixed costs. The last basket is empty.",[batches*unit]])
		6:
			var variable=rng.randi_range(2,6+r)
			var margin=rng.randi_range(3,8+2*r)
			var price=variable+margin
			var lower=rng.randi_range(8,19+7*r)
			var fixed=lower*margin+rng.randi_range(1,margin-1)
			return _card("break_even",lower+1,en,
				["Die erste Nachtfahrt","The first night crossing"],
				["Für eine zusätzliche Fährfahrt fallen %d € Fixkosten an. Jede verkaufte Karte bringt %d € und verursacht weitere %d € Kosten. Es gibt genug Plätze und keine anderen Einnahmen oder Kosten.",
				 "An extra ferry crossing has €%d in fixed costs. Each ticket earns €%d and adds €%d in costs. There are enough seats and no other costs or income.",[fixed,price,variable]],
				["Wie viele ganze Karten musst du mindestens verkaufen, um keinen Verlust zu machen?","Minimum whole tickets you must sell to avoid a loss?"],
				["Teile die Fixkosten durch den Beitrag pro Karte. Ein Bruchteil einer Karte ist unverkäuflich.","Divide fixed costs by contribution per ticket. You cannot sell a fraction of a ticket."],
				["Eine Karte deckt %d − %d = %d €. Bei %d Karten fehlen noch %d − %d = %d €. Erst %d Karten decken die Fahrt.",
				 "One ticket covers %d − %d = €%d. With %d tickets the gap is still %d − %d = €%d. It takes %d tickets to cover the crossing.",[price,variable,margin,lower,fixed,lower*margin,fixed-lower*margin,lower+1]],
				["Die %d. Karte ist verkauft. Das Licht auf der Fähre springt auf Grün.",
				 "Ticket number %d sells. The ferry light turns green.",[lower+1]])
		7:
			var old=10*rng.randi_range(4,11+4*r)
			var paid=5*rng.randi_range(8,25+5*r)
			var sales=paid+10*rng.randi_range(5,15+3*r)
			var change=rng.randi_range(5,old-1)*_pick(rng,[-1,1])
			var spent=old+paid-change
			var payoff=["Das Bordkonto wächst um %d €. Die nächste Bestellung ist vorgemerkt.",
				"The crew account grows by €%d. Your next order is queued.",[absi(change)]]
			if change<0:
				payoff=["Das Bordkonto sinkt um %d €. Die Crew sieht die Lücke vor dem nächsten Einkauf.",
					"The crew account falls by €%d. The shortfall is visible before the next order.",[absi(change)]]
			return _card("cash_flow",change,en,
				["Der Kontostand täuscht","Follow the money"],
				["Auf dem Hafenkonto gehen heute %d € für eine alte Rechnung ein. Von %d € neuem Umsatz landen nur %d € heute auf dem Konto. Für den Steg gehen heute %d € ab. Keine weiteren Buchungen.",
				 "The port account receives €%d on an old invoice today. Of €%d in new sales, only €%d reaches the account today. A €%d payment for the pier leaves today. No other transactions.",[old,sales,paid,spent]],
				["Heutige Änderung des Kontostands in Euro? Bei Abnahme mit Minuszeichen.","Today's change in the account balance in euros? Use a minus sign for a decrease."],
				["Folge nur heutigen Zahlungen. Eine alte Forderung kann heute Geld bringen.","Follow only today's payments. An older invoice can bring in cash today."],
				["Eingänge sind %d + %d = %d €. Abzüglich %d € ergibt das %d €. Vom neuen Umsatz sind %d − %d = %d € noch offen.",
				 "Receipts are %d + %d = €%d. Subtract €%d to get €%d. Of the new sales, %d − %d = €%d is still outstanding.",[old,paid,old+paid,spent,change,sales,paid,sales-paid]],payoff)
		8:
			var hours=5*rng.randi_range(6,15+4*r)
			var rate=rng.randi_range(3,10+2*r)
			var overhead=hours*rate
			var used=rng.randi_range(3,9+3*r)
			var direct=5*rng.randi_range(7,22+5*r)
			var total=direct+rate*used
			return _card("allocation",total,en,
				["Die Werkstatt der Sternwarte","Inside the dome workshop"],
				["Die Werkstatt verteilt %d € Gemeinkosten gleichmäßig auf insgesamt %d Arbeitsstunden. Davon entfallen %d Stunden auf die Sternwarte. Zusätzlich fallen dort %d € Einzelkosten an.",
				 "The workshop allocates €%d of overhead evenly across %d hours of work. The observatory uses %d of those hours. Its direct costs of €%d are separate from overhead.",[overhead,hours,used,direct]],
				["Welche Gesamtkosten ordnest du der Sternwarte in Euro zu?","What total cost do you assign to the observatory in euros?"],
				["Berechne den Gemeinkostensatz je Stunde und addiere nur den Anteil der Sternwarte zu ihren Einzelkosten.","Find the hourly overhead rate. Add only the observatory's share to its direct costs."],
				["Je Stunde sind es %d ÷ %d = %d €. Die Sternwarte trägt %d × %d = %d € davon. Gesamt sind es %d + %d = %d €.",
				 "Per hour, %d ÷ %d = €%d. The observatory takes %d × %d = €%d of this. The total is %d + %d = €%d.",[overhead,hours,rate,used,rate,used*rate,direct,used*rate,total]],
				["Mit %d € im Werkstattbuch ist der Auftrag für die Kuppel erfasst.",
				 "The workshop logs €%d against the dome project. The next crate rolls out.",[total]])
		9:
			var basic=5*rng.randi_range(4,15+3*r)
			var rate=rng.randi_range(2,7+2*r)
			var gap=rng.randi_range(2,6+r)
			var tie=rng.randi_range(7,18+6*r)
			var premium=basic+gap*tie
			return _card("crossover",tie+1,en,
				["Zwei Angebote am See","Two bids on the lake"],
				["Der Lift braucht Kisten. Vertrag A kostet einmalig %d € plus %d € je Kiste. Vertrag B kostet einmalig %d € plus %d € je Kiste. Du wechselst nur bei einem echten Preisvorteil zu A.",
				 "The lift needs crates. Plan A costs €%d upfront plus €%d per crate. Plan B costs €%d upfront plus €%d per crate. Switch to A only for a strict saving.",[premium,rate,basic,rate+gap]],
				["Ab wie vielen ganzen Kisten ist A erstmals günstiger als B?","What is the first whole number of crates for which A is cheaper than B?"],
				["A startet teurer, spart aber je Kiste. Ermittle erst den Gleichstand und gehe dann einen Schritt weiter.","A starts higher but saves on each crate. Find the tie, then go one crate further."],
				["A startet um %d − %d = %d € höher und spart %d − %d = %d € je Kiste. Bei %d ÷ %d = %d herrscht Gleichstand. Erst bei %d gewinnt A.",
				 "A starts %d − %d = €%d higher but saves %d − %d = €%d per crate. The tie is at %d ÷ %d = %d. A first wins at %d.",[premium,basic,premium-basic,rate+gap,rate,gap,premium-basic,gap,tie,tie+1]],
				["Bei %d Kisten spart A schon %d €. Der Auftrag geht an den Seehafen.",
				 "With %d crates, A already saves €%d. The port gets the order.",[tie+1,gap]])
		10:
			var small=rng.randi_range(1,2+r)
			var large=small+rng.randi_range(1,3)
			var low=rng.randi_range(3,7+r)
			var high=low+rng.randi_range(1,3+r)
			var limit=rng.randi_range(2,5+r)
			var extra=rng.randi_range(3,8+2*r)
			var tea_size=_pick(rng,[small,large])
			var coffee_size=small+large-tea_size
			# The scarce product is not always worth shipping. Whichever
			# has the better return per slot, construct an exact full load.
			var favor_tea=rng.randi_range(0,1)==1
			var tea=tea_size*(high if favor_tea else low)
			var coffee=coffee_size*(low if favor_tea else high)
			var tea_load=limit if favor_tea else 0
			var coffee_load=extra if favor_tea else extra+ceili(float(limit*tea_size)/coffee_size)
			var capacity=tea_load*tea_size+coffee_load*coffee_size
			var answer=tea_load*tea+coffee_load*coffee
			var work=["Tee bringt %d ÷ %d = %d € je Platz, Kaffee %d ÷ %d = %d €. Nach %d Teekisten bleiben %d Plätze für %d Kaffeekisten. Alle Plätze sind belegt. %d × %d + %d × %d = %d €.",
				"Tea gives %d ÷ %d = €%d per slot, coffee %d ÷ %d = €%d. After %d tea crates, %d slots fit %d coffee crates. Every slot earns. %d × %d + %d × %d = €%d.",[tea,tea_size,high,coffee,coffee_size,low,limit,extra*coffee_size,extra,limit,tea,extra,coffee,answer]]
			if not favor_tea:
				work=["Tee bringt %d ÷ %d = %d € je Platz, Kaffee %d ÷ %d = %d €. Kaffee bringt mehr und füllt allein alle Plätze. %d ÷ %d = %d Kisten bringen %d × %d = %d €.",
					"Tea gives %d ÷ %d = €%d per slot, coffee %d ÷ %d = €%d. Coffee earns more and fills every slot by itself. %d ÷ %d = %d crates yield %d × %d = €%d.",[tea,tea_size,low,coffee,coffee_size,high,capacity,coffee_size,coffee_load,coffee_load,coffee,answer]]
			return _card("scarcity",answer,en,
				["Die letzte Gondel","The last gondola"],
				["Die Gondel hat %d Frachtplätze. Eine Teekiste belegt %d Plätze und bringt %d € Deckungsbeitrag. Genau %d Teekisten sind da. Kaffee ist unbegrenzt, je Kiste %d Plätze und %d € Deckungsbeitrag. Nur ganze Kisten.",
				 "The gondola has %d slots. A tea crate takes %d slots and contributes €%d. Only %d tea crates are available. Coffee is unlimited, taking %d slots and contributing €%d per crate. Whole crates only.",[capacity,tea_size,tea,limit,coffee_size,coffee]],
				["Wie hoch ist der maximal erreichbare Deckungsbeitrag in Euro?","What is the largest possible total contribution margin in euros?"],
				["Vergleiche den Beitrag pro Frachtplatz. Wie viele Plätze kann die bessere Sorte füllen?","Compare contribution per slot. How many slots can the better product fill?"],work,
				["Mit %d € Deckungsbeitrag und ohne leere Plätze fährt die Gondel los.",
				 "The gondola rolls out with €%d in contribution margin and no empty slots.",[answer]])
		11:
			var den=_pick(rng,[4,5,10,20])
			var discount=int(100/den)
			var a=rng.randi_range(12,26+7*r)
			var b=rng.randi_range(3,9+3*r)
			var now_a=den*a
			var now_b=den*den*b
			var later_a=(den+1)*a
			var later_b=(den+1)*(den+1)*b
			var result=rng.randi_range(5,now_a-1)*_pick(rng,[-1,1])
			var investment=now_a+now_b-result
			var factor=_decimal(100+discount,en)
			var payoff=["Der Entwurf liegt %d € im Plus. Die Sternwarte erhält den Projektplan.",
				"The plan is €%d above break-even in present value. The observatory gets the brief.",[absi(result)]]
			if result<0:
				payoff=["Zum Ausgleich fehlen heute %d €. Die Sternwarte bekommt den korrigierten Entwurf.",
					"The plan falls €%d short in today's money. The observatory gets a revised brief.",[absi(result)]]
			return _card("present_value",result,en,
				["Das zweite Leben der Kuppel","A second life for the dome"],
				["Eine Show in der Besuchergalerie kostet heute %d €. Netto kommen am Ende des ersten Jahres %d € und am Ende des zweiten Jahres %d € zurück. Keine weiteren Zahlungen. Der Modellzins beträgt %d %% pro Jahr mit Zinseszins.",
				 "A show in the viewing gallery costs €%d today. Net inflows are €%d at the end of year one and €%d at the end of year two. No other payments. Use the game's annual discount rate of %d%% with compounding.",[investment,later_a,later_b,discount]],
				["Kapitalwert heute in Euro nach Abzug der Investition? Minus bei negativem Wert.","Net present value in euros after the initial cost? Use a minus sign if negative."],
				["Zinse den ersten Rückfluss einmal ab, den zweiten zweimal. Ziehe dann die heutige Ausgabe ab.","Discount the first inflow once and the second twice. Then subtract today's initial outlay."],
				["Heutige Werte sind %d ÷ %s = %d € und %d ÷ %s² = %d €. Der Kapitalwert ist %d + %d − %d = %d €.",
				 "Today's values are %d ÷ %s = €%d and %d ÷ %s² = €%d. Net present value is %d + %d − %d = €%d.",[later_a,factor,now_a,later_b,factor,now_b,now_a,now_b,investment,result]],payoff)
	return {}
