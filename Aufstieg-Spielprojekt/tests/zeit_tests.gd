extends SceneTree
# Saturate the rolling history using the public prompt clock. No live save.
class Shell:
	extends "res://main.gd"
	func _ready():
		boot()
		load_sprint()
		setup_games()
		set_process(false)
	func save_game():pass
	func delay_save():pass

var g
var failures=0
var checks=0
func _initialize():
	if not OS.get_cmdline_user_args().has("--testlauf"):
		quit(1)
		return
	call_deferred("run_all")

func check(ok,msg):
	checks+=1
	if not ok:
		if failures<10:print("FEHLER   ",msg)
		failures+=1

func validate(pace):
	var rows=pace.profile.rows
	check(rows.size()==600 and rows[0].seq==121 and rows[-1].seq==720,"600 letzte Einträge")
	var stats=pace.board.stats(pace,rows)
	# In each group of twelve, only 10 are gradable. Of these, the first
	# five are hits, one after an extension and one without a target.
	check(stats.n==500 and stats.hits==250 and stats.goal==450 and stats.timely==150,"Keine freie Antwort oder Markierung als Treffer")
	check(absf(stats.median-3.)<.00001,"Median")

func run_all():
	g=Shell.new()
	root.add_child(g)
	await process_frame
	var pace=g.timing
	var states=["hit","hit","hit","hit","hit","help","miss","skip","guess","miss","text","trade"]
	for j in 720:
		g.screen="play"
		g.page("flat")
		var slot=j%12
		var draft={}
		var subject=g.CODES[slot%4]
		var rect=Rect2(240,28,287,55)
		pace.profile.mode=0 if slot==3 else 1
		pace.mount(draft,"test",subject,20,rect,"Runde "+str(j))
		pace.tick(slot+1.)
		if slot==4:
			pace.tick(100.)
			check(pace.paused and pace.item.seconds==20.,"Automatischer Stopp")
			pace.tick(4.)
			pace.resume()
			pace.tick(.5)
			check(pace.item.seconds==20.5 and pace.item.extended==1 and not pace.on_time(pace.item),"Erweiterung")
		if slot==0:
			pace.pause()
			pace.tick(7200.)
			pace.resume()
			check(pace.item.seconds==1.,"Pause")
			g.page("flat")
			pace.mount(draft,"test",subject,40,rect,"Neustart")
			check(pace.item.seconds==1. and pace.item.goal==20,"Gleiches Ziel nach Wechsel")
		pace.finish(states[slot])
		var length=pace.profile.rows.size()
		pace.finish("hit")
		g.page("flat")
		pace.mount(draft,"test",subject,20,rect,"Duplikat")
		check(pace.item.is_empty() and pace.profile.rows.size()==length,"Einmalige Wertung")
		if j%18==0:await process_frame
	validate(pace)
	var data=JSON.stringify(g.s.pacing)
	g.s.pacing=JSON.parse_string(data)
	pace.setup(g)
	validate(pace)
	g.go("timing")
	for offset in [0,4,300,596]:
		pace.board.select(g,pace,"play","",offset)
		for pair in g.ui_boxes:
			check(pair[0].get_minimum_size().y<=pair[1]+4,"Überlauf")
		await process_frame
	print("ZEITVERLAUF   ",checks," Prüfungen, 720 Schritte, 600 erhalten, ",data.length()," Zeichen, ",failures," Fehler")
	quit(1 if failures>0 else 0)
