extends RefCounted

# A separate stream per game process. No save mutation, no exports, no HTTP.
# A controller supplies a bank ID and result, never the entered answer or key.
const LEVELS=[null,25,50,75,95]
# These are stable identifiers, never a translated label or user text.
const GAMES=["ring","relay","daily","blitz","sprint","aurora","press","radio","grammar","latvian","post","market","shop","dispatch","signals","route","decisions"]
const TYPES=["answer","correction","skip","reveal","timeout","open","exposure","abort","void"]
static var variants={}
static var indexed=false

# Keep the stable presentation ID in each row. Group identity is additional
# metadata so old readers, display joins and automatic reversals still work.
static func canonical(id):
	if not indexed:
		var groups=JSON.parse_string(FileAccess.get_file_as_string("res://learning/canonical.json"))
		if typeof(groups)==TYPE_DICTIONARY:
			for primary in groups:
				for variant in groups[primary]:variants[variant]=primary
			indexed=true
	return variants.get(id,id)

var folder=""
var session=""
var serial=0
var segment=0
var queued=[]
var target=""
var started=-1
var stopped_at=-1
var probability=0
var interrupted=false
var unhealthy=false
var automatic_hit={}
var display_serial=0
const TRACK_DISPLAY=["ac","practice","check","edit","gate","math","variant","mixed","sheet","paper-drill","mission","challenge"]

func setup(prefix):
	folder=prefix+"brp-evidence-v1"
	session=Crypto.new().generate_random_bytes(12).hex_encode()
	clear()

func clear():
	display_serial=0
	target=""
	started=-1
	stopped_at=-1
	probability=0
	interrupted=false

func watch(id,language="und",context={}):
	if id==target:return not unhealthy
	clear()
	target=id
	started=Time.get_ticks_msec()
	if folder and id.get_slice("/",0) in TRACK_DISPLAY:
		# A crash after reading a held-out prompt must leave a prior exposure.
		var written=append(id,null,null,null,{"kind":"exposure","language":language}.merged(context))
		display_serial=serial
		return written
	return true

func seconds(id):
	var now=stopped_at if stopped_at>=0 else Time.get_ticks_msec()
	return maxi(0,now-started)*.001 if id==target and started>=0 else null

func hold():
	if not target or stopped_at>=0:return
	interrupt()
	stopped_at=Time.get_ticks_msec()

func resume():
	if stopped_at<0:return
	started+=maxi(0,Time.get_ticks_msec()-stopped_at)
	stopped_at=-1

func interrupt():
	if target:interrupted=true

# A countdown is different from displaying an elapsed time. The activity
# is still recorded when the player has turned the countdown off.
static func context_for(game,id):
	if not "screen" in game:return {}
	var source=game.screen
	if source=="flight":
		source="relay" if id.begins_with("generator/relay/") else ("daily" if id.begins_with("generator/daily/") else "ring")
	if source not in GAMES:return {}
	var pressure=false
	match source:
		"signals","relay":pressure=true
		"dispatch":pressure=game.dispatch.timed
		"ring":pressure=game.activities.flight.logic.race.get("limit",0.)>0.
		"sprint","radio","press","blitz","market","shop","post":
			# Several controllers begin before mount() or save after finish().
			var t=game.timing
			pressure=t.item.get("goal",0)>0 if t.item else t.profile.get("mode",0)>0
	return {"game":source,"pressure":pressure}

static func begin(game,id):
	if game==null or not "answer_log" in game:return
	if not game.answer_log.watch(id,"en" if game.english else "de",context_for(game,id)):
		if game.has_method("warn_journal"):game.warn_journal.call_deferred()

static func mark(game,id,correct,elapsed=null,hints=false,meta={}):
	if game==null or not "answer_log" in game:return
	var log=game.answer_log
	if log.folder.is_empty():return
	var info=meta.duplicate()
	info.merge(context_for(game,id),true)
	if not info.has("language"):info.language="en" if game.english else "de"
	if not log.append(id,correct,elapsed,hints,info):
		if game.has_method("warn_journal"):game.warn_journal.call_deferred()

# A fast second digit can cancel an instant hit. Preserve the audit trail
# with a tombstone referring only to the same process's last tentative hit.
static func retract(game):
	if game==null or not "answer_log" in game:return
	var log=game.answer_log
	if log.automatic_hit.is_empty():return
	var id=log.automatic_hit.id
	if not log.append(id,null,null,null,{"kind":"void"}.merged(context_for(game,id))):
		if game.has_method("warn_journal"):game.warn_journal.call_deferred()

static func instance_id(base,generated):
	# Only for internal generator parameters. Never pass a user response.
	return str(base)+"/"+JSON.stringify(generated,"",true).sha256_text().left(16)

static func confidence(game,id,x,y,w,h,parent=null,editor=null):
	if game==null or not "answer_log" in game:return
	var log=game.answer_log
	begin(game,id)
	var b=game.btn("",x,y,w,h,log.cycle.bind(game,editor),"teal",20,parent,"confidence")
	game.txt(log.label(game.english),9,2,w-18,h-4,20,game.GREEN,"strong",b,1)
	b.tooltip_text="Before checking, estimate your chance of being right. Optional. F5 cycles the values." if game.english else "Wie wahrscheinlich stimmt deine Antwort? Freiwillig. Mit F5 vor dem Prüfen wählen."

func label(en):
	var text="Confidence" if en else "Wie sicher?"
	return "F5    "+text+"    "+("—" if probability==0 else str(LEVELS[probability])+" %")

func cycle(game,editor):
	if not game.hooks.has("confidence") or not target:return
	probability=(probability+1)%LEVELS.size()
	var b=game.hooks.confidence
	for child in b.get_children():
		if child is Label:child.text=label(game.english)
	if is_instance_valid(editor):editor.grab_focus()

static func safe_id(id):
	if typeof(id)!=TYPE_STRING or id.length()>130 or id.count("/")<1 or id.begins_with("/") or ".." in id:return false
	if "//" in id or id.ends_with("/") or "/sk-" in ("/"+id.to_lower()) or "github_pat" in id.to_lower():return false
	for c in id:
		if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_./-@":return false
	return true

func append(id,correct,elapsed,hints,info={}):
	if folder.is_empty() or not safe_id(id):return false
	if correct!=null and typeof(correct)!=TYPE_BOOL:return false
	if hints!=null and typeof(hints)!=TYPE_BOOL:return false
	var kind=info.get("kind","answer")
	if not kind in TYPES:return false
	if kind=="void" and automatic_hit.get("id","")!=id:return false
	var bound=id==target
	var ms=null
	if elapsed!=null and typeof(elapsed) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(elapsed)) and elapsed>=0:
		ms=roundi(elapsed*1000.)
	elif bound and started>=0:
		ms=roundi(seconds(id)*1000.)
	var lang=info.get("language","de")
	if not lang in ["de","en","lv"]:lang="und"
	serial+=1
	var row={"v":1,"canonical":canonical(id),"event":session+"-"+str(serial),"id":id,"timestamp":Time.get_datetime_string_from_system(true)+"Z",
		"local_date":Time.get_date_string_from_system(),"kind":kind,"language":lang,"correct":correct,"ms":ms,
		"hints_used":hints,"confidence":LEVELS[probability] if bound and kind=="answer" else null,
		"interrupted":(bound and interrupted) or info.get("interrupted",false)==true}
	if info.get("game","") in GAMES and typeof(info.get("pressure"))==TYPE_BOOL:
		row.game=info.game
		row.pressure=info.pressure
	for k in ["lag_days","offset","slot","catalogue","part","choice","step","stage"]:
		if typeof(info.get(k)) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(info[k])):row[k]=int(info[k])
	for k in ["work","split","correction","review","resumed","bridge","automatic","pilot","first","documented","partner","assessed","pattern","instant_mode"]:
		if typeof(info.get(k))==TYPE_BOOL:row[k]=info[k]
	if bound and display_serial>0 and kind!="exposure":row.display=display_serial
	if kind=="void":row["voids"]=automatic_hit.event
	automatic_hit={"id":id,"event":row.event} if row.get("automatic",false) and correct==true else {}
	queued.append(JSON.stringify(row))
	if bound and kind!="exposure":clear()
	return flush()

func flush():
	if queued.is_empty():return true
	var abs_dir=ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(abs_dir)!=OK:
		unhealthy=true
		return false
	var path=abs_dir.path_join("answers-"+session+"-"+str(segment)+".jsonl")
	var f=FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if not f:
		unhealthy=true
		return false
	f.seek_end()
	var end=f.get_position()
	var bytes=("\n".join(queued)+"\n").to_utf8_buffer()
	f.store_buffer(bytes)
	f.flush()
	var ok=f.get_error()==OK and f.get_position()==end+bytes.size()
	f.close()
	if ok:queued.clear()
	else:segment+=1 # isolate a potentially partial line and retry with stable event IDs
	unhealthy=not ok
	return ok
