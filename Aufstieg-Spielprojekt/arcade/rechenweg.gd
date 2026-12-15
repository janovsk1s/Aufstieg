extends RefCounted

## Each explanation belongs to the actual operands the player saw.
## Never generate a fresh question when a stored flight is opened.
const Math=preload("res://arcade/rechnen.gd")

const Language=preload("res://i18n/language.gd")

# Stored questions use the original prompt to identify a variant. Only
# translate the text presented to the player, including older flight logs.
static func prompt(row,lang):
	var prefix="Steigung bei x = "
	if row.ask.begins_with(prefix):return lang.text(prefix)+row.ask.trim_prefix(prefix)
	return lang.text(row.ask)

static func formula(row,lang):
	return row.form.replace(" von "," of ").replace(" %","%") if lang.english else row.form

static func n(x):
	return Math.number(x).replace("-","−")

static func direction(y,lang):
	return lang.text("nach unten") if y<0 else lang.text("nach oben")

static func slope(row):
	return int(row.type)==7 and row.ask=="Mittlere Steigung"

static func operands(row):
	var data=row.get("numbers",[])
	if data.size()>=4:return data.map(func(v):return int(v))
	# Previous versions kept only the visible equation. Recover a slope
	# from the displayed Δx and the original signed result.
	if slope(row):
		var dx=str(row.form).get_slice("Δx = ",1).to_int()
		if dx in range(2,6):return [dx,int(row.value),0,0]
	return []

static func quick(row,lang=Language.new()):
	var d=operands(row)
	if d.is_empty():
		return "Check the original calculation. The answer is "+n(row.value)+"." if lang.english else row.why
	if not slope(row):
		if not lang.english:return row.why
		var lines=steps(row,lang)
		if lines.size()!=3:return n(row.value)
		# Use the same intermediate results as the full worked solution.
		match int(row.type):
			1,2:return lines[0][0]+"    /    "+lines[1][0]+"    /    "+lines[2][0]
			3,4:return lines[1][1]+"  "+lines[1][0]+".  "+lines[2][0]+"."
			5:return lines[0][0]+".  "+lines[1][0]+".  "+lines[2][0]+"."
			6:return lines[0][0]+".  "+lines[1][0]+".  "+lines[2][0]+"."
			7:return "Differentiate first. "+lines[1][0]+".  "+lines[2][0]+"."
		return n(row.value)
	var run=d[0]
	var rate=d[1]
	var rise=rate*run
	var sign_hint=lang.text("Negativ geteilt durch positiv ergibt negativ.") if rate<0 else lang.text("Die Gerade steigt, also ist die Steigung positiv.")
	if str(row.typed).is_valid_int() and int(row.typed)==-rate:
		sign_hint=lang.text("Der Betrag stimmt. ")+(lang.text("Eine fallende Gerade hat ein Minus.") if rate<0 else lang.text("Eine steigende Gerade hat ein Plus."))
	return lang.text("%d nach rechts, %d %s. Pro Schritt nach rechts %s y um %d. %s")%[run,absi(rise),direction(rate,lang),lang.text("fällt") if rate<0 else lang.text("steigt"),absi(rate),sign_hint]

static func steps(row,lang=Language.new()):
	var d=operands(row)
	var result=n(int(row.value))
	if d.is_empty():
		return [[lang.text("Gesucht"),prompt(row,lang)+"   /   "+formula(row,lang)],[lang.text("So rechnest du"),quick(row,lang)],[lang.text("Prüfe deine Eingabe"),lang.text("Vergleiche jeden Schritt mit deiner Rechnung. Die Lösung ist ")+result+"."]]
	var a=d[0]
	var b=d[1]
	var c=d[2]
	var mode=d[3]
	match int(row.type):
		1:
			var tens=roundi(b/10.)*10
			var diff=b-tens
			var first=a+tens
			var head=lang.text("Starte bei ")+n(a)
			var move=lang.text("Minusbeträge führen nach links, Plusbeträge nach rechts.")
			if tens:
				head=n(a)+Math.term(tens)+" = "+n(first)
				move=lang.text("Runde die zweite Zahl auf Zehner. ")+n(b)+lang.text(" ist ")+n(tens)+(Math.term(diff) if diff else "")+"."
			var next=n(first)+Math.term(diff)+" = "+n(a+b)
			var why=(lang.text("Gehe noch 1 Schritt ") if absi(diff)==1 else lang.text("Gehe die restlichen ")+n(absi(diff))+lang.text(" Schritte "))+(lang.text("nach links.") if diff<0 else lang.text("nach rechts."))
			if diff==0:
				next=n(a)+Math.term(b)+" = "+n(a+b)
				why=lang.text("Der zweite Betrag ist schon ein voller Zehner. Es bleibt kein Rest.")
			if c:return [[head,move],[next,why],[n(a+b)+Math.term(c)+" = "+result,lang.text("Jetzt verrechnest du noch den letzten Betrag.")]]
			return [[head,move],[next,why],[result+Math.term(-b)+" = "+n(a),lang.text("Die Umkehrung bringt dich zurück zur ersten Zahl.")]]
		2:
			if mode==1:
				return [[lang.text("In gleich große Gruppen teilen"),lang.text("Wie viele Gruppen mit je ")+n(b)+lang.text(" passen in ")+n(a*b)+"?"],[n(a*b)+" ÷ "+n(b)+" = "+result,lang.text("Jede Reihe im Bild ist eine Gruppe. Zähle die Reihen.")],[result+" × "+n(b)+" = "+n(a*b),lang.text("Die Gegenprobe ergibt wieder die Gesamtzahl.")]]
			var split=10 if b>10 else (5 if b>5 else 1)
			return [[n(a)+" × "+n(split)+" = "+n(a*split),lang.text("Zerlege die ")+n(b)+lang.text(" Spalten in zwei einfache Teile. Zähle zuerst den hellen Teil.")],[n(a)+" × "+n(b-split)+" = "+n(a*(b-split)),lang.text("Jede der übrigen Spalten enthält ebenfalls ")+n(a)+lang.text(" Punkte.")],[n(a*split)+" + "+n(a*(b-split))+" = "+result,lang.text("Die beiden Teile ergeben zusammen das ganze Feld.")]]
		3:
			var reverse=row.ask=="Grundwert x"
			var one=n(b/100.)
			if lang.english:one=one.replace(",",".")
			return [[lang.text("100 % sind das Ganze"),n(a)+lang.text(" % bedeutet ")+n(a)+lang.text(" von 100 gleich großen Teilen.")],[(n(c)+" ÷ "+n(a) if reverse else n(b)+" ÷ 100")+" = "+one,lang.text("Teile den bekannten Wert durch seine Prozentzahl. So findest du 1 %.")],[one+" × "+("100" if reverse else n(a))+" = "+result,lang.text("Gesucht ist das Ganze, also 100 %.") if reverse else lang.text("Nimm den Wert von 1 % genau %s-mal.").replace("%s",n(a))]]
		4:
			var reverse=row.ask=="Ganzes x"
			return [[n(a)+lang.text(" von ")+n(b)+lang.text(" Teilen"),lang.text("Der Nenner unten sagt, wie viele gleich große Teile es gibt. Der Zähler oben gibt den Anteil an.")],[(n(a*c)+" ÷ "+n(a) if reverse else n(b*c)+" ÷ "+n(b))+" = "+n(c),lang.text("Teile den bekannten Wert durch die Anzahl seiner Teile.")],[n(c)+" × "+n(b if reverse else a)+" = "+result,lang.text("Für das Ganze brauchst du alle Teile.") if reverse else lang.text("Nimm so viele Teile, wie der Zähler angibt.")]]
		5:
			var other=(a-c)*int(row.value)+b
			var left=n(a-c)+"x"
			return [[left+Math.term(b)+" = "+n(other),lang.text("Ziehe ")+n(c)+lang.text("x auf beiden Seiten ab. So bleibt x nur links.") if c else lang.text("Die Gleichung ist wie eine Waage. Rechne links und rechts immer dasselbe.")],[left+" = "+n(other)+Math.term(-b)+" = "+n(other-b),(lang.text("Ziehe %s ab.")%n(b) if b>0 else lang.text("Addiere ")+n(-b)+".")+lang.text(" Dann steht links nur noch das Vielfache von x.")],["x = "+n(other-b)+" ÷ "+n(a-c)+" = "+result,lang.text("Teile beide Seiten durch die Zahl vor x.")]]
		6:
			if row.ask=="Punkt vor Strich":
				return [[lang.text("Punkt vor Strich"),lang.text("Ohne Klammern hat die Multiplikation Vorrang vor der Addition.")],[n(b)+" × "+n(c)+" = "+n(b*c),lang.text("Multipliziere zuerst die beiden Zahlen neben dem Malzeichen.")],[n(a)+" + "+n(b*c)+" = "+result,lang.text("Jetzt addierst du die erste Zahl.")]]
			var extra=int(row.value)-c*(a+b)
			var ending=[n(c*(a+b))+Math.term(extra)+" = "+result,lang.text("Rechne zum Schluss den Betrag hinter der Klammer ein.")] if extra else [lang.text("Gegenprobe durch Ausmultiplizieren"),n(c*a)+Math.term(c*b)+lang.text(" ergibt ebenfalls ")+result+"."]
			return [[n(a)+Math.term(b)+" = "+n(a+b),lang.text("Die Klammer kommt zuerst. Ihr Ergebnis ist ein einziger Faktor.")],[n(c)+" × ("+n(a+b)+") = "+n(c*(a+b)),lang.text("Multipliziere den gesamten Klammerwert mit der Zahl davor.")],ending]
		7:
			if slope(row):
				var steps_text=lang.text("1 Schritt") if absi(b)==1 else n(absi(b))+lang.text(" Schritte")
				return [["Δx = "+n(a)+"     Δy = "+n(a*b),lang.text("Δ bedeutet Änderung. Gehe ")+n(a)+lang.text(" Schritte nach rechts und ")+n(absi(a*b))+" "+direction(b,lang)+"."],[lang.text("Steigung = Δy ÷ Δx"),lang.text("Wie stark ändert sich y pro Schritt nach rechts? Teile die Höhenänderung durch die Anzahl der Schritte.")],[n(a*b)+" ÷ "+n(a)+" = "+result,lang.text("Pro Schritt nach rechts geht es ")+steps_text+" "+direction(b,lang)+". "+(lang.text("Darum ist die Steigung negativ.") if b<0 else lang.text("Darum ist die Steigung positiv."))]]
			return [[lang.text("Die Ableitung gibt die Steigung an"),lang.text("Aus x² wird 2x, aus x wird 1. Die Zahlen vor den Potenzen bleiben als Faktoren erhalten.")],["f′(x) = "+n(a*2)+"x"+Math.term(b),lang.text("Leite beide Terme getrennt ab. Setze erst danach den Wert für x ein.")],["f′("+n(c)+") = "+n(a*2)+" × ("+n(c)+")"+Math.term(b)+" = "+result,lang.text("Diese Zahl ist die Steigung der Tangente an der Stelle x = ")+n(c)+"."]]
	return []

static func lesson_for(row):
	if int(row.type)==7:return "19" if slope(row) else "29"
	return ["m1","m2","m3","4","m4","9","m6"][clampi(int(row.type),0,6)]

static func show(g,row,back,next,label,apply):
	var p=g.box(104,62,1392,776,Color("11141dfc"),g.CLEAR,0)
	g.box(0,0,9,776,g.SUN,g.CLEAR,0,p)
	g.tag(g.loc("Rechenweg     /     ")+g.loc(Math.TRACKS[int(row.type)]),48,28,817,p,g.SUN)
	g.btn("Academy    /    L    ›",1038,14,304,52,g.academy.flight_lesson.bind(g,lesson_for(row)),"ghost",21,p,"why_lesson")
	g.txt(prompt(row,g.lang)+"     /     "+formula(row,g.lang),46,68,1304,92,47,g.PAPER,"title",p)
	g.line(48,173,1296,p)
	var panel=g.box(47,207,538,422,Color("202834"),g.CLEAR,0,p)
	var data=operands(row)
	var title=g.loc("Deine Rechnung")
	var caption=g.loc("Ergebnis     ")+n(int(row.value))
	if data.size()==4:
		match int(row.type):
			1:
				title=g.loc("In Schritten rechnen")
				caption=g.loc("Links geht es abwärts, rechts aufwärts.")
			2:
				title=g.loc("Gleich große Gruppen")
				caption=g.loc("%d Reihen mit je %d Punkten")%[data[0],data[1]]
			3:
				title=g.loc("Der markierte Anteil")
				caption=g.loc("%d %% von %d sind %d")%[data[0],data[1],data[2]]
			4:
				title=g.loc("Gleich große Teile")
				caption=g.loc("%d/%d von %d sind %d")%[data[0],data[1],data[1]*data[2],data[0]*data[2]]
			5:
				title=g.loc("Setze x = %s ein")%n(row.value)
				caption=g.loc("Beide Seiten ergeben denselben Wert.")
			6:
				title=g.loc("Reihenfolge")
				caption=g.loc("Erst Klammern, dann Punkt vor Strich.")
			7:
				title=g.loc("Steigungsdreieck") if slope(row) else g.loc("Kurve und Tangente")
				caption=(g.loc("Fallende Gerade") if data[1]<0 else g.loc("Steigende Gerade")) if slope(row) else g.loc("Die Tangente berührt die Kurve bei x = ")+n(data[2])+"."
	g.tag(title,23,17,492,panel,g.GREEN)
	g.txt(caption,19,350,502,60,21,g.PAPER,"strong",panel,1)
	var art=Control.new()
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.place(art,19,55,500,292,panel)
	art.draw.connect(diagram.bind(art,g,row,data))
	var lines=steps(row,g.lang)
	for i in lines.size():
		var y=202+i*147
		var dot=g.box(626,y+10,46,46,g.SUN if i==2 else g.BORDER,g.CLEAR,0,p)
		g.txt(str(i+1),0,-1,46,46,27,g.INK if i==2 else g.PAPER,"title",dot,1)
		g.txt(lines[i][0],691,y,650,59,32,g.SUN if i==2 else g.PAPER,"title",p)
		g.txt(lines[i][1],692,y+58,648,79,22,g.PAPER,"body",p)
	g.btn(g.loc("Zurück   /   Esc"),47,666,297,71,back,"ghost",23,p,"why_back")
	g.btn(g.loc("Im Alltag    /    A"),359,666,361,71,apply,"teal",24,p,"why_apply")
	g.btn(label,735,666,608,71,next,"gold",23,p,"why_next")

static func word(art,g,x,y,text,px,color):
	var font=g.face.strong
	var span=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	art.draw_string(font,Vector2(x-span*.5,y+px*.35),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

static func diagram(art,g,row,data):
	if data.is_empty():
		word(art,g,250,109,formula(row,g.lang),27,g.PAPER)
		word(art,g,250,199,n(int(row.value)),53,g.SUN)
		return
	var a=data[0]
	var b=data[1]
	var c=data[2]
	var mode=data[3]
	var value=int(row.value)
	match int(row.type):
		1:
			var stops=[a,a+b]
			if c:stops.append(value)
			var xmin=stops.min()
			var scale_x=370./maxi(1,stops.max()-xmin)
			var origin=Vector2(65,145)
			art.draw_line(Vector2(24,145),Vector2(476,145),g.BORDER,3.,true)
			for i in stops.size()-1:
				var pos=origin+Vector2((stops[i]-xmin)*scale_x,0.)
				var end=origin+Vector2((stops[i+1]-xmin)*scale_x,0.)
				var height=-57. if i==0 else 57.
				var col=g.GREEN if i==0 and c else g.SUN
				var path=PackedVector2Array([pos,pos+Vector2(0,height),end+Vector2(0,height),end])
				art.draw_polyline(path,col,3.,true)
				art.draw_circle(end,6.,col,true,-1.,true)
				var amount=stops[i+1]-stops[i]
				var marker=end+Vector2(0,height)
				var t=signi(amount)
				art.draw_polyline(PackedVector2Array([marker+Vector2(-10*t,-7),marker,marker+Vector2(-10*t,7)]),col,3.,true)
				word(art,g,(end.x+pos.x)/2.,145.+height*1.52,Math.term(amount).strip_edges(),24,col)
			word(art,g,origin.x+(a-xmin)*scale_x+26*signi(b),121,n(a),20,g.PAPER)
			word(art,g,origin.x+(value-xmin)*scale_x-29*signi(c if c else b),170,n(value),22,g.SUN)
		2:
			var stride=minf(445./b,262./a)
			var split=10 if b>10 else (5 if b>5 else 1)
			for i in a:
				for j in b:
					var hue=(g.SUN if j<split else g.GREEN) if mode==0 else (g.SUN if i%2==0 else g.GREEN)
					art.draw_circle(Vector2(250.+(j-(b-1)*.5)*stride,146.+(i-(a-1)*.5)*stride),stride*.33,hue,true,-1.,true)
		3,4:
			var percent=int(row.type)==3
			var total=100 if percent else b
			var amount=a
			var cols=10 if percent else b
			var stride=24. if percent else 448./cols
			var tall=24. if percent else 118.
			for i in total:
				var pos=Vector2(250.+(i%cols-cols*.5)*stride,146.+(int(i/cols)-(5. if percent else .5))*tall)
				art.draw_rect(Rect2(pos+Vector2(1,1),Vector2(stride-3,tall-3)),g.SUN if i<amount else Color("4a5b70"))
				if not percent:word(art,g,pos.x+stride*.5,146,n(c),20,g.INK if i<amount else g.PAPER)
			if not percent:word(art,g,250,46,g.loc("Ganzes    ")+n(b*c),23,g.PAPER)
		5:
			var right=(a-c)*value+b
			var lhs=n(a)+" × ("+n(value)+")"+Math.term(b)
			var rhs=n(c)+" × ("+n(value)+")"+Math.term(right) if c else n(right)
			for side in 2:
				var mid=122+256*side
				word(art,g,mid,50,[g.loc("Links"),g.loc("Rechts")][side],21,g.MUTED)
				word(art,g,mid,106,[lhs,rhs][side],21,g.PAPER)
				art.draw_line(Vector2(mid-101,148),Vector2(mid+101,148),g.GREEN,4.)
				word(art,g,mid,197,n(a*value+b),39,g.SUN)
			word(art,g,250,197,"=",34,g.PAPER)
		6:
			var mul=row.ask=="Punkt vor Strich"
			var first=n(b)+" × "+n(c) if mul else "("+n(a)+Math.term(b)+")"
			var extra=value-c*(a+b)
			word(art,g,250,64,first+" = "+n(b*c if mul else a+b),30,g.GREEN)
			var second=n(a)+Math.term(b*c) if mul else n(c)+" × ("+n(a+b)+")"+(Math.term(extra) if extra else "")
			word(art,g,250,145,second,28,g.PAPER)
			word(art,g,250,227,"= "+n(value),45,g.SUN)
		7:
			if slope(row):draw_steps(art,g,a,b)
			else:tangent(art,g,a,b,c)

static func draw_steps(art,g,dx,rate):
	# A metre on either axis must look equally long. Keep a value table
	# beside steep lines so all intermediate values remain legible.
	var positive=rate>0
	var unit=208./(dx*absi(rate))
	var origin=Vector2(133.-dx*unit*.5,250 if positive else 42)
	var step=Vector2(unit,-rate*unit)
	var end=origin+step*dx
	var elbow=Vector2(end.x,origin.y)
	var ink=Color("394451")
	for i in dx+1:
		var point=origin+step*i
		art.draw_line(Vector2(origin.x,point.y),Vector2(end.x,point.y),ink,1.8,true)
		art.draw_line(Vector2(point.x,origin.y),Vector2(point.x,end.y),ink,1.8,true)
	art.draw_dashed_line(origin,elbow,g.MUTED,2.,6.)
	art.draw_dashed_line(elbow,end,g.MUTED,2.,6.)
	for i in dx:
		var point=origin+step*i
		art.draw_polyline(PackedVector2Array([point,point+Vector2(step.x,0),point+step]),g.GREEN,minf(3.2,unit*.44),true)
	art.draw_line(origin,end,g.SUN,3.,true)
	for i in dx+1:
		var point=origin+step*i
		art.draw_circle(point,5.,g.INK,true,-1.,true)
		art.draw_circle(point,3.8,g.SUN,true,-1.,true)
	word(art,g,133,273 if positive else 19,"Δx = "+n(dx),21,g.PAPER)
	word(art,g,133,19 if positive else 273,"Δy = "+n(rate*dx),21,g.GREEN)
	art.draw_line(Vector2(267,7),Vector2(267,286),g.BORDER,2.)
	word(art,g,326,23,"x",24,g.PAPER)
	word(art,g,432,23,"y",24,g.GREEN)
	art.draw_line(Vector2(285,43),Vector2(485,43),g.BORDER,2.)
	for i in dx+1:
		var y=67.+i*198./dx
		var col=g.SUN if i==dx else g.PAPER
		word(art,g,326,y,n(i),23,col)
		word(art,g,432,y,n(i*rate),23,g.SUN if i==dx else g.GREEN)

static func tangent(art,g,a,b,c):
	var slope_at=2*a*c+b
	var span=maxf(1.,absf(slope_at)*.74/a)
	var scale_y=112./(a*span*span+absf(slope_at)*span)
	var center=Vector2(250,158)
	var curve=PackedVector2Array()
	for i in 121:
		var dx=(i-60)*span/60.
		curve.append(center+Vector2((i-60)*3.55,-(a*dx*dx+slope_at*dx)*scale_y))
	art.draw_polyline(curve,g.GREEN,4.,true)
	var v=Vector2(213,-slope_at*span*scale_y)
	art.draw_line(center-v,center+v,g.SUN,3.5,true)
	art.draw_circle(center,7.,g.PAPER,true,-1.,true)
	word(art,g,250,260,"x = "+n(c)+"     /     f′(x) = "+n(slope_at),23,g.SUN)
