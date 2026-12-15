extends Node

## UI integration tests. Only entered after boot with --testlauf --sprint-test.
var test
var g
var args=[]
var r

func begin(probe):
	test=probe
	g=test.game
	args=OS.get_cmdline_user_args()
	# This scenario exercises mixed subjects in both languages.
	if g.english and "--weiter" not in args:
		g.memory.profile.config.subject_en=""
		g.memory.practice_options().subject=""
	if "--dauer" in args:
		await training("--weiter" in args)
		test.finish_test()
	elif "--weiter" in args:
		await resume_test()
	elif "--wissen" in args:
		await knowledge()
	elif "--live" in args:
		await live()
	elif "--layout" in args:
		await all_layouts()
	else:
		await run_test()

func key(k):
	var vp=get_viewport()
	for down in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=k
		ev.physical_keycode=k
		if (k>=KEY_0 and k<=KEY_9) or k in [KEY_COMMA,KEY_PERIOD]:ev.unicode=k
		ev.pressed=down
		vp.push_input(ev,true)

func step(dt):
	r.run_frame(dt)
	if g.screen=="sprint":g.update_hud()

func reach(distance):
	var limit=0
	while r.distance<distance and limit<800 and r.phase in ["run","launch","think"]:
		step(1./90.)
		limit+=1
		if r.phase=="think" and r.speed<.001:break
	test.verify(limit<800,"Distanz "+str(distance)+" "+str(r.phase))

func until_phase(phase):
	var n=0
	while r.phase!=phase and n<3200:
		step(.02)
		if r.phase=="think" and phase=="choice" and r.instinct:key(KEY_SPACE)
		n+=1
	test.verify(n<3200,"Phase "+phase+" von "+r.phase)

func run_test():
	g.set_process(false)
	test.verify(g.screen=="home","Startseite")
	test.pointer("sprint")
	r=g.runner
	test.verify(g.screen=="sprint" and r.phase=="ready","Erster Lauf")
	await test.shot("start")
	key(KEY_SPACE)
	test.verify(r.phase=="run","Leertaste startet")
	reach(24.)
	await test.shot("run")
	reach(34.85)
	key(KEY_SPACE)
	reach(41.)
	test.verify(r.altitude>1.3,"Sprung über erste Hürde")
	await test.shot("jump")
	reach(59.)
	test.verify(r.perfect==1,"Sprung gewertet")
	key(KEY_D)
	reach(67.)
	test.verify(abs(r.x-3.5)<.2,"Spur gewechselt")
	await test.shot("move")
	reach(88.)
	test.verify(r.perfect==2 and r.combo>5,"Lücke genommen")
	test.verify(r.charge==6,"Boost gesammelt")
	key(KEY_CTRL)
	test.verify(r.buff>0. and r.charge==0,"Boost ausgelöst")
	reach(104.)
	key(KEY_SHIFT)
	reach(111.)
	test.verify(r.duck>.81,"Rutschen")
	await test.shot("slide")
	reach(121.)
	test.verify(r.perfect==3,"Slide gewertet")
	key(KEY_ESCAPE)
	test.verify(r.paused,"Pause")
	var frozen=r.distance
	step(.9)
	test.verify(r.distance==frozen,"Pause hält Lauf an")
	await test.shot("pause")
	test.ck("pace0")
	test.ck("motion")
	test.verify(r.option.pace==0 and not g.moving,"Bewegung und Tempo")
	test.ck("motion")
	test.ck("pace1")
	key(KEY_ESCAPE)
	test.verify(not r.paused,"Fortsetzen")
	reach(151.)
	test.verify(r.altitude>1.4,"Sprungfeld")
	await test.shot("pad")
	reach(178.)
	test.verify(r.phase=="think" and r.lap.question.id=="ma0","Erste Frage")
	await test.shot("question")
	key(KEY_1)
	test.verify(r.instinct and r.typing and r.lap.question.draft=="1","Vor der Auswahl tippen")
	reach(209.)
	key(KEY_4)
	await get_tree().process_frame
	test.verify(r.lap.question.draft=="14","Zahleneingabe durch Events")
	g.timing.tick(.10)
	key(KEY_5)
	await get_tree().process_frame
	g.timing.tick(.26)
	test.verify(r.phase=="think" and r.lap.question.draft=="145","14 in 145 bleibt editierbar")
	var typed_at=g.timing.item.seconds
	key(KEY_BACKSPACE)
	await get_tree().process_frame
	g.timing.tick(.25)
	test.verify(r.phase=="feedback" and r.lap.feedback.typed and r.lap.feedback.correct,"Vollständige Zahl ohne Enter")
	test.verify(absf(r.lap.feedback.pace.seconds-typed_at)<.001,"Die letzte Taste bestimmt das Tempo")
	await test.shot("typed")
	key(KEY_ENTER)
	test.verify(r.phase=="feedback" and r.lap.feedback.typed and r.lap.feedback.correct,"Antwort frei geprüft")
	await test.shot("recall")
	test.ck("next_gate")
	until_phase("choice")
	test.verify(r.lap.question.id=="en0","Fächermix")
	await test.shot("choice")
	key(KEY_LEFT)
	test.verify(r.selected==0,"Links zur Wahl")
	key(KEY_RIGHT)
	test.verify(r.selected==1,"Rechte Wahl")
	var wrong=(int(r.lap.question.correct)+1)%3
	test.pointer("gate"+str(wrong))
	test.verify(r.phase=="feedback" and not r.lap.feedback.correct and g.s.sprint.skills.en0.weak,"Mausklick an falschem Tor")
	await test.shot("wrong")
	key(KEY_SPACE)
	for i in [2,3,4]:
		until_phase("choice")
		var q=r.lap.question
		var idx=int(q.correct)
		test.logline("Tor "+str(i+1)+"   "+q.id+"  "+str(q.variant))
		if i==4:test.verify(q.id=="en0" and q.variant==1,"Wiederholung nach anderen Themen")
		if i==3:await test.shot("bw")
		key(g.PICK[idx])
		test.verify(r.phase=="feedback" and r.lap.feedback.correct,"Q/W/E am Tor")
		if i==3:
			key(KEY_G)
			test.verify(r.lap.feedback.guess and g.s.sprint.skills[q.id].weak,"Glückstreffer")
			await test.shot("guess")
		key(KEY_SPACE)
		await get_tree().process_frame
	until_phase("finish")
	await test.shot("finale")
	for i in 12:
		if g.screen=="sprint":step(.1)
	test.verify(g.screen=="results","Ziel erreicht")
	test.verify(g.s.sprint.runs==1 and g.s.sprint.total==5 and g.s.sprint.last.solved==3,"Endwertung")
	test.verify(g.s.marks.is_empty() and g.s.proof.is_empty(),"Kein falsches Siegel")
	await test.shot("result")
	test.ck("result1")
	await test.shot("details")
	test.ck("back")
	test.ck("setup")
	test.ck("subject1")
	test.ck("sky2")
	test.ck("suit1")
	test.ck("assist1")
	test.ck("pace2")
	test.ck("recall1")
	g.memory.draw.seed=2100
	test.ck("sprint")
	r=g.runner
	reach(26.)
	test.verify(r.racing and g.city.fox.visible,"Rush mit Fuchs")
	await test.shot("night")
	until_phase("think")
	test.verify(not r.racing and not g.city.fox.visible and r.lap.races==1,"Fuchs hält vor dem Tor")
	test.verify(r.assist_on and r.instinct and r.lap.question.id.begins_with("ma"),"Laufhilfe und Fachwahl")
	if r.lap.question.has("number"):
		test.put(0,"27,5")
	else:
		key(KEY_SPACE)
		key(g.PICK[r.lap.question.correct])
		key(KEY_ENTER)
		until_phase("think")
		if r.lap.question.has("number"):test.put(0,"27,5")
	test.logline("Checkpoint "+r.lap.question.id+"  "+r.lap.question.draft)
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.verify(g.screen=="home","Zurück im Startmenü")
	await test.shot("weiter")
	g.save_game()
	test.finish_test()

func resume_test():
	g.set_process(false)
	test.verify(g.s.sprint.total>=5 and g.s.sprint.runs==1,"Gespeicherte Laufzahl")
	key(KEY_ENTER)
	r=g.runner
	test.verify(g.screen=="sprint" and r.phase=="think" and r.option.pace==2,"Neustart am Tor")
	test.verify(g.s.sprint.config.suit==1 and r.assist_on and r.option.recall,"Optionen behalten")
	if r.lap.question.has("number"):
		test.verify(g.edits[0].text=="27,5","Antwortentwurf")
	await test.shot("resume")
	key(KEY_SPACE)
	for j in 87:step(.1)
	test.verify(not r.racing and r.phase=="choice","Rennen stoppt vor der Aufgabe, keine automatische Antwort")
	await test.shot("rush")
	test.ck("gate"+str(int(r.lap.question.correct)))
	test.verify(r.lap.feedback.correct and r.lap.feedback.awarded==200,"Antwort vor Zielzeit")
	var id=r.lap.question.id
	var n=g.s.sprint.total
	test.verify(g.memory.commit(r.lap,0).id==id and g.s.sprint.total==n,"Doppelte Antwort blockiert")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	key(KEY_ENTER)
	r=g.runner
	test.verify(r.phase=="feedback" and r.lap.question.id==id,"Wiedereinstieg Feedback")
	key(KEY_G)
	test.verify(g.s.sprint.history[-1].guess,"Geraten nach Neustart")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.ck("train_menu")
	test.ck("study")
	test.ck("history")
	await test.shot("journal")
	test.ck("event0")
	test.ck("back")
	g.go("setup")
	test.ck("reset")
	test.ck("confirm")
	test.verify(g.s.sprint.current.is_empty() and g.s.sprint.total==n,"Zurücksetzen erhält Einträge")
	test.finish_test()

func live():
	g.auto=false
	g.show_music=true
	g.sound=true
	g.music.play()
	g.go("home")
	await get_tree().create_timer(.64).timeout
	await test.shot("live-home")
	var started=Time.get_ticks_msec()
	test.pointer("sprint")
	r=g.runner
	await get_tree().create_timer(.65).timeout
	test.verify(g.sprint_music.playing and g.wind.playing and not g.music.playing,"Audiowechsel")
	key(KEY_ENTER)
	var frames=0
	var last_tick=Time.get_ticks_usec()
	var samples=[]
	var inputs={}
	var point=0.
	var snaps=[]
	var floating=0
	var interruptions=0
	while g.screen=="sprint" and Time.get_ticks_msec()-started<120000:
		await get_tree().process_frame
		if g.screen!="sprint":break
		if g.focus_pending:
			last_tick=Time.get_ticks_usec()
			continue
		if r.paused:
			interruptions+=1
			test.verify(g.stage.is_visible_in_tree() and g.hooks.resume.is_visible_in_tree(),"Pausenmenü sichtbar")
			key(KEY_ESCAPE)
			last_tick=Time.get_ticks_usec()
			continue
		var now=Time.get_ticks_usec()
		var dt_ms=(now-last_tick)*.001
		if r.phase=="run" and r.elapsed>.5:samples.append(dt_ms)
		last_tick=now
		if r.phase=="run":
			var obstacle=r.barrier
			if not obstacle.is_empty():
				var d=obstacle.d-r.distance
				if d<31. and r.lane!=obstacle.lane and floating<=0:
					key(KEY_A if r.lane>obstacle.lane else KEY_D)
					floating=5
				if d<(r.speed*.39+1.) and not inputs.has(obstacle.d):
					inputs[obstacle.d]=true
					if obstacle.what==g.LOW:key(KEY_SPACE)
					if obstacle.what==g.HIGH:key(KEY_SHIFT)
			floating-=1
			if r.charge==6 and r.buff<=0.:key(KEY_CTRL)
			if not r.section in snaps and r.elapsed>1.47:
				snaps.append(r.section)
				await test.shot("live-city"+str(r.section))
				last_tick=Time.get_ticks_usec()
		elif r.phase=="choice" and r.elapsed>.85:
			key(g.PICK[r.lap.question.correct])
		elif r.phase=="feedback" and r.elapsed>1.55:
			key(KEY_ENTER)
		frames+=1
		if frames%1200==0:test.logline("LIVE   Strecke %.0f   Tore %d   Bilder %d"%[r.distance,r.section,frames])
	test.verify(g.screen=="results","Live-Ziel")
	test.verify(g.music.playing and not g.sprint_music.playing,"Musik nach der Runde")
	test.verify(g.s.sprint.last.get("solved",0)==5,"Live alle Tore")
	await test.shot("live-end")
	samples.sort()
	if not samples.is_empty():
		var elapsed=(Time.get_ticks_msec()-started)*.001
		test.logline("LIVE   %.2f s   %d frames   %d samples   median %.2f ms   p95 %.2f ms   p99 %.2f ms   peak %.2f ms"%[elapsed,frames,samples.size(),samples[samples.size()/2],samples[int(samples.size()*.95)],samples[int(samples.size()*.99)],samples[-1]])
	test.logline("Fokuspausen "+str(interruptions))
	test.logline("Zellen "+str(r.cells)+"   Ausweichen "+str(r.perfect)+"   Aufgaben "+str(g.s.sprint.total))
	test.finish_test()

func knowledge():
	var mem=g.memory
	var cfg=mem.profile.config
	g.set_process(false)
	var total=0
	var numbers=0
	var feedback=0
	var equivalent=0
	var debug=mem.draw
	debug.seed=2100
	test.verify(mem.library.size()==77,"Alle Kompetenzfelder haben eine Sprintfrage")
	for id in g.cards:
		test.verify(mem.library.has(id) and mem.library[id].size()>=3,"Mindestens drei Fragen "+id)
		var unique={}
		for j in mem.library[id].size():
			var question=mem.library[id][j]
			test.verify(question.size() in [5,6],"Daten "+id)
			test.verify(not unique.has(question[0]),"Verschiedene Varianten "+id)
			unique[question[0]]=true
			test.verify(question[1]!=question[2] and question[1]!=question[3] and question[2]!=question[3],"Optionen "+id)
			if question.size()==6:
				test.verify(g.LEARN.numeric(str(question[5]).replace(".",","))==question[5],"Zahl "+id)
				test.verify(g.LEARN.parse_entry(question[1],g.LEARN.unit_of(question[1]))==question[5],"Zahl und Einheit "+id)
				numbers+=1
			var key_name=id+"."+str(j)
			test.verify(mem.hints.get(key_name,[]).size()==2,"Fehlerrückmeldung "+key_name)
			for k in 2:
				var entry={"id":id,"variant":j,"typed":false,"answer":question[2+k]}
				var hint=mem.diagnosis(entry)
				test.verify(hint!="" and hint==mem.hints[key_name][k],"Zuordnung "+key_name)
				feedback+=1
				if question.size()==6:
					var v=g.LEARN.parse_entry(entry.answer,g.LEARN.unit_of(entry.answer))
					test.verify(v!=null and absf(question[5]-v)>.00001,"Andere Zahl "+key_name)
					entry.typed=true
					entry.answer=str(v).replace(".",",")
					test.verify(mem.diagnosis(entry)==hint,"Gleicher Rechenfehler bei Eingabe "+key_name)
					equivalent+=1
			total+=1
	test.verify(total==324 and numbers==166 and feedback==648 and equivalent==332,"Umfang der Aufgabenbank")
	for invalid in ["NaN","-inf","+inf","2€","","--4","e","1,4,0","4/2"]:
		test.verify(g.LEARN.numeric(invalid)==null,"Ablehnung "+invalid)
	test.logline("FRAGEN  "+str(total)+"   direkt numerisch "+str(numbers))
	test.logline("HINWEISE  %d Optionen   %d gleichwertige Eingaben"%[feedback,equivalent])
	# Hold one concept constant while checking same-day and overdue scheduling.
	var round_data=mem.create_run()
	var q=mem.deal(round_data)
	var first_id=q.id
	var first_day=g.stamp
	var answer=mem.commit(round_data,q.correct)
	test.verify(answer.correct and not answer.later and answer.due==first_day+1,"Erstkontakt")
	mem.close_gate(round_data)
	for advance in [0,1,1,2,7,14,30,30]:
		g.stamp+=advance
		g.day=g.dt(g.stamp)
		q=mem.library[first_id][1]
		var skill=mem.profile.skills[first_id]
		var before=int(skill.due)
		var stage_before=int(skill.stage)
		round_data.question={"id":first_id,"variant":1,"revealed":true,"options":q.slice(1,4),"correct":0}
		answer=mem.commit(round_data,0)
		if before>g.stamp:
			test.verify(not answer.later and answer.due==before,"Zu früher Abruf bleibt gleich")
		else:
			test.verify(answer.later and int(skill.stage)==mini(4,stage_before+1),"Späterer Abruf")
			test.verify(answer.due==g.stamp+g.LEARN.GAPS[skill.stage],"Abstand")
		mem.close_gate(round_data)
	test.verify(mem.profile.skills[first_id].later==6,"Nur fällige Folgetage")
	test.logline("ABSTÄNDE   1 / 3 / 7 / 14 / 30   OK")
	mem.profile.skills.clear()
	mem.profile.history.clear()
	mem.profile.total=0
	var n=0
	var right_positions=[0,0,0]
	var all_seen={}
	for subject in ["","ma","bw","de","en"]:
		if g.english:cfg.subject_en=subject
		else:cfg.subject=subject
		for i in 45:
			var lap=mem.create_run()
			var ids=[]
			for step_index in 5:
				q=mem.deal(lap)
				test.verify(q.id.begins_with(subject),"Fachfilter")
				test.verify(q.options[int(q.correct)]==mem.library[q.id][q.variant][1],"Permutation")
				right_positions[int(q.correct)]+=1
				test.verify(not q.id in ids.slice(max(0,ids.size()-2)),"Kein direktes Wiederholen")
				ids.append(q.id)
				all_seen[q.id]=true
				if n%5==1:
					answer=mem.commit(lap,(q.correct+1)%3)
					test.verify(not answer.correct and mem.profile.skills[q.id].weak,"Fehler vorgemerkt")
				elif q.has("number") and n%2==0:
					answer=mem.commit(lap,-1,str(q.number).replace(".",","))
					test.verify(answer.correct and answer.typed,"Eigene Zahl")
				else:
					answer=mem.commit(lap,q.correct)
					if n%8==0:
						mem.mark_guess(lap)
						test.verify(not answer.later and mem.profile.skills[q.id].weak,"Geraten bleibt im Pool")
				test.verify(mem.profile.skills[q.id].due>g.stamp,"Nächster Abstand")
				mem.close_gate(lap)
				n+=1
			mem.finish_run(lap)
			if i%6==5:test.new_day()
			if i%9==8:await get_tree().process_frame
	test.verify(mem.profile.history.size()==300,"Begrenzte Historie")
	test.verify(g.s.proof.is_empty() and g.s.marks.is_empty(),"Keine falschen Nachweise")
	test.logline("AUSWAHL  %d Gates   %d Themen   Positionen %s"%[n,all_seen.size(),str(right_positions)])
	test.verify(all_seen.size()==77,"Alle Fächer erreichbar")
	test.finish_test()

func all_layouts():
	g.set_process(false)
	g.go("sprint")
	r=g.runner
	var count=0
	# All prompts, alternatives and all explanations, both with and without a mistake.
	for id in g.memory.library:
		for variant in g.memory.library[id].size():
			var q=g.memory.library[id][variant]
			r.lap.question={"id":id,"text":q[0],"variant":variant,"options":q.slice(1,4),"correct":0,"why":q[4],"cue":"Wiederholung","draft":"","revealed":false}
			if q.size()==6:
				r.lap.question.number=float(q[5])
				r.lap.question.unit=g.LEARN.unit_of(q[1])
			r.instinct=true
			r.phase="think"
			g.sprint_hud()
			test.check_layout()
			r.phase="choice"
			g.sprint_hud()
			test.check_layout()
			for i in 3:
				r.lap.feedback={"id":id,"variant":variant,"edition":1,"day":g.day,"typed":false,"correct":i==0,"guess":false,"later":false,"answer":q[i+1],"awarded":200,"due":g.stamp+1}
				if i>0:r.lap.feedback.hint=g.memory.diagnosis(r.lap.feedback)
				r.phase="feedback"
				g.sprint_hud()
				test.check_layout()
				g.memory.profile.skills[id]={"weak":i>0,"due":g.stamp+1}
				g.open_sprint_answer(r.lap.feedback)
				test.check_layout()
				g.screen="sprint"
				count+=1
		await get_tree().process_frame
	test.logline("LAYOUT  %d Rückmeldungen"%count)
	test.finish_test()

func training(resume):
	g.set_process(false)
	var p=g.memory.profile
	if not resume:
		await test.shot("titel")
		key(KEY_ENTER)
		r=g.runner
		key(KEY_SPACE)
		until_phase("think")
		key(KEY_1)
		key(KEY_ESCAPE)
		test.ck("exit_run")
		key(KEY_I)
		test.verify(g.screen=="training" and p.current.question.draft=="1","Zwei Wege am Titel")
		test.verify(g.hooks.train_known.disabled,"Kaltstart mit neuen Themen")
		await test.shot("menue")
		key(KEY_RIGHT)
		test.verify(g.memory.practice_options().subject=="ma","Pfeile zur Mathematik")
		g.s.marks.ma2={"seen":true}
		g.s.marks.ma27={"seen":true}
		p.skills.ma10={"total":1,"stage":0,"due":g.stamp+1,"last":g.stamp,"later":0,"hits":0,"miss":1,"weak":true,"variant":1}
		key(KEY_B)
		test.verify(g.memory.practice_options().known and not g.hooks.train_known.disabled,"Nur Bekanntes ab drei Themen")
		await test.shot("bekannt")
		key(KEY_ENTER)
		r=g.runner
		test.verify(r.continuous and r.phase=="run" and r.lap.known and r.lap.subject=="ma","Dauerlauf direkt")
		until_phase("think")
		test.verify(r.lap.question.id=="ma10" and r.lap.question.cue=="Fehler" and r.lap.question.number==-.5,"Falsche Änderungsrate")
		key(KEY_KP_SUBTRACT)
		key(KEY_0)
		await get_tree().process_frame
		test.verify(g.timing.item.kind=="training" and p.practice.question.draft=="-0","Negativer Entwurf")
		g.timing.tick(3.25)
		await test.shot("entwurf")
		key(KEY_F8)
		test.ck("pace_save")
		test.verify(g.screen=="later" and g.timing.profile.saved.size()==1,"Eigene Zeit und Merkliste")
		await test.shot("spaeter")
		g.save_game()
		return
	test.verify(p.current.question.draft=="1" and p.practice.question.draft=="-0","Unabhängige Speicherstellen")
	g.go("later")
	test.ck("resume0")
	r=g.runner
	test.verify(r.continuous and g.timing.item.kind=="training" and is_equal_approx(g.timing.item.seconds,3.25),"Wiederaufnahme mit Zeit")
	key(KEY_COMMA)
	await get_tree().process_frame
	test.verify(r.phase=="think" and p.practice.question.draft=="-0,","Komma allein löst nicht")
	key(KEY_5)
	await get_tree().process_frame
	g.timing.tick(.25)
	test.verify(r.phase=="feedback" and r.lap.solved==1 and r.lap.n==1 and r.lap.feedback.typed,"−0,5 ohne Enter")
	await test.shot("richtig")
	key(KEY_ENTER)
	test.verify(r.phase=="feedback","Gewohntes Enter überspringt Erklärung nicht")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	test.verify(g.screen=="training" and g.hooks.train_subject1.disabled,"Fach im Lauf fest")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	r=g.runner
	key(KEY_4)
	await get_tree().process_frame
	g.timing.tick(.25)
	test.verify(r.lap.feedback.id=="ma0" and not r.continuous,"Kurzlauf unabhängig fortgesetzt")
	key(KEY_ESCAPE)
	test.ck("exit_run")
	key(KEY_I)
	key(KEY_ENTER)
	r=g.runner
	key(KEY_G)
	test.verify(p.history[0].id=="ma10" and p.history[0].guess and p.history[1].id=="ma0" and not p.history[1].guess,"Richtiges Ereignis nach Wechsel korrigiert")
	test.verify(r.lap.solved==0 and r.lap.guesses==1,"Geraten zählt nicht als sicher")
	key(KEY_SPACE)
	var initial=r.lap.seed
	for i in range(1,13):
		r=g.runner
		until_phase("choice")
		var q=r.lap.question
		test.verify(q.id in ["ma2","ma27","ma10","ma0"],"Bekannte Themen eingehalten")
		if i==1:
			key(KEY_F8)
			test.ck("pace_switch")
			test.verify(r.lap.feedback.skipped,"Offenes Tor")
		else:
			if i==2:
				test.verify(q.id=="ma10" and q.cue=="Geraten","Gezielter Abruf nach zwei anderen Themen")
				g.timing.tick(22.)
				test.verify(g.timing.paused,"Zielzeit erreicht")
				key(KEY_F8)
				await test.shot("erneut")
			else:g.timing.tick(2.5)
			key(g.PICK[(int(q.correct)+(1 if i==3 else 0))%3])
			if i==2:test.verify(r.lap.feedback.slow and r.lap.feedback.correct,"Langsam und richtig")
		test.verify(r.phase=="feedback" and r.lap.n==i+1,"Fortlaufende Zählung")
		key(KEY_SPACE)
		if i%5==4:
			until_phase("finish")
			for j in 17:
				if r!=g.runner:break
				step(.1)
			test.verify(r!=g.runner and g.runner.lap.blocks==(i+1)/5 and g.runner.phase=="run","Automatische nächste Runde")
			r=g.runner
			test.verify(r.lap.results.is_empty() and r.lap.seed!=initial and not p.current.is_empty(),"Neuer Kurs, kurze Liste, Kurzlauf erhalten")
			await test.shot("runde"+str(r.lap.blocks+1))
		await get_tree().process_frame
	test.verify(r.lap.n==13 and r.lap.solved==10 and r.lap.skipped==1 and r.lap.guesses==1,"Auswertung über mehrere Runden")
	key(KEY_ESCAPE)
	await test.shot("pause")
	test.ck("exit_run")
	await test.shot("weiter")
	test.ck("train_finish")
	await test.shot("abschluss")
	key(KEY_ESCAPE)
	test.ck("train_finish")
	test.ck("train_end")
	test.verify(p.practice.is_empty() and p.last_practice.n==13 and p.last_practice.solved==10,"Gewertet")
	test.verify(not p.current.is_empty() and p.current.feedback.id=="ma0" and p.runs==0,"Kein Sprintrekord")
	await test.shot("ergebnis")
	test.ck("train_history")
	test.ck("event0")
	await test.shot("details")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.verify(g.screen=="training_result","Zurück zur Auswertung")
	g.go("timing")
	await test.shot("takt")
	test.logline("DAUERLAUF   13 Tore, 3 Runden, zwei unabhängige Spielstände, lokale Anpassung")
