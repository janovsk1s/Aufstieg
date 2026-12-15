extends RefCounted

## Cosmetic only. Each activity reports its own attempt. No writing,
## spoken words, marks, dates or attempts are copied into flight data.
const IDS=["ma","de","en","bw","lv"]
const COLORS=[Color("bb8cff"),Color("ff693f"),Color("78ff7a"),Color("ffcd45"),Color("ff469a")]
const NAMES=[["Violett","Violet"],["Glut","Ember"],["Polarlicht","Borealis"],["Bernstein","Amber"],["Himbeere","Raspberry"]]
const RULES=[
	["Offene Rechnung mit Ansatz und richtiger Zahl","Open calculation with working and correct number"],
	["Vier Grammatikthemen bearbeiten oder ein Textpaket prüfen","Try four grammar topics or review a writing package"],
	["Vortrag ab 90 Sekunden speichern","Log at least 90 seconds of speaking"],
	["Fachgespräch ab 90 Sekunden speichern","Log at least 90 seconds of case discussion"],
	["Vier verschiedene Regeln bearbeiten","Try four different editing rules"]
]

static func qualifies(entry,bank):
	var item=bank.get(entry.get("id",""),{})
	match entry.get("result",""):
		"hit":
			if item.get("kind","")=="open" and entry.get("work",false):return "ma"
		"written":
			var lengths=entry.get("words",[])
			if item.has("tasks") and lengths.size()==2 and mini(int(lengths[0]),int(lengths[1]))>0:return "de"
		"talk":
			if int(entry.get("talk_s",0))>=90 and not item.is_empty():
				if item.has("chapter"):return "bw"
				if item.has("chart"):return "en"
	return ""

static func unlock(data,id):
	if id not in IDS:return false
	if not data.get("trails") is Array:data.trails=[]
	if id in data.trails:return false
	data.trails.append(id)
	return true

static func count(state,code):
	var items=state.get("grammar" if code=="de" else "lv",{}).get("items",{})
	var n=0
	for r in items.values():
		if (code=="de" and r.get("attempted",false)) or (code=="lv" and int(r.get("n",0))>0):n+=1
	return n

static func populate(state,bank):
	var info=state.aurora
	if not info.get("trails") is Array:info.trails=[]
	var added=[]
	for entry in state.get("studio",{}).get("history",[]):
		var id=qualifies(entry,bank)
		if unlock(info,id):added.append(id)
	for id in ["de","lv"]:
		if count(state,id)>=4 and unlock(info,id):added.append(id)
	if info.get("wake","") not in info.trails or info.get("wake","") not in IDS:info.wake=""
	return added

static func color(id):
	var i=IDS.find(id)
	return COLORS[i] if i>=0 else Color.TRANSPARENT
