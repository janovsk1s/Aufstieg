extends SceneTree

const Journal=preload("res://learning/answer_journal.gd")
const Relay=preload("res://arcade/relay.gd")
var checks=0
var failed=0
var answer_log=Journal.new()
var english=false

func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)

func _initialize():
	# A unique, private fixture outside the game save directory, even without CLI flags.
	var token=Crypto.new().generate_random_bytes(12).hex_encode()
	var temp=OS.get_temp_dir().path_join("flux-test-"+token)
	answer_log.setup(temp+"/")
	var id="ac/1/1"
	check(answer_log.seconds(id)==null,"no fabricated duration")
	check(Journal.safe_id("check/risk-3") and not Journal.safe_id("ac/1//2"),"valid path components")
	for invalid in ["","../1","ac/1\nmessage","a/this is text","ac/"+"s"+"k-"+"test"]:
		check(not answer_log.append(invalid,true,1,false),"reject malformed ID")
	check(not answer_log.append(id,"raw",1,false),"reject string results")
	check(not answer_log.append(id,true,1,"raw"),"reject non-boolean hints")
	check(not answer_log.append(id,true,1,false,{"kind":"raw"}),"reject unknown type")
	Journal.begin(self,id)
	answer_log.probability=3
	answer_log.interrupt()
	Journal.begin(self,id)
	Journal.mark(self,id,true,1.234,false,{"work":true,"secret":token,"text":token,"choice":token})
	Journal.begin(self,"ac/1/2")
	Journal.mark(self,"ac/1/2",false,null,true,{"kind":"reveal","offset":7,"lag_days":9})
	Journal.mark(self,"write/de-paket-1/0",null,null,null,{"kind":"open"})
	Journal.mark(self,"ac/1/2",true,null,true,{"kind":"correction"})
	Journal.begin(self,"ac/2/1")
	answer_log.probability=2
	Journal.begin(self,"ac/3/1")
	Journal.mark(self,"ac/3/1",false)
	# Exercise the real early accept, retraction, then final miss.
	var game=Relay.new()
	game.setup({})
	game.observer=weakref(self)
	game.rng.seed=5027
	game.start(0)
	var number=str(game.run.q.value)
	for digit in number:game.type_key(digit)
	check(game.run.hits==1,"instant hit")
	game.type_key("7")
	check(game.run.hits==0,"undo a hit when typing a longer number")
	game.submit()
	Journal.retract(self)
	check(answer_log.serial==12,"one row per action, no spurious retraction")
	check(answer_log.flush() and not answer_log.unhealthy,"data written")
	var folder=answer_log.folder
	var names=DirAccess.get_files_at(folder)
	check(names.size()==1,"isolated process file")
	if names.size()==1:
		var file=folder.path_join(names[0])
		var text=FileAccess.get_file_as_string(file)
		check(token not in text and "typed" not in text and "secret" not in text,"no free text")
		var rows=[]
		for line in text.split("\n",false):
			var e=JSON.parse_string(line)
			check(e is Dictionary and e.v==1 and e.timestamp.ends_with("Z"),"version and timestamp")
			if e.kind!="exposure":rows.append(e)
		if rows.size()==8:
			check(rows[0].display==1 and rows[1].display==3,"redraw shares display ID")
			check(rows[0].ms==1234 and rows[0].confidence==75 and rows[0].interrupted,"measured locally")
			check(rows[1].hints_used and rows[1].confidence==null and rows[1].lag_days==9,"assisted reveal")
			check(rows[2].ms==null and rows[2].correct==null,"unmarked writing")
			check(rows[3].kind=="correction" and rows[4].confidence==null,"no confidence leakage")
			check(rows[5].automatic and rows[5].correct and rows[5].instant_mode and rows[7].instant_mode,"flag both outcomes of fast input")
			check(rows[6].kind=="void" and rows[6].voids==rows[5].event and rows[6].id==rows[5].id,"cancel target")
			check(not rows[7].correct and rows[7].id==rows[5].id,"real longer answer recorded")
		else:check(false,"eight rows")
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(temp)
	print("Answer journal: ",checks," checks, ",failed," failed.")
	quit(1 if failed>0 else 0)
