extends SceneTree

const M=preload("res://sprint/gedaechtnis.gd")
const S=preload("res://sprint/trainer.gd")
const Waves=preload("res://flux/wellen.gd")
const R=preload("res://flux/reaktion.gd")
const T=preload("res://sprint/kurs.gd")
const L=preload("res://flux/strecken.gd")
var s={}
var bank={"ma":[],"bw":[],"de":[],"en":[]}
var day="2026-12-12"
var stamp=20799
var checks=0
var failures=0
var seen={}
var memory=M.new()
var points=0

func mark(id):
	return seen.get(id,{})

func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:print("FEHLER   ",msg)

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	memory.setup(self)
	memory.draw.seed=130120
	for id in memory.library:bank[id.left(2)].append(id)
	schedule()
	practice_bookmarks()
	reactions()
	generator()
	restarts()
	for pair in [["−0,5",-.5],["-0.50",-.5],["-0",0.],["0",0.],["02",2.],[".5",.5],["-14", -14]]:
		check(M.matches_number(pair[0],pair[1]),pair[0])
	for input in ["","-","−","1,","0.","+","1e0","-0,","INF","nan","00.0.0"]:
		check(not M.matches_number(input,0) and not M.matches_number(input,1),input)
	print("AUSDAUER   ",checks," Prüfungen, ",failures," Fehler, ",points," Hindernisse")
	quit(1 if failures>0 else 0)

func answer(lap,outcome:int,seconds:float):
	var q=memory.deal(lap)
	var slot=q.correct
	if outcome==1:slot=(slot+1)%3
	elif outcome==2:slot=-2
	var result=memory.commit(lap,slot)
	result.pace={"goal":20,"seconds":seconds,"extended":0}
	S.note(memory,lap,result)
	if outcome==3:memory.mark_guess(lap)
	memory.close_gate(lap)
	if lap.results.size()==5:memory.next_block(lap)
	return result

func practice_bookmarks():
	s={}
	seen={}
	memory.setup(self)
	var p=memory.profile
	var lap=memory.create_run(true)
	lap.subject="ma"
	memory.toggle_bookmark("en0",1)
	memory.toggle_bookmark("ma11",3)
	memory.toggle_bookmark("ma11",4)
	memory.toggle_bookmark("invalid",0)
	check(p.bookmarks.size()==3 and memory.valid_bookmark("ma11.3") and not memory.valid_bookmark("ma11.33"),"Vormerkungen")
	check(p.skills.is_empty() and p.history.is_empty() and S.overview(memory,"ma").known==0,"Kein vorgetäuschter Abruf")
	var q=memory.deal(lap)
	check(q.id=="ma11" and q.variant==3 and q.reason=="bookmark" and p.bookmarks.size()==3,"Aufgabe und Filter")
	s=JSON.parse_string(JSON.stringify(s))
	memory.setup(self)
	p=memory.profile
	lap=p.practice
	check(memory.deal(lap).text==q.text and p.bookmarks.size()==3,"Fortsetzen vor Eingabe")
	answer(lap,0,9.)
	check(p.bookmarks==["en0.1","ma11.4"],"Erst bei tatsächlicher Antwort austragen")
	for j in 2:
		check(memory.deal(lap).id!="ma11","Vormerkung respektiert Abstand")
		answer(lap,0,11.)
	q=memory.deal(lap)
	check(q.id=="ma11" and q.variant==4,"Zweite Aufgabe desselben Themas")
	answer(lap,1,16.)
	check(p.skills.ma11.weak and p.bookmarks==["en0.1"],"Fehler wird regulär wiederholt")
	lap.known=true
	lap.subject=""
	check(S.bookmarks(memory,lap).is_empty(),"Nur Bekanntes überspringt fremde Vormerkung")
	memory.toggle_bookmark("en0",1)
	check(p.bookmarks.is_empty(),"Vormerkung aufheben")
	s.sprint.bookmarks=["bad",42,"ma11.-1","ma11.3","en0.09","de19.2"]
	memory.setup(self)
	check(memory.profile.bookmarks==["ma11.3"],"Nicht vorhandene Aufgaben entfernen")

func schedule():
	var p=memory.profile
	var lap=memory.create_run(true)
	var got={}
	for i in 1300:
		var q=memory.deal(lap)
		for y in mini(2,p.history.size()):check(q.id!=p.history[-1-y].id,"Abstand nach "+q.id)
		got[q.id]=true
		answer(lap,1 if i%17==0 else (3 if i%13==0 else (2 if i%29==0 else 0)),5. if i%9 else 19.)
		if i%116==115:stamp+=1
		check(lap.results.size()<5 and p.history.size()<=300,"Listen wachsen nicht")
	check(got.size()==memory.library.size(),"Themen verloren "+str(got.size()))
	check(lap.n==1300 and lap.blocks==260 and p.history.size()==300,"Zeit und Umfang")
	check(p.current.is_empty() and p.runs==0 and p.best==0,"Kurzlauf unabhängig")
	memory.end_practice()
	check(p.last_practice.n==1300 and p.practice.is_empty(),"Abgeschlossen")
	for subject in ["ma","bw","de","en"]:
		s={}
		seen={}
		memory.setup(self)
		p=memory.profile
		p.practice_cfg={"known":true,"subject":subject}
		for id in bank[subject].slice(0,5):seen[id]={"seen":true}
		lap=memory.create_run(true)
		check(lap.known and S.overview(memory,subject).known==5,"Themen aus Stadt")
		for i in 100:
			var q=memory.deal(lap)
			check(seen.has(q.id) and q.id.begins_with(subject),"Nur Bekanntes "+q.id)
			if i==5:
				var entry=answer(lap,0,13.)
				check(entry.correct and entry.slow,"Individuelles Tempo")
			elif i==36:
				var entry=answer(lap,0,23.)
				check(entry.correct and entry.slow and not p.skills[entry.id].weak,"Langsam ist richtig")
			else:answer(lap,0,3.)
		var selected=memory.deal(lap)
		var sample=answer(lap,3,3.)
		var seq=sample.token
		for i in 2:answer(lap,0,3.)
		var again=memory.deal(lap)
		check(again.id==sample.id and again.cue=="Geraten" and again.variant!=selected.variant,"Variante nach zwei Themen")
		answer(lap,0,3.)
		check(not p.skills[sample.id].weak and p.skills[sample.id].token>seq,"Neu gelernt")
	# Older parked feedback may coexist with a newer answer for that ID.
	var item=memory.deal(lap)
	var old=memory.commit(lap,int(item.correct))
	var parked=JSON.parse_string(JSON.stringify(lap))
	var other=memory.create_run()
	other.question=item
	var latest=memory.commit(other,item.correct)
	memory.mark_guess(parked)
	check(not latest.guess and p.history[-2].guess and not p.skills[item.id].weak,"Getrennte Rückmeldungen")

func reactions():
	var score=R.new()
	var b={"serial":0,"enemy":L.GLIDER,"lane":0}
	for i in 205:
		b.serial=i
		score.open(b,0.)
		score.respond(b,.14+i*.001,T.HIGH,0,0)
		score.close(b,true,false)
	check(score.samples.size()==101 and score.median==294 and score.correct==205,"Gleitender Median")
	for i in 6:
		b.serial+=1
		score.open(b,3.)
		match i:
			0:score.respond(b,3.019,T.HIGH,0,0)
			1:
				score.respond(b,3.19,T.LOW,0,0)
				score.respond(b,3.26,T.HIGH,0,0)
			2:score.pause_cue()
			3:score.respond(b,3.21,T.HIGH,0,0)
			4:score.respond(b,3.24,T.HIGH,0,0)
		score.close(b,i!=4,i==3)
	check(score.trials==209 and score.correct==205 and score.early==1 and score.excluded==2,"Fehlstart, falsche Wahl, Pause, Konter, Treffer und keine Eingabe")
	check(score.median==294 and score.best==205,"Fehler dürfen den Median nicht verbessern")

func generator():
	for speed in [false,true]:
		var stream=Waves.new()
		stream.setup(speed,10400)
		var last=""
		var foe_id=-1
		var prev=0.
		var old_speed=0.
		var last_crown=0
		var crown_positions={}
		var triples=0
		for w in range(1,1002):
			var block=stream.build()
			var pace=Waves.cruise(w,speed)
			check(pace>old_speed,"Schnellere Welle")
			old_speed=pace
			check(block.obstacles.size()==12 and block.foes>=5 and block.foes<=10,"Wellenformat")
			var boss=[]
			for i in 12:
				var o=block.obstacles[i]
				var ch=block.pattern[i].to_lower()
				check(last=="" or not (last in Waves.JUMPS and ch in Waves.JUMPS) and not (last in Waves.CROUCH and ch in Waves.CROUCH),"Doppelbewegung")
				check(o.d-prev>(pace+11.8)*.4669 and absi(o.lane)<=1,"Abstand")
				if o.has("enemy"):
					check(o.serial==foe_id+1,"Seriennummer")
					foe_id=o.serial
				if o.get("boss",false):boss.append(i)
				last=ch
				prev=o.d
				points+=1
			if boss:
				check(boss.size()==3 and boss[2]==boss[0]+2 and w%3!=1,"Dreifachangriff")
				check(w-last_crown>=2 and w-last_crown<=4,"Abstand der Kronen")
				last_crown=w
				crown_positions[boss[0]]=true
				triples+=1
			if w%3==0:check(triples==int(w/3),"Eine Krone in drei Wellen")
		check(crown_positions.size()==9,"Unterschiedliche Angriffspositionen")
	for z in range(0,460):
		var inside=T.center(T.LOOP_START+z)
		var outside=T.center(T.LOOP_END+z)+Vector3.BACK*T.LOOP_SPAN
		check(inside.distance_to(outside)<.005,"Naht bei "+str(z))

func restarts():
	var history=[]
	var seen_starts={}
	var skins={}
	var stream=Waves.new()
	for i in 2000:
		stream.setup(i%2==1,i+87000,history)
		var layout=stream.build()
		var start=stream.opening
		check(start.moves[0]!="m","Kein Leerlauf am Anfang")
		for old in history:check(old.moves!=start.moves,"Fünf Manöver aus einem früheren Start")
		if history:
			check(start.moves[0]!=history[0].moves[0],"Gleiches Startmanöver")
			check(start.foe!=history[0].foe,"Gleiche erste Gegnerreaktion")
			check(start.sky!=history[0].sky,"Gleicher Himmel")
		seen_starts[layout.pattern]=true
		skins[start.sky]=true
		history.push_front(start)
		if history.size()>Waves.HISTORY:history.pop_back()
	check(seen_starts.size()>1990 and skins.size()==L.SKY.size(),"Vielfalt bei wiederholtem Start")
	stream.setup(false,27912)
	var expected=stream.build()
	stream.setup(false,27912)
	check(stream.build()==expected,"Gleiche Eingabe für reproduzierbare Testläufe")
	print("NEUSTART   ",seen_starts.size()," Muster in 2000 Starts, ",skins.size()," Lichtstimmungen")
