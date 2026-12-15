extends "res://tests/checks_layout_tests.gd"

## Drive actual text controls with key down/up events. Programmatic text
## assignment can't catch a global hotkey stealing a letter from a reply.
const Ledger=preload("res://aurora/returns.gd")
const First=preload("res://aurora/numbers.gd")
const Letters=preload("res://learning/latvian.gd")
var failures=0
var checks=0
var nkeys=0

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		if failures<=8:printerr("FAIL ",note)

func send(code,text=0,alt=false,shift=false):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	e.physical_keycode=code
	e.unicode=text
	e.alt_pressed=alt
	e.shift_pressed=shift
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	nkeys+=1

func enter_text(text,lv=false):
	for ch in text:
		var low=ch.to_lower()
		var base=Letters.BASE if lv else "AOUS"
		var pos=(Letters.LETTERS if lv else "äöüß").find(low)
		if pos>=0:
			send(base.unicode_at(pos),0,true,ch==ch.to_upper())
		else:
			var code=ch.to_upper().unicode_at(0)
			send(code,ch.unicode_at(0),false,ch!=low)
		await process_frame

func run_all():
	g=Game.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(g)
	await process_frame
	send(KEY_O)
	a=g.aurora
	c=a.game
	c.rng.seed=210432
	var list=[]
	for wanted in ["aur_de_08","aur_en_02","aur_lv_18"]:
		for item in c.calls:
			if item.id==wanted:list.append(item)
	list.append(First.make("ma",1,2,g.english,c.rng))
	list.append(First.make("bw",2,3,g.english,c.rng))
	var sample={"seed":908,"day":g.day,"en":g.english,"results":[]}
	for m in list:sample.results.append({"radio":Ledger.record(m),"first":true,"storm":0})
	c.info.wins=1
	check(Ledger.archive(c.info,sample),"five calls")
	a.menu()
	send(KEY_R)
	var desk=a.post
	check(a.view=="post_map","keyboard opens log")
	for i in 5:
		send(KEY_1+i)
		check(a.view=="post_task" and g.keys.owner()==desk.editor,"text focus")
		var m=desk.questions[0]
		var key=m.answers[0]
		if i==0:
			await enter_text("Abc")
			send(KEY_F1)
			check(a.view=="post_source","show original")
			send(KEY_F1)
			check(desk.editor.text=="Abc","draft across original")
			for j in 3:send(KEY_BACKSPACE)
			await process_frame
			check(desk.editor.text=="","erase")
			send(KEY_ENTER)
			check(a.view=="post_task","empty blocked")
		if i==1:
			await enter_text("This came too late.")
			send(KEY_ENTER)
			check(a.view=="post_result" and desk.result=="repair","failed attempt")
			send(KEY_ENTER)
			check(a.view=="post_task" and desk.editor.text.is_empty(),"fresh input after correction")
		if m.kind=="number":key=key.replace(".",",")
		await enter_text(key,i==2)
		check(desk.editor.text==key and desk.draft==key,"lossless keyboard "+m.id+" read "+desk.editor.text)
		if m.kind=="number":
			check(desk.pending>0,"instant match")
			await enter_text("9")
			check(desk.pending==0,"a continuing number is still editable")
			send(KEY_BACKSPACE)
			await process_frame
			check(desk.pending>0,"correction rematches")
			await create_timer(.165).timeout
			a.tick(.016)
		else:send(KEY_ENTER)
		check(a.view=="post_result" and Ledger.total(desk.chart)==i+1,"full response "+m.id)
		send(KEY_ESCAPE)
		check(a.view=="post_map","return from feedback")
	send(KEY_C)
	check(a.view=="log" and c.info.paint==4,"Comet selected")
	send(KEY_1)
	check(c.info.paint==0,"rescue")
	send(KEY_5)
	check(c.info.paint==4,"Comet re-equipped by number")
	send(KEY_ESCAPE)
	send(KEY_ESCAPE)
	check(g.screen=="home","home")
	check(not "This came too late" in JSON.stringify(g.s),"private input absent")
	await process_frame
	print("RETURN KEYS   ",nkeys," keystrokes, ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
