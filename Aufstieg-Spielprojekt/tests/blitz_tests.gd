extends SceneTree

class TestStation:
	extends "res://blitz.gd"
	func save_game():
		pass
	func delay_save():
		pass
var b
var failures = []
var count = 0

func _initialize():
	call_deferred("run_all")

func check_layout():
	for entry in b.ui_boxes:
		if entry[0].get_minimum_size().y > entry[1]+4:
			failures.append("overflow: %s (%d > %d)" % [entry[0].text, entry[0].get_minimum_size().y, entry[1]])
	for element in b.edits:
		if element.get_global_rect().end.y>900: failures.append("field overflow")
	count += 1

func press(key):
	if not b.hooks.has(key):
		failures.append("missing "+key)
		return
	b.hooks[key].pressed.emit()
	check_layout()

func run_all():
	b = TestStation.new()
	root.add_child(b)
	b.day = "2026-12-12"
	b.stamp = b.dnum(b.day)
	b.auto = true
	if "--english" in OS.get_cmdline_user_args():
		b.lang.labels=b.lang.load_table("labels")
		b.lang.english=true
	b.setup_ui()
	b.blitz_view()
	seed(397451)
	check_layout()
	for i in 8:
		for lvl in 3:
			for z in 100:
				var q = b.blitz_make(i,lvl)
				if b.english:
					var localized=b.blitz_display(q)
					if localized.ask==q.ask or localized.hint==q.hint or localized.explain==q.explain or localized.answer!=q.answer:failures.append("Problem translation "+str(q))
					for slot in q.traps.size():
						if localized.traps[slot][0]!=q.traps[slot][0] or localized.traps[slot][1]==q.traps[slot][1]:failures.append("Trap translation "+str(q))
				var a = q.v[0]
				var k = q.v[1]
				var x = q.v[2]
				var c = q.v[3]
				var y = q.v[4]
				var v = 0.0
				match i:
					0:v = float(y-k)/(a-c)
					1:v = (a+c)*x+a*k
					2:v = [k*a*.01,k*(1-a*.01),(k-c)/(1-a*.01)][lvl]
					3:v = float(y-k)/a if lvl==2 else a*x+k
					4:v = round(a*.1)*round(k*.1)*100
					5:v = (a*pow(x+1,2)+k*(x+1)-a*pow(x-1,2)-k*(x-1))/2.0
					6:v = a*x-k*x-(c if lvl==2 else 0)
					7:v = [k*(1+a*.01),y/(1+a*.01),y-y/(1+a*.01)][lvl]
				if abs(v-q.answer)>.00001: failures.append(str(q))
	for i in 9:
		press("blitz_topic"+str(i) if i<8 else "blitz_mix")
		for n in 5:
			b.s.blitz = JSON.parse_string(JSON.stringify(b.s.blitz))
			b.blitz_view()
			check_layout()
			await process_frame
			if n==0:
				press("blitz_change")
				press("blitz_resume")
			if n==2:
				press("blitz_hint")
			if n==4:
				b.edits[0].text = "−15,5"
				press("blitz_submit")
				await process_frame
				b.edits[0].text="100,5"
				press("blitz_submit")
				await process_frame
				press("blitz_reveal")
			else:
				b.edits[0].text=str(b.s.blitz.round.q.answer)
				press("blitz_submit")
			await process_frame
			b.s.blitz = JSON.parse_string(JSON.stringify(b.s.blitz))
			b.blitz_view()
			press("blitz_next")
			await process_frame
		press("blitz_menu")
	assert(b.s.blitz.log.size()==45)
	# A five-hit streak may adjust difficulty but cannot earn a week off.
	press("blitz_topic0")
	for i in 5:
		b.edits[0].text=str(b.s.blitz.round.q.answer)
		press("blitz_submit")
		if b.s.blitz.round.q.due!=b.stamp+1:failures.append("same-day spacing")
		press("blitz_next")
	press("blitz_menu")
	b.stamp+=1
	b.s.blitz=JSON.parse_string(JSON.stringify(b.s.blitz))
	b.blitz_view()
	press("blitz_topic0")
	b.edits[0].text=str(b.s.blitz.round.q.answer)
	press("blitz_submit")
	if b.s.blitz.round.q.due!=b.stamp+3:failures.append("delayed success")
	press("blitz_next")
	press("blitz_hint")
	press("blitz_reveal")
	if b.s.blitz.round.q.due!=b.stamp+1 or b.s.blitz.round.q.solo:failures.append("hint protection")
	press("blitz_next")
	b.edits[0].text=str(b.s.blitz.round.q.answer+1)
	press("blitz_submit")
	press("blitz_reveal")
	if not b.s.blitz.round.q.shown:failures.append("reveal after one error")
	for f in failures.slice(0,5):print("FAIL ",f)
	print("Blitz checks 2400 questions, ",count," screens, ",b.s.blitz.log.size()," saved, ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
