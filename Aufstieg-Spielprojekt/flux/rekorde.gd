extends RefCounted

## Independent local profile. No references to the lessons, their save file,
## the spaced repetition schedule or the courier's current checkpoint.
const Routes=preload("res://flux/strecken.gd")
const Waves=preload("res://flux/wellen.gd")
const MAX_NAMES=50
var path=""
var user="GAST"
var unlocked=0
var stars=[]
var boards=[]
var ok=true
var restored=false
var show_echo=true
var turbo=false
var tables=[]
var survival=[[],[]]
var openings=[]
var old_boards=[]
var old_stars=[]
const SHORT_METRES=[436,478,548,613,412,1164]

static func clean_name(raw:String) -> String:
	var name=""
	for ch in raw.strip_edges().to_upper():
		var cp=ch.unicode_at(0)
		if cp<32 or (cp>=127 and cp<160) or ch in ["/","\\"]:continue
		if ch==" " and name.ends_with(" "):continue
		name+=ch
		if name.length()==10:break
	return name.strip_edges() if not name.strip_edges().is_empty() else "GAST"

func setup(folder:String,read:bool):
	# A short-route ghost, time or medal can never compete on the new route.
	# Keep the entire old file read-only, including its backup and ghost data.
	path=folder+"flux2"
	tables=[empty_table(),empty_table()]
	survival=[[],[]]
	openings=[]
	choose(false)
	old_boards=[]
	old_stars=[]
	unlocked=0
	user="GAST"
	ok=true
	restored=false
	show_echo=true
	if not read:return
	var old=load_slot(folder+"flux",1)
	if not old.is_empty():
		old_boards=old.boards
		old_stars=old.stars
		user=old.user
		show_echo=old.echo
		unlocked=old.open
	var latest=load_slot(path,2)
	if not latest.is_empty():
		tables[0]={"boards":latest.boards,"stars":latest.stars}
		tables[1]=latest.fast
		survival=latest.survival
		openings=latest.openings
		choose(latest.turbo)
		user=latest.user
		show_echo=latest.echo
		restored=latest.restored
		unlocked=maxi(latest.open,unlocked)

func empty_table():
	var table={"boards":[],"stars":[]}
	for i in Routes.LEVELS.size():
		table.boards.append([])
		table.stars.append(0)
	return table

func choose(full_speed):
	turbo=full_speed
	var table=tables[int(turbo)]
	boards=table.boards
	stars=table.stars

func load_slot(base,version):
	for ext in [".json",".bak"]:
		if not FileAccess.file_exists(base+ext):continue
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(base+ext))!=OK:continue
		var obj=parser.data
		if not obj is Dictionary or obj.get("version")!=version:continue
		if not obj.get("boards") is Array or not obj.get("stars") is Array:continue
		if obj.boards.size()!=boards.size() or obj.stars.size()!=stars.size():continue
		var slot={"boards":[],"stars":[],"user":"GAST","open":0,"fast":empty_table(),"turbo":false,"restored":ext==".bak","echo":obj.get("echo",true)==true}
		if obj.get("user") is String:slot.user=clean_name(obj.user)
		if version==2 and obj.get("open") is float:slot.open=clampi(int(obj.open),0,boards.size()-1)
		var normal=read_table(obj,version)
		slot.boards=normal.boards
		slot.stars=normal.stars
		if version==2:
			slot.turbo=obj.get("turbo",false)==true
			slot.fast=read_table(obj.get("fast"),version)
			slot.survival=read_survival(obj.get("survival"))
			slot.openings=[]
			if obj.get("openings") is Array:
				for start in obj.openings.slice(0,Waves.HISTORY):
					if not start is Dictionary or not start.get("moves") is String or start.moves.length()!=5:continue
					if start.get("foe") not in ["j","b","x"] or not start.get("sky") is float:continue
					slot.openings.append({"moves":start.moves,"foe":start.foe,"sky":clampi(int(start.sky),0,Routes.SKY.size()-1)})
		while slot.open<boards.size()-1 and (slot.stars[slot.open]|slot.fast.stars[slot.open])&1:slot.open+=1
		return slot
	return {}

func read_table(obj,version):
	var table=empty_table()
	if not obj is Dictionary or not obj.get("boards") is Array or not obj.get("stars") is Array:return table
	if obj.boards.size()!=boards.size() or obj.stars.size()!=stars.size():return table
	for i in boards.size():
		var board=table.boards[i]
		table.stars[i]=clampi(int(obj.stars[i]),0,7) if obj.stars[i] is float else 0
		if not obj.boards[i] is Array:continue
		for r in obj.boards[i]:
			if not r is Dictionary or not r.get("name") is String:continue
			if not r.get("ms") is float or not r.get("score") is float:continue
			if r.ms<=0 or r.ms>=3600000:continue
			board.append({"name":clean_name(r.name),"ms":int(r.ms),"score":int(r.score),"clean":r.get("clean",false)==true})
			# 3,654 m at 2 m intervals = 1,828 samples, just over 17 kB in Base64.
			if version==2 and board.size()==1 and r.get("trace","") is String and r.get("trace","").length()<=20000:
				board.back().trace=r.get("trace","")
			if board.size()>=MAX_NAMES:break
		board.sort_custom(faster)
	return table

func set_user(raw):
	user=clean_name(raw)
	save()

func remember_opening(start):
	openings.push_front(start)
	if openings.size()>Waves.HISTORY:openings.pop_back()
	save()

func save():
	var data={"version":2,"open":unlocked,"user":user,"boards":tables[0].boards,"stars":tables[0].stars,"fast":tables[1],"turbo":turbo,"echo":show_echo,"survival":survival}
	data.openings=openings
	var out=FileAccess.open(path+".tmp",FileAccess.WRITE)
	ok=out!=null
	if not ok:return
	out.store_string(JSON.stringify(data))
	out.flush()
	ok=out.get_error()==OK
	out.close()
	var dest=ProjectSettings.globalize_path(path+".json")
	if ok and FileAccess.file_exists(dest) and not restored:
		ok=DirAccess.copy_absolute(dest,ProjectSettings.globalize_path(path+".bak"))==OK
	if ok:ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),dest)==OK
	if ok:restored=false

func faster(a,b):
	return a.ms<b.ms or (a.ms==b.ms and a.score>b.score)

func personal(index,archive=false):
	var table=old_boards if archive else boards
	for r in table[index]:
		if r.name==user:return r
	return {}

func total(archive=false):
	var n=0
	for mask in (old_stars if archive else stars):
		for bit in [1,2,4]:n+=int((mask&bit)!=0)
	return n

func complete(index:int,ms:int,score:int,clean:bool,trace:="",counters:=0):
	var data={"name":user,"ms":ms,"score":score,"clean":clean}
	var old=personal(index)
	var record=old.is_empty() or faster(data,old)
	var board=boards[index]
	if record:
		if not old.is_empty():board.erase(old)
		board.append(data)
		board.sort_custom(faster)
		if board[0]==data:
			if not trace.is_empty():data.trace=trace
			if board.size()>1:board[1].erase("trace")
		if board.size()>MAX_NAMES:board.resize(MAX_NAMES)
	var skill=(counters>=Routes.COUNTERS[index]) if turbo else clean
	var medals=1 | (2 if skill else 0) | (4 if ms<=Routes.settings(index,turbo).par else 0)
	stars[index]=stars[index] | medals
	var first=unlocked==index and index<boards.size()-1
	if first:unlocked=index+1
	save()
	return {"record":record,"rank":board.find(data)+1,"unlocked":first,"medals":medals,"before":old.get("ms",0)}

func read_survival(source):
	var result=[[],[]]
	if not source is Array or source.size()!=2:return result
	for i in 2:
		if not source[i] is Array:continue
		for row in source[i]:
			if not row is Dictionary or not row.get("name") is String:continue
			var data={"name":clean_name(row.name)}
			var valid=true
			for k in ["metres","wave","score","ms","median","correct","trials"]:
				if not row.get(k) is float or row[k]<0 or row[k]>1.e12:
					valid=false
					break
				data[k]=int(row[k])
			if not valid or data.metres==0 or data.wave==0 or data.correct>data.trials:continue
			if data.median>10000 or (data.correct>0 and data.median<100):continue
			result[i].append(data)
			if result[i].size()>=MAX_NAMES:break
		result[i].sort_custom(further)
	return result

static func further(a,b):
	if a.metres!=b.metres:return a.metres>b.metres
	var hit_rate=a.correct*maxi(1,b.trials)-b.correct*maxi(1,a.trials)
	if hit_rate:return hit_rate>0
	return a.score>b.score

func best_distance():
	for row in survival[int(turbo)]:
		if row.name==user:return row
	return {}

func finish_endless(r):
	var old=best_distance()
	var band=survival[int(turbo)]
	var data={"name":user,"metres":r.total_metres(),"wave":r.wave,"score":r.score,"ms":r.result_ms,
		"median":r.reaction.median,"correct":r.reaction.correct,"trials":r.reaction.trials}
	var record=r.completed>0 and (old.is_empty() or further(data,old))
	if record:
		if not old.is_empty():band.erase(old)
		band.append(data)
		band.sort_custom(further)
		if band.size()>MAX_NAMES:band.resize(MAX_NAMES)
		record=data in band
		save()
	return {"record":record,"before":old.get("metres",0),"rank":band.find(data)+1}
