extends RefCounted

## Every Beacon Hunt call starts with the quantity the pilot really found.
## Revisit the decision with a different constraint before replying in the
## caller's language. All arithmetic is exact in integers or tenths.
static func question(channel:int,n:int,storm:bool,english:bool,seed_number:int):
	if channel<0 or channel>9 or n<=0:return {}
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_number
	var result=changed(channel,n,storm,english,rng)
	result.id="gauge_"+str(channel)
	result.kind="number"
	return result

static func line(pair,en):
	return pair[int(en)]%pair[2] if pair.size()==3 else pair[int(en)]

static func card(en,title,prompt,ask,answer,why):
	return {"title":line(title,en),"prompt":line(prompt,en),"ask":line(ask,en),"answers":[str(answer)],"why":line(why,en)}

static func changed(f,n,storm,en,r):
	match f:
		0:
			var extra=r.randi_range(2,9)
			var cap=r.randi_range(12,27)
			var total=n+extra
			var trips=int((total+cap-1)/cap)
			var left=trips*cap-total
			var prompt=["Die %d kg vom Hafen werden neu aufgeteilt. Es kommen %d kg dazu. Das Boot nimmt pro Fahrt höchstens %d kg mit. Belade es immer so voll wie möglich.",
				"Repack the %d kg from the port. Another %d kg has arrived. The boat takes up to %d kg per trip. Fill it as far as possible each time.",[n,extra,cap]]
			if storm:
				return card(en,["Das letzte Boot","The last boat"],prompt,
					["Wie viele kg bleiben auf der letzten Fahrt noch frei?","How many kg of capacity go unused on the last trip?"],left,
					["Für %d kg brauchst du %d Fahrten. Die freie Kapazität ist %d × %d − %d = %d kg. Bei einer vollen letzten Fahrt sind es 0 kg.",
					"The %d kg take %d trips. Unused capacity is %d × %d − %d = %d kg. A full last load would leave zero.",[total,trips,trips,cap,total,left]])
			return card(en,["Zur Insel","To the island"],prompt,
				["Wie viele Fahrten zur Insel sind mindestens nötig?","What is the minimum number of trips to the island?"],trips,
				["%d + %d = %d kg. Teile durch %d kg je Fahrt und runde bei einem Rest auf. Mindestzahl an Fahrten = %d.",
				"%d + %d = %d kg. Divide by the %d kg limit and round up if there is any remainder. Minimum number of trips = %d.",[n,extra,total,cap,trips]])
		1:
			var reserve=r.randi_range(4,9)
			var size=r.randi_range(4,9)
			var count=int((n-reserve)/size)
			if storm:
				var teams=count+r.randi_range(1,3)
				var need=teams*size+reserve
				return card(en,["Die neue Bestellung","The new order"],
					["Im Hafen liegen %d Kisten. %d Teams brauchen je %d Kisten. %d Kisten müssen als Reserve zurückbleiben.",
					"The port has %d boxes. Each of %d teams needs %d boxes. Keep %d boxes in reserve.",[n,teams,size,reserve]],
					["Wie viele Kisten musst du mindestens nachbestellen?","How many additional boxes must you order at minimum?"],need-n,
					["Mit Reserve brauchst du %d × %d + %d = %d Kisten. Der vorhandene Bestand zählt mit. Es fehlen %d − %d = %d.",
					"Including reserve you need %d × %d + %d = %d boxes. Account for stock already on hand. The gap is %d − %d = %d.",[teams,size,reserve,need,need,n,need-n]])
			return card(en,["Ganze Lieferungen","Full deliveries"],
				["Von %d Kisten bleiben %d als Reserve im Hafen. Jedes Team braucht genau %d Kisten.",
				"Of %d boxes, %d must stay at the port in reserve. Each team needs exactly %d boxes.",[n,reserve,size]],
				["Wie viele Teams lassen sich vollständig beliefern?","How many teams can you supply in full?"],count,
				["Teile die %d verfügbaren Kisten durch %d. Nur volle Lieferungen zählen. Das reicht für %d Teams, %d Kisten sind zusätzlich zur Reserve übrig.",
				"Divide the %d available boxes by %d. Count only complete orders. You can supply %d teams with %d boxes left beyond the reserve.",[n-reserve,size,count,n-reserve-count*size]])
		2:
			var start=r.randi_range(43,54)
			var end=r.randi_range(19,36)
			var delay=r.randi_range(4,12)
			var span=60-start+end
			var margin=span-n-delay
			return card(en,["Die letzte Verbindung","Last connection"],
				["Die Rückfahrt beginnt um 23:%02d Uhr. Reine Fahrzeit diesmal %d min, dazu %d min Halt. Um 00:%02d Uhr endet der Zustieg zum Bus am selben Bahnsteig. Kein zusätzlicher Fußweg.",
				"The return leaves at 23:%02d. Allow %d min in motion plus a %d min stop. Boarding for the bus on the same platform closes at 00:%02d. No walking time.",[start,n,delay,end]],
				["Wie viele Minuten Puffer hast du? Verspätung als negative Zahl eingeben.","How many minutes to spare? Use a negative number if late."],margin,
				["Bis zum Ende des Zustiegs hast du 60 − %d + %d = %d min. Puffer = verfügbare Zeit − Fahrzeit − Halt = %d − %d − %d = %d min.",
				"Time to the deadline is 60 − %d + %d = %d min. Margin = available time − travel − stop = %d − %d − %d = %d min.",[start,end,span,span,n,delay,margin]])
		3:
			var size=r.randi_range(6,12)
			var take=r.randi_range(2,6)
			var group=n+r.randi_range(4,22)
			var missing=group+take-n
			var more=int((missing+size-1)/size)
			return card(en,["Der Chor ist da","The choir arrives"],
				["Noch %d Plätze frei. Davon braucht das Team jetzt %d. Der Chor mit %d Personen darf sich beliebig aufteilen. Jede zusätzliche Gondel bietet %d Plätze.",
				"There are %d seats left. The crew now needs %d of them. A choir of %d can split up. Each extra cabin seats %d.",[n,take,group,size]],
				["Wie viele zusätzliche Gondeln brauchst du mindestens?","How many extra cabins do you need at minimum?"],more,
				["Es fehlen %d + %d − %d = %d Plätze. Teile durch %d und runde bei einem Rest auf. Mindestzahl an zusätzlichen Gondeln = %d.",
				"The shortage is %d + %d − %d = %d seats. Divide by %d and round up any fraction. Minimum number of extra cabins = %d.",[group,take,n,missing,size,more]])
		4:
			var reserved=r.randi_range(2,6)
			var power=r.randi_range(2,4)
			var extra=r.randi_range(1,3) if storm else 1
			var hours=int((n-reserved)/(power+extra))
			return card(en,["Die zweite Schicht","Second shift"],
				["Der Akku hat noch %d kWh. Belasse mindestens %d kWh als Reserve. Die Beleuchtung zieht %d kW, das Radio %d kW. Keine weiteren Verluste oder Zuflüsse.",
				"The battery has %d kWh left. Keep at least %d kWh in reserve. Lighting draws %d kW and radio draws %d kW. No other losses or inputs.",[n,reserved,power,extra]],
				["Wie viele ganze Stunden lang können beide zusammen laufen?","For how many whole hours can the two run together?"],hours,
				["Nutzbar sind %d − %d = %d kWh. Pro Stunde brauchst du %d kWh. Abrunden ergibt %d ganze Stunden. Eine weitere würde die Reserve angreifen.",
				"Available energy is %d − %d = %d kWh. You use %d kWh per hour. Round down to %d full hours. One more would cut into the reserve.",[n,reserved,n-reserved,power+extra,hours]])
		5:
			if storm:
				var start=5*r.randi_range(11,17)
				var loss=5*r.randi_range(3,8)
				var amount=int(n*(start-loss)/100)
				return card(en,["Die sinkende Anzeige","A falling gauge"],
					["Ein voller Akku speichert %d Wh. Die Anzeige fällt von %d %% um %d Prozentpunkte. Sie gibt den Anteil an der vollen Kapazität an.",
					"A full battery holds %d Wh. Its gauge falls from %d%% by %d percentage points. The gauge shows a share of full capacity.",[n,start,loss]],
					["Wie viele Wh sind danach gespeichert?","How many Wh are stored afterwards?"],amount,
					["Bei Prozentpunkten ziehst du direkt ab. Es bleiben %d − %d = %d %%. Gespeichert sind %d × %d ÷ 100 = %d Wh.",
					"Subtract percentage points directly. The gauge reads %d − %d = %d%%. Stored energy is %d × %d ÷ 100 = %d Wh.",[start,loss,start-loss,n,start-loss,amount]])
			var pct=r.randi_range(1,4)*10
			var answer=n*(100-pct)*.01
			var label=String.num(answer,1).trim_suffix(".0")
			return card(en,["Wochenendbetrieb","Weekend shift"],
				["Gespeichert sind %d Wh. Die Nachtschicht verbraucht %d %% dieser Energie. Der Akku wird nicht nachgeladen.",
				"The battery holds %d Wh. The night shift uses %d%% of this stored energy. There is no recharge.",[n,pct]],
				["Wie viele Wh bleiben? Gib den genauen Wert ein.","How many Wh remain? Enter the exact amount."],label,
				["Der Restanteil ist 100 − %d = %d %%. Damit bleiben %d × %d ÷ 100 = %s Wh.",
				"The remaining percentage is 100 − %d = %d%%. That leaves %d × %d ÷ 100 = %s Wh.",[pct,100-pct,n,100-pct,label if en else label.replace(".",",")]])
		6:
			var visitors=r.randi_range(2,5)
			var fee=r.randi_range(3,9)
			var voucher=r.randi_range(6,14) if storm else r.randi_range(1,5)
			var total=n+fee*visitors-voucher
			var share=int(total/visitors)
			var rem=total-share*visitors
			return card(en,["Gerechte Aufteilung","Splitting the bill"],
				["Zur bisherigen Rechnung über %d € kommen für %d Gäste je %d € fürs Frühstück. Ein neuer Gutschein zieht insgesamt %d € ab. Alle teilen die Summe gleichmäßig und zahlen zunächst je denselben vollen Eurobetrag.",
				"On top of the €%d bill, %d guests each owe €%d for breakfast. A new voucher takes €%d off the total. The guests split the bill equally and each pays their share rounded down to whole euros.",[n,visitors,fee,voucher]],
				["Wie viele Euro fehlen insgesamt nach dem Abrunden der Anteile auf ganze Euro?","How many euros in total remain unpaid after rounding down?"],rem,
				["Die neue Summe ist %d + %d × %d − %d = %d €. Jede Person zahlt vorerst %d €. Offen bleibt der Rest %d − %d × %d = %d €.",
				"The new total is %d + %d × %d − %d = €%d. Each person pays €%d first. The remainder is %d − %d × %d = €%d.",[n,visitors,fee,voucher,total,share,total,visitors,share,rem]])
		7:
			var fee=r.randi_range(9,27)
			var extra=r.randi_range(25,65)
			var unit=r.randi_range(3,8) if storm else n
			var target=extra+(n if storm else 0)
			var qty=int((fee+extra+unit-1)/unit)
			var ask=["Wie viele weitere Körbe musst du mindestens verkaufen?","How many more baskets must you sell at minimum?"]
			if storm:
				return card(en,["Ein zweiter Stand","A second stall"],
					["Bisher hast du %d € Gewinn. Der zweite Stand kostet einmalig %d €. Jeder weitere Korb bringt %d € nach variablen Kosten. Ziel sind mindestens %d € Gesamtgewinn.",
					"Profit so far is €%d. A second stall costs €%d once. Each additional basket earns €%d after variable costs. Aim for at least €%d total profit.",[n,fee,unit,target]],ask,qty,
					["Zusätzlich erwirtschaften musst du %d − %d + %d = %d €. Teile durch %d je Korb und runde bei einem Rest auf. Mindestzahl %d.",
					"Required extra contribution is %d − %d + %d = €%d. Divide by %d per basket and round up any fraction. Minimum quantity %d.",[target,n,fee,extra+fee,unit,qty]])
			return card(en,["Die Abendgäste","Evening guests"],
				["Im Abendverkauf bringt jeder weitere Korb einen Deckungsbeitrag von %d €. Die Standmiete dafür beträgt einmalig %d €. Der Abendverkauf allein soll mindestens %d € Gewinn bringen.",
				"For tonight’s sale each additional basket contributes €%d after variable costs. Stall rent is €%d once. Tonight’s sale alone must make at least €%d in profit.",[n,fee,target]],ask,qty,
				["Der Deckungsbeitrag muss Miete und Zielgewinn abdecken. Teile (%d + %d) durch %d und runde bei einem Rest auf. Mindestzahl %d.",
				"Contribution must cover rent plus target profit. Divide (%d + %d) by %d and round up any fraction. Minimum quantity %d.",[fee,target,unit,qty]])
		8:
			var minutes=r.randi_range(3,6)
			var rate=r.randi_range(-5,4) if storm else r.randi_range(-3,-1)
			if not rate:rate=3
			if n+rate*minutes<=0:rate=-1
			var next=n+rate*minutes
			var sign=["Der Winkel fällt. Daher ist das Ergebnis negativ.","The angle falls, so the rate is negative."] if rate<0 else ["Der Winkel steigt. Daher ist das Ergebnis positiv.","The angle rises, so the rate is positive."]
			return card(en,["Der Lichtzeiger","The pointer moves"],
				["Der Lichtzeiger in der Sternwarte steht bei %d°. Nach %d Minuten steht er bei %d°. Er passiert die Nullmarke nicht.",
				"The observatory pointer reads %d°. After %d minutes it reads %d°. It never crosses zero.",[n,minutes,next]],
				["Wie groß ist die mittlere Änderungsrate in Grad pro Minute? Beachte das Vorzeichen.","What is the average rate of change in degrees per minute? Include the sign if negative."],rate,
				["Endwert minus Startwert ergibt %d − %d = %d°. Je Minute sind das %d ÷ %d = %d°. %s",
				"Final minus initial gives %d − %d = %d°. Per minute that is %d ÷ %d = %d°. %s",[next,n,rate*minutes,rate*minutes,minutes,rate,sign[int(en)]]])
		9:
			var other=n+r.randi_range(3,23)
			var total=4*other+n if storm else 2*other+3*n
			var mean=String.num(total/5.,1).trim_suffix(".0")
			var prompt=["Die ersten drei Bilder sind im Mittel %d MB groß. Zwei weitere sind im Mittel %d MB groß.",
				"The first three images average %d MB each. Another two average %d MB each.",[n,other]]
			var solution=["Gewichte nach der Zahl der Bilder. Zusammen belegen sie 3 × %d + 2 × %d = %d MB. Teile durch 5. Der neue Mittelwert ist %s MB.",
				"Weight by the number of images. Combined size is 3 × %d + 2 × %d = %d MB. Divide by 5. The new mean is %s MB.",[n,other,total,mean if en else mean.replace(".",",")]]
			if storm:
				prompt=["Das zuletzt übertragene Bild ist %d MB groß. Vier weitere Bilder mit durchschnittlich %d MB kommen hinzu.",
					"The last image sent is %d MB. Four more images averaging %d MB each are added.",[n,other]]
				solution=["Vier Bilder zusammen belegen %d × 4 MB, das einzelne Bild %d MB. Das sind %d MB für fünf Bilder. Der neue Mittelwert ist %s MB.",
					"Four images together use %d × 4 MB. The single image uses %d MB. That makes %d MB for five images. The new mean is %s MB.",[other,n,total,mean if en else mean.replace(".",",")]]
			return card(en,["Das neue Bildarchiv","The new image archive"],prompt,
				["Wie groß ist die mittlere Dateigröße dieser fünf Bilder? Gib den genauen Wert in MB ein.","What is the exact mean file size across all five images in MB?"],mean,solution)
	return {}
