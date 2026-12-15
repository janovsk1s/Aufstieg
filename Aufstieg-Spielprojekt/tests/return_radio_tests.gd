extends SceneTree

## Exercise only the radio bank, the in-memory station handoff and the grader.
const Radio=preload("res://aurora/comms.gd")
const Returns=preload("res://aurora/returns.gd")
const SOURCE="res://aurora/return_radio.json"
const LIMITS={"title":38,"prompt":230,"ask":112,"why":230}
# Two open variants, case and punctuation, a straight apostrophe, and
# grammatical distinctions that can be lost when transcribing the keys.
const EXAMPLES={
	"aur_en_01":[["whether the harbour office signed for both cases","if the harbour office signed for both cases"],"whether did the harbour office sign for both cases"],
	"aur_en_02":[["Could you tell me where the porter left the parcel?"],"Could you tell me where did the porter leave the parcel?"],
	"aur_en_08":[["Could you confirm the guide's surname before we issue the ticket?"],"Could you confirm the guide's surname before we will issue the ticket?"],
	"aur_en_13":[["may have taken","might have taken"],"must have taken"],
	"aur_en_15":[["by until"],"until by"],
	"aur_en_17":[["Please replace the broken lid with a smaller one."],"Please replace a smaller one with the broken lid."],
	"aur_en_18":[["Had we copied the address, the parcel would have reached the lodge."],"Had we copied the address, the parcel would reach the lodge."],
	"aur_en_20":[["which frames you would send first"],"which frames would you send first"],
	"aur_en_22":[["forty fourteen"],"fourteen forty"],
	"aur_en_23":[["Please put it off until Friday."],"Please put off it until Friday."],
	"aur_lv_01":[["kurām"],"kuras"],
	"aur_lv_03":[["kuriem"],"kuri"],
	"aur_lv_04":[["atrodoties"],"atrodas"],
	"aur_lv_05":[["jaunajām pētniecēm"],"jaunām pētniecēm"],
	"aur_lv_07":[["lasām dodam"],"lasām dodām"],
	"aur_lv_08":[["salīdzinādamas"],"salīdzinādami"],
	"aur_lv_09":[["jaunā pielikuma"],"jaunais pielikums"],
	"aur_lv_11":[["kuru"],"kuras"],
	"aur_lv_13":[["attālinoties"],"attālinās"],
	"aur_lv_15":[["jāaizpilda veidlapa"],"jāaizpilda veidlapu"],
	"aur_lv_16":[["Atgriezušās"],"Atgriezušies"],
	"aur_lv_17":[["atnestajām"],"atnestām"],
	"aur_lv_19":[["savā jaunajā"],"viņas jaunajā"],
	"aur_lv_20":[["Kurjers Zanei, viesnīcas pārvaldniecei, pasniedza vēstuli."],"Kurjers Zanei, viesnīcas pārvaldniece, pasniedza vēstuli."],
	"aur_lv_21":[["atgriezīšoties"],"atgriežoties"],
	"aur_lv_22":[["Klīnika jautā, vai soma, kuru vakar nosūtīja no ostas, jau ir viesnīcā."],"Klīnika jautā, vai soma, kuru vakar nosūtīja no ostas jau ir viesnīcā."],
	"aur_lv_23":[["pārbaudījuši parakstījuši"],"pārbaudījušas parakstījušas"],
	"aur_lv_24":[["būtu ierakstījuši"],"būtu ierakstīts"]
}
var checks=0
var failures=0

func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=24:printerr("FAIL  ",label)

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var rows=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	if not rows is Array:
		printerr("Invalid AURORA radio return bank")
		quit(1)
		return
	var originals={}
	for old in Radio.all():
		if old.domain in ["en","lv"]:originals[old.id]=old
	expect(rows.size()==48 and rows.size()==originals.size(),"one return per EN/LV mission")
	var seen={}
	var prompts={}
	var titles={}
	var counts={"en":0,"lv":0}
	for row in rows:
		var id=row.id
		expect(id in originals and id not in seen,"unique link "+id)
		if id not in originals:continue
		seen[id]=true
		var old=originals[id]
		counts[old.domain]+=1
		expect(row.kind=="text" and not row.has("parts") and not row.has("options"),"typed production "+id)
		expect(row.prompt!=old.prompt and row.title!=old.title,"different from first call "+id)
		expect(row.prompt not in prompts and row.title not in titles,"new situation "+id)
		prompts[row.prompt]=true
		titles[row.title]=true
		for field in LIMITS:check_line(row[field],LIMITS[field],id+" "+field)
		# Use an in-memory copy and test both interface language settings.
		# English and Latvian calls stay in their respective subject language.
		for en in [false,true]:
			var chart={"en":en,"trip":1,"seed":7,"stations":[{"source":Returns.record(old),"parts":1}]}
			var deck=Returns.deck(chart,0)
			expect(deck==[row],"original station yields correct return "+id)
		check_grading(row,old)
	for lang in counts:
		expect(counts[lang]==24,"24 calls in "+lang)
		for n in range(1,25):expect("aur_%s_%02d"%[lang,n] in seen,"stable ID "+lang+str(n))
	for id in EXAMPLES:expect(id in seen,"tested form still exists "+id)
	print("AURORA RETURN RADIO   ",counts,"   ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)

func check_line(line,limit,label):
	expect(line is String and line.length()>0 and line.length()<=limit,"length "+label)
	expect(line==line.strip_edges() and "  " not in line and "\n" not in line and "\t" not in line,"spacing "+label)

func check_grading(row,old):
	var id=row.id
	expect(row.answers is Array and not row.answers.is_empty(),"key "+id)
	for old_answer in old.answers:
		expect(not Returns.matches(old_answer,row),"original answer cannot be reused "+id)
	for key in row.answers:
		check_line(key,110,id+" answer")
		expect(row.answers.count(key)==1 and Returns.matches(key,row),"unique accepted key "+id)
		expect(Returns.matches("  "+key.replace(" ","   ")+"  ",row),"collapsed spaces "+id)
		expect(not Returns.matches(key.left(-1),row),"truncated answer "+id)
		expect(not Returns.matches(key+"!",row),"extra punctuation "+id)
		var changed=key.to_lower() if key!=key.to_lower() else key.to_upper()
		expect(not Returns.matches(changed,row),"case matters "+id)
		for field in ["title","prompt","ask"]:
			expect(key.to_lower() not in row[field].to_lower(),"no visible solution "+field+" "+id)
		if old.domain=="lv":
			var plain=key
			var accented="āčēģīķļņšūžĀČĒĢĪĶĻŅŠŪŽ"
			for i in accented.length():plain=plain.replace(accented[i],"acegiklnsuzACEGIKLNSUZ"[i])
			if plain!=key:expect(not Returns.matches(plain,row),"diacritics matter "+id)
	if id in EXAMPLES:
		var accepted=EXAMPLES[id][0]
		expect(row.answers.size()==accepted.size(),"variant count "+id)
		for text in accepted:expect(Returns.matches(text,row),"expected production "+id)
		expect(not Returns.matches(EXAMPLES[id][1],row),"reject plausible error "+id)
	if id=="aur_lv_01":expect(Returns.matches("kura"+char(772)+"m",row),"decomposed macron")
