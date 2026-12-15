extends RefCounted

## Independent return calls. Match complete IDs so a missing or obsolete
## skill can never silently turn into a different exercise.
static func make(id:String,rank:int,en:bool,seed_number:int)->Dictionary:
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_number^id.hash()
	var r=clampi(rank,0,4)
	var math=_math(id,r,en,rng)
	if not math.is_empty():return math
	return _business(id,r,en,rng)

# Money and fractional values are kept in hundredths. The answer uses a
# decimal point for storage, the radio uses the listener's convention.
static func _decimal(value:int,en:bool)->String:
	var n=absi(value)
	var s=("-" if value<0 else "")+str(int(n/100))
	if n%100:s+=("." if en else ",")+("%02d"%(n%100)).trim_suffix("0")
	return s

static func _line(en:bool,line:Array)->String:
	var text=line[int(en)]
	return text%line[2] if line.size()==3 else text

static func _card(id:String,en:bool,key,title:Array,prompt:Array,ask:Array,why:Array)->Dictionary:
	return {"id":id,"kind":"number","title":_line(en,title),"prompt":_line(en,prompt),
		"ask":_line(en,ask),"answers":[str(key)],"why":_line(en,why)}

static func _math(id:String,r:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	match id:
		"aur_ma_pier":
			var crates=rng.randi_range(3,6+r)
			var each=rng.randi_range(5,12+4*r)
			var loose=rng.randi_range(4,11+3*r)
			var failed=rng.randi_range(2,8+r)
			var lit=crates*each+loose-failed
			return _card(id,en,each,
				["Der nasse Lieferschein","A soaked manifest"],
				["Am Steg leuchten %d Lampen, %d weitere sind defekt. Mehr gab es nicht. Alle kamen aus %d gleich bestückten Kisten und einer Tasche mit %d losen Lampen. Die Stückzahl pro Kiste ist auf dem Beleg verwischt.",
				 "On the pier %d lamps glow and %d more are faulty. That is the whole delivery. It came in %d equally packed crates plus a bag of %d loose lamps. The count per crate has washed off the label.",[lit,failed,crates,loose]],
				["Wie viele Lampen waren ursprünglich in jeder Kiste?","How many lamps were originally in each crate?"],
				["Auch die defekten Lampen wurden geliefert. Insgesamt waren es %d + %d = %d. Ohne die Tasche bleiben %d − %d = %d. Je Kiste sind das %d ÷ %d = %d Lampen.",
				 "The faulty lamps were delivered too. Total delivery was %d + %d = %d. Excluding the bag leaves %d − %d = %d. Each crate held %d ÷ %d = %d lamps.",[lit,failed,lit+failed,lit+failed,loose,crates*each,crates*each,crates,each]])
		"aur_ma_blankets":
			var pods=rng.randi_range(3,7+r)
			var full=rng.randi_range(4,10+3*r)
			var spill=rng.randi_range(1,pods-1)
			var reserved=rng.randi_range(2,5+r)
			var here=rng.randi_range(6,23+5*r)
			var need=pods*full+spill
			return _card(id,en,full+1+reserved,
				["Funkgeräte an Bord","Radios on board"],
				["Die Hütte braucht insgesamt %d Decken, %d sind schon da. Es gibt %d gleich große Kapseln für je einen Flug. Die Funkgeräte belegen in jeder Kapsel den Platz von %d Decken. Teilbeladung ist erlaubt.",
				 "The lodge needs %d blankets in total, with %d already there. You have %d identical pods for one trip each. Radios take up the space of %d blankets in each pod. Pods may be partly empty.",[need+here,here,pods,reserved]],
				["Wie viele Deckenplätze muss jede leere Kapsel vor dem Einladen der Funkgeräte mindestens haben?","What is the minimum capacity of each empty pod in blanket slots, before loading radios?"],
				["Es fehlen %d − %d = %d Decken. Bei %d je Kapsel bleiben %d − %d × %d = %d übrig. Daher brauchst du %d Deckenplätze plus %d für Funkgeräte, also %d Plätze je Kapsel.",
				 "The gap is %d − %d = %d blankets. At %d per pod, %d − %d × %d = %d are left over. Allow %d blanket slots plus %d for radios, giving %d slots per pod.",[need+here,here,need,full,need,pods,full,spill,full+1,reserved,full+1+reserved]])
		"aur_ma_lanterns":
			var a=rng.randi_range(2,5+r)
			var b=a+rng.randi_range(1,4+r)
			var share=rng.randi_range(5,14+3*r)
			var clinic=share*a
			var lodge=share*b
			var here=rng.randi_range(3,lodge-2)
			return _card(id,en,lodge-here,
				["Nur noch ein Zwischenstopp","One stop left"],
				["Die Klinik behält alle %d Laternen. Bei der Hütte stehen schon %d. Nach dem Flug sollen auf je %d Laternen der Klinik genau %d bei der Hütte kommen. Du lieferst nur zur Hütte.",
				 "The clinic keeps all %d lanterns. The lodge already has %d. After your flight, every %d lanterns at the clinic should correspond to exactly %d at the lodge. Only the lodge gets a delivery.",[clinic,here,a,b]],
				["Wie viele zusätzliche Laternen braucht die Hütte?","How many additional lanterns does the lodge need?"],
				["Der feste Klinikbestand entspricht %d Teilen. Ein Teil hat %d ÷ %d = %d Laternen. Die Hütte braucht %d × %d = %d insgesamt. Zusätzlich fehlen %d − %d = %d.",
				 "The clinic's fixed stock represents %d shares. One share is %d ÷ %d = %d lanterns. The lodge needs %d × %d = %d in total. Add %d − %d = %d more.",[a,clinic,a,share,b,share,lodge,lodge,here,lodge-here]])
		"aur_ma_queue":
			var span=rng.randi_range(3,7+r)
			var decline=rng.randi_range(5,9+2*r)
			var extra=decline+rng.randi_range(1,decline-2)*(1 if rng.randi_range(0,1) else -1)
			var duration=rng.randi_range(3,7+r)
			var now=rng.randi_range(12,23+2*r)+duration*maxi(0,decline-extra)
			var initial=now+span*decline
			var net=extra-decline
			return _card(id,en,duration*net,
				["Die Skibusse sind zurück","The ski buses are back"],
				["Die Warteschlange am Lift schrumpft in %d Minuten gleichmäßig von %d auf %d Personen. Jetzt stellen sich pro Minute zusätzlich %d Personen aus den Skibussen an. Alle bisherigen Raten bleiben gleich.",
				 "The lift queue shrinks steadily over %d minutes from %d to %d people. Now %d extra people from the ski buses join the queue every minute. All previous arrival and departure rates continue.",[span,initial,now,extra]],
				["Um wie viele Personen ändert sich die Schlange in den nächsten %d Minuten? Bei Abnahme mit Minus.",
				 "By how many people does the queue change over the next %d minutes? Use a minus sign for a decrease.",[duration]],
				["Bisher sind es (%d − %d) ÷ %d = −%d Personen/min. Mit den Bussen wird die Rate −%d + %d = %d. Die Änderung in %d min ist %d × (%d) = %d Personen.",
				 "The old rate was (%d − %d) ÷ %d = −%d people/min. The buses change it to −%d + %d = %d. The change over %d min is %d × (%d) = %d people.",[now,initial,span,decline,decline,extra,net,duration,duration,net,duration*net]])
		"aur_ma_chart":
			var triangle=[[3,4,5],[5,12,13],[8,15,17],[7,24,25]][rng.randi_range(0,3)]
			var scale=rng.randi_range(1,3+r)
			var side=10*rng.randi_range(2,6+r)
			var east=triangle[0]*scale
			var north=triangle[1]*scale
			var diag=triangle[2]*scale
			return _card(id,en,north*side,
				["Die fehlende Koordinate","One coordinate missing"],
				["Auf der ebenen Seekarte liegt das Funkfeuer nordöstlich des Hafens. Die direkte Entfernung beträgt %d m. Nach Osten sind es %d Kästchen. Eine Kästchenseite entspricht %d m. Die Nordangabe fehlt.",
				 "On the flat lake map the beacon is northeast of the port, %d m away in a straight line. The eastward offset is %d grid squares. A square has sides of %d m. The north coordinate is missing.",[diag*side,east,side]],
				["Wie viele Meter nördlich des Hafens liegt das Funkfeuer?","How many metres north of the port is the beacon?"],
				["Die Diagonale misst %d ÷ %d = %d Kästchen. Nach Pythagoras bleiben nach Norden √(%d² − %d²) = %d Kästchen. Auf der Karte sind das %d × %d = %d m.",
				 "The diagonal spans %d ÷ %d = %d squares. Pythagoras gives √(%d² − %d²) = %d squares north. Convert back to metres with %d × %d = %d m.",[diag*side,side,diag,diag,east,north,north,side,north*side]])
		"aur_ma_backlog":
			var setup=rng.randi_range(2,5+r)
			var active=rng.randi_range(4,9+2*r)
			var one=rng.randi_range(5,12+2*r)
			var incoming=rng.randi_range(2,one-1)
			var low=rng.randi_range(3,8+3*r)
			var spill=rng.randi_range(1,active-1)
			var first=(one-incoming)*active
			var second=low*active+spill
			return _card(id,en,low+1,
				["Der Ersatzkanal","Backup channel"],
				["Die Klinik hat %d Nachrichten in der Warteschlange. In %d min soll sie leer sein. Beim Start bleibt sie %d min unverändert. Danach sendet A %d pro Minute, %d neue kommen pro Minute an. Kanal B startet mit A.",
				 "The clinic has %d messages queued. The queue must clear within %d min. It stays unchanged for %d min at startup. Then A sends %d per minute and %d new messages arrive per minute. B starts with A.",[first+second,active+setup,setup,one,incoming]],
				["Welche kleinste ganze Senderate in Nachrichten pro Minute muss Kanal B schaffen?","What minimum whole number of messages per minute must channel B be able to send?"],
				["Aktiv bleiben %d − %d = %d min. A baut netto (%d − %d) × %d = %d ab. Für B bleiben %d − %d = %d. Bei %d pro Minute fehlen noch %d. Also braucht B mindestens %d pro Minute.",
				 "Active time is %d − %d = %d min. A clears a net (%d − %d) × %d = %d. B must send %d − %d = %d. At %d per minute, %d remain, so B needs at least %d per minute.",[active+setup,setup,active,one,incoming,active,first,first+second,first,second,low,spill,low+1]])
		"aur_ma_cascade":
			var den=[2,4,5][rng.randi_range(0,2)]
			var total=20*den*rng.randi_range(2,7+2*r)
			var dock=int(100/den)
			var left=total-int(total/den)
			var percent=5*rng.randi_range(3,14)
			var lift=int(left*percent/100)
			var final=left-lift
			return _card(id,en,percent,
				["Die zweite Entladung","The second drop"],
				["An Bord waren %d Lichtmodule. Der Hafen behielt %d %% der Startladung. Der Lift nahm einen Teil des Restes. Alle übrigen %d Module erreichten die Sternwarte. Auf dem Lieferschein fehlt der Anteil des Lifts.",
				 "The flight left with %d light modules. The port kept %d%% of the starting load. The lift took part of the remainder. All %d remaining modules reached the observatory. The lift share is missing from the log.",[total,dock,final]],
				["Wie viel Prozent der direkt vor dem Lift noch vorhandenen Ladung bekam der Lift?","What percentage of the load still aboard just before the lift went to the lift?"],
				["Vor dem Lift bleiben %d × %d %% = %d Module. Der Lift erhält %d − %d = %d. Seine Bezugsgröße ist der Rest am Hafen. Daher %d ÷ %d × 100 = %d %%.",
				 "Before the lift, %d × %d%% = %d modules remain. The lift gets %d − %d = %d. Divide by the load after the port drop. That gives %d ÷ %d × 100 = %d%%.",[total,100-dock,left,left,final,lift,lift,left,percent]])
		"aur_ma_turnaround":
			var flights=rng.randi_range(4,9+3*r)
			var mean=rng.randi_range(9,17+2*r)
			var cap=mean+rng.randi_range(1,3)
			var outbound=cap+rng.randi_range(1,6+r)
			var allowed=(2*cap+1)*(flights+2)*50
			var last=allowed-100*(flights*mean+outbound)
			var target=_decimal(cap*100+50,en)
			var budget=_decimal(allowed,en)
			return _card(id,en,_decimal(last,true),
				["Zeit für den Rückflug","Time for the return leg"],
				["Die ersten %d Flüge dauerten im Schnitt %d min. Es folgen nur noch Hin- und Rückflug zur Hütte. Der Hinflug dauert %d min. Über alle Flüge darf der Durchschnitt höchstens %s min betragen.",
				 "The first %d flights averaged %d min. Only the flight to the lodge and the return flight remain. The outbound leg takes %d min. The average for all flights must stay at or below %s min.",[flights,mean,outbound,target]],
				["Wie viele Minuten darf der Rückflug höchstens dauern? Gib den genauen Wert ein.","What is the longest allowed return flight in minutes? Give the exact value."],
				["Für %d Flüge gibt es höchstens %d × %s = %s min. Verplant sind %d × %d + %d = %d min. Für den Rückflug bleiben %s − %d = %s min.",
				 "For %d flights the limit is %d × %s = %s min. Already used are %d × %d + %d = %d min. The return flight gets at most %s − %d = %s min.",[flights+2,flights+2,target,budget,flights,mean,outbound,flights*mean+outbound,budget,flights*mean+outbound,_decimal(last,en)]])
		"aur_ma_echo":
			var period=rng.randi_range(2,6+r)
			var pulses=rng.randi_range(3,5+r)
			var start=rng.randi_range(4,18+5*r)
			var factor=1<<(pulses-1)
			var end=start*factor
			return _card(id,en,start,
				["Ein Impuls fehlt","One pulse missing"],
				["Auf der Gipfelkarte verdoppelt sich die Punktzahl jeweils nach %d min. Genau ein Impuls fiel aus. Sonst änderte sich nichts. Nach %d min, einschließlich des letzten Termins, leuchten %d Punkte.",
				 "The summit map doubles its dot count after every %d min. Exactly one pulse failed. Nothing else changed the count. At %d min, including that scheduled pulse, %d dots glow.",[period,period*pulses,end]],
				["Wie viele Punkte leuchteten zu Beginn?","How many dots were lit at the start?"],
				["%d ÷ %d = %d Impulse waren geplant, %d wirkten. Der Wachstumsfaktor ist 2^%d = %d. Rückwärts ergibt das %d ÷ %d = %d Punkte.",
				 "%d ÷ %d = %d pulses were scheduled and %d worked. The growth factor is 2^%d = %d. Reverse it with %d ÷ %d = %d dots.",[period*pulses,period,pulses,pulses-1,pulses-1,factor,end,factor,start]])
		"aur_ma_uplink":
			var a=5*rng.randi_range(9,18)
			var b=rng.randi_range(46,94) if r>=2 else 5*rng.randi_range(8,19)
			var only_a=a*(100-b)
			var only_b=b*(100-a)
			return _card(id,en,_decimal(only_a+only_b,true),
				["Die zweite Kopie fehlt","A missing copy"],
				["Die Wetterstation sendet jede Meldung auf zwei unabhängigen Kanälen. A liefert mit %d %%, B mit %d %% Wahrscheinlichkeit. Die Kontrolllampe blinkt genau dann, wenn eine einzige Kopie ankommt.",
				 "The weather station sends each report over two independent channels. A delivers with probability %d%% and B with %d%%. The control light flashes if and only if a single copy arrives.",[a,b]],
				["Mit welcher Wahrscheinlichkeit blinkt die Lampe? In Prozent, ohne Runden.","What is the probability that the light flashes? Give the exact percentage."],
				["Nur A liefert mit %d %% × %d %% = %s %%. Nur B liefert mit %d %% × %d %% = %s %%. Beide Fälle schließen einander aus. Ihre Summe ist %s %%.",
				 "A alone delivers with %d%% × %d%% = %s%%. B alone delivers with %d%% × %d%% = %s%%. The cases cannot overlap. Add them to get %s%%.",[a,100-b,_decimal(only_a,en),b,100-a,_decimal(only_b,en),_decimal(only_a+only_b,en)]])
		"aur_ma_crest":
			var peak=rng.randi_range(4,9+2*r)
			var gap=rng.randi_range(2,peak-1)
			var base=rng.randi_range(5,16+3*r)
			var high=base+peak*peak
			var target=high-gap*gap
			return _card(id,en,peak+gap,
				["Das zweite Hafenfoto","The second harbour photo"],
				["Die Hafenbeleuchtung zeigt nach t Sekunden L(t) = −t² + %dt + %d leuchtende Felder. Die Kamera fotografiert jedes Mal, wenn genau %d Felder leuchten. Die Show läuft von Sekunde 0 bis %d.",
				 "After t seconds the harbour display has L(t) = −t² + %dt + %d glowing tiles. The camera takes a photo each time exactly %d tiles glow. The show runs from second 0 through %d.",[2*peak,base,target,2*peak]],
				["Wie viele Sekunden nach dem Start entsteht das zweite Foto?","How many seconds after the start is the second photo taken?"],
				["Quadratisch ergänzt ist L(t) = %d − (t − %d)². Gesucht ist (t − %d)² = %d − %d = %d. Der Abstand zur Spitze ist %d s. Die Fotos entstehen bei %d s und %d s. Das zweite zählt.",
				 "Complete the square to get L(t) = %d − (t − %d)². Solve (t − %d)² = %d − %d = %d. Both photos are %d s from the peak, at %d s and %d s. Choose the later time.",[high,peak,peak,high,target,gap*gap,gap,peak-gap,peak+gap]])
		"aur_ma_archive":
			var first=rng.randi_range(8,16+2*r)
			var average=first+rng.randi_range(3,10+3*r)
			var last=2*average-first
			var duplicates=rng.randi_range(2,first-1)
			var duration=rng.randi_range(4,10+2*r)
			var useful=(average-duplicates)*duration
			return _card(id,en,last,
				["Die letzte Übertragungsrate","Missing data rate"],
				["Der Sternwarte fehlen %d Datenblöcke. Nach genau %d min ist die Lücke geschlossen. Die Empfangsrate steigt linear von %d Blöcken/min auf einen unbekannten Wert. Konstant %d Blöcke/min sind unbrauchbare Duplikate.",
				 "The observatory lacks %d data blocks. The gap closes in exactly %d min. The incoming rate rises linearly from %d blocks/min to an unknown final rate. A constant %d blocks/min are unusable duplicates.",[useful,duration,first,duplicates]],
				["Wie hoch ist die gesamte Empfangsrate am Ende in Blöcken pro Minute, einschließlich Duplikaten?","What is the final incoming rate in blocks per minute, including duplicates?"],
				["Nutzbar sind im Mittel %d ÷ %d = %d pro Minute, insgesamt %d + %d = %d. Bei linearem Anstieg ist der Mittelwert die halbe Summe der Endraten. Die letzte Rate ist 2 × %d − %d = %d Blöcke/min.",
				 "Useful blocks average %d ÷ %d = %d per minute. Gross average is %d + %d = %d. For a linear rise, the mean is half the sum of endpoint rates. The final rate is 2 × %d − %d = %d blocks/min.",[useful,duration,average-duplicates,average-duplicates,duplicates,average,average,first,last]])
	return {}

static func _business(id:String,r:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	match id:
		"aur_bw_float":
			var opening=5*rng.randi_range(7,20+3*r)
			var card=rng.randi_range(2,10+4*r)
			var cash=rng.randi_range(4,13+4*r)
			var price=rng.randi_range(3,8+2*r)
			var spent=rng.randi_range(6,opening-4)
			var end=opening+cash*price-spent
			return _card(id,en,card,
				["Das verlorene Kartenprotokoll","The missing card log"],
				["Die Hafenkassa startet mit %d €. Von %d Tickets zu je %d € wurden einige bar, die übrigen per Karte bezahlt. Die Crew entnimmt %d € bar. Am Ende liegen %d € in der Kassa. Sonst floss kein Bargeld. Die Kartenliste fehlt.",
				 "The port till starts with €%d. Of %d tickets at €%d each, some were paid in cash and the rest by card. The crew removes €%d in cash. The till closes at €%d. No other cash moved. The card log is missing.",[opening,card+cash,price,spent,end]],
				["Wie viele Tickets wurden per Karte bezahlt?","How many tickets were paid for by card?"],
				["Die Bareinnahmen sind Endstand plus Entnahme minus Anfangsbestand. %d + %d − %d = %d €. Das sind %d ÷ %d = %d Bartickets. Per Karte wurden %d − %d = %d bezahlt.",
				 "Cash receipts equal closing cash plus the withdrawal less the float. %d + %d − %d = €%d. That covers %d ÷ %d = %d cash tickets. Card payments cover %d − %d = %d tickets.",[end,spent,opening,cash*price,cash*price,price,cash,cash+card,cash,card]])
		"aur_bw_returns":
			var price=25*rng.randi_range(13,28+5*r)
			var kept=rng.randi_range(6,17+4*r)
			var broken=rng.randi_range(2,7+2*r)
			var fee=rng.randi_range(4,12+3*r)
			var paid=kept*price+fee*100
			return _card(id,en,broken,
				["Die Gutschrift prüfen","Check the credit note"],
				["Die Hütte bestellte %d Becher zu je %s €. Die Fracht blieb bei %d €. Nach voller Gutschrift für alle beschädigten Becher beträgt die Rechnung samt Fracht %s €. Sonst gab es keine Posten.",
				 "The lodge ordered %d mugs at €%s each. Freight stayed at €%d. After full credit for every damaged mug, the bill including freight is €%s. There are no other items.",[kept+broken,_decimal(price,en),fee,_decimal(paid,en)]],
				["Für wie viele Becher gab es eine Gutschrift?","How many mugs were credited?"],
				["Ziehe die Fracht ab. %s − %d = %s € entfallen auf die Ware. Bezahlt wurden %s ÷ %s = %d Becher. Gutgeschrieben wurden %d − %d = %d Becher.",
				 "Remove freight. %s − %d = €%s paid for goods. That covers %s ÷ %s = %d mugs. The credit covers %d − %d = %d mugs.",[_decimal(paid,en),fee,_decimal(kept*price,en),_decimal(kept*price,en),_decimal(price,en),kept,kept+broken,kept,broken]])
		"aur_bw_stocktake":
			var expected=rng.randi_range(20,54+9*r)
			var issued=rng.randi_range(5,14+2*r)
			var diff=rng.randi_range(2,9+r)*(1 if rng.randi_range(0,1) else -1)
			var counted=expected+diff
			var cost=rng.randi_range(3,9+3*r)
			return _card(id,en,cost*diff,
				["Der fehlende Lagerbeleg","The missing stock slip"],
				["Im Buch stehen %d Stirnbänder. Eine Ausgabe von %d Stück wurde noch nicht abgezogen. Nach dieser Ausgabe zählt die Liftcrew %d Stück. Der Einstandspreis ist %d € pro Stück. Korrigiere zuerst das Buch.",
				 "The ledger lists %d headbands. An issue of %d units has yet to be deducted. After that issue the lift crew counts %d units. Each cost €%d. Correct the ledger first.",[expected+issued,issued,counted,cost]],
				["Wert der Differenz in Euro, gezählt minus korrigiert? Fehlbestand mit Minuszeichen.","Value of the difference in euros, counted minus corrected? Use a minus sign for a shortage."],
				["Korrigierter Buchbestand ist %d − %d = %d. Die Zählung weicht um %d − %d = %d Stück ab. Bewertet ergibt das (%d) × %d = %d €.",
				 "Corrected book stock is %d − %d = %d. The count differs by %d − %d = %d units. Its value is (%d) × %d = %d euros.",[expected+issued,issued,expected,counted,expected,diff,diff,cost,cost*diff]])
		"aur_bw_reorder":
			var daily=rng.randi_range(4,11+3*r)
			var reserve=rng.randi_range(5,19+3*r)
			var days=rng.randi_range(3,7+r)
			var delay=rng.randi_range(2,8+2*r)
			var spare=rng.randi_range(2,daily-1)
			var start=reserve+daily*(days+delay)+spare
			return _card(id,en,delay,
				["Die Fähre verspätet sich","The ferry is late"],
				["Die Klinikrezeption hat %d Papierrollen. Pro vollem Tag braucht sie %d Rollen. Mindestens %d müssen vor dem Entladen übrig sein. Die Lieferung war nach %d vollen Tagen geplant und kommt später. Sonst kommt nichts an.",
				 "The clinic desk has %d paper rolls and uses %d per full day. At least %d must remain before unloading. Delivery was due after %d full days but is delayed. No other stock arrives.",[start,daily,reserve,days]],
				["Wie viele volle Tage Verspätung sind über die geplante Lieferzeit hinaus höchstens möglich?","How many full days of delay beyond the planned delivery time can the desk cover at most?"],
				["Ohne Reserve sind %d − %d = %d Rollen verfügbar. Bei %d pro Tag reichen sie für %d volle Tage, %d Rollen bleiben zusätzlich. Davon sind %d Tage geplant. Möglich sind %d − %d = %d Tage Verspätung.",
				 "Excluding the buffer leaves %d − %d = %d rolls. At %d per day that covers %d full days, with %d extra rolls. Delivery already takes %d days. The delay can be %d − %d = %d days.",[start,reserve,start-reserve,daily,days+delay,spare,days,days+delay,days,delay]])
		"aur_bw_discount":
			var price=20*rng.randi_range(9,24+11*r)
			var trade=5*rng.randi_range(1,6)
			var cash=rng.randi_range(2,4+r)
			var fee=rng.randi_range(8,27+3*r)
			var reduced=int(price*(100-trade)/100)
			var goods=reduced*(100-cash)
			var paid=goods+100*fee
			return _card(id,en,price,
				["Den Listenpreis rekonstruieren","Restore the list price"],
				["Für die Lichtshow zahlte der Hafen %s € inklusive %d € Fracht. Auf die Ware gab es zuerst %d %% Rabatt, danach %d %% Skonto auf den reduzierten Betrag. Die Fracht blieb unverändert. Sonst keine Posten.",
				 "The port paid €%s for light show supplies including €%d freight. Goods got %d%% off, then a %d%% cash discount on the reduced amount. Freight stayed unchanged. No other items.",[_decimal(paid,en),fee,trade,cash]],
				["Wie hoch war der ursprüngliche Listenpreis der Ware ohne Fracht in Euro?","What was the original list price of the goods alone, in euros?"],
				["Ohne Fracht sind es %s − %d = %s €. Zuerst das Skonto zurückrechnen. %s × 100 ÷ %d = %d €. Dann den Rabatt aufheben. %d × 100 ÷ %d = %d €.",
				 "Remove freight to get %s − %d = €%s. Undo the cash discount first. %s × 100 ÷ %d = €%d. Undo the first discount last. %d × 100 ÷ %d = €%d.",[_decimal(paid,en),fee,_decimal(goods,en),_decimal(goods,en),100-cash,reduced,reduced,100-trade,price]])
		"aur_bw_margin":
			var count=4*rng.randi_range(4,9+2*r)
			var price=rng.randi_range(11,17+2*r)
			var wrap=rng.randi_range(1,3)
			var food=25*rng.randi_range(11,23)
			var rent=rng.randi_range(12,28)
			var total=count*(price-wrap)-int(count*food/100)
			var per=(price-wrap)*100-food
			return _card(id,en,_decimal(food,true),
				["Ein Angebot für die Küche","A quote for the kitchen"],
				["Die Hütte verkauft genau %d Jausenpakete zu je %d €. Verpackung kostet %d € pro Paket, Standmiete einmalig %d €. Nach allen Kosten sollen mindestens %d € Gewinn bleiben. Nur die Zutatenkosten fehlen.",
				 "The lodge sells exactly %d meal packs for €%d each. Packaging costs €%d per pack and rent is €%d in total. The crew wants at least €%d profit after all costs. Ingredients are the only missing cost.",[count,price,wrap,rent,total-rent]],
				["Was dürfen die Zutaten je Paket bei gleichen Stückkosten höchstens kosten? Genauer Betrag in Euro.","What is the highest uniform ingredient cost per pack? Give the exact amount in euros."],
				["Der Deckungsbeitrag muss Miete und Gewinn decken. %d + %d = %d €, also %d ÷ %d = %s € pro Paket. Für Zutaten bleiben höchstens %d − %d − %s = %s € je Paket.",
				 "Contribution must cover rent and profit. %d + %d = €%d, or %d ÷ %d = €%s per pack. Ingredients can cost at most %d − %d − %s = €%s per pack.",[rent,total-rent,total,total,count,_decimal(per,en),price,wrap,_decimal(per,en),_decimal(food,en)]])
		"aur_bw_break_even":
			# A prime ticket count other than 2 or 5 plus a non-zero
			# remainder ensures a genuine cent-ceiling decision.
			var seats=[11,13,17,19,23,29][rng.randi_range(0,5)]
			var grant=rng.randi_range(10,38+5*r)
			var cost=rng.randi_range(2,5+r)
			var fixed=grant+seats*rng.randi_range(4,10+3*r)+rng.randi_range(1,seats-1)
			var target=fixed-grant+seats*cost
			var cents=int((100*target+seats-1)/seats)
			var short_by=target*100-seats*(cents-1)
			return _card(id,en,_decimal(cents,true),
				["Der letzte Fährtarif","Set the ferry fare"],
				["Die Nachtfähre kostet fix %d €. Die Gemeinde gibt einmalig %d € dazu. Genau %d Gäste zahlen denselben Preis. Pro Gast entstehen zusätzlich %d € Kosten. Keine weiteren Posten.",
				 "The night ferry costs €%d to run before passengers. The village contributes €%d once. Exactly %d guests pay the same fare. Each guest adds €%d in costs. No other items.",[fixed,grant,seats,cost]],
				["Niedrigster Kartenpreis ohne Verlust in Euro? Falls nötig auf den nächsten vollen Cent aufrunden.","Lowest fare in euros that avoids a loss? Round up to the next whole cent if needed."],
				["Zu decken sind %d − %d + %d × %d = %d €. Teile %d durch %d und runde auf den nächsten Cent auf. Das sind %s € je Gast. Bei einem Cent weniger fehlen insgesamt %s €.",
				 "Fares must cover %d − %d + %d × %d = €%d. Divide %d by %d and round up to the next cent. That gives €%s each. One cent less per guest leaves a shortfall of €%s.",[fixed,grant,seats,cost,target,target,seats,_decimal(cents,en),_decimal(short_by,en)]])
		"aur_bw_cash_flow":
			var old=5*rng.randi_range(5,16+4*r)
			var paid=5*rng.randi_range(9,24+6*r)
			var wages=5*rng.randi_range(5,14+2*r)
			var materials=paid+5*rng.randi_range(5,15+2*r)
			# Even a loss must leave part of today's sales unpaid.
			var bound=mini(44+5*r,wages+materials-paid-2)
			var profit=rng.randi_range(8,bound)*(1 if rng.randi_range(0,1) else -1)
			var revenue=wages+materials+profit
			return _card(id,en,profit,
				["Ein guter Tag am Hafen?","A good day at the port?"],
				["Heute gehen %d € aus einer alten Rechnung ein. Vom heutigen Umsatz von %d € sind erst %d € bezahlt. Heute fallen %d € Löhne an und Material für %d € wird verbraucht. Keine weiteren Posten.",
				 "An old invoice brings in €%d today. Of today's €%d sales, only €%d is paid so far. Today's wages are €%d and materials used today cost €%d. No other items.",[old,revenue,paid,wages,materials]],
				["Wie hoch ist der heutige Gewinn in Euro? Gib einen Verlust mit Minuszeichen ein.","What is today's profit in euros? Use a minus sign for a loss."],
				["Die alte Zahlung gehört zu einem früheren Umsatz. Vom heutigen Umsatz zählen alle %d €, auch der offene Teil von %d − %d = %d €. Das Ergebnis ist %d − %d − %d = %d €.",
				 "The old payment relates to earlier sales. Count all €%d of today's sales, including the unpaid %d − %d = €%d. The result is %d − %d − %d = %d euros.",[revenue,revenue,paid,revenue-paid,revenue,wages,materials,profit]])
		"aur_bw_allocation":
			var scale=rng.randi_range(4,9+r)
			var blocks=rng.randi_range(4,8+r)
			var extra=rng.randi_range(1,3+r)
			var mult=rng.randi_range(1,4+r)
			var before=scale*blocks
			var after=scale*(blocks+extra)
			var overhead=before*(blocks+extra)*mult
			var hours=rng.randi_range(3,before-2)
			var old_rate=(blocks+extra)*mult
			var new_rate=blocks*mult
			return _card(id,en,hours*(old_rate-new_rate),
				["Ein zweiter Werkstattauftrag","Another workshop order"],
				["Die Werkstatt verteilt fixe %d € Gemeinkosten gleichmäßig auf zunächst %d Stunden. Davon gehören %d Stunden zur Sternwarte. Ein anderer Auftrag bringt %d Stunden zusätzlich. Kosten und Sternwartenstunden bleiben gleich.",
				 "The workshop allocates fixed overhead of €%d evenly over an initial %d hours, including %d hours for the observatory. A different job adds %d hours. Total overhead and observatory hours stay unchanged.",[overhead,before,hours,after-before]],
				["Um wie viele Euro sinkt der Gemeinkostenanteil der Sternwarte? Gib die positive Differenz an.","By how many euros does the observatory's overhead share drop? Give the positive difference."],
				["Zuvor kostete die Stunde %d ÷ %d = %d €. Jetzt gibt es %d + %d = %d Stunden. Der neue Satz ist %d ÷ %d = %d €. Der zugeteilte Anteil sinkt um %d × (%d − %d) = %d €.",
				 "Before, %d ÷ %d = €%d per hour. Hours rise to %d + %d = %d. The new rate is %d ÷ %d = €%d. The allocated share drops by %d × (%d − %d) = €%d.",[overhead,before,old_rate,before,after-before,after,overhead,after,new_rate,hours,old_rate,new_rate,hours*(old_rate-new_rate)]])
		"aur_bw_crossover":
			var fee_b=5*rng.randi_range(4,13+2*r)
			var rate_a=rng.randi_range(2,7+r)
			var rate_b=rate_a+rng.randi_range(2,6+r)
			var tie=rng.randi_range(6,14+2*r)
			var crates=tie+rng.randi_range(3,10+2*r)
			var fee_a=fee_b+tie*(rate_b-rate_a)
			var a=fee_a+rate_a*crates
			var b=fee_b+rate_b*crates
			return _card(id,en,b-a-1,
				["Ein Zuschlag in letzter Minute","A last-minute surcharge"],
				["Der Lift bestellt genau %d Kisten. A verlangt %d € fix und %d € je Kiste, B verlangt %d € fix und %d € je Kiste. Nur A kündigt noch einen einmaligen Zuschlag in ganzen Euro an.",
				 "The lift orders exactly %d crates. A charges €%d upfront and €%d per crate. B charges €%d upfront and €%d per crate. Only A adds a one-off surcharge in whole euros.",[crates,fee_a,rate_a,fee_b,rate_b]],
				["Wie hoch darf der Zuschlag in Euro höchstens sein, damit A weiterhin strikt günstiger ist als B?","Largest surcharge in whole euros that keeps A strictly cheaper than B?"],
				["A kostet bisher %d + %d × %d = %d €, B kostet %d + %d × %d = %d €. Bei %d − %d = %d € Zuschlag wären beide gleich teuer. A bleibt bis %d € Zuschlag günstiger.",
				 "A currently costs %d + %d × %d = €%d. B costs %d + %d × %d = €%d. A surcharge of %d − %d = €%d gives a tie. A stays cheaper up to a surcharge of €%d.",[fee_a,crates,rate_a,a,fee_b,crates,rate_b,b,b,a,b-a,b-a-1]])
		"aur_bw_scarcity":
			# Three coffee crates have the same size as two tea crates.
			# Tea always wins per slot, yet a one-slot remainder can make
			# two coffees optimal. Sometimes that swap is too expensive.
			var full=rng.randi_range(4,9+3*r)
			var slots=3*full+1
			var d=rng.randi_range(3,7+2*r)
			var coffee=2*d
			var tea=4*d+rng.randi_range(1,d-1)*(1 if rng.randi_range(0,1) else -1)
			var all_tea=tea*full
			var mix=tea*(full-1)+coffee*2
			var best=maxi(all_tea,mix)
			return _card(id,en,best,
				["Der eine freie Platz","One slot left over"],
				["Die Gondel hat %d Plätze. Eine Teekiste belegt 3 Plätze und bringt %d € Deckungsbeitrag. Eine Kaffeekiste belegt 2 Plätze und bringt %d €. Beide sind unbegrenzt verfügbar. Nur ganze Kisten. Plätze dürfen leer bleiben.",
				 "The gondola has %d slots. A tea crate takes 3 slots and contributes €%d. A coffee crate takes 2 slots and contributes €%d. Both are unlimited. Whole crates only. You may leave slots empty.",[slots,tea,coffee]],
				["Welcher maximale Deckungsbeitrag in Euro ist mit der neuen Gondel möglich?","What is the maximum contribution margin in euros with the new gondola?"],
				["Auf 6 Plätzen bringt Tee %d €, Kaffee %d €. Daher lohnen sich höchstens 2 Kaffeekisten. Bei einer passt eine zweite dazu. Nur Tee bringt %d × %d = %d €. Gemischt sind es %d × %d + 2 × %d = %d €. Maximum %d €.",
				 "Over 6 slots tea earns €%d and coffee €%d. Use at most 2 coffee crates. With 1, a second fits. All tea gives %d × %d = €%d. A mix gives %d × %d + 2 × %d = €%d. Best is €%d.",[tea*2,coffee*3,full,tea,all_tea,full-1,tea,coffee,mix,best]])
		"aur_bw_present_value":
			var den=[4,5,10,20][rng.randi_range(0,3)]
			var percent=int(100/den)
			var first=rng.randi_range(12,26+7*r)
			var second=rng.randi_range(4,10+3*r)
			var amount=den*first+den*den*second
			var year_one=(den+1)*first
			var year_two=(den+1)*(den+1)*second
			var factor=_decimal(100+percent,en)
			return _card(id,en,year_two,
				["Die Galerie braucht ein Ziel","A target for the gallery"],
				["Die Schau in der Sternwarte kostet heute %d €. Am Ende des ersten Jahres fließen netto %d € zurück. Nur am Ende des zweiten Jahres folgt noch eine Zahlung. Der Modellzins beträgt %d %% pro Jahr mit Zinseszins.",
				 "The observatory show costs €%d today. Net receipts at the end of year one are €%d. A single final receipt comes at the end of year two. Use the game's annual discount rate of %d%% with compounding.",[amount,year_one,percent]],
				["Welcher Rückfluss in Euro am Ende des zweiten Jahres ergibt heute genau den Kapitalwert null?","What receipt in euros at the end of year two gives a net present value of exactly zero today?"],
				["Der erste Rückfluss ist heute %d ÷ %s = %d € wert. Heute fehlen %d − %d = %d €. Für das zweite Jahresende wird dieser Rest zweimal aufgezinst. %d × %s² = %d €.",
				 "The first receipt is worth %d ÷ %s = €%d today. The present gap is %d − %d = €%d. Compound that gap twice to reach the end of year two. %d × %s² = €%d.",[year_one,factor,den*first,amount,den*first,den*den*second,den*den*second,factor,year_two]])
	return {}
