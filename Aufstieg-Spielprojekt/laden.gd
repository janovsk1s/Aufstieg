extends "res://plan.gd"

# Fiktive, vorab sichtbare Märkte. Je Zeile folgen Drucklimit und Nachfrage bei 6, 7 und 9 Euro.
const shop_markets=[
	[[40,26,22,12],[12,35,29,16],[60,18,15,9],[8,49,42,22],[35,33,24,12]],
	[[30,28,19,14],[39,27,20,10],[12,39,34,19],[52,37,25,18],[16,39,30,20]],
	[[35,25,15,11],[18,39,30,18],[53,25,22,18],[28,45,32,15],[21,37,31,20]]
]
const shop_names=["Am Kanal","Beim Rathaus","Am Ring"]
const shop_titles=["Eröffnung","Schulausflug","Papiertag","Laternenzug","Festabend"]
const shop_prices=[6,7,9]
const shop_goal=425
const shop_sales=123
var shop_cells={}
var shop_bar
var shop_stack=[]

func shop_new(market):
	var old=s.get("shop",{})
	s["shop"]={"wins":int(old.get("wins",0)),"best":int(old.get("best",0)),"games":int(old.get("games",0)),"market":int(market),"index":0,"phase":"open","cash":160,"stock":0,"sold":0,"sign":false,"choose":false,"price":1,"buy":0,"history":[],"won":false}
	save_game()

func shop_load():
	if not s.has("shop"):shop_new(0)
	var a=s.shop
	for k in ["index","market","cash","price","sold","stock","buy","wins","best","games"]:a[k]=int(a[k])

func shop_view():
	shop_load()
	match s.shop.phase:
		"open":shop_open()
		"receipt":shop_receipt()
		"end":shop_end()

func shop_begin(market):
	shop_new(market)
	shop_view()

func shop_watch(a):
	Journal.begin(self,stock_id(a))

func stock_id(a):
	return Journal.instance_id("generator/stock/"+str(int(a.market)),[a.history.size(),int(a.stock)])

func shop_header():
	var a=s.shop
	top("Lichterfest   /   Die Heftwerkstatt")
	var b=panel(685,23,611,71)
	txt(shop_names[int(a.market)],23,7,261,53,24,GOLD,"title",b)
	txt(str(a.wins)+" Erfolge    ·    Bestwert "+str(a.best)+" €",258,8,323,51,20,PAPER,"strong",b,2)
	if screen=="shop" and a.phase=="open":
		shop_watch(a)
		timing.mount(a,"day"+str(int(a.index)),"bw",60,Rect2(1310,27,246,63),shop_names[int(a.market)]+"   /   Tag "+str(int(a.index)+1))

func shop_maximum():
	var a=s.shop
	var cap=shop_markets[int(a.market)][int(a.index)][0]
	return clampi(floori((float(a.cash)-20-(30 if a.choose else 0))/4.0),0,cap)

func shop_quote():
	var a=s.shop
	var row=shop_markets[int(a.market)][int(a.index)]
	var price=shop_prices[int(a.price)]
	var want=row[1+int(a.price)]+(4 if a.sign or a.choose else 0)
	var available=int(a.stock)+int(a.buy)
	var sold=min(want,available)
	var rest=available-sold
	var fees=20+(30 if a.choose else 0)
	var gross=(price-4)*sold
	var start=int(a.cash)
	var after=start-fees-4*int(a.buy)
	return {"date":int(a.index),"start":start,"old":int(a.stock),"buy":int(a.buy),"price":price,"want":want,"sold":sold,"rest":rest,"lost":want-sold,"fees":fees,"gross":gross,"revenue":price*sold,"cash":after+price*sold,"after":after,"sign":a.choose}

func shop_open():
	var a=s.shop
	var i=int(a.index)
	page("bw",.29)
	shop_header()
	shop_cells={"prices":[[],[],[]]}
	shop_stack=[]
	var table=panel(40,119,479,740)
	tag("Tag "+str(i+1)+" von 5    /    "+shop_titles[i],28,21,420,table)
	txt("Dein Feststand",27,59,430,54,34,PAPER,"title",table)
	txt("Zwei Ziele bis zum Festabend",28,122,420,37,21,PAPER,"strong",table)
	for j in 2:
		var y=167+j*65
		var amount=[a.sold,a.cash][j]
		var goal=[shop_sales,shop_goal][j]
		txt(["Verkauft","Kasse"][j],29,y,159,32,20,MUTED,"body",table)
		txt(str(amount)+" / "+str(goal)+[" Hefte"," €"][j],180,y,263,32,21,GREEN if amount>=goal else GOLD,"strong",table,2)
		gauge(29,y+39,411,min(1.0,float(amount)/goal),GREEN,table)
	line(28,303,412,table)
	tag("Fester Marktplan   /   kein Zufall",28,319,420,table)
	txt("Max. Druck  ·  Kaufwünsche je Preis",28,353,420,34,18,MUTED,"body",table)
	var colx=[29,100,193,276,360]
	for j in 5:txt(["Tag","Max.","6 €","7 €","9 €"][j],colx[j],396,73,28,18,GOLD,"strong",table,1)
	for j in 5:
		var dy=429+41*j
		var batch=shop_markets[int(a.market)][j]
		var shift=4 if (a.sign or a.choose) and j>=i else 0
		if j==i:box(22,dy,426,39,TEAL,GREEN,7,table)
		for c in 5:
			var value=j+1 if c==0 else batch[c-1]+(shift if c>=2 else 0)
			if j<i and c>=2:
				for prev in a.history:
					if prev.get("sign",false) and int(prev.date)<=j:value+=4
			var cell=txt(str(value),colx[c],dy,73,38,21,MUTED if j<i else (GOLD if c==a.price+2 else PAPER),"strong",table,1)
			if j>=i and c>=2:shop_cells.prices[c-2].append(cell)
	txt("Jeder Kaufwunsch steht für ein Heft. Restware bleibt bis Tag 5. Danach wird sie gespendet.",29,646,417,70,18,MUTED,"body",table)
	var p=panel(538,119,513,740)
	tag("Deine Entscheidung",30,21,447,p)
	txt("Verkaufspreis",29,59,445,49,30,PAPER,"title",p)
	for j in 3:
		btn(bindings.pick(j)+"    "+str(shop_prices[j])+" €",30+154*j,119,142,58,shop_price.bind(j),"gold" if a.price==j else "ghost",24,p,"shop_price"+str(j))
	shop_cells.margin=txt("Je Heft bleiben "+str(shop_prices[a.price]-4)+" € vor Standkosten.",30,185,450,43,20,GREEN,"strong",p)
	line(31,233,449,p)
	tag("Papier & Druck    /    4 € je Heft",30,247,450,p)
	var cap=shop_maximum()
	a.buy=clampi(int(a.buy),0,cap)
	shop_cells.buy=txt("",29,282,455,53,28,PAPER,"strong",p)
	shop_bar=slider(32,344,447,0,max(1,cap),a.buy,shop_quantity,p)
	shop_bar.step=1
	shop_bar.editable=cap>0
	btn("− 1",30,391,79,49,shop_delta.bind(-1),"ghost",20,p,"shop_minus")
	btn("+ 1",118,391,78,49,shop_delta.bind(1),"ghost",20,p,"shop_plus")
	btn("Bedarf",205,391,127,49,shop_match,"teal",20,p,"shop_need")
	btn("Max. "+str(cap),341,391,139,49,shop_delta.bind(100),"ghost",20,p,"shop_max")
	txt("Vor dem Verkauf zahlst du 20 € Standmiete, Druck und ggf. das Schild. Das begrenzt deinen Einkauf.",30,451,452,80,19,MUTED,"body",p)
	line(30,543,450,p)
	var sign_text="Schild hängt bereits" if a.sign else ("✓   Leuchtschild   ·   30 €" if a.choose else "Leuchtschild   +   30 €")
	btn(sign_text,30,562,451,62,shop_sign,"off" if a.sign or a.cash<50 else ("teal" if a.choose else "ghost"),21,p,"shop_sign")
	txt("Einmal kaufen. Heute und an allen Folgetagen kommen vier Kaufwünsche dazu. Die Tabelle zeigt das sofort.",31,631,450,80,19,MUTED,"body",p)
	var q=panel(1070,119,490,740)
	tag("Wenn du so öffnest",30,21,427,q)
	txt("Abendvorschau",30,59,433,50,31,PAPER,"title",q)
	for j in 16:
		var book=box(31+27*j,125,21,46,Color("22434a"),Color("61837d"),3,q)
		box(3,3,2,39,Color("13292b77"),CLEAR,1,book)
		box(8,8,10,6,PAPER,CLEAR,1,book)
		shop_stack.append(book)
	shop_cells.stock=txt("",31,186,435,35,19,PAPER,"strong",q)
	shop_cells.lost=txt("",31,225,434,34,19,GOLD,"strong",q)
	line(30,270,430,q)
	for j in 5:
		var y=283+43*j
		txt(["Vor Öffnung","Bareinnahmen","Rohertrag","Abendkasse","Restbestand"][j],30,y,226,39,20,MUTED,"body",q)
		shop_cells[j]=txt("",226,y,232,39,22,GREEN if j==3 else PAPER,"strong",q,2)
	line(30,507,430,q)
	shop_cells.hint=txt("",30,521,430,78,19,GOLD,"body",q)
	btn("Stand öffnen   ›",30,610,430,61,shop_sell,"gold",24,q,"shop_sell")
	btn("Neu beginnen",30,676,430,39,shop_reset,"glass",17,q,"shop_reset")
	shop_update()

func shop_update():
	var a=s.shop
	var r=shop_quote()
	shop_cells.buy.text=str(a.buy)+" neue Hefte   ·   "+str(4*a.buy)+" €"
	shop_cells.stock.text=str(a.stock)+" im Lager   +   "+str(a.buy)+" neu   =   "+str(a.stock+a.buy)+" Hefte"
	shop_cells.lost.text=str(r.sold)+" von "+str(r.want)+" Kaufwünschen erfüllt"
	for j in 16:
		var threshold=float(j)/16.0*max(r.want,a.stock+a.buy)
		var fill=GREEN if threshold<r.sold else (GOLD if threshold<a.stock+a.buy else (RED if threshold<r.want else TEAL))
		shop_stack[j].add_theme_stylebox_override("panel",style(fill,INK,3))
	for j in 5:shop_cells[j].text=str([r.after,r.revenue,r.gross,r.cash,r.rest][j])+(" €" if j<4 else " Hefte")
	var advice="Alle Kaufwünsche erfüllt. Vergleiche für morgen den Lagerbestand mit dem nächsten Drucklimit."
	if a.index==4:advice="Du spendest heute Abend "+str(r.rest)+" Hefte. Darin stecken "+str(4*r.rest)+" € deiner Druckkosten."
	elif r.cash<20:advice="Die Miete für morgen fehlt. Der Stand müsste heute vorzeitig schließen."
	elif r.rest>0:advice="Im Regal sind "+str(4*r.rest)+" € gebunden. Brauchst du morgen diesen Vorrat?"
	elif r.lost>0:advice=str(r.lost)+" Personen gehen leer aus. Bei diesem Preis entgehen dir "+str(r.lost*(r.price-4))+" € Rohertrag."
	shop_cells.hint.text=advice

func shop_quantity(v):
	s.shop.buy=clampi(roundi(v),0,shop_maximum())
	shop_update()
	delay_save()

func shop_delta(step):
	shop_bar.value=clampi(int(s.shop.buy)+step,0,shop_maximum())

func shop_match():
	shop_bar.value=clampi(shop_quote().want-int(s.shop.stock),0,shop_maximum())

func shop_price(n):
	if n==s.shop.price or s.shop.phase!="open":return
	var old=int(s.shop.price)
	s.shop.price=n
	for j in [old,n]:
		button_state(hooks["shop_price"+str(j)],"gold" if j==n else "ghost")
		for cell in shop_cells.prices[j]:cell.add_theme_color_override("font_color",GOLD if j==n else PAPER)
	shop_cells.margin.text="Je Heft bleiben "+str(shop_prices[n]-4)+" € vor Standkosten."
	shop_update()
	delay_save()

func shop_sign():
	if s.shop.sign or s.shop.cash<50:return
	s.shop.choose=not s.shop.choose
	no_anim=true
	shop_open()
	save_game()

func shop_sell():
	if shop_book():shop_receipt()

func shop_book():
	var a=s.shop
	if a.phase!="open" or a.buy>shop_maximum():return false
	var r=shop_quote()
	if r.after<0:return false
	Journal.mark(self,stock_id(a),null,null,null,{"kind":"open"})
	if not timing.item.is_empty():r.pace=timing.finish("trade")
	a.history.append(r)
	a.cash=r.cash
	a.stock=r.rest
	a.sold+=r.sold
	a.sign=a.sign or a.choose
	a.choose=false
	a.phase="receipt"
	save_game()
	play("good" if r.gross>=r.fees else "think")
	return true

func shop_receipt():
	var a=s.shop
	var r=a.history.back()
	page("bw",.38)
	shop_header()
	var p=panel(64,142,698,690)
	tag("Kassenbuch   /   Tag "+str(a.index+1),39,33,600,p)
	txt(str(r.sold)+" Hefte verkauft",37,85,614,66,40,PAPER,"title",p)
	var labels=["Kasse morgens","Standmiete"+(" und Schild" if r.sign else ""),"Druck von "+str(r.buy)+" Heften",str(r.sold)+" Verkäufe zu je "+str(r.price)+" €","Abendkasse"]
	var nums=[r.start,-r.fees,-4*r.buy,r.revenue,r.cash]
	for j in 5:
		var y=174+j*67
		txt(labels[j],40,y,397,59,23,PAPER,"body",p)
		txt(str(nums[j])+" €",438,y,216,59,27,GREEN if j==4 else PAPER,"strong",p,2)
	line(41,436,613,p)
	txt("Rohertrag  ·  "+str(r.sold)+" × "+str(r.price-4)+" € = "+str(r.gross)+" €",40,535,609,49,26,GOLD,"strong",p)
	txt("Nach Standmiete"+(" und Schild" if r.sign else "")+" verbleiben heute "+str(r.gross-r.fees)+" € vor einer möglichen Spende.",40,588,610,72,21,MUTED,"body",p)
	var q=panel(791,142,741,690)
	tag("Greta   /   Ladenschluss",40,33,638,q)
	txt("Was bleibt im Regal?",38,85,666,66,38,PAPER,"title",q)
	txt("Verkauft     "+str(r.sold)+" von "+str(r.want)+" gewünschten Heften",39,166,654,49,24,GREEN,"strong",q)
	gauge(40,224,650,float(r.sold)/r.want,GREEN,q)
	txt("Lager     "+str(r.rest)+" Stück   ·   "+str(4*r.rest)+" € gebunden",39,254,659,50,24,GOLD,"strong",q)
	gauge(40,316,650,float(r.rest)/max(1,r.rest+r.sold),GOLD,q)
	var explain="Alle Kaufwünsche erfüllt. Heute blieb kein Heft übrig."
	if r.lost>0:explain=str(r.lost)+" Personen hätten noch gekauft. Hättest du sie zum selben Preis beliefern können, wären "+str(r.lost*(r.price-4))+" € zusätzlicher Rohertrag möglich gewesen."
	if r.rest>0:explain="Alle Kaufwünsche erfüllt. Der Vorrat wurde schon bezahlt. Sein Wert ist noch im Lager und fehlt dir als Bargeld."
	var last=a.index==4 or a.cash<20
	if last:explain+=" Deine letzten "+str(a.stock)+" Hefte gehen als Spende an die Lernwerkstatt."
	else:
		var next=shop_markets[a.market][a.index+1]
		explain+=" Morgen kannst du höchstens "+str(next[0])+" Hefte drucken. Bei gleichem Preis wollen "+str(next[a.price+1]+(4 if a.sign else 0))+" Personen eines."
	txt(explain,40,354,658,161,22,PAPER,"body",q)
	txt("Gesamt   ·   "+str(a.sold)+" von 123 Heften   /   "+str(a.cash)+" von 425 €",40,523,660,43,20,MUTED,"strong",q)
	btn("Zur Bilanz   ›" if last else "Tag "+str(a.index+2)+" planen   ›",39,587,661,69,shop_next,"gold",24,q,"shop_next")

func shop_next():
	if shop_close_day():shop_view()

func shop_close_day():
	var a=s.shop
	if a.phase!="receipt":return false
	if a.index==4 or a.cash<20:
		a.phase="end"
		a.games+=1
		a.won=a.sold>=shop_sales and a.cash>=shop_goal and a.index==4
		a.donation=a.stock
		a.stock=0
		a.best=max(a.best,a.cash)
		if a.won:
			a.wins+=1
			sparkle=1.65
			play("gate")
	else:
		a.phase="open"
		a.index+=1
		a.buy=0
	save_game()
	return true

func shop_end():
	var a=s.shop
	page("fest" if a.won else "bw",.25)
	shop_header()
	var p=panel(73,134,1454,703)
	tag("Bilanz   /   Spiel "+str(a.games)+"    ·    Fiktiver Betrieb ohne Steuern    ·    Kein Prüfungsnachweis",39,24,1360,p)
	txt("Das Lichterfest ist finanziert!" if a.won else ("Die nächste Standmiete fehlt." if a.index<4 else "Ein neuer Versuch lohnt sich."),38,62,1366,67,39,GOLD if a.won else PAPER,"title",p)
	txt(str(a.sold)+" von 123 Heften verkauft      /      "+str(a.cash)+" von 425 € in der Kasse      /      "+str(a.donation)+" Hefte gespendet",40,131,1369,54,23,GREEN,"strong",p)
	var cols=["Tag","Preis","Gedruckt","Verkauft","Verpasst","Lager","Rohertrag","Kasse"]
	for j in 8:txt(cols[j],29+174*j,198,168,39,19,MUTED,"strong",p,1)
	var gross=0
	var fees=0
	for i in a.history.size():
		var r=a.history[i]
		var y=242+40*i
		fees+=int(r.fees)
		gross+=int(r.gross)
		if i%2==0:box(31,y,1385,38,Color("214247"),CLEAR,7,p)
		var vals=[i+1,r.price,r.buy,r.sold,r.lost,r.rest,r.gross,r.cash]
		for j in 8:txt(str(vals[j])+(" €" if j in [1,6,7] else ""),29+174*j,y,168,38,20,GREEN if j==7 else PAPER,"strong",p,1)
	txt("Start 160 €   +   Rohertrag "+str(gross)+" €   −   Standkosten "+str(fees)+" €   −   Spende zum Einkaufspreis "+str(4*a.donation)+" €   =   "+str(a.cash)+" €",39,452,1370,51,22,GOLD,"strong",p)
	var lesson="Deine Preise decken die Kosten und genügend Menschen haben ein Heft. Teste dieselbe Strategie jetzt an einem anderen Wiener Standort."
	if a.index<4:lesson="Halte nach den Verkäufen mindestens 20 € für den nächsten Morgen frei. Verkaufe Lagerware, bevor du zu viel nachdruckst."
	elif a.sold<shop_sales:lesson="Es fehlten "+str(shop_sales-a.sold)+" Verkäufe. Vergleiche die Nachfrage mit dem Drucklimit des Folgetags. Drucke vor Engpässen auf Vorrat oder senke gezielt den Preis."
	elif a.cash<shop_goal:lesson="Dir fehlen "+str(shop_goal-a.cash)+" €. Prüfe, wo ein höherer Preis genug Käufer behält. Achte auf den Wert der Spende und rechne die Kosten des Schildes mit."
	txt(lesson,39,510,1373,77,22,PAPER,"body",p)
	btn(nav_title(play_origin),40,609,258,64,go.bind(play_origin),"ghost",21,p,"shop_map")
	btn("Gleicher Standort",323,609,445,64,shop_begin.bind(a.market),"teal",22,p,"shop_restart")
	var other=(int(a.market)+1)%3
	btn("Weiter   ·   "+shop_names[other]+"   ›",791,609,619,64,shop_begin.bind(other),"gold",22,p,"shop_change")

func shop_reset():
	page("bw",.56)
	shop_header()
	var p=panel(319,235,962,405)
	txt("Neu beginnen?",38,37,890,69,40,GOLD,"title",p)
	txt("Du startest wieder mit 160 € und leerem Lager an Tag 1. Diese laufende Partie endet ohne Wertung. Bisherige Erfolge bleiben erhalten.",41,120,870,122,24,PAPER,"body",p)
	btn("Weiterspielen",42,280,414,76,shop_view,"teal",23,p,"shop_resume")
	btn("Tag 1 starten",491,280,426,76,shop_begin.bind(s.shop.market),"gold",23,p,"shop_confirm")
