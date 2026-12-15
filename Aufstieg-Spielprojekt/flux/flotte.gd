extends RefCounted

## Each entry keeps its original collision type, aim, cue and distance.
## The fleet only assigns machines to the attacks already on the road.
const L=preload("res://flux/strecken.gd")
const CLASSIC=0
const MANTA=1
const PRISM=2
const SWITCH=3
const NAMES=["","MANTA","PRISMA","SWITCH"]
# A hangar card refers to a machine, never a choice of opponent for the run.
const CARDS=[
	[MANTA,L.GLIDER,false,"Blaue Flügel gleiten über dich. Spring über den orangefarbenen Tiefflug."],
	[PRISM,L.HUNTER,false,"Ein Prisma jagt deine Spur. Teilen sich die Kristalle, bleibt eine grüne Lücke."],
	[SWITCH,L.HUNTER,false,"Doppelangriff. Reagiere zweimal auf das Signal. Weiche beiden Angriffen aus."],
	[CLASSIC,L.HUNTER,false,"Warte auf die rote Markierung. Wechsle dann mit A oder D die Spur."],
	[CLASSIC,L.GLIDER,false,"Wenn die blauen Pfeile nach unten zeigen, rutsch mit Shift durch."],
	[CLASSIC,L.RUNNER,false,"Spring mit der Leertaste über den orangefarbenen Käfer."],
	[CLASSIC,L.TWINS,false,"Die Zwillinge lassen eine grüne Spur frei. Folge der Lücke."],
	[CLASSIC,L.HUNTER,true,"Drei Angriffe in Folge. Die Krone kann in jeder Höhe und Spur angreifen."]
]

var doubles=0
var attempts=0
var tracking={}
var before=0
var cleared=-1

static func label(shell,kind,boss=false):
	if shell!=CLASSIC:return NAMES[shell]
	return L.NAMES[L.CROWN if boss else kind]

static func title(b):
	return label(b.get("shell",CLASSIC),b.enemy,b.boss)

static func card_for(kind):
	return 2+kind

static func lane_attack(kind):
	return kind==L.HUNTER or kind==L.TWINS

static func cast_batch(pieces):
	# A private seed keeps the same race reproducible without eating a
	# single random draw from the lane, obstacle or lighting generators.
	var fresh=[]
	var slots=[]
	var previous=-1
	var candidates=[]
	for entry in pieces:
		if entry.get("what",0)==0:continue
		if not entry.has("enemy") or entry.has("rigs") or entry.get("boss",false):
			if entry.has("enemy") and not entry.has("rigs"):entry.shell=CLASSIC
			previous=-1
			continue
		if previous>=0 and fresh[previous].enemy!=entry.enemy:candidates.append(previous)
		previous=fresh.size()
		fresh.append(entry)
	if fresh.is_empty():return
	var rng=RandomNumberGenerator.new()
	rng.seed=(int(fresh.front().serial)+19)*591811+roundi(fresh.front().d*1000.)
	# A Switch may chain two *different*, consecutive commands. No static
	# barrier or Crown attack may interrupt it. Space multiple pairs apart.
	while not candidates.is_empty() and slots.size()<ceili(fresh.size()/10.):
		var first=candidates.pop_at(rng.randi_range(0,candidates.size()-1))
		slots.append(first)
		candidates=candidates.filter(func(x):return absi(x-first)>3)
	var variants=[0,0]
	var last=[-1,-1]
	for i in fresh.size():
		var entry=fresh[i]
		var beat=1 if i in slots else (2 if i-1 in slots else 0)
		if beat:
			entry.shell=SWITCH
			entry.beat=beat
			continue
		var axis=0 if lane_attack(entry.enemy) else 1
		var chosen=PRISM if axis==0 else MANTA
		if variants[axis]>0 and last[axis]==chosen and rng.randf()<.68:chosen=CLASSIC
		if chosen!=CLASSIC:variants[axis]+=1
		entry.shell=chosen
		last[axis]=chosen

func reset():
	tracking={}
	doubles=0
	attempts=0
	cleared=-1

func observe(r):
	# Count successful pairs from resolved contacts. This is a separate
	# challenge, without a speed, score, counter or reaction-time bonus.
	if not tracking.is_empty() and tracking.done:
		var ok=r.hits==before
		if tracking.beat==1:
			cleared=tracking.serial if ok else -1
		else:
			attempts+=1
			if ok and cleared==tracking.serial-1:doubles+=1
			cleared=-1
		tracking={}
	var b=r.barrier
	if tracking.is_empty() and b.get("shell",CLASSIC)==SWITCH and not b.done:
		tracking=b
		before=r.hits
