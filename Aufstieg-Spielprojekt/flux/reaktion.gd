extends RefCounted

## From the first displayed signal to the first response. Only clean
## first choices that actually clear the encounter receive a time.
const L=preload("res://flux/strecken.gd")
const T=preload("res://sprint/kurs.gd")
const RECENT=101
var trials=0
var correct=0
var early=0
var excluded=0
var median=0
var samples=[]
var onset=-1.
var response=-1
var right=false
var invalid=false
var current=-1
var streak=0
var best=0
var last_ms=0

func open(b,now):
	if current==b.serial:return
	current=b.serial
	onset=now
	response=-1
	right=false
	invalid=false

func pause_cue():
	if current>=0:invalid=true

func respond(b,now,action:int,from:int,to:int):
	if b.serial!=current or response!=-1 or invalid:return
	response=maxi(0,roundi((now-onset)*1000.))
	match b.enemy:
		L.HUNTER:right=action==T.WALL and from==b.lane and to!=from
		L.TWINS:right=action==T.WALL and to==b.lane and from!=to
		L.RUNNER:right=action==T.LOW
		L.GLIDER:right=action==T.HIGH

func close(b,cleared,counter):
	last_ms=0
	if b.serial!=current or invalid or counter:
		excluded+=1
		streak=0
	else:
		trials+=1
		if response>=0 and response<100:early+=1
		if cleared and right and response>=100:
			correct+=1
			streak+=1
			best=maxi(best,streak)
			last_ms=response
			samples.append(response)
			if samples.size()>RECENT:samples.pop_front()
			var sorted=samples.duplicate()
			sorted.sort()
			var size=sorted.size()
			median=roundi(.5*(sorted[(size-1)/2]+sorted[size/2]))
		else:streak=0
	current=-1

func accuracy():
	return roundi(100.*correct/maxi(trials,1))

func rate():
	return "%d %%"%accuracy() if trials else "–"

func time_label():
	return "%d ms"%median if median else "–"
