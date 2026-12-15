extends RefCounted

## Derived exclusively from each local name's own best results. Shared
## unlocks, stars, reaction scores and school work never alter the rank.
const L=preload("res://flux/strecken.gd")
const LIMITS=[0,3,9,16,25,36,48]
const BANDS=["Rookie","Spark","Pulse","Vector","Surge","Nova","Zenith"]
const MILESTONES=[250,500,900,1500,2500,4000]

static func row(all,name):
	if not all.has(name):all[name]={"name":name,"levels":[0,0],"distance":[0,0],"points":0,"tier":0,"place":0}
	return all[name]

static func board(records):
	var all={}
	row(all,records.user)
	for i in 2:
		for j in L.LEVELS.size():
			var target=L.settings(j,i==1).par
			var seen={}
			for best in records.tables[i].boards[j]:
				if best.name in seen:continue
				seen[best.name]=true
				var entry=row(all,best.name)
				entry.levels[i]+=2+int(best.ms<=target)
		for best in records.survival[i]:
			var entry=row(all,best.name)
			entry.distance[i]=maxi(entry.distance[i],best.metres)
	for entry in all.values():
		var total=entry.levels[0]+entry.levels[1]
		for metres in entry.distance:
			for mark in MILESTONES:total+=int(metres>=mark)
		entry.points=total
		for i in LIMITS.size():
			if total>=LIMITS[i]:entry.tier=i
	var sorted=all.values()
	sorted.sort_custom(func(a,b):return a.points>b.points if a.points!=b.points else a.name<b.name)
	for i in sorted.size():
		sorted[i].place=sorted[i-1].place if i>0 and sorted[i].points==sorted[i-1].points else i+1
	return {"self":all[records.user],"runners":sorted}

static func launch(m,left,top,width):
	var g=m.g
	var best=board(m.records).self
	var label=g.loc("K    /    Rang")+"   "+BANDS[best.tier].to_upper()+"    "+str(best.points)+"/48"
	g.btn(label,left,top,width,51,m.open_league,"dark",21,null,"flux_league")

static func show(m):
	var g=m.g
	var results=board(m.records)
	var me=results.self
	var p=g.panel(82,51,1436,794)
	g.tag(g.loc("FLUX Run    /    Lokale Liga"),38,25,711,p,g.GREEN)
	g.txt(BANDS[me.tier].to_upper(),31,52,504,105,82,g.PAPER,"race",p)
	g.txt(m.runner_name(me.name)+"    /    %d / 48"%me.points,538,62,468,94,38,g.SUN,"title",p)
	g.btn(g.loc("Zurück    /    Esc"),1105,43,288,72,m.panel.bind(m.league_return),"gold",22,p,"flux_back")
	for i in LIMITS.size():
		var col=g.GREEN if i<=me.tier else g.MUTED
		g.box(40+i*194,160,182,7,col if i<=me.tier else g.BORDER,g.CLEAR,0,p)
		g.txt(BANDS[i]+"    "+str(LIMITS[i]),40+i*194,176,178,39,22,col,"strong",p)
	var title=g.loc("Pro Tempo und Kürzel zählen deine Bestwerte. Levelziel +2, Zielzeit +1. In Endlos je +1 bei 250, 500, 900, 1.500, 2.500 und 4.000 Metern.")
	g.txt(title,42,235,1342,82,24,g.PAPER,"body",p)
	var xs=[18,132,425,663,871,1117]
	var widths=[109,281,221,186,219,168]
	var columns=[g.loc("Platz"),g.loc("Name"),g.loc("Normal"),g.loc("Vollgas"),g.loc("Rang"),g.loc("Punkte")]
	for i in 6:g.tag(columns[i],42+xs[i],332,widths[i],p,g.MUTED)
	var sc=g.scrollarea(39,374,1354,275,maxi(273,results.runners.size()*64),p)
	for i in results.runners.size():
		var entry=results.runners[i]
		var line=g.box(1,64*i,1321,59,g.TEAL if entry.name==me.name else Color("222733"),g.CLEAR,0,sc)
		var values=["%02d"%entry.place,m.runner_name(entry.name),"%d   ·   %d m"%[entry.levels[0],entry.distance[0]],"%d   ·   %d m"%[entry.levels[1],entry.distance[1]],BANDS[entry.tier],str(entry.points)]
		for j in 6:g.txt(values[j],xs[j],1,widths[j],57,24,g.SUN if j==5 else g.PAPER,"strong",line)
	g.txt(g.loc("Normal und Vollgas zeigen Levelpunkte und Bestweite. Wechselt euch mit N ab. Ihr teilt Freischaltungen, jeder behält seinen Rang."),39,672,917,86,21,g.MUTED,"body",p)
	g.btn(g.loc("N    /    Kürzel wechseln"),996,677,391,73,m.panel.bind("name"),"teal",22,p,"flux_name")
