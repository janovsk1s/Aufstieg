extends RefCounted

## Fixed lines for same-machine time trials. Each letter is one obstacle.
## j/b = jump/slide, l/m/r = open lane, u/v/w = optional ramps.
## x and d choose their lane at lock-on, h/t are airborne/ground sweeps.
## 1/2/3 are jumps through the left/centre/right opening, 4/5/6 are slides.
## Capitals are the final three attacks of the same returning boss.
const Track=preload("res://sprint/kurs.gd")
const HUNTER=1
const GLIDER=2
const RUNNER=3
const TWINS=4
const CROWN=5
const NAMES=["","JÄGER","SEGLER","KÄFER","ZWILLINGE","KRONE"]
const SKY=["Nachtblau","Abendrot","Polarlicht","Ultraviolett","Glut","Finsternis"]
const LEVELS=[
	{"name":"Kanaljagd","place":"Donaukanal","start":0.,"end":1458.,"speed":28.5,"gain":4.0,"armor":3,"par":40600,"foe":HUNTER,"tone":0,"suit":0,
	"pattern":"jbrx vmlj bmxr jbxl xmbj rwxl bjmx rubx jmlb xjrx lbmx",
	"hint":"Der Jäger markiert deine Spur rot. Wechsle mit A oder D, sobald er sich festlegt."},
	{"name":"Höhenflug","place":"Prater","start":202.,"end":1944.,"speed":29.8,"gain":4.7,"armor":3,"par":47000,"foe":GLIDER,"tone":1,"suit":1,
	"pattern":"lhjx rwhm jxlh xbmr jhxl urhx jrmh xjlx hjmv rhxl bmxj hrxj lxhj",
	"hint":"Rutsch mit Shift unter dem Segler durch. Auch im Sprung kannst du die Spur wechseln oder sofort abtauchen."},
	{"name":"Nachtzug","place":"Nordbahnhof","start":398.,"end":2462.,"speed":31.2,"gain":5.1,"armor":2,"par":53300,"foe":RUNNER,"tone":2,"suit":2,
	"pattern":"txrb luht mxhr tbxj l5xt hmrw xhlj b2xr tx4m jhxt rx5l vhtx 1mxh trxb lj6x trhx",
	"hint":"Spring über den Käfer. Bei engen Sperren musst du in der freien Spur gleichzeitig springen oder rutschen."},
	{"name":"Doppelspiel","place":"Donau City","start":551.,"end":2880.,"speed":32.4,"gain":5.7,"armor":2,"par":58000,"foe":TWINS,"tone":3,"suit":3,
	"pattern":"dxth rjdl hxtm dvbh trdx 5ltx dhmr 1xhd tr4x jvhd 3bxd lthx d2hr whtd xb1h drtx hdx5 ltbd",
	"hint":"Die Zwillinge lassen eine Spur frei. Folge dem Haken und achte direkt danach auf den nächsten Sprung."},
	{"name":"Rote Linie","place":"Ringstraße","start":752.,"end":3300.,"speed":33.8,"gain":6.1,"armor":1,"par":62400,"foe":HUNTER,"tone":4,"suit":1,
	"pattern":"xhtd rbxh tdjl dx6t hmx1 dbtx l5dh trx4 mdxt xh3d ltbx d2hd wmxl 6dxt h1rm dthx 4rdj xtdh 2lbx td6x hdtm",
	"hint":"Ein Treffer beendet den Lauf. Zünde deinen Boost kurz vor dem Kontakt. Nur der erste Impuls schützt dich."},
	{"name":"Finsternis","place":"Quer durch Wien","start":0.,"end":3654.,"speed":35.0,"gain":6.8,"armor":2,"par":84900,"foe":CROWN,"tone":5,"suit":3,
	"pattern":"jxdh ltbx rdvh xtdm bjdx lhtx rdth xjdm htxd 2rxb d1mh tx4r dxth 3xlb td5x hrjd ltxh d4rm txdh 1bxd rwhx 2hdt xd6m 1dhx t4rd xhtd l6xm th3x dxtm HTD",
	"hint":"Krone greift im Finale dreimal an. Spare dir einen Konter für die letzte Folge auf."}
]

const TURBO_SPEED=1.15
const MAX_COMBO=1.8
const FINISH_GAIN=3.2
const TURBO_TIMES=[35900,41400,46900,51100,54800,74800]
const COUNTERS=[1,2,3,3,4,5]

static func settings(index:int,turbo:bool) -> Dictionary:
	if not turbo:return LEVELS[index]
	var info=LEVELS[index].duplicate()
	info.speed*=TURBO_SPEED
	info.gain*=TURBO_SPEED
	info.par=TURBO_TIMES[index]
	info.armor=1
	return info

## Allocate the available road twice. Reserve enough metres for a quick
## reaction and the actual movement at top speed. Keep the rhythm of
## the pattern wherever possible by trimming just the surplus elsewhere.
static func spacing(info:Dictionary,code:String) -> Array:
	var weights=[0.]
	var minimum=[0.]
	var total=0.
	var reserved=0.
	var length:float=info.end-info.start-61.
	for i in range(1,code.length()):
		var c=code[i]
		var weight:float=[1.11,.96,.90,1.04,1.09,.92,.97,1.01][i%8]
		var seconds=.50
		if code[i-1] in ["u","v","w"]:
			weight=1.42
			seconds=.62
		elif c.is_valid_int():
			weight=1.26
			seconds=.585
		elif c in ["D","H","T"]:weight=1.12
		elif c in ["l","r"]:
			weight=1.28 if code[i-1].is_valid_int() else weight*.95
			seconds=.585
		elif c in ["m","u","v","w"]:
			weight*=.95
			seconds=.48
		elif c in ["x","d"]:
			weight=maxf(.96,weight)
			seconds=.46
		var progress=float(i)/(code.length()-1)
		var peak=(info.speed+info.gain*progress)*TURBO_SPEED+10.+MAX_COMBO+FINISH_GAIN*smoothstep(.72,.80,progress)
		var gap=seconds*peak
		reserved+=gap
		minimum.append(gap)
		total+=weight
		weights.append(weight)
	assert(length>reserved,"Strecke für das schnellste Tempo zu kurz")
	var spare=0.
	for i in range(1,code.length()):
		weights[i]=maxf(0.,length*weights[i]/total-minimum[i])
		spare+=weights[i]
	var distances=[info.start+38.]
	for i in range(1,code.length()):
		distances.append(distances.back()+minimum[i]+(length-reserved)*weights[i]/spare)
	return distances

static func course(index:int) -> Dictionary:
	var info:Dictionary=LEVELS[index]
	var code:String=info.pattern.replace(" ","")
	var distances=spacing(info,code)
	return compile_line(code,distances,info.start,index)

static func compile_line(code:String,distances:Array,start:float,index:int,offset:=0):
	var obs=[]
	var cells=[]
	var lane=0
	var last:float=start
	var count=0
	for i in code.length():
		var c:String=code[i].to_lower()
		var boss=code[i]!=c
		var d:float=distances[i]
		var kind=Track.WALL
		var enemy=0
		var narrow=c.is_valid_int()
		if narrow:
			lane=(int(c)-1)%3-1
			kind=Track.LOW if int(c)<4 else Track.HIGH
		elif c in ["j","t"]:kind=Track.LOW
		elif c in ["b","h"]:kind=Track.HIGH
		elif c in ["u","v","w"]:
			kind=Track.RAMP
			lane="uvw".find(c)-1
		elif c in ["l","m","r"]:lane="lmr".find(c)-1
		match c:
			"x":enemy=HUNTER
			"h":enemy=GLIDER
			"t":enemy=RUNNER
			"d":enemy=TWINS
		var entry={"d":d,"kind":kind,"width":3 if not narrow and kind in [Track.HIGH,Track.LOW] else 1,"lane":lane}
		if narrow:entry.narrow=true
		if enemy:
			entry.enemy=enemy
			entry.boss=boss
			entry.serial=count+offset
			count+=1
		obs.append(entry)
		# Lanes marked by a hunter depend on the player. Never bait them
		# into a marked lane with a predetermined line of pickups.
		if index<0 and enemy:
			# Neutral, identical pickups before every hidden attack. Position and
			# height must not reveal the upcoming command ahead of the signal.
			cells.append([lerpf(last,d,.38),lane,1.])
		elif enemy not in [HUNTER,TWINS]:
			var n=3 if i==0 else 2
			var from=last+minf(14.,(d-last)*.44)
			if i>0 and obs[i-1].kind==Track.RAMP:from=last+19.
			for j in n:
				var pos=lerpf(from,d-6.2,float(j)/(n-1))
				var height=.98
				if j==n-1 and kind==Track.LOW:height=1.56
				elif j==n-1 and kind==Track.HIGH:height=.5
				cells.append([pos,lane,height])
			if kind==Track.RAMP:
				for j in 3:cells.append([d+3.5+j*4.8,lane,[2.1,3.55,3.35][j]])
			elif narrow or index==0 or kind==Track.WALL:
				cells.append([d,lane,2.38 if kind==Track.LOW else (.44 if kind==Track.HIGH else 1.)])
		last=d
	return {"obstacles":obs,"cells":cells,"foes":count}

static func clock(ms:int,english:=false) -> String:
	return ("%d:%02d.%03d" if english else "%d:%02d,%03d")%[ms/60000,(ms/1000)%60,ms%1000]

static func short_time(ms:int,english:=false) -> String:
	return ("%d:%02d.%02d" if english else "%d:%02d,%02d")%[ms/60000,(ms/1000)%60,(ms/10)%100]
