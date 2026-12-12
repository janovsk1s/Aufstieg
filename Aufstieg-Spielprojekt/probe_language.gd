extends Node

## Round-trip the real F2 key, including loaded German answers and drafts.
## Only run via --testlauf --language [--weiter], in a separate save slot.
var test
var g
var mem
var checked=0
var permutations=0
var typed=0

func check(ok,note):
	checked+=1
	test.verify(ok,note)

func press(code):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		get_viewport().push_input(event,true)

func switch_to(en):
	var previous=g.screen
	check(g.hooks.has("language"),"switch available in "+previous)
	press(KEY_F2)
	check(g.english==en and previous==g.screen,"switch in "+previous)
	check(g.saved_ok and g.s.language==("en" if en else "de"),"saved locale")
	test.check_layout()

func begin(probe,resume):
	test=probe
	g=test.game
	mem=g.memory
	g.set_process(false)
	if resume:
		check(g.english and g.s.get("language","")=="en","restored English")
		check(g.cards.ma0.title=="The booklet order","restored content")
		check(mem.profile.current.question.draft=="-2,","restored draft")
		check(g.s.blitz.round.q.draft=="-3.","restored workshop draft")
		check(g.s.notes.ma0=="Nicht übersetzen · Antwort","saved notes")
		check(mem.sprint_subject()=="ma" and mem.profile.current.subject=="","keeps old route")
		switch_to(false)
		check(g.cards.ma0.title=="Der Heftauftrag" and mem.sprint_subject()=="de","German preference")
		check(mem.profile.current.question.draft=="-2,","German draft")
		check(g.s.notes.ma0=="Nicht übersetzen · Antwort","unchanged notes")
		switch_to(true)
		g.go("blitz")
		check(g.edits[0].text=="-3.","visible draft")
		await test.shot("resumed")
	else:
		check(not g.english and g.cards.ma0.title=="Der Heftauftrag","German default")
		var original=JSON.stringify([g.cards,g.alt,g.syllabus,g.praxis.pairs])
		var lap=mem.create_run()
		var question=mem.deal(lap)
		question.draft="-2,"
		var old=lap.duplicate(true)
		g.s.notes.ma0="Nicht übersetzen · Antwort"
		mem.profile.config.subject="de"
		mem.profile.practice_cfg.subject="en"
		switch_to(true)
		check(mem.sprint_subject()=="ma" and mem.practice_options().subject=="ma","English math default")
		check(mem.profile.current==old and mem.display_question(question).text!=question.text,"translated active question")
		check(mem.display_question(question).draft=="-2,","preserved active question")
		check_content()
		switch_to(false)
		check(original==JSON.stringify([g.cards,g.alt,g.syllabus,g.praxis.pairs]),"original restored")
		check(mem.practice_options().subject=="en" and mem.sprint_subject()=="de","independent presets")
		check(mem.profile.current==old,"round trip")
		test.pointer("language")
		check(g.english,"mouse switch")
		for code in [KEY_F,KEY_L,KEY_U,KEY_X]:press(code)
		check(g.screen=="flux","hidden FLUX shortcut")
		g.flux.records.set_user("FUCHS")
		switch_to(false)
		press(KEY_I)
		check(g.flux.menu=="infinite","infinite shortcut")
		switch_to(true)
		check(g.flux.menu=="infinite" and g.flux.records.user=="FUCHS","mode and player retained")
		g.go("home")
		g.go("options")
		switch_to(false)
		g.go("games")
		g.go("flight")
		switch_to(true)
		check(g.activities.flight.menu=="config","Ring Flight")
		await test.shot("ring")
		for screen in ["plan","dates","exam","blitz"]:
			g.go(screen)
			await test.shot(screen)
		g.blitz_start("mix",3)
		test.put(0,"-3.")
		press(KEY_F2)
		check(g.english and g.edits[0].text=="-3.","no switching in a question")
		g.go("home")
		switch_to(false)
		switch_to(true)
		check(mem.profile.current==old and g.s.blitz.round.q.draft=="-3.","all drafts and route retained")
		var saved=JSON.parse_string(FileAccess.get_file_as_string(g.dir+"stand.json"))
		check(saved.language=="en" and saved.notes.ma0==g.s.notes.ma0,"saved English")
		check(saved.sprint.current.question.text==question.text,"canonical question on disk")
	test.logline("LANGUAGE  %d checks, %d shuffles, %d numeric gates (including archive)"%[checked,permutations,typed])
	test.finish_test()

func check_content():
	var lang=g.lang
	check(lang.missions.size()==34 and lang.practice.size()==51,"math coverage")
	for id in g.bank.ma:
		var de=lang.original_cards[id]
		var en=g.cards[id]
		for k in ["right","correct","key","value","eps","id","f","rival"]:
			check(en.get(k)==de.get(k),id+" scoring "+k)
		for k in ["intro","guide","lesson","transfer","model","review","solution","why"]:
			check(en[k]!=de[k] and not en[k].is_empty(),id+" "+k)
		for k in ["choices","feedback","answers","hints","checks","opts"]:
			check(en[k].size()==de[k].size(),id+" "+k)
		check(g.alt[id].key==lang.original_reviews[id].key and g.alt[id].review!=lang.original_reviews[id].review,id+" recall")
		var log={"phase":"Vermutung","id":id,"antwort":de.choices[0]}
		check(lang.journal_answer(log)==en.choices[0],id+" journal")
		log.phase="Abruf"
		log.antwort=de.review+"\n"+de.answers[2]+"\nBereit"
		check(lang.journal_answer(log)==en.review+"\n"+en.answers[2]+"\nBereit",id+" journal note")
		log.phase="Transfer"
		log.ergebnis="Zahl falsch"
		log.antwort="Rechner & Formeln"
		check(lang.journal_answer(log)==log.antwort,id+" authored text")
		for variant in mem.library[id].size():
			var key=id+"."+str(variant)
			check_gate(id,variant,2,key)
			if key in mem.PRACTICE_231:check_gate(id,variant,1,key+"@1")
	for i in g.syllabus.size():
		var row=g.syllabus[i]
		if not row.id.begins_with("ma-"):
			check(row==lang.original_rows[i],row.id+" kept original")
			continue
		var pair=g.praxis.pairs[row.id]
		var orig=lang.original_pairs[row.id]
		check(pair.id==orig.id and pair.variant==orig.variant and pair.get("number")==orig.get("number"),row.id+" key")
		check(row.topic!=lang.original_rows[i].topic and pair.change!=orig.change and pair.reason!=orig.reason,row.id+" language")
	check(g.hall_result_text({"result":"31,5 / 42 · Ziel erreicht · nur Training"})=="31.5 / 42 · Goal reached · practice only","exam history")
	check(permutations==6*lang.gates.size(),"no orphaned gates")

func check_gate(id,variant,edition,key):
	var row={"id":id,"variant":variant,"edition":edition}
	var item=mem.item_for(row)
	var copy=mem.display_item(row)
	var words=g.lang.gates.get(key,[])
	check(words.size()==7,key+" coverage")
	if words.size()!=7:return
	check(copy.slice(0,5)==words.slice(0,5),key+" item")
	if key not in mem.PRACTICE_231 and key not in mem.archived_232 and edition==2:
		var archived=row.duplicate()
		archived.edition=1
		check(mem.display_item(archived)==copy,key+" ordinary history")
	if item.size()==6:
		typed+=1
		var parsed=mem.parse_entry(copy[1],mem.unit_of(copy[1]))
		check(copy[5]==item[5] and parsed!=null and absf(parsed-item[5])<.00001,key+" numeric key "+copy[1])
	for order in [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]:
		var q=row.duplicate()
		q.text=item[0]
		q.options=order.map(func(n):return item[n])
		q.correct=order.find(1)
		q.draft="3,0"
		var view=mem.display_question(q)
		check(view.options==order.map(func(n):return words[n]) and view.options[view.correct]==words[1],key+" shuffle")
		check(q.text==item[0] and q.options[0]==item[order[0]] and view.draft==q.draft,key+" immutable")
		permutations+=1
	for i in 2:
		var entry=row.merged({"answer":item[2+i],"typed":false,"hint":"..."})
		check(mem.display_answer(entry)==words[2+i] and mem.display_hint(entry)==words[5+i],key+" hint")
		var other=mem.parse_entry(entry.answer,mem.unit_of(entry.answer))
		if item.size()==6 and other!=null:
			entry.typed=true
			entry.answer=str(other).replace(".",",")
			check(mem.display_hint(entry)==words[5+i] and mem.display_answer(entry)==entry.answer,key+" typed")
