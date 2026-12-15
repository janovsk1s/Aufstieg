extends SceneTree

const Air=preload("res://aurora/expedition.gd")
const Book=preload("res://aurora/returns.gd")
const Search=preload("res://aurora/search.gd")
const Numbers=preload("res://aurora/numbers.gd")

var checked=0
var failed=0
var count=0
var used={}
var rounds=0

func check(ok,label):
	checked+=1
	if not ok:
		failed+=1
		if failed<10:print("FAIL ",label)

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or OS.has_feature("template"):
		quit(1)
		return
	test_coverage()
	for en in [false,true]:
		for channel in 7:test_run(channel,en)
	print("RETURN CALLS   ",checked," checks, ",rounds," charts, ",count," parts, ",used.size()," source IDs, ",failed," failures")
	quit(1 if failed>0 else 0)

func test_coverage():
	var bank=Book.load_texts()
	check(bank.size()==92,"one language case per contact or mixed call")
	var rng=RandomNumberGenerator.new()
	rng.seed=177245
	var player=Air.new()
	player.setup({},false,123)
	var cases=player.calls.duplicate(true)
	var radar={}
	for i in 120:
		var message=Search.make(i%5,int(i/5)%2,false,rng,radar.keys())
		radar[message.id]=message
	cases.append_array(radar.values())
	for key in ["ma","bw"]:
		for family in Numbers.count(key):
			cases.append(Numbers.make(key,family,0,true,rng))
	check(cases.size()==116,"represented all original sources")
	for task in cases:
		var original=Book.record(task)
		check(original.id==task.id and not original.has("order") and not original.has("cols"),"minimal record")
		if original.kind!="number":
			var text=bank.get(original.id,{})
			check(not text.is_empty() and text.prompt!=task.prompt,"changed "+task.id)
			check(text.kind=="text","typed "+task.id)
			for value in task.answers:check(not Book.matches(value,text),"original answer leaked "+task.id)
		used[task.id]=true
	check(used.size()==116,"distinct IDs")
	check(not Book.available({}) and not Book.has_comet({}),"older saves")
	check(not Book.archive({},{"results":[]}),"partial trip cannot unlock")
	check(Book.matches("2,5",{"kind":"number","answers":["2.5"]}),"decimal comma")
	check(not Book.matches("2,50abc",{"kind":"number","answers":["2.5"]}),"no partial matches")
	check(Book.matches("wa"+char(776)+"re",{"kind":"text","answers":["wäre"]}),"combining umlaut")

func test_run(channel,en):
	var state={}
	var game=Air.new()
	game.setup(state,en,1233405+channel)
	game.info.focus=channel
	for trip in 10:
		check(game.start(),"start")
		var originals=[]
		for level in 5:
			var option=(trip+level)%2
			game.choose(option)
			var m=game.card()
			if channel==6:
				check(m.has("scan"),"scan")
				if level==2:
					game.locate((Search.key(m.scan)+1)%9)
					game.relocate()
				game.locate(Search.key(m.scan))
			if m.kind=="tiles":
				for n in 4:game.add_tile(m.order.find(n))
			if level==1:game.hint()
			check(game.submit(m.answers[0]),"complete radio")
			originals.append(Book.record(m))
			var live=game.launch()
			live.done=true
			live.count=live.goal+1
			check(game.land(live,"2026-12-10"),"land")
			if level<4:
				check(game.info.get("charts",[]).size()==mini(trip,Book.KEEP),"only finished flights")
			else:
				check(not Book.archive(game.info,game.run),"no duplicate")
			check(game.advance()==(level==4),"advance once")
		rounds+=1
		var active=game.info.charts[0]
		check(game.info.charts.size()==mini(trip+1,3),"bounded")
		for i in game.info.charts.size():check(int(game.info.charts[i].trip)==trip+1-i,"newest first")
		check(Book.next(active)==1 and Book.total(active)==0,"favour the call that took help")
		check(game.info.wins==trip+1 and not game.run,"closed flight")
		var earned=game.info.stars
		var offset=game.info.get("constellations",0)
		var changed=0
		for i in 5:
			var source=originals[i]
			check(active.stations[i].source==source,"preserved exact outbound signal")
			var tasks=Book.deck(active,i)
			check(tasks.size()==(2 if channel==6 else 1),"number of stages")
			check(tasks[-1].id==source.id,"preserve voice")
			check(Book.deck(active,i)==tasks,"repeat stable")
			check(Book.answer(game.info,active,i,1,"42")=="","no skip to part two")
			check(Book.answer(game.info,active,i,0,"   ")=="","empty")
			if i==0:active.stations[i].help=true
			for j in tasks.size():
				var m=tasks[j]
				var cold=i not in [0,1,3]
				count+=1
				if i in [1,3]:
					check(Book.answer(game.info,active,i,j,"secret placeholder",i==3)=="repair","incorrect or reveal")
					check(not Book.lit(active.stations[i]) and Book.total(active)==changed,"no credit for seeing a key")
					check(Book.next(active,i-1)==i or j==0,"continue the spoken response")
				var val=m.answers[0]
				var status=Book.answer(game.info,active,i,j,val)
				var final_part=j==tasks.size()-1
				check(status==("signal" if not final_part else ("complete" if i==4 else "star")),"part "+str(i))
				if final_part:changed+=1
				check(Book.total(active)==changed and Book.lit(active.stations[i])==final_part,"changed only one stage")
				check(Book.direct(active.stations[i])==(cold and final_part),"assisted flag persists after success")
				check(Book.answer(game.info,active,i,j,val)=="","stale reply")
				var raw=JSON.stringify(state)
				check(not "secret placeholder" in raw,"no private typed replies saved")
				if active.stations[i].done==1:
					var stored=JSON.parse_string(raw)
					var restored=stored.aurora.charts[0]
					check(Book.deck(restored,i)==tasks,"persistence "+m.id)
					check(int(restored.stations[i].done)==j+1,"retain the exact stage")
		check(Book.next(active)==-1 and Book.has_comet(game.info) and game.info.constellations==offset+1,"one unlock")
		check(game.info.stars==earned and game.info.wins==trip+1,"flight score did not change")
		check(state.size()==1 and state.has("aurora"),"no academic credits")
