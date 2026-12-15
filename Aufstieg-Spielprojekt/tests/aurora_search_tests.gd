extends SceneTree

const Game=preload("res://aurora/expedition.gd")
const Search=preload("res://aurora/search.gd")
var assertions=0
var failures=0

func check(ok,label):
	assertions+=1
	if ok:return
	if failures<12:printerr("FAIL  ",label)
	failures+=1

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	var cases={}
	var board=[]
	for i in 9:board.append(Search.code(i))
	check(board==["A1","B1","C1","A2","B2","C2","A3","B3","C3"],"distinct positions")
	for lang in 2:
		var s={}
		var game=Game.new()
		game.setup(s,bool(lang),18005)
		game.info.focus=Search.CHANNEL
		var previous={}
		for j in 20:
			game.start()
			check(game.run.subjects.count(Search.NAME)==5,"five rescue searches")
			for i in 5:
				var risk=(int(j/2)+i)%2
				check(game.choose(risk),"choose report")
				var m=game.card()
				check(m.id!=previous.get(i,""),"rotate dispatches")
				previous[i]=m.id
				check(game.route()==m.domain and game.run.status=="scan","language")
				cases[m.id]=true
				var right=Search.key(m.scan)
				var addr=Search.location(m.scan)
				check(not game.locate(9) and not game.locate(-1),"invalid index")
				check(not game.submit(m.answers[0]),"cannot skip location")
				var trial=(i+j)%5
				if trial==1:
					game.hint()
					check(game.run.scan_help and not game.run.help,"independent help")
				if trial in [2,3]:
					check(not game.locate((right+1)%9) and game.run.status=="scan_retry","wrong box")
					check(not game.locate(right),"no clicks over feedback")
					s=JSON.parse_string(JSON.stringify(s))
					game.setup(s,not bool(lang),1183+i+141*j)
					check(game.run.status=="scan_retry","restore first miss")
					game.relocate()
					m=game.card()
					var pos=Search.key(m.scan)
					check(pos!=right and addr.substr(2)==Search.location(m.scan).substr(2),"same key, fresh layout")
					right=pos
				check(game.locate(right),"lock on")
				check(game.run.status=="problem" and not game.locate(right),"no accidental retarget")
				if trial==3:
					check(not game.submit("??"),"wrong transmission")
					game.fix()
				if trial==4:game.hint()
				check(game.submit(m.answers[0]),"valid transmission")
				check(game.run.clean==(trial==0),"requires both stages without help")
				var leg=game.launch()
				leg.count=leg.orbs.size()
				leg.done=true
				check(game.land(leg,"2026-12-13"),"flight")
				check(game.run.results.back().station==Search.location(m.scan),"delivered to the selected coordinates")
				check(game.advance()==(i==4),"leg count")
			check(game.info.best.keys()==["pilot-6"],"separate record")
			check(s.keys()==["aurora"],"no academic credits")
	check(cases.size()==20,"sampled all dispatches")
	print("SEARCH    ",cases.size()," dispatches    ",assertions," assertions    ",failures," failures")
	quit(1 if failures>0 else 0)
