extends SceneTree

const Examples=preload("res://arcade/alltag.gd")
const Math=preload("res://arcade/rechnen.gd")
var passed=0
var bad=0
var titles={}

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	var game=Math.new()
	var quiz=Examples.new()
	game.rng.seed=210019
	quiz.random.seed=902120
	var digits=RegEx.create_from_string("[0-9]+")
	for topic in range(1,8):
		for level in 3:
			for mode in 2:
				for k in 150:
					var item=game.make_problem(topic,level,mode)
					item.variant=mode
					var state=game.rng.state
					quiz.open(item)
					var p=quiz.problem
					var v=[]
					for result in digits.search_all(p.question):v.append(int(result.get_string()))
					var answer=solve(p.title,v)
					var unique={}
					for val in p.options:unique[val]=true
					titles[p.title]=true
					if answer>0 and answer==p.answer and p.options[p.right]==answer and unique.size()==3 and p.reasons.size()==2 and state==game.rng.state:
						passed+=1
					else:
						bad+=1
						if bad<=4:print("FEHLER   ",p,"   erwartet ",answer)
	if titles.size()!=14:bad+=1
	print("ALLTAG   ",passed," Aufgaben   ",titles.size()," Kontexte   ",bad," Fehler")
	quit(0 if bad==0 else 1)

## Solve again using only the words and numbers the player sees.
func solve(title,v):
	match title:
		"Guthaben auf der Festkarte":return v[0]+v[2]-v[1]
		"Zwei Schichten":return v[0]+v[1]
		"Gleich große Pakete":return int(v[0]/v[1])
		"Sitzplätze fürs Konzert":return v[0]*v[1]
		"Der alte Preis":return int(v[1]*100/v[0])
		"An der Kasse":return int(v[0]*(100-v[1])/100)
		"Größe des Wassertanks":return int(v[0]*5/3)
		"Vorrat für den Stand":return int(v[0]*3/5)
		"Zwei Fahrradverleihe":return int(v[1]/(v[0]-v[2]))
		"Stunden im Studio":return int((v[2]-v[0])/v[1])
		"Bestellung fürs Team":return v[2]+v[1]*v[0]
		"Eintritt mit Garderobe":return v[0]*v[1]+v[0]*v[2]
		"Wasserstand im Tank":return v[0]+int((v[2]-v[0])*(v[1]+v[3])/v[1])
		"Momentane Füllrate":return v[0]*(v[2]+v[2])+v[1]
	return -1
