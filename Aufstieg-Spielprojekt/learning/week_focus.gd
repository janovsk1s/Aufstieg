extends RefCounted

## Same choice rules as tools/readiness/weekly.py. Only use numeric topic
## references from the optional local snapshot. Re-read mocks from the save.
const Rules=preload("res://learning/mock_evidence.gd")
const AREAS=["ma","de","en","bw"]
const BASIS={
 "lost":["Punkteverlust","lost marks"],"grid":["Raster","rubric"],
 "review":["Rückmeldung","review"],"probe":["Abruffehler","missed probe"],
 "first":["Erstfehler","first miss"],"old":["Altfall prüfen","old lead"],
 "test":["Testen","diagnostic"],"revisit":["Wiederholen","revisit"]
}
const PRINT_DIR="output/pdf/FLUX-Weeks"
static var content={}

static func data():
	if not content:content=JSON.parse_string(FileAccess.get_file_as_string("res://learning/weeks.json"))
	return content

static func directory():
	var base=OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://../")
	return base.path_join(PRINT_DIR)

static func legal(c):
	return Rules.whole(c) and c>=0 and c<93

static func parse(raw,today):
	var parser=JSON.new()
	if parser.parse(raw)!=OK or not parser.data is Dictionary:return {}
	var source=parser.data
	if not Rules.whole(source.get("v")) or source.v!=1:return {}
	var day=source.get("as_of")
	if not day is String or day.length()!=10 or day>today or day[4]!="-" or day[7]!="-":return {}
	for i in [0,1,2,3,5,6,8,9]:
		if day[i] not in "0123456789":return {}
	if int(day.substr(5,2)) not in range(1,13) or int(day.right(2)) not in range(1,32):return {}
	if Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(day+"T12:00:00"))!=day:return {}
	var input=source.get("practice")
	if not input is Dictionary:return {}
	var out={"leads":[],"old":[],"tested":[],"as_of":day}
	for key in ["leads","old","tested"]:
		var ids=input.get(key)
		if not ids is Array or ids.size()>93:return {}
		for item in ids:
			if key=="leads":
				if not item is Array or item.size()!=2 or not legal(item[0]) or item[1] not in ["probe","first"]:return {}
				out[key].append([int(item[0]),item[1]])
			else:
				if not legal(item):return {}
				out[key].append(int(item))
	return out

static func snapshot(g):
	var path=directory().path_join("focus-v1.json")
	if g.auto or not FileAccess.file_exists(path):return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>64000:return {}
	return parse(file.get_as_text(),g.day)

static func latest(g,key,grid=false):
	var result={}
	for row in g.hall_results(key):
		if grid and (not row.has("math_marks") or not data().links.has(row.title)):continue
		if not result or row.day>result.day:result=row
	return result

static func paper_signals(g):
	var db=data()
	var result={"ma":[],"de":[],"en":[],"bw":[]}
	var mark=latest(g,"M",true)
	if mark:
		var miss={}
		var slot=0
		for row in mark.math_marks:
			for value in row:
				var c=int(db.links[mark.title][slot])
				slot+=1
				if value!="1":miss[c]=miss.get(c,0)+(1 if value=="H" else 2)
		while miss:
			var first=miss.keys()[0]
			for cat in miss:
				if miss[cat]>miss[first]:first=cat
			result.ma.append([first,"lost"])
			miss.erase(first)
	var sheet=latest(g,"D")
	if sheet:
		for level in [0,1]:
			for i in 4:
				if mini(int(sheet.rubric[0][i]),int(sheet.rubric[1][i]))==level:result.de.append([int(db.rubric[i]),"grid"])
	for k in db.flags:
		var flags=latest(g,k).get("flags",[])
		if not flags is Array or flags.size()!=3:continue
		if flags.any(func(v):return typeof(v)!=TYPE_BOOL):continue
		var area={"DM":"de","E":"en"}.get(k,"bw")
		for i in 3:
			if not flags[i]:result[area].append([int(db.flags[k][i]),"review"])
	return result

static func picks(g,index,practice,exam):
	var db=data()
	var out={}
	for area in AREAS:
		var taken={}
		out[area]=[]
		var choices=exam[area].duplicate()
		choices.append_array(practice.get("leads",[]))
		var old=practice.get("old",[])
		if index<3:
			var lead_skills=choices.map(func(v):return db.topics[v[0]].skill)
			for c in old:
				if g.syllabus[c].f==area and db.topics[c].skill not in lead_skills:
					choices.append([c,"old"])
					break
		var measured=practice.get("tested",[]).map(func(c):return db.topics[c].skill)
		for c in db.calendar[index].picks[area]:
			var reason="old" if int(c) in old else "test"
			choices.append([int(c),"revisit" if db.topics[int(c)].skill in measured else reason])
		for candidate in choices:
			var c=candidate[0]
			var skill=db.topics[c].skill
			if g.syllabus[c].f!=area or taken.has(skill):continue
			taken[skill]=true
			out[area].append(candidate)
			if out[area].size()==3:break
	return out

static func week(g):
	return clampi(floori((g.stamp-g.dnum(data().calendar[0].monday))/7.0)+g.week_offset,0,data().calendar.size()-1)

static func show(g,index=-1):
	var db=data()
	var en=int(g.english)
	var i=week(g) if index<0 else mini(index,db.calendar.size()-1)
	var entry=db.calendar[i]
	var practice=snapshot(g)
	var chosen=picks(g,i,practice,paper_signals(g))
	var monday=g.dnum(entry.monday)
	var p=g.plan_nav()
	var prev=g.btn("‹",30,22,59,50,show.bind(g,maxi(i-1,0)),"ghost" if i else "off",24,p,"prev_focus")
	g.txt(g.nice(entry.monday)+" – "+g.nice(g.dt(monday+6)),102,20,307,54,22,g.GOLD,"strong",p,1)
	var more=i+1<db.calendar.size()
	var nxt=g.btn("›",425,22,59,50,show.bind(g,i+1),"ghost" if more else "off",24,p,"next_focus")
	prev.disabled=i==0
	nxt.disabled=not more
	g.txt(entry.event[en],513,15,960,65,25,g.PAPER,"strong",p)
	g.txt(entry.action[en],32,80,1446,80,22,g.PAPER,"body",p)
	g.line(33,164,1445,p)
	for j in 4:
		var area=AREAS[j]
		var y=181+98*j
		g.txt(g.subject_name(area),32,y,195,84,24,g.ACC[area],"strong",p)
		for slot in 3:
			var v=chosen[area][slot]
			var cat=v[0]
			var item=db.topics[cat]
			var b=g.btn("",234+418*slot,y,406,85,g.open_week.bind(area,[g.syllabus[cat]]),"ghost",20,p,"pick_"+area+str(slot))
			g.txt(str(slot+1)+"   "+item.label[en],15,3,377,41,21,g.PAPER,"strong",b)
			g.txt(item.skill+"     /     "+BASIS[v[1]][en],16,44,375,33,18,g.GOLD if v[1] in ["grid","lost","review","probe","first"] else g.MUTED,"body",b)
	var reason=["Vorschläge · pro freiem Tag nur eine volle Probe. Offene Themen sind keine gemessenen Schwächen.",
		"Provisional · one full mock per free day. Untested topics are diagnostic suggestions."][en]
	if i>=21:reason=["Mathe nur bei Bedarf für die Kompensation. Mündliche Teile zuerst. Termine bei VBS prüfen.",
		"Maths only for compensation if needed. Prioritise the remaining oral exams. Check dates with VBS."][en]
	g.txt(reason,36,575,1441,51,21,g.PAPER,"strong",p)
	var info=["Proben aktuell · Übungsdaten und PDF über FLUX-Readiness.cmd aktualisieren.","Live mocks · refresh practice data and PDFs via FLUX-Readiness.cmd."][en]
	if practice:info+=[" Stand "," As of "][en]+g.nice(practice.as_of)
	g.txt(info,36,634,771,91,19,g.MUTED,"body",p)
	var path=directory().path_join("FLUX-"+entry.monday+".pdf")
	if FileAccess.file_exists(path):
		g.btn(["Wochenblatt   /   PDF","Week sheet   /   PDF"][en],831,644,316,68,printed.bind(g,path),"teal",20,p,"focus_print")
	g.btn(g.loc("Zum Prüfsaal   ›"),1164,644,313,68,g.go.bind("exam"),"gold",21,p,"exam")
	if g.keys.keyboard:g.keys.select(g.hooks.pick_ma0)

static func printed(g,path):
	if not g.auto and FileAccess.file_exists(path):OS.shell_open(path)
