extends RefCounted

## Each pair measures one district. Only the supplied RNG chooses the
## challenge, its data and the two independent permutations of the rows.
static func make(leg:int,risk:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	return instrument(leg,risk,en,rng).get("reading",{})

# Keep the measurement in its original unit. A later call can change one
# constraint without ever parsing a localised sentence or grid label.
static func instrument(leg:int,risk:int,en:bool,rng:RandomNumberGenerator)->Dictionary:
	if leg<0 or leg>4 or rng==null:return {}
	var channel=2*leg+rng.randi_range(0,1)
	var reading=generate(channel,risk>0,en,rng)
	var value=reading.value
	reading.erase("value")
	return {"family":channel,"value":value,"reading":reading}

static func generate(channel,storm,en,rng):
	match channel:
		0:return _freight(storm,en,rng)
		1:return _stock(storm,en,rng)
		2:return _clock(storm,en,rng)
		3:return _seats(storm,en,rng)
		4:return _energy(storm,en,rng)
		5:return _charge(storm,en,rng)
		6:return _invoice(storm,en,rng)
		7:return _kitchen(storm,en,rng)
		8:return _dome(storm,en,rng)
		9:return _mean(storm,en,rng)
	return {}

static func _line(en:bool,de:String,eng:String,data:Array=[])->String:
	var text=eng if en else de
	return text if data.is_empty() else text%data

static func _label(value:int,unit:String,en:bool)->String:
	if unit=="€" and en:return "€"+str(value)
	return str(value)+("" if unit=="°" else " ")+unit

static func _grid(en:bool,rng:RandomNumberGenerator,value:int,step:int,unit:String,task:String,hint:String,reason:String)->Dictionary:
	# The answer can be the low, middle or high reading. A separate
	# Fisher-Yates shuffle prevents magnitude from revealing its location.
	var target=rng.randi_range(0,2)
	var order=[0,1,2]
	for i in [2,1]:
		var j=rng.randi_range(0,i)
		var prev=order[i]
		order[i]=order[j]
		order[j]=prev
	var rows:Array[String]=[]
	for index in order:
		rows.append(_label(value+(index-target)*step,unit,en))
	return {"task":task,"hint":hint,"reason":reason,"rows":rows,"correct":order.find(target),"value":value}

static func _freight(storm,en,rng):
	var bags=rng.randi_range(4,9 if not storm else 16)
	var gross=rng.randi_range(8,16 if not storm else 27)
	if not storm:
		return _grid(en,rng,bags*gross,gross,"kg",
			_line(en,"Am Hafen warten %d Säcke zu je %d kg. Welche Gesamtmasse gehört zum Funkfeuer?",
				"At the port, %d sacks weigh %d kg each. Which total mass marks the beacon?",[bags,gross]),
			_line(en,"Jeder Sack trägt gleich viel zur Gesamtmasse bei.","Each sack adds the same mass to the total."),
			_line(en,"%d Säcke zu je %d kg wiegen zusammen %d kg.",
				"%d sacks at %d kg each weigh %d kg in total.",[bags,gross,bags*gross]))
	var tare=rng.randi_range(2,4)
	var loose=rng.randi_range(5,24)
	var net=bags*(gross-tare)+loose
	return _grid(en,rng,net,tare,"kg",
		_line(en,"Am Hafen wiegen %d Kisten je %d kg samt Verpackung. Pro Kiste entfallen %d kg auf die Verpackung. Dazu kommen %d kg lose Ware. Welche Nettomasse meldet das Funkfeuer?",
			"At the port, %d crates weigh %d kg each including packaging. Each has %d kg of packaging. Add %d kg of loose goods. Which net mass marks the beacon?",[bags,gross,tare,loose]),
		_line(en,"Ziehe die Verpackung bei jeder Kiste ab. Addiere die lose Ware nur einmal.",
			"Deduct packaging from every crate. Add the loose goods only once."),
		_line(en,"Je Kiste bleiben %d − %d = %d kg. Mit loser Ware sind es %d × %d + %d = %d kg.",
			"Each crate holds %d − %d = %d kg of goods. With loose cargo, %d × %d + %d = %d kg.",[gross,tare,gross-tare,bags,gross-tare,loose,net]))

static func _stock(storm,en,rng):
	var unit="boxes" if en else "Kisten"
	if not storm:
		var start=rng.randi_range(38,84)
		var received=rng.randi_range(11,28)
		var loaded=rng.randi_range(12,26)
		var left=start+received-loaded
		return _grid(en,rng,left,rng.randi_range(2,6),unit,
			_line(en,"Im Hafenlager stehen %d Kisten. %d kommen an, %d gehen aufs Schiff. Welcher Lagerbestand gehört zum Funkfeuer?",
				"The port store holds %d boxes. It receives %d and loads %d onto a boat. Which remaining stock marks the beacon?",[start,received,loaded]),
			_line(en,"Lieferungen erhöhen den Bestand, Verladungen verringern ihn.",
				"Deliveries add to stock. Loading the boat takes stock away."),
			_line(en,"Nach der Lieferung sind es %d + %d = %d Kisten. Nach dem Verladen bleiben %d − %d = %d.",
				"Delivery brings the count to %d + %d = %d boxes. Loading leaves %d − %d = %d.",[start,received,start+received,start+received,loaded,left]))
	var start=rng.randi_range(128,203)
	var trips=rng.randi_range(3,6)
	var per_trip=rng.randi_range(8,16)
	var back=rng.randi_range(2,7)
	var left=start-trips*per_trip+back
	return _grid(en,rng,left,back,unit,
		_line(en,"Der Hafen startet mit %d Kisten. Auf %d Fahrten gehen je %d Kisten hinaus. Danach kommen insgesamt %d Kisten zurück. Welcher Bestand gehört zum Funkfeuer?",
			"The port starts with %d boxes. It ships %d loads of %d boxes each, then gets %d boxes back in total. Which final stock marks the beacon?",[start,trips,per_trip,back]),
		_line(en,"Zähle alle Abgänge zusammen. Die Rücksendung gilt für alle Fahrten zusammen.",
			"Combine all outgoing loads. The return is a total across all trips."),
		_line(en,"Verladen wurden %d × %d = %d Kisten. Mit Rücksendung bleiben %d − %d + %d = %d.",
			"The boats took %d × %d = %d boxes. Returns bring stock to %d − %d + %d = %d.",[trips,per_trip,trips*per_trip,start,trips*per_trip,back,left]))

static func _clock(storm,en,rng):
	var hour=23 if storm else rng.randi_range(8,20)
	var depart=rng.randi_range(39,52)
	var arrive=rng.randi_range(15,29)
	var pause=rng.randi_range(6,10) if storm else 0
	var duration=60-depart+arrive
	var times=["%02d:%02d"%[hour,depart],"%02d:%02d"%[(hour+1)%24,arrive]]
	if not storm:
		return _grid(en,rng,duration,rng.randi_range(2,5),"min",
			_line(en,"Die Gondel fährt um %s ab und kommt um %s an. Welche Fahrtdauer in Minuten kennzeichnet das Funkfeuer?",
				"The cable car leaves at %s and arrives at %s. Which journey time in minutes marks the beacon?",times),
			_line(en,"Zähle die Minuten bis zur vollen Stunde und dann die Minuten danach.",
				"Count minutes to the next full hour, then add the minutes after it."),
			_line(en,"Bis zur vollen Stunde sind es 60 − %d = %d min. Dazu kommen %d min, zusammen also %d min.",
				"To the next hour is 60 − %d = %d min. Add %d min for a total of %d min.",[depart,60-depart,arrive,duration]))
	return _grid(en,rng,duration-pause,rng.randi_range(2,3),"min",
		_line(en,"Die Gondel fährt um %s ab und kommt nach Mitternacht um %s an. Unterwegs steht sie %d min still. Welche reine Bewegungszeit meldet das Funkfeuer?",
			"The cable car leaves at %s and arrives at %s after midnight. It stops for %d min along the way. Which time in motion marks the beacon?",[times[0],times[1],pause]),
		_line(en,"Zähle über Mitternacht hinweg. Ziehe dann die Standzeit ab.",
			"Count across midnight. Then deduct the time stopped."),
		_line(en,"Über Mitternacht vergehen 60 − %d + %d = %d min. In Bewegung war die Gondel %d − %d = %d min.",
			"Across midnight, 60 − %d + %d = %d min elapse. Time in motion is %d − %d = %d min.",[depart,arrive,duration,duration,pause,duration-pause]))

static func _seats(storm,en,rng):
	var unit="seats" if en else "Plätze"
	var usable=rng.randi_range(4,8 if not storm else 11)
	var seats=rng.randi_range(8,14 if not storm else 19)
	var reserved=rng.randi_range(9,20)
	var free=usable*seats-reserved
	if not storm:
		return _grid(en,rng,free,rng.randi_range(2,4),unit,
			_line(en,"Am Lift starten %d Gondeln mit je %d Plätzen. Insgesamt sind %d Plätze reserviert. Welche Zahl freier Plätze gehört zum Funkfeuer?",
				"The lift sends %d cabins with %d seats each. There are %d reservations in total. Which number of free seats marks the beacon?",[usable,seats,reserved]),
			_line(en,"Berechne zuerst die Gesamtzahl der Plätze. Jede Reservierung belegt einen.",
				"Find total capacity. Each reservation takes one seat."),
			_line(en,"%d × %d = %d Plätze insgesamt. Nach Reservierungen bleiben %d − %d = %d frei.",
				"%d × %d = %d seats in total. After reservations, %d − %d = %d are free.",[usable,seats,usable*seats,usable*seats,reserved,free]))
	var idle=rng.randi_range(2,3)
	return _grid(en,rng,free,idle+1,unit,
		_line(en,"Der Lift hat %d Gondeln mit je %d Plätzen. %d Gondeln bleiben im Depot. Auf den übrigen sind zusammen %d Plätze gebucht. Wie viele freie Plätze meldet das Funkfeuer?",
			"The lift has %d cabins with %d seats each. %d cabins stay in the depot. A total of %d seats are booked on the rest. Which free seat count marks the beacon?",[usable+idle,seats,idle,reserved]),
		_line(en,"Zähle nur die fahrenden Gondeln. Ziehe Buchungen danach insgesamt ab.",
			"Count only the active cabins. Then subtract the total bookings."),
		_line(en,"%d − %d = %d Gondeln fahren. Es bleiben %d × %d − %d = %d Plätze frei.",
			"%d − %d = %d cabins run. That leaves %d × %d − %d = %d free seats.",[usable+idle,idle,usable,usable,seats,reserved,free]))

static func _energy(storm,en,rng):
	var initial=rng.randi_range(100,190) if storm else rng.randi_range(48,85)
	var power=rng.randi_range(3,7) if storm else rng.randi_range(2,5)
	var hours=rng.randi_range(4,6)
	if not storm:
		var left=initial-power*hours
		return _grid(en,rng,left,power,"kWh",
			_line(en,"Im Klinikakku sind %d kWh. Die Lobby zieht konstant %d kW für %d Stunden. Sonst ändert sich nichts. Welche Restenergie meldet das Funkfeuer?",
				"The clinic battery holds %d kWh. The lobby draws a constant %d kW for %d hours. Nothing else changes. Which remaining energy marks the beacon?",[initial,power,hours]),
			_line(en,"Energie in kWh ist Leistung in kW mal Zeit in Stunden.",
				"Energy in kWh equals power in kW times hours."),
			_line(en,"Die Lobby verbraucht %d kW × %d h = %d kWh. Es bleiben %d − %d = %d kWh.",
				"The lobby uses %d kW × %d h = %d kWh. That leaves %d − %d = %d kWh.",[power,hours,power*hours,initial,power*hours,left]))
	var radio=rng.randi_range(1,4)
	var added=rng.randi_range(4,10)
	var used=(power+radio)*hours
	return _grid(en,rng,initial-used+added,radio,"kWh",
		_line(en,"Im Klinikakku sind %d kWh. Lobby und Funk ziehen %d und %d kW für %d Stunden. Insgesamt kommen %d kWh dazu. Sonst kein Verbrauch. Welchen Rest meldet das Funkfeuer?",
			"The clinic battery starts at %d kWh. Lobby and radio draw %d and %d kW for %d hours. A total of %d kWh is added. No other use. Which remaining energy marks the beacon?",[initial,power,radio,hours,added]),
		_line(en,"Addiere die Leistungen. Die Gutschrift ist schon in kWh angegeben.",
			"Add the power draws. The incoming energy is already in kWh."),
		_line(en,"Beide verbrauchen (%d + %d) × %d = %d kWh. Übrig bleiben %d − %d + %d = %d kWh.",
			"Together they use (%d + %d) × %d = %d kWh. The battery ends at %d − %d + %d = %d kWh.",[power,radio,hours,used,initial,used,added,initial-used+added]))

static func _charge(storm,en,rng):
	# A 5 percentage-point step always represents an integral number of Wh.
	var part=rng.randi_range(6,23)
	var capacity=20*part
	if not storm:
		var pct=5*rng.randi_range(5,16)
		var stored=int(capacity*pct/100)
		return _grid(en,rng,stored,part,"Wh",
			_line(en,"Der Akku des Klinikdisplays fasst %d Wh. Die Anzeige steht bei %d %%. Welche gespeicherte Energiemenge gehört zum Funkfeuer?",
				"The clinic display battery holds %d Wh when full. Its gauge reads %d%%. Which stored energy marks the beacon?",[capacity,pct]),
			_line(en,"Multipliziere die volle Kapazität mit dem angezeigten Anteil.",
				"Multiply full capacity by the fraction shown on the gauge."),
			_line(en,"%d %% von %d Wh sind %d × %d ÷ 100 = %d Wh.",
				"%d%% of %d Wh is %d × %d ÷ 100 = %d Wh.",[pct,capacity,capacity,pct,stored]))
	var start=5*rng.randi_range(2,7)
	var diff=5*rng.randi_range(4,11)
	var gain=int(capacity*diff/100)
	return _grid(en,rng,capacity,20,"Wh",
		_line(en,"Die Ladung des Klinikakkus steigt von %d %% auf %d %%. Dabei nimmt die gespeicherte Energie um %d Wh zu. Welche volle Kapazität in Wh meldet das Funkfeuer?",
			"The clinic display battery rises from %d%% to %d%%. Stored energy increases by %d Wh. Which full capacity in Wh marks the beacon?",[start,start+diff,gain]),
		_line(en,"Die Zunahme in Wh gehört zur Differenz in Prozentpunkten.",
			"The extra Wh correspond to the difference in percentage points."),
		_line(en,"%d − %d = %d Prozentpunkte entsprechen %d Wh. Für 100 %% sind es %d × 100 ÷ %d = %d Wh.",
			"%d − %d = %d percentage points correspond to %d Wh. At 100%% that is %d × 100 ÷ %d = %d Wh.",[start+diff,start,diff,gain,gain,diff,capacity]))

static func _invoice(storm,en,rng):
	var nights=rng.randi_range(3,9 if not storm else 15)
	var rate=20*rng.randi_range(1,4) if storm else rng.randi_range(18,42)
	var base=nights*rate
	if not storm:
		var voucher=2*rng.randi_range(4,11)
		return _grid(en,rng,base-voucher,int(voucher/2),"€",
			_line(en,"Die Hütte berechnet %d Nächte zu je %d €. Ein Gutschein zieht einmalig %d € ab. Keine weiteren Posten. Welche Endsumme gehört zum Funkfeuer?",
				"The lodge charges for %d nights at €%d each. A single voucher takes €%d off the bill. No other items. Which final price marks the beacon?",[nights,rate,voucher]),
			_line(en,"Der Gutschein gilt einmal für die gesamte Buchung.",
				"The voucher applies once to the whole booking."),
			_line(en,"Die Nächte kosten %d × %d = %d €. Nach dem Gutschein bleiben %d − %d = %d €.",
				"The nights cost %d × %d = €%d. With the voucher, %d − %d = €%d remains.",[nights,rate,base,base,voucher,base-voucher]))
	var percent=5*rng.randi_range(2,6)
	var fee=rng.randi_range(4,12)
	var discount=int(base*percent/100)
	var due=base-discount+fee
	return _grid(en,rng,due,mini(fee,int(discount/2)),"€",
		_line(en,"Die Hütte bietet %d Nächte zu je %d € mit %d %% Rabatt. Dazu kommen einmalig %d € Reinigung ohne Rabatt. Keine weiteren Posten. Welcher Endpreis gehört zum Funkfeuer?",
			"The lodge offers %d nights at €%d each with %d%% off. Add one €%d cleaning fee with no discount. No other items. Which final price marks the beacon?",[nights,rate,percent,fee]),
		_line(en,"Nur der Preis für die Nächte wird reduziert. Addiere die Reinigung zuletzt.",
			"Discount the nights only. Add cleaning last."),
		_line(en,"%d × %d = %d €. Der Rabatt von %d %% spart %d €. Mit Reinigung ergibt das %d − %d + %d = %d €.",
			"%d × %d = €%d. The %d%% discount saves €%d. With cleaning, %d − %d + %d = €%d.",[nights,rate,base,percent,discount,base,discount,fee,due]))

static func _kitchen(storm,en,rng):
	if not storm:
		var food=rng.randi_range(3,8)
		var wrap=rng.randi_range(1,3)
		var margin=rng.randi_range(7,14)
		var price=food+wrap+margin
		return _grid(en,rng,margin,wrap,"€",
			_line(en,"In der Hütte kostet ein Jausenkorb %d €. Pro Korb fallen variabel %d € für Zutaten und %d € für Verpackung an. Welchen Deckungsbeitrag je Korb meldet das Funkfeuer?",
				"The lodge sells a picnic basket for €%d. Variable costs per basket are €%d for food and €%d for packaging. Which contribution per basket marks the beacon?",[price,food,wrap]),
			_line(en,"Vom Erlös je Korb gehen beide variablen Kosten ab.",
				"Take both variable costs off the selling price per basket."),
			_line(en,"Die variablen Kosten sind %d + %d = %d €. Der Deckungsbeitrag beträgt %d − %d = %d €.",
				"Variable costs total %d + %d = €%d. Contribution per basket is %d − %d = €%d.",[food,wrap,food+wrap,price,food+wrap,margin]))
	var baskets=rng.randi_range(10,25)
	var cost=rng.randi_range(4,9)
	var sales=baskets*(cost+rng.randi_range(5,12))
	var rent=2*rng.randi_range(5,11)
	var profit=sales-baskets*cost-rent
	return _grid(en,rng,profit,int(rent/2),"€",
		_line(en,"Die Hütte erlöst für %d Jausenkörbe insgesamt %d €. Je Korb fallen %d € Kosten an, dazu einmalig %d € Miete. Sonst keine Kosten. Welchen Gewinn meldet das Funkfeuer?",
			"The lodge sells %d picnic baskets for €%d in total. Each basket costs €%d to make. One rent payment of €%d is the only other cost. Which profit marks the beacon?",
			[baskets,sales,cost,rent]),
		_line(en,"Der Umsatz ist schon der Gesamtbetrag. Die Miete fällt nur einmal an.",
			"Sales are already a total. Deduct rent just once."),
		_line(en,"Für die Körbe fallen %d × %d = %d € an. Der Gewinn ist %d − %d − %d = %d €.",
			"Basket costs total %d × %d = €%d. Profit is %d − %d − %d = €%d.",[baskets,cost,baskets*cost,sales,baskets*cost,rent,profit]))

static func _dome(storm,en,rng):
	var start=rng.randi_range(95,230) if storm else rng.randi_range(12,86)
	var speed=rng.randi_range(2,5)
	var gap=rng.randi_range(3,7)
	if not storm:
		var result=start+speed*gap
		return _grid(en,rng,result,speed,"°",
			_line(en,"In der Sternwarte steht der Lichtzeiger bei %d°. Sein Winkel steigt um %d° pro Minute. Welchen Winkel meldet das Funkfeuer nach %d Minuten?",
				"The observatory light pointer starts at %d°. Its angle rises by %d° per minute. Which angle marks the beacon after %d minutes?",[start,speed,gap]),
			_line(en,"Addiere die gesamte Winkeländerung zum Startwinkel.",
				"Add the total angular change to the starting angle."),
			_line(en,"Der Winkel wächst um %d × %d° = %d°. Am Ende sind es %d° + %d° = %d°.",
				"The angle rises by %d × %d° = %d°. The final angle is %d° + %d° = %d°.",[gap,speed,gap*speed,start,gap*speed,result]))
	var t0=rng.randi_range(1,9)
	var t1=t0+gap
	var extra=rng.randi_range(3,6)
	var rate=speed if rng.randi_range(0,1) else -speed
	var now=start+rate*gap
	var target=now+rate*extra
	return _grid(en,rng,target,speed,"°",
		_line(en,"Der Winkel des Zeigers in der Sternwarte ändert sich gleichmäßig. In Minute %d zeigt er %d°, in Minute %d zeigt er %d°. Welchen Winkel meldet das Funkfeuer in Minute %d?",
			"The observatory pointer changes angle at a constant rate. At minute %d it reads %d°, at minute %d it reads %d°. Which angle marks the beacon at minute %d?",[t0,start,t1,now,t1+extra]),
		_line(en,"Berechne die Änderung pro Minute mit Vorzeichen und rechne vom letzten Wert weiter.",
			"Find the signed change per minute. Project from the last reading."),
		_line(en,"(%d − %d) ÷ (%d − %d) = %d°/min. Für die nächsten %d min gilt %d + (%d) × %d = %d°.",
			"(%d − %d) ÷ (%d − %d) = %d°/min. Over the next %d min, %d + (%d) × %d = %d°.",[now,start,t1,t0,rate,extra,now,rate,extra,target]))

static func _mean(storm,en,rng):
	var avg=rng.randi_range(65,130) if storm else rng.randi_range(25,82)
	if not storm:
		var a=avg-rng.randi_range(3,7)
		var b=avg+rng.randi_range(15,23)
		var c=3*avg-a-b
		return _grid(en,rng,avg,rng.randi_range(2,5),"MB",
			_line(en,"Die Sternwarte sendet drei Himmelsbilder mit %d MB, %d MB und %d MB. Welche durchschnittliche Dateigröße gehört zum Funkfeuer?",
				"The observatory sends three sky images of %d MB, %d MB and %d MB. Which average file size marks the beacon?",[a,b,c]),
			_line(en,"Für das arithmetische Mittel zählt jedes Bild genau einmal.",
				"For the arithmetic mean, count each image exactly once."),
			_line(en,"Die Bilder belegen %d + %d + %d = %d MB. Im Mittel sind es %d ÷ 3 = %d MB.",
				"The images total %d + %d + %d = %d MB. The mean is %d ÷ 3 = %d MB.",[a,b,c,3*avg,3*avg,avg]))
	var n=rng.randi_range(3,7)
	var shift=rng.randi_range(2,6)
	var next=avg+(shift if rng.randi_range(0,1) else -shift)
	var last=(n+1)*next-n*avg
	return _grid(en,rng,last,shift,"MB",
		_line(en,"In der Sternwarte sind %d Bilder im Mittel %d MB groß. Ein neues Bild ändert den Mittelwert aller Bilder auf %d MB. Welche Größe des neuen Bildes meldet das Funkfeuer?",
			"At the observatory, %d images average %d MB. One new image changes the mean of all images to %d MB. Which size of the new image marks the beacon?",[n,avg,next]),
		_line(en,"Vergleiche die Gesamtgröße vor und nach dem neuen Bild. Die Anzahl steigt um eins.",
			"Compare totals before and after the new image. The count rises by one."),
		_line(en,"Vorher %d × %d = %d MB, jetzt %d × %d = %d MB. Das neue Bild belegt %d − %d = %d MB.",
			"Before, %d × %d = %d MB. Now, %d × %d = %d MB. The new image takes %d − %d = %d MB.",[n,avg,n*avg,n+1,next,(n+1)*next,(n+1)*next,n*avg,last]))
