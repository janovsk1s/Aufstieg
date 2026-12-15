extends Node

## Black-box keyboard route with a live 3D city. Save slots live under
## ../../work/probe-flux-* and never use the player's regular save directory.
var test
var g
var mode
var seen=[]
var inputs=0
var record
var before=""
var save_copy=""
var args=[]

func key(code,typed=false):
	inputs+=1
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=code
		e.physical_keycode=code
		if typed:e.unicode=code+32
		if code in [KEY_1,KEY_4]:e.unicode=code
		get_viewport().push_input(e,true)

func word(s):
	for ch in s:key(ch.unicode_at(0),true)

func pick(id):
	if id not in g.hooks:
		test.verify(false,"Taste fehlt "+id+" in "+mode.menu)
		return
	for i in 45:
		if g.keys.owner()==g.hooks[id]:
			key(KEY_ENTER)
			return
		key(KEY_TAB)
	test.verify(false,"Tab springt über "+id)

func snap(name):
	if name in seen:return
	seen.append(name)
	if g.screen=="chase":g.update_hud()
	g.keys.refresh()
	await test.shot(name)

func begin(probe):
	test=probe
	g=test.game
	mode=g.flux
	args=OS.get_cmdline_user_args()
	if "--live" in args:
		await realtime()
		return
	g.set_process(false)
	if "--foes" in args:
		await hangar_test()
		test.finish_test()
		return
	if "--endlos" in args:
		await endless_test()
		test.finish_test()
		return
	if "--altflux" in args:
		await archive_test()
		return
	if "--weiter" in args:
		await reload_profile()
		return
	# Park a live, partially typed arithmetic question.
	key(KEY_ENTER)
	key(KEY_SPACE)
	var courier=g.runner
	for i in 1200:
		if courier.phase=="think":break
		courier.run_frame(.02)
	key(KEY_1)
	key(KEY_ESCAPE)
	pick("exit_run")
	test.verify(g.screen=="home" and courier.lap.question.draft=="1","Geparkter Sprint mit Eingabe")
	before=JSON.stringify(g.s)
	save_copy=FileAccess.get_file_as_string(g.dir+"stand.json")
	word("FLZX")
	test.verify(g.screen=="home","Kein Einstieg mit falschem Code")
	word("FLUX")
	test.verify(g.screen=="flux" and mode.menu=="levels","Geheimer Einstieg am Titel")
	record=mode.records
	test.verify(record.unlocked==0 and record.user=="GAST","Erster Start")
	await get_tree().process_frame
	await snap("auswahl")
	if "--vollgas" in args:
		key(KEY_V)
		test.verify(record.turbo and record.unlocked==0,"Vollgas ab dem ersten Level")
		await snap("vollgas")
		pick("flux_turbo")
		test.verify(not record.turbo,"Vollgas mit Tab umschalten")
		key(KEY_V)
	for i in range(1,6):
		key(KEY_RIGHT)
		test.verify(mode.index==i,"Levelvorschau")
		key(KEY_ENTER)
		test.verify(g.screen=="flux","Gesperrt "+str(i))
		await snap("vorschau"+str(i+1))
	key(KEY_RIGHT)
	test.verify(mode.index==0,"Umlauf")
	key(KEY_F1)
	await snap("regeln")
	key(KEY_ESCAPE)
	key(KEY_T)
	await snap("leer")
	key(KEY_ESCAPE)
	key(KEY_N)
	word("NOVA")
	await snap("name")
	key(KEY_ENTER)
	test.verify(record.user=="NOVA" and mode.menu=="levels","Kürzel per Eingabe")
	if "--auswahl" in args:
		test.finish_test()
		return
	key(KEY_ENTER)
	test.verify(g.screen=="chase" and g.runner.stage_id==0 and g.runner.phase=="run","Lauf ohne Aufgaben")
	test.verify(g.city.gate_nodes.all(func(v):return not v.visible),"Keine Tore")
	var r=g.runner
	test.verify(r.turbo==("--vollgas" in args) and r.lives==(1 if r.turbo else 3),"Start im gewählten Modus")
	r.run_frame(.1)
	key(KEY_ESCAPE)
	test.verify(r.paused,"Pause")
	var frozen=r.distance
	g._process(.14)
	test.verify(frozen==r.distance,"Distanz hält")
	await snap("pause")
	pick("flux_tips")
	test.verify(not r.option.signals,"Hinweise aus")
	key(KEY_ENTER)
	test.verify(r.option.signals,"Hinweise an")
	key(KEY_ESCAPE)
	g.auto=false
	get_viewport().propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().process_frame
	await get_tree().process_frame
	g.auto=true
	test.verify(r.paused and not g.focus_pending,"Fokusverlust stoppt die Jagd")
	key(KEY_TAB)
	key(KEY_ENTER)
	test.verify(not r.paused,"Tastatur setzt fort")
	key(KEY_SHIFT)
	test.verify(r.slide>0. and r.buff==0.,"Shift im Arcade-Lauf")
	key(KEY_R)
	test.verify(g.runner!=r and g.runner.distance==0.,"Schneller Neustart")
	for frame in 900:
		if g.screen!="chase":break
		g.runner.run_frame(.035)
		if g.runner.phase=="crash" and "treffer" not in seen:
			await snap("treffer")
			test.verify(g.dash_ui.toast.text==("CAUGHT" if g.english else "ERWISCHT"),"Letzter Treffer sofort sichtbar")
	test.verify(g.screen=="flux" and mode.menu=="result" and not g.runner.won,"Niederlage")
	test.verify(record.unlocked==0 and record.total()==0 and record.boards[0].is_empty(),"Kein Eintrag für Niederlagen")
	await snap("verloren")
	key(KEY_R)
	for level in 6:
		test.verify(g.screen=="chase" and g.runner.stage_id==level,"Direkt zum nächsten Level")
		await play(level)
		if not g.runner.won:break
		test.verify(record.unlocked==mini(level+1,5),"Freigeschaltet "+str(level+1))
		test.verify(record.personal(level).ms==g.runner.result_ms and record.ok,"Eigene Zeit")
		test.verify(JSON.stringify(g.s)==before,"Lernstand unverändert "+str(level+1))
		await snap("sieg"+str(level+1))
		mode.tick(.3)
		key(KEY_ENTER)
	test.verify(g.screen=="flux" and mode.menu=="levels" and record.unlocked==5,"Zurück nach Finale")
	test.verify(record.total()==18,"18 Medaillen")
	key(KEY_V)
	test.verify(record.total()==0 and record.unlocked==5 and not mode.has_echo(),"Andere Wertung ohne Geist")
	key(KEY_V)
	test.verify(record.total()==18 and mode.has_echo(),"Zurück zur eigenen Wertung")
	key(KEY_N)
	word("FALKE")
	key(KEY_ENTER)
	test.verify(record.user=="FALKE" and record.personal(0).is_empty(),"Zweiter Name")
	test.verify(mode.has_echo() and record.show_echo,"Geist der besten Zeit verfügbar")
	key(KEY_G)
	test.verify(not record.show_echo,"Geist ausschalten")
	key(KEY_G)
	key(KEY_ENTER)
	test.verify(g.runner.echo.leader=="NOVA","Geist des ersten Spielers")
	key(KEY_ESCAPE)
	pick("flux_echo")
	test.verify(not g.runner.echo.enabled,"Geist in Pause aus")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	await play(0,false)
	key(KEY_ESCAPE)
	test.verify("geist" in seen,"Geist wurde gezeigt")
	key(KEY_T)
	test.verify(record.boards[0].size()==2 and record.boards[0][0].name=="NOVA","Zwei Spieler nach Laufzeit gereiht")
	await snap("rekorde")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.verify(g.screen=="home" and not g.city.visible,"Zurück auf Startseite")
	test.verify(JSON.stringify(g.s)==before,"Weder Lernstand noch Lernzeit verändert")
	test.verify(FileAccess.get_file_as_string(g.dir+"stand.json")==save_copy,"Lerndatei unverändert")
	key(KEY_ENTER)
	test.verify(g.runner.phase=="think" and g.runner.lap.question.draft=="1","Wiedereinstieg am alten Tor")
	test.verify(g.city.gate_nodes.all(func(v):return v.visible),"Tore wiederhergestellt")
	key(KEY_4)
	await get_tree().process_frame
	key(KEY_ENTER)
	test.verify(g.runner.phase=="feedback" and g.runner.lap.feedback.correct,"Lernen nach Arcade")
	test.logline("FLUX   %d Tastendrücke   %d / 18 Medaillen   %d Ansichten"%[inputs,record.total(),seen.size()])
	test.finish_test()

func play(level,boost=true):
	var r=g.runner
	var since=0.
	var old={}
	var tiny=1./60.
	for frame in 7200:
		if g.screen!="chase":break
		var b=r.barrier
		if b!=old:
			old=b
			since=0.
		if not b.is_empty() and r.phase=="run":
			var arrive=(b.d-r.distance-1.12)/maxf(1.,r.speed)
			var active=b.has("enemy")
			if not active or b.locked:since+=tiny
			if since>=.28:
				if active and b.enemy==mode.L.HUNTER:
					if b.lane==r.lane:key(KEY_A if r.lane>=0 else KEY_D)
				elif b.lane!=r.lane and (not active or b.enemy==mode.L.TWINS):
					key(KEY_D if b.lane>r.lane else KEY_A)
				if arrive<=.39 and arrive>.08:
					if b.what==g.LOW and r.altitude<=0.:key(KEY_SPACE)
					if b.what==g.HIGH and r.slide<=0.:key(KEY_SHIFT)
			if boost and r.charge==6 and r.buff<=0.:
				if not r.turbo or r.counters>=mode.L.COUNTERS[level] or (r.threat() and arrive<.24):key(KEY_CTRL)
			if not b.has("enemy") and b.what==g.WALL and abs(b.lane-r.lane)==2:await snap("doppel")
			if b.get("narrow",false) and arrive<.69:
				await snap("eng"+str(level+1))
				if arrive<.38:await snap("eng-nah"+str(level+1))
			if r.threat():
				var name="boss"+str(b.enemy) if b.boss else "gegner"+str(b.enemy)
				if arrive<.53:await snap(name)
				if arrive<.22:await snap(name+"-nah")
		r.run_frame(tiny)
		if not boost and r.echo.ahead>5.3 and r.phase=="run" and "geist" not in seen:
			test.verify(r.echo.actor.visible and r.echo.lead_time>0.,"Geist liegt vorn")
			await snap("geist")
		if not boost and r.distance>84. and "geist2" not in seen:await snap("geist2")
		if not boost and r.distance>115. and "geist3" not in seen:await snap("geist3")
		if level==0 and r.guard>.2:await snap("schutz")
		if boost and r.surge:await snap("sprint"+str(level+1))
		if boost and r.distance>r.info.end-18. and r.phase=="run":await snap("ziel"+str(level+1))
		if level==0 and r.distance>18. and "strecke" not in seen:await snap("strecke")
		if frame%95==0:await get_tree().process_frame
	test.verify(g.screen=="flux" and mode.menu=="result" and r.won,"Lauf geschafft "+str(level+1))
	test.verify(r.hits==0,"Fehlerfreie Route "+str(level+1))
	if r.turbo and boost:test.verify(r.counters>=mode.L.COUNTERS[level],"Genug Konter für die Medaille")
	test.logline("LEVEL %d   %d ms   %d Konter   %d Ausweichmanöver   %d Treffer"%[level+1,r.result_ms,r.counters,r.dodged,r.hits])

func archive_test():
	var previous=FileAccess.get_file_as_string(g.dir+"flux.json")
	word("FLUX")
	var p=mode.records
	test.verify(not previous.is_empty() and not p.old_boards.is_empty(),"Archiv 2.1 verfügbar")
	test.verify(p.unlocked==5 and p.old_boards[0].size()==2 and p.total(true)==18,"Alte Freischaltungen")
	test.verify(p.boards[5].is_empty() and not mode.has_echo(),"Keine gemischten Ergebnisse")
	if "--erneut" in args:
		test.verify(p.user=="NEU" and p.total()==3 and p.boards[0].size()==1,"Neue Bestzeit gespeichert")
	else:
		test.verify(p.user=="FALKE" and p.total()==0 and p.boards[0].is_empty(),"Frische Strecken und altes Kürzel")
	key(KEY_RIGHT)
	key(KEY_T)
	await snap("wertung")
	key(KEY_A)
	test.verify(mode.menu=="archive","Archiv per Taste")
	await snap("alt")
	pick("flux_archive")
	test.verify(mode.menu=="board","Neue Zeiten per Tab und Enter")
	if "--erneut" not in args:
		key(KEY_N)
		word("NEU")
		key(KEY_ENTER)
		key(KEY_ENTER)
		await play(0)
		test.verify(p.user=="NEU" and p.total()==3 and p.unlocked==5 and p.ok,"Neue Zeit nach Übernahme")
	else:
		key(KEY_ESCAPE)
		key(KEY_ENTER)
		test.verify(g.runner.echo.leader=="NEU","Geist der langen Strecke")
	test.verify(FileAccess.get_file_as_string(g.dir+"flux.json")==previous,"Alte Datei unverändert")
	test.finish_test()

func reload_profile():
	word("FLUX")
	var p=mode.records
	test.verify(p.unlocked==5 and p.total()==18 and p.user=="FALKE","Wiedereinstieg mit 6 Leveln und 18 Medaillen")
	test.verify(p.boards[0].size()==2 and p.boards[5].size()==1,"Rekorde nach Neustart")
	test.verify(p.turbo==("--vollgas" in args),"Tempo nach Neustart")
	test.verify(g.s.sprint.current.has("feedback") and g.s.sprint.current.feedback.correct,"Sprint noch gespeichert")
	await snap("neustart")
	key(KEY_ENTER)
	test.verify(g.screen=="chase" and g.runner.stage_id==5,"Finale nach Neustart")
	test.verify(g.runner.echo.leader=="NOVA" and g.runner.echo.enabled,"Geist nach Neustart")
	key(KEY_ESCAPE)
	pick("flux_exit")
	test.verify(g.screen=="home" and g.sprint_music.stream==mode.normal_music,"Musik und Startmenü zurück")
	test.finish_test()

func realtime():
	var start=Time.get_ticks_msec()
	g.auto=false
	g.update_music(false)
	await get_tree().create_timer(.25).timeout
	word("FLUX")
	await get_tree().create_timer(.43).timeout
	test.verify(mode.records.turbo==("--vollgas" in args),"Richtiges Tempo im Echtzeittest")
	test.verify(mode.index==5 and g.sprint_music.playing and g.sprint_music.stream==mode.theme,"Geladene Endstrecke und Musikwechsel")
	key(KEY_ENTER)
	var r=g.runner
	var frames=0
	var last_tick=Time.get_ticks_usec()
	var samples=[]
	var moves={}
	var old={}
	var since=0.
	var pauses=0
	while g.screen=="chase" and Time.get_ticks_msec()-start<130000:
		await get_tree().process_frame
		if g.screen!="chase":break
		if g.focus_pending or r.paused:
			if r.paused:
				key(KEY_ESCAPE)
				pauses+=1
			last_tick=Time.get_ticks_usec()
			continue
		var now=Time.get_ticks_usec()
		var dt_ms=(now-last_tick)*.001
		if r.phase=="run" and r.elapsed>.5:samples.append(dt_ms)
		last_tick=now
		var b=r.barrier
		if b!=old:
			old=b
			since=0.
		if not b.is_empty() and r.phase=="run":
			var arrive=(b.d-r.distance-1.12)/maxf(1.,r.speed)
			var active=b.has("enemy")
			if not active or b.locked:since+=dt_ms*.001
			if since>=.28:
				if active and b.enemy==mode.L.HUNTER:
					if b.lane==r.lane:key(KEY_A if r.lane>=0 else KEY_D)
				elif b.lane!=r.lane and (not active or b.enemy==mode.L.TWINS):
					key(KEY_D if b.lane>r.lane else KEY_A)
				if arrive<=.39 and not moves.has(b.d):
					moves[b.d]=true
					if b.what==g.LOW:key(KEY_SPACE)
					if b.what==g.HIGH:key(KEY_SHIFT)
		if r.charge==6 and r.buff<=0.:
			if not r.turbo or r.counters>=mode.L.COUNTERS[mode.index] or (r.threat() and b.d-r.distance-1.12<r.speed*.24):key(KEY_CTRL)
		if r.phase=="run" and frames%1200==0:
			test.logline("LIVE   Strecke %.0f   Gegner %d   Bilder %d"%[r.distance,r.counters+r.dodged,frames])
		frames+=1
	test.verify(g.screen=="flux" and r.won and r.hits==0 and r.crown==3,"Finale ohne Treffer")
	test.verify(r.echo.leader!="" and r.counters>0 and r.dodged>0,"Zeitgeist und Konter")
	await test.shot("live-ende")
	samples.sort()
	if not samples.is_empty():
		var elapsed=(Time.get_ticks_msec()-start)*.001
		test.logline("LIVE   %.2f s   %d frames   %d samples   median %.2f ms   p95 %.2f ms   p99 %.2f ms   peak %.2f ms"%[elapsed,frames,samples.size(),samples[samples.size()/2],samples[int(samples.size()*.95)],samples[int(samples.size()*.99)],samples[-1]])
	test.logline("Eingaben %d   Pausen %d   Konter %d   Ausgewichen %d   Ziel %d ms"%[inputs,pauses,r.counters,r.dodged,r.result_ms])
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.verify(g.screen=="home" and g.music.playing and not g.sprint_music.playing,"Musik nach FLUX")
	test.finish_test()

func check_biome(index):
	var place=g.city.landscape
	test.verify(index==g.region_index() and index==place.index,"Gewählte Landschaft "+str(index))
	test.verify(g.city.sky_mat.get_shader_parameter("region")==index,"Passender Horizont")
	for i in place.groups.size():
		if i==index:test.verify(place.groups[i].size()>=g.city.city_blocks.size(),"Alle Abschnitte vorhanden")
		for node in place.groups[i]:
			test.verify(node.visible==(i==index),"Nur eine Kulisse sichtbar")
	for block in g.city.city_blocks:
		test.verify(block.is_inside_tree() and block.transform==Transform3D.IDENTITY,"Unveränderte Fahrbahn")

func hangar_test():
	if "--weiter" in args:
		test.verify(g.region_index()==2,"Fjord nach Neustart")
		key(KEY_ENTER)
		check_biome(2)
		await snap("fjord-sprint")
		return
	test.verify(g.region_index()==(2 if g.season_index()==g.Seasons.WINTER else 1),"Startkulisse folgt der Saison")
	g.s.landscape=1
	key(KEY_B)
	test.verify(g.region_index()==2 and g.screen=="home","B am Titel")
	pick("setup")
	key(KEY_B)
	test.verify(g.region_index()==0 and g.screen=="setup","B in der Sprint-Auswahl")
	key(KEY_ESCAPE)
	word("FLUX")
	check_biome(0)
	key(KEY_K)
	test.verify(mode.menu=="league" and mode.League.board(mode.records).self.points==0,"Leere Liga")
	key(KEY_N)
	word("LUNA")
	key(KEY_ENTER)
	test.verify(mode.menu=="league" and mode.records.user=="LUNA","Name in der Liga")
	key(KEY_ESCAPE)
	key(KEY_B)
	check_biome(1)
	var records_before=JSON.stringify(mode.records.openings)
	var street=g.city.city_blocks.duplicate()
	key(KEY_M)
	test.verify(mode.world.card==4,"M in der Levelwahl")
	key(KEY_F1)
	key(KEY_M)
	test.verify(mode.world.card==5 and mode.menu=="rules","M in den Regeln")
	key(KEY_ESCAPE)
	key(KEY_I)
	test.verify(mode.world.card==0 and mode.menu=="infinite","Manta zum Einstieg")
	for id in 8:
		if id==1:pick("flux_hangar")
		elif id>1:key(KEY_M)
		test.verify(mode.world.card==id,"Vorschau "+str(id))
		var card=mode.Fleet.CARDS[id]
		for model in mode.world.display:
			test.verify(model.get("shell",0)==card[0] and model.kind==card[1] and model.boss==card[2],"Modell passt zum Text")
		await snap("hangar"+str(id))
	key(KEY_M)
	test.verify(mode.world.card==0 and records_before==JSON.stringify(mode.records.openings),"Vorschau ändert keinen Lauf")
	pick("landscape")
	check_biome(2)
	test.verify(street==g.city.city_blocks,"Straße bleibt erhalten")
	var saved=JSON.parse_string(FileAccess.get_file_as_string(g.dir+"stand.json"))
	test.verify(saved.landscape==2,"Kulisse lokal gesichert")
	await snap("fjord")
	key(KEY_ENTER)
	test.verify(g.screen=="chase" and g.runner.endless,"Start nach Wechsel")
	key(KEY_M)
	key(KEY_B)
	check_biome(2)
	mode.start_infinite(630027)
	var r=g.runner
	var seen_forms={}
	var last={}
	var done=false
	var start=0.
	var pairs=0
	for frame in 8700:
		if r.phase!="run" or r.total_metres()>=6550:break
		var b=r.barrier
		if b!=last:
			last=b
			done=false
			start=r.race_time
		if b.has("enemy"):
			if not r.threat():
				test.verify(b.rigs.all(func(rig):return not rig.node.visible),"Kein Hinweis vor Signal")
			elif not done and r.race_time-r.reaction.onset>=.215:
				g.update_hud()
				test.verify(mode.stats.threat.text.begins_with(g.loc(mode.Fleet.title(b))),"Richtige Gegnerkennung")
				test.verify(b.rigs.all(func(rig):return rig.node.visible and rig.get("shell",0)==b.shell),"Modell sichtbar")
				if b.shell>0:
					var code="%d-%d"%[b.shell,b.enemy]
					if not seen_forms.has(code):await snap("enemy-"+code)
					seen_forms[code]=true
				if b.get("beat",0)==2:pairs+=1
				if b.enemy==mode.L.RUNNER:key(KEY_SPACE)
				elif b.enemy==mode.L.GLIDER:key(KEY_SHIFT)
				elif b.enemy==mode.L.HUNTER:key(KEY_A if r.lane>0 else KEY_D)
				else:key(KEY_D if b.lane>r.lane else KEY_A)
				done=true
		else:
			if r.race_time-start>=.18 and (b.what==g.WALL or b.get("narrow",false)) and r.lane!=b.lane:key(KEY_A if b.lane<r.lane else KEY_D)
			if not done and b.what!=g.WALL and b.d-r.distance-1.12<r.speed*.31:
				key(KEY_SPACE if b.what==g.LOW else KEY_SHIFT)
				done=true
		r.run_frame(.025)
		if frame%70==0:await get_tree().process_frame
		if r.covered>0 and r.distance>1301.:await snap("fjord-loop")
	test.verify(r.hits==0 and r.total_metres()>=6550 and r.covered>0,"Fjord über die Naht hinweg")
	if not r.barrier.done and r.barrier.get("beat",0)==2 and done:pairs-=1
	test.verify(seen_forms.size()==8 and pairs>0 and mode.world.fleet.doubles==pairs and mode.world.fleet.attempts==pairs,"Alle Angriffe und vollständige Doppel")
	test.logline("FLOTTENTEST   %d m    %d Varianten    %d/%d Doppel    %d Treffer"%[r.total_metres(),seen_forms.size(),mode.world.fleet.doubles,pairs,r.hits])
	key(KEY_ESCAPE)
	pick("flux_bank")
	await snap("fleet-result")
	key(KEY_R)
	test.verify(mode.world.fleet.attempts==0 and mode.world.fleet.doubles==0,"Doppelzähler je Lauf")
	key(KEY_ESCAPE)
	pick("flux_bank")
	key(KEY_ESCAPE)
	key(KEY_K)
	var ranking=mode.League.board(mode.records)
	test.verify(mode.menu=="league" and ranking.self.points==6 and ranking.self.tier==1,"Sechs Distanzpunkte")
	key(KEY_N)
	word("NOVA")
	key(KEY_ENTER)
	ranking=mode.League.board(mode.records)
	test.verify(ranking.self.points==0 and ranking.runners.size()==2 and ranking.runners[0].name=="LUNA","Eigenes Profil pro Kürzel")
	await snap("league")
	key(KEY_K)
	test.verify(mode.menu=="infinite","Von der Liga zu Endlos")

func endless_test():
	var original=JSON.stringify(g.s)
	word("FLUX")
	record=mode.records
	test.verify(mode.menu=="levels" and g.hooks.has("flux_infinite"),"Endlos anwählbar")
	await snap("auswahl")
	key(KEY_I)
	test.verify(mode.menu=="infinite","I")
	if "--weiter" in args:
		test.verify(record.user=="NOVA" and not record.best_distance().is_empty(),"Endlos gespeichert")
		test.verify(record.total()==0 and record.unlocked==0 and record.personal(0).is_empty(),"Level und Medaillen getrennt")
		key(KEY_T)
		await snap("bestweiten")
		key(KEY_V)
		test.verify(record.best_distance().is_empty(),"Rekorde nach Tempo getrennt")
		key(KEY_V)
		key(KEY_ESCAPE)
		key(KEY_ESCAPE)
		key(KEY_ENTER)
		test.verify(g.screen=="chase" and not g.runner.endless and not g.city.looping,"Festes Level nach Endlos")
		return
	key(KEY_N)
	word("NOVA")
	key(KEY_ENTER)
	test.verify(record.user=="NOVA" and mode.menu=="infinite","Name aus Endlos")
	key(KEY_T)
	await snap("leer")
	key(KEY_ESCAPE)
	key(KEY_V)
	key(KEY_ENTER)
	var r=g.runner
	test.verify(g.screen=="chase" and r.endless and r.lives==1,"Vollgas Endlos")
	var first_seed=r.waves.rng.seed
	var opening=r.waves.opening
	key(KEY_R)
	test.verify(g.runner.waves.rng.seed!=first_seed and g.runner.endless,"Frische Folge nach R")
	var fresh=g.runner.waves.opening
	test.verify(fresh.moves[0]!=opening.moves[0] and fresh.foe!=opening.foe and fresh.sky!=opening.sky,"Neues Startmanöver, neuer Angriff und neuer Himmel nach R")
	key(KEY_ESCAPE)
	key(KEY_TAB)
	test.verify(g.runner.paused and g.keys.owner()==g.hooks.flux_resume,"Pause per Tab")
	pick("flux_bank")
	test.verify(mode.menu=="survived" and record.best_distance().is_empty(),"Kein Nullrekord")
	key(KEY_ESCAPE)
	key(KEY_V)
	await snap("menue")
	key(KEY_ENTER)
	test.verify(g.runner.lives==3,"Drei Leben")
	# Let a fresh run fail without input. Both paths must reach the same
	# scorecard and the learning profile must never be touched.
	for i in 900:
		if g.screen!="chase":break
		g._process(.05)
	test.verify(mode.menu=="survived" and g.runner.lives==0,"Natürlicher Treffer beendet Endlos")
	await snap("aus")
	g._process(.25)
	key(KEY_ENTER)
	test.verify(g.screen=="chase" and g.runner.endless,"Noch einmal")
	mode.start_infinite(630027)
	await get_tree().process_frame
	r=g.runner
	var previous={}
	var moved=false
	var dt=.025
	var start=0.
	var max_count=0
	var last_m=-1
	var long_run="--weit" in args
	var goal=32000 if long_run else 4730
	for frame in 60000:
		if r.phase!="run" or r.total_metres()>=goal:break
		var b=r.barrier
		if b!=previous:
			previous=b
			moved=false
			start=r.race_time
		if b.has("enemy"):
			if r.threat() and not moved and r.race_time-r.reaction.onset>=.215:
				if b.enemy==mode.L.RUNNER:key(KEY_SPACE)
				elif b.enemy==mode.L.GLIDER:key(KEY_SHIFT)
				elif b.enemy==mode.L.HUNTER:key(KEY_A if r.lane>0 else KEY_D)
				else:key(KEY_D if b.lane>r.lane else KEY_A)
				moved=true
				if r.wave==2:await snap("signal")
				if b.boss:await snap("krone")
		else:
			if r.race_time-start>=.18 and (b.what==g.WALL or b.get("narrow",false)) and r.lane!=b.lane:key(KEY_A if b.lane<r.lane else KEY_D)
			if not moved and b.what!=g.WALL and b.d-r.distance-1.12<r.speed*.31:
				key(KEY_SPACE if b.what==g.LOW else KEY_SHIFT)
				moved=true
		var prev_hits=r.hits
		r.run_frame(dt)
		if r.hits!=prev_hits:test.logline("TREFFER  "+r.last_hit+" "+str(r.total_metres())+" m   "+str(b.what)+" "+str(b.lane)+" / "+str(r.lane))
		if frame%40==0:
			max_count=maxi(max_count,g.city.pieces.size())
			test.verify(g.city.pieces.size()<110 and g.city.spinners.size()<78 and g.city.route_root.get_child_count()<160,"Begrenzte Strecke")
			test.verify(r.total_metres()>last_m and r.distance<r.Track.LOOP_END,"Stetige öffentliche Distanz")
			last_m=r.total_metres()
			await get_tree().process_frame
		if r.covered==0 and r.distance>4065.:await snap("kurve")
		if r.covered>0 and r.distance>1301.:await snap("naht")
	test.logline("ENDLOS   %d m   Welle %d   %d Treffer   %d/%d   %d ms   %d Elemente maximal"%[r.total_metres(),r.wave,r.hits,r.reaction.correct,r.reaction.trials,r.reaction.median,max_count])
	test.verify(r.total_metres()>=goal and r.hits==0,"Reagierbarer Lauf")
	test.verify(r.reaction.correct>41 and r.reaction.accuracy()==100 and r.reaction.median==225,"Erstes Manöver ab sichtbarem Signal")
	test.verify(r.wave>10 and r.covered>0 and r.speed>38.,"Tempo wächst über die Stadtgrenze")
	test.verify(JSON.stringify(g.s)==original,"Lernprofil unverändert")
	key(KEY_ESCAPE)
	await snap("pause")
	pick("flux_bank")
	test.verify(record.ok and record.best_distance().get("metres",0)>=goal,"Distanz gesichert")
	await snap("ergebnis")
	key(KEY_T)
	await snap("liste")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	test.verify(mode.menu=="levels" and record.personal(0).is_empty(),"Zurück zur Levelwahl")
