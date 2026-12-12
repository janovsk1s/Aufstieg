extends RefCounted

## Independent keyboard choice task. All instants are monotonic microseconds.
## The renderer stamps onset after drawing. This is a software estimate only.
const VERSION=1
const WARM=8
const HALF=24
const TOTAL=2*HALF
const MIN_US=100000
const LIMIT_US=1800000
const STALL_US=150000
const KEYS=[KEY_D,KEY_F,KEY_J,KEY_K]
const LETTERS=["D","F","J","K"]
const DELAYS=[800,1040,1280,1520,1760,2000]
var rng=RandomNumberGenerator.new()
var deck=[]
var index=0
var state="idle"
var since=0
var onset=0
var previous=0
var ticket=0
var interrupted=0
var rows=[]
var last={}
var held={}

func shuffle_from(first,last_index):
	for i in range(last_index,first,-1):
		var slot=rng.randi_range(first,i)
		var a=deck[i]
		deck[i]=deck[slot]
		deck[slot]=a

func start(now:int,seed_value=0):
	if seed_value:rng.seed=seed_value
	else:rng.randomize()
	deck.clear()
	rows.clear()
	last={}
	held.clear()
	interrupted=0
	index=0
	# No forbidden repeats. Each measured key occurs once per delay per block.
	for key in 4:
		for j in 2:deck.append({"key":key,"delay":DELAYS[rng.randi_range(0,5)]})
	shuffle_from(0,WARM-1)
	for block in 2:
		var begin=deck.size()
		for key in 4:
			for delay in DELAYS:deck.append({"key":key,"delay":delay})
		shuffle_from(begin,deck.size()-1)
	ready(now)

func ready(now):
	ticket+=1
	state="release"
	since=now
	previous=now
	onset=0

func advance(now:int):
	if state not in ["release","waiting","presenting","live","feedback"]:return
	if now<previous or now-previous>STALL_US:
		if state in ["waiting","presenting","live"]:
			pause()
			return
	previous=now
	match state:
		"release":
			if held.is_empty():
				state="waiting"
				since=now
		"waiting":
			if now-since>=deck[index].delay*1000:
				state="presenting"
				since=now
		"presenting":
			if now-since>STALL_US:pause()
		"live":
			if now-onset>=LIMIT_US:finish_trial("omitted",now)
		"feedback":
			if now-since<420000:return
			index+=1
			if index==deck.size():state="done"
			elif index in [WARM,WARM+HALF]:state="break"
			else:ready(now)

func presented(token:int,now:int):
	if state!="presenting" or token!=ticket:return
	if now<since or now-since>STALL_US:
		pause()
		return
	onset=now
	previous=now
	state="live"

func input(key:int,down:bool,echo:bool,now:int):
	if key<0 or key>3 or echo:return
	if not down:
		held.erase(key)
		return
	if key in held:return
	held[key]=true
	if state not in ["waiting","presenting","live"]:return
	if now<previous or now-previous>STALL_US:
		pause()
		return
	if state!="live":
		finish_trial("early",now,key)
	elif now-onset>=LIMIT_US:
		finish_trial("omitted",now)
	elif now-onset<MIN_US:
		finish_trial("fast",now,key)
	else:
		finish_trial("hit" if key==deck[index].key else "wrong",now,key)

func finish_trial(outcome,now,key=-1):
	last={"key":deck[index].key,"response":key,"outcome":outcome,"delay":deck[index].delay,
		"ms":roundi((now-onset)/1000.) if state=="live" and outcome!="omitted" else -1}
	if index>=WARM:rows.append(last)
	state="feedback"
	since=now

func pause():
	if state not in ["release","waiting","presenting","live","feedback"]:return
	if state=="feedback":
		index+=1
		if index==deck.size():
			state="done"
			return
		if index in [WARM,WARM+HALF]:
			state="break"
			return
	elif state!="release":
		interrupted+=1
		# Replace an interrupted exposure with a fresh draw from the remaining
		# block, retaining its exact key and foreperiod distribution.
		var end=WARM if index<WARM else (WARM+HALF if index<WARM+HALF else deck.size())
		shuffle_from(index,end-1)
	ticket+=1
	state="paused"

static func median(sorted):
	var n=sorted.size()
	if not n:return -1.
	if n%2==1:return float(sorted[n/2])
	return (sorted[n/2-1]+sorted[n/2])*.5

func summary():
	var result={"protocol":VERSION,"device":"keyboard","n":rows.size(),"hit":0,"wrong":0,
		"omitted":0,"early":0,"fast":0,"invalid":interrupted,"ms":-1.,"q1":-1.,"q3":-1.,"per_key":[0,0,0,0]}
	var times=[]
	for row in rows:
		result[row.outcome]+=1
		if row.outcome=="hit":
			times.append(row.ms)
			result.per_key[row.key]+=1
	times.sort()
	result.ms=median(times)
	if times.size()>=4:
		var half=times.size()/2
		result.q1=median(times.slice(0,half))
		result.q3=median(times.slice(times.size()-half))
	return result
