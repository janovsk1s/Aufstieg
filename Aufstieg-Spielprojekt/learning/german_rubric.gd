extends RefCounted

## Transcribe a marked external paper. The learner supplies the overall
## assessment. Only the evaluator can decide weighting or compensation.
const GUIDE="https://www.matura.gv.at/index.php?eID=dumpFile&t=f&f=6826&token=27eb707b451005bddd8d60d954be55067e81ae00"
const DIMENSIONS=["Inhalt","Textstruktur","Stil und Ausdruck","Sprachrichtigkeit"]

static func levels(record):
	return record.get("rubric",[[-1,-1,-1,-1],[-1,-1,-1,-1]])

static func rated_count(marks):
	var n=0
	for part in marks:
		for v in part:
			if int(v) in range(5):n+=1
	return n

static func groups(marks):
	# A weak language dimension in only one text calls for an external
	# judgment of possible compensation. Never average across the texts.
	var areas=[]
	for part in marks:areas.append(mini(int(part[0]),int(part[1]))>0)
	var a=mini(int(marks[0][2]),int(marks[0][3]))>0
	var b=mini(int(marks[1][2]),int(marks[1][3]))>0
	areas.append(2 if a and b else (1 if a or b else 0))
	return areas

static func consistent(record):
	var marks=levels(record)
	if rated_count(marks)!=8:return false
	if int(record.grade)!=1:return true
	var area=groups(marks)
	if not area[0] or not area[1] or area[2]==0:return false
	return area[2]==2 or record.get("compensation",false)

static func reserve(record):
	var marks=levels(record)
	return marks[0].min()>=2 and marks[1].min()>=2

static func summary(g,marks):
	if rated_count(marks)!=8:return g.loc("Für jeden Text zählen Inhalt und Aufbau getrennt. Prüfe Stil und Sprachrichtigkeit in beiden Texten.")
	var areas=groups(marks)
	var parts=[]
	for i in 2:
		parts.append("K%d   "%(i+1)+(g.loc("erfüllt") if areas[i] else g.loc("überarbeiten")))
	parts.append("K3   "+[g.loc("Sprache überarbeiten"),g.loc("Ausgleich bei klarer Stärke extern prüfen"),g.loc("Sprache erfüllt")][areas[2]])
	return "    /    ".join(parts)

static func show(g,focus=""):
	var record=g.s.exam.D
	var marks=levels(record)
	g.hall_top(g.loc("Deutsch   /   Raster"))
	g.txt(g.loc("Übertrage die Beurteilung einer vollständigen Klausur. Die Einträge sind deine Angaben. Die Prüfenden entscheiden über das Ergebnis."),48,118,1491,74,24,g.PAPER,"strong")
	var scale=g.loc("0  verfehlt    /    1  überwiegend    /    2  ganz    /    3  darüber    /    4  weit darüber")
	for side in 2:
		var p=g.box(48+758*side,213,740,420,Color("20242c"),g.CLEAR,3)
		g.tag(g.loc("Text")+" "+str(side+1),24,19,685,p,g.ACC.de)
		g.txt(scale,24,53,695,54,18,g.MUTED,"strong",p)
		for index in 4:
			g.txt(g.loc(DIMENSIONS[index]),24,113+74*index,233,62,21,g.PAPER,"strong",p)
			for value in 5:
				var chosen=int(marks[side][index])==value
				var kind=("bad" if value==0 else "teal") if chosen else "dark"
				var key="rating%d_%d_%d"%[side,index,value]
				g.btn(str(value),260+93*value,113+74*index,85,62,select.bind(g,side,index,value,key),kind,23,p,key)
	g.txt(summary(g,marks),49,656,731,87,21,g.PAPER,"strong")
	if rated_count(marks)==8 and groups(marks)[2]==1:
		var yes=record.get("compensation",false)
		g.btn(("✓    " if yes else "○    ")+g.loc("Die Korrektur bestätigt den Ausgleich in K3 durch den deutlich positiven anderen Text."),807,650,742,96,compensate.bind(g),"teal" if yes else "ghost",21,null,"compensate")
	else:
		g.txt(g.loc("Für die spielinterne Reserve müssen alle acht Werte mindestens 2 sein. Das ist eine eigene Trainingsgrenze."),810,653,730,89,21,g.MUTED)
	g.btn(g.loc("Beurteilungsanleitung")+"   ↗",49,774,535,76,g.link_to.bind(GUIDE),"ghost",23,null,"official_rubric")
	g.btn(g.loc("Zur Auswertung   /   %d von 8")%rated_count(marks),797,774,752,76,g.hall_grade,"gold",24,null,"return_grade")
	if g.keys.keyboard:g.keys.select(g.hooks[focus] if focus in g.hooks else g.hooks.rating0_0_0)

static func select(g,side,index,value,key):
	var record=g.s.exam.D
	record.rubric=levels(record)
	record.rubric[side][index]=value
	record.compensation=false
	g.save_game()
	g.no_anim=true
	show(g,key)

static func compensate(g):
	var record=g.s.exam.D
	record.compensation=not record.get("compensation",false)
	g.save_game()
	g.no_anim=true
	show(g,"compensate")

static func report(g,record):
	var lines=[summary(g,levels(record))]
	for i in 2:
		var part=[]
		for j in 4:
			var n=int(record.rubric[i][j])
			part.append(g.loc(DIMENSIONS[j])+" "+(str(n) if n>=0 else "—"))
		lines.append(g.loc("Text")+" "+str(i+1)+"    /    "+", ".join(part))
	if record.get("compensation",false):lines.append(g.loc("Ausgleich laut Korrektur bestätigt."))
	return "\n".join(lines)
