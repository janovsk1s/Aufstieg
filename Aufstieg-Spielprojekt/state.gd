extends "res://ui.gd"

const Journal=preload("res://learning/answer_journal.gd")
var answer_log=Journal.new()

func warn_journal():
	if answer_log.unhealthy and is_instance_valid(stage):
		txt("Answer log not saved. Check disk space." if english else "Antwortprotokoll nicht gespeichert. Speicherplatz prüfen.",376,0,841,38,19,RED,"strong",null,1)

var academy=preload("res://academy/controller.gd").new()
var mentor=preload("res://learning/feedback.gd").new()
var updater=preload("res://updates.gd").new()
var display_options=preload("res://anzeige.gd").new()
var rec=""
var bank={}
var alt={}
var cards={}
var s={"version":1,"marks":{},"log":[],"rivals":{},"sessions":{},"exam":{},"proof":[],"deadlines":{},"week":[1,6,3,2,6,1,1],"goal":"2027-03-31","last":"","short":false,"notes":{}}
var dir="user://"
var day=""
var stamp=0
var active="ma"
var mid="ma0"
var task={}
var run={}
var last_save=0
var wait_save=false
var exam_id="M"
var popup=""
var selected_day=""
var restored=false
var saved_ok=true
var peek=""
var report_page=0

func boot():
	auto=OS.get_cmdline_user_args().has("--testlauf")
	if auto:
		dir=OS.get_executable_path().get_base_dir().get_base_dir()+"/work/" if OS.has_feature("template") else ProjectSettings.globalize_path("res://../../work/")
		DirAccess.make_dir_recursive_absolute(dir)
		var args=OS.get_cmdline_user_args()
		if args.has("--english"):dir+="en-"
		if args.has("--academy-test"):dir+="probe-academy-"
		elif args.has("--aurora-test"):dir+="probe-hunt-" if args.has("--hunt") else "probe-aurora-"
		elif args.has("--checks"):dir+="probe-checks-"
		elif args.has("--lab"):dir+="probe-lab-"
		elif args.has("--studio"):dir+="probe-studio-"
		elif args.has("--real-keys"):dir+="probe-real-"
		elif args.has("--learning"):dir+="probe-learning-"
		elif args.has("--language"):dir+="probe-language-"
		elif args.has("--praxis"):dir+="probe-praxis-"
		elif args.has("--endlos"):dir+="probe-wellen-"
		elif args.has("--serie"):dir+="probe-serie-"
		elif args.has("--dauer"):dir+="probe-dauer-"
		elif args.has("--anzeige"):dir+="probe-display-"
		elif args.has("--altflux"):dir+="probe-archiv-"
		elif args.has("--flux-test"):dir+="probe-flux-"
		elif args.has("--tasten"):dir+="probe-tasten-"
		elif args.has("--takt"):dir+="probe-zeit-"
		elif args.has("--fachspiele"):dir+="probe-fach-"
		elif args.has("--sprint-test"):dir+="probe-sprint-"
		else:dir+="probe-"
	answer_log.setup(dir)
	day=Time.get_date_string_from_system()
	stamp=dnum(day)
	for f in CODES:
		var file=FileAccess.get_file_as_string("res://"+f+".json")
		var arr=JSON.parse_string(file)
		var extra=JSON.parse_string(FileAccess.get_file_as_string("res://more_"+f+".json"))
		bank[f]=[]
		if arr is Array:
			for m in arr:
				var k=f+str(bank[f].size())
				m["id"]=k
				m["f"]=f
				for key in ["key","right","correct"]:m[key]=int(m[key])
				var alt_case=extra[bank[f].size()]
				alt_case.key=int(alt_case.key)
				alt_case["rival"]=m.rival
				alt[k]=alt_case
				bank[f].append(k)
				cards[k]=m
	if bank.ma.size()==34:
		for id in ["ma26","ma27","ma28","ma29"]:bank.ma.erase(id)
		for index in [1,3,6,9]:bank.ma.insert(index,["ma26","ma27","ma28","ma29"][[1,3,6,9].find(index)])
	var resume_test=OS.get_cmdline_user_args().has("--weiter")
	for ext in ["json","bak"]:
		if auto and not resume_test:break
		var p=dir+"stand."+ext
		if FileAccess.file_exists(p):
			var data=JSON.parse_string(FileAccess.get_file_as_string(p))
			if data is Dictionary and data.get("version")==1 and data.get("marks") is Dictionary:
				s.merge(data,true)
				restored=(ext=="bak")
				break
	sound=s.get("sound",true)
	moving=s.get("motion",true)
	show_music=s.get("music",true)
	setup_ui()
	display_options.setup(self)
	updater.setup(self,lang)

func dnum(d):
	return int(Time.get_unix_time_from_datetime_string(d+"T12:00:00")/86400)

func dt(n):
	return Time.get_date_string_from_unix_time(int(n)*86400+43200)

func nice(d):
	return str(d).substr(8,2)+"."+str(d).substr(5,2)+"."+str(d).substr(0,4)

func save_game():
	if answer_log.unhealthy:answer_log.flush()
	if auto and OS.get_cmdline_user_args().has("--alle"):return
	s["sound"]=sound
	s["motion"]=moving
	s["music"]=show_music
	wait_save=false
	var target=dir+"stand.json"
	var tmp=dir+"stand.tmp"
	var bak=dir+"stand.bak"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	saved_ok=f!=null
	if saved_ok:
		f.store_string(JSON.stringify(s,"\t",false))
		f.flush()
		saved_ok=f.get_error()==OK
		f.close()
	if saved_ok and FileAccess.file_exists(target) and not restored:
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(target),ProjectSettings.globalize_path(bak))!=OK:saved_ok=false
	if saved_ok:
		saved_ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(target))==OK
	if saved_ok: restored=false
	elif is_instance_valid(stage):txt(loc("Speichern fehlgeschlagen. Ordner prüfen!"),430,0,740,38,21,RED,"strong",null,1)

func delay_save():
	last_save=Time.get_ticks_msec()
	wait_save=true

func _process(delta):
	super(delta)
	if wait_save and Time.get_ticks_msec()-last_save>520:save_game()

func mark(k):
	return s.marks.get(k,{})

func count_mark(field,f=""):
	var n=0
	for k in s.marks:
		if k.begins_with(f) and s.marks[k].get(field,false):n+=1
	return n

func open_case(k):
	var f=cards[k].f
	var idx=bank[f].find(k)
	var cleared=0
	for key in bank[f]:
		var data=mark(key)
		if data.get("seal",false):cleared+=1
	var repair=s.get("sprint",{}).get("skills",{}).get(k,{}).get("weak",false)
	return repair or k in s.sessions or mark(k).get("seen",false) or idx<3+cleared

func due(k):
	return int(mark(k).get("due",999999))<=stamp

func candidates(f=""):
	var pool=[]
	for k in cards:
		if f!="" and cards[k].f!=f:continue
		if not open_case(k):continue
		var m=mark(k)
		var fixed=m.get("seal",false)
		var priority=0
		if k in s.sessions:priority=150 if k==s.last else 130
		elif due(k):priority=110+min(18,stamp-int(m.due))
		elif not m.get("seen",false):priority=85 if k=="ma0" else 70-bank[cards[k].f].find(k)*.25
		elif not m.has("due") and not fixed:priority=73 if m.get("assist",false) else 60
		elif not fixed:priority=30
		else:priority=5
		if cards[k].f=="ma":priority+=1
		var share=count_mark("seen",cards[k].f)/float(bank[cards[k].f].size())
		if priority<80:priority-=share*15
		if priority<80 and s.get("recent","")==cards[k].f:priority-=3
		if due(k) and int(m.get("recalls",0))>=2 and not k in s.sessions:priority=43
		if not k in s.sessions and not m.get("attempted",false) and cards[k].rival in s.rivals:
			var r=s.rivals[cards[k].rival]
			if r.n>=2 and not r.win:priority+=6
		if priority<95 and not m.get("seal",false):
			var window=days_to_exam(cards[k].f)
			if window<22:priority+=9
			elif window<=45:priority+=3
			if s.week[(stamp+3)%7]<=1 and not m.get("seen",false):priority+=1
		pool.append([priority,k])
	pool.sort_custom(func(a,b):return a[0]>b[0])
	var out=[]
	for a in pool:out.append(a[1])
	return out

func days_to_exam(f):
	var soon=9999
	for k in {"ma":["M"],"de":["D","DM"],"en":["E"],"bw":["B","BM","BP"]}[f]:
		if k in s.deadlines:
			var ahead=dnum(s.deadlines[k])-stamp
			if ahead>=0:soon=min(soon,ahead)
	return soon

func reason(k):
	var m=mark(k)
	if k in s.sessions:return loc("Dein letzter Schritt ist gespeichert. Du kannst direkt weiterspielen.")
	if due(k):return loc("Heute fällig. Eine neue Situation zeigt, was geblieben ist.") if int(m.get("recalls",0))<2 else loc("Hier ist ein eigener, neuer Praxisfall fällig.")
	if m.get("seal",false):return loc("Schon gelöst. Erkläre deinen Weg noch einmal ohne Vorlage.")
	if m.get("assist",false):return loc("Beim letzten Versuch hast du Hilfe genutzt. Probier es noch einmal.")
	var soon=days_to_exam(cards[k].f)
	if soon<=21:return loc("Prüfungsmodus · Noch ")+str(soon)+loc(" Tage. Übe gezielt und plane die volle Probe im Prüfsaal.")
	if cards[k].rival in s.rivals and s.rivals[cards[k].rival].n>=2 and not s.rivals[cards[k].rival].win:return loc("Dieser Fall trainiert deinen aktiven Rivalen „")+loc(cards[k].rival)+loc("“.")
	if k=="ma0":return loc("Dein Matheheft endet bei Gleichungen. Hier triffst du damit eine echte Entscheidung.")
	return cards[k].skill+loc(" · Noch kein selbstständiger Versuch.")

func log_event(kind,result,assist=false,answer="",pattern=""):
	s.log.append({"datum":day,"zeit":Time.get_time_string_from_system(),"id":mid,"kompetenz":lang.original_cards.get(mid,task).skill,"phase":kind,"ergebnis":result,"hilfe":assist,"antwort":answer,"muster":pattern,"wiederholung":mark(mid).get("due",0)})

func fault():
	var phase="guide" if run.phase in ["guide","hint"] else run.phase
	if run.get("fault_phase","")==phase:return
	run.fault_phase=phase
	var r=s.rivals.get(task.rival,{"n":0,"win":false})
	if r.win:r.n=0
	r.n=int(r.n)+1
	r["last"]=stamp
	r["id"]=mid
	r["win"]=false
	r["scene"]=task.guide if run.phase in ["guide","hint"] else task.intro
	s.rivals[task.rival]=r

func enter(k,redo=false):
	if not auto:
		day=Time.get_date_string_from_system()
		stamp=dnum(day)
	rec=k
	mid=k
	task=cards[k]
	active=task.f
	s.last=k
	if k in s.sessions and not redo:run=s.sessions[k]
	else:
		var review=due(k) and not redo
		peek=""
		run={"phase":"review" if review else "intro","short":s.short,"errors":0,"assist":false,"answer":"","num":"","extra":"","flags":[false,false,false],"version":int(mark(k).get("recalls",0)),"trial":0,"follow":randi_range(0,2)}
		shuffle_choices()
		if review and int(run.version)>=2:run.phase="own"
		s.sessions[k]=run
	# Finish an already drafted letter against the prompt the player saw.
	if k=="de9" and not run.has("order") and run.phase in ["transfer","follow","judge"]:
		task=task.duplicate(true)
		task.transfer="„Mila schrieb Anna, dass sie früher komme um das Lager aufzusperren.“ Anna möchte früher kommen. Überarbeite die Nachricht für eine neue Kollegin. Erhalte die Information, wer wem schreibt. Begründe zwei Eingriffe."
		task.model="Mila schrieb Anna, dass Anna früher komme, um das Lager aufzusperren. Der wiederholte Name klärt, wer aufschließt. Das Komma vor „um“ trennt die Infinitivgruppe ab. Alternativ kann man zwei kurze Sätze bilden."
		task.checks[1]="Man erkennt eindeutig, wer früher kommt."
	save_game()
	go("play")

# Answers stay keyed to their original feedback and saved reply. Only the
# displayed order varies. Keep it through hints, pauses and restarts.
func shuffle_choices():
	var order=[0,1,2]
	order.shuffle()
	run["order"]=order

func choice_order():
	var order=run.get("order",[])
	if order is Array and order.size()==3:
		# JSON decodes numbers as floats. Array membership tests use type too.
		var slots=[]
		for n in order:
			if not (n is float or n is int) or n!=int(n) or n<0 or n>2 or int(n) in slots:return [0,1,2]
			slots.append(int(n))
		return slots
	return [0,1,2]

func progress_step(next):
	if next=="guide":shuffle_choices()
	run.phase=next
	save_game()
	go("play")

func medal(k):
	var m=mark(k)
	if k in s.sessions:return loc("Fortsetzen")
	if due(k):return loc("Wiederholen")
	if m.get("held",false):return loc("Später bestätigt")
	if m.get("seal",false):return loc("Siegel")
	if m.get("seen",false):return loc("Geübt")
	if open_case(k):return loc("Offen")
	return loc("Versiegelt")

func cycle_window():
	if auto:return
	display_options.set_mode(not display_options.fullscreen(),screen not in ["flux","chase"])
