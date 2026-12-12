extends SceneTree

const L=preload("res://flux/strecken.gd")
const T=preload("res://sprint/kurs.gd")
class Proxy:
	var global_position=Vector3.ZERO
	var visible=true
	func hide():visible=false
class Race:
	extends "res://flux/jagd.gd"
	func visualize(_dt):pass

var errors=0
var runs=0
var visited=0
var pieces=[]
var tackles=0
var wins=0
var losses=0
var tips=0
var turbo=false
var timed=false

func play(_what,_db=0.,_tempo=1.):pass
func fly_cell(_center,_points):pass
func fragments(_mistake):pass
func sprint_hud():pass
func verify(ok:bool,reason:String):
	if not ok:
		if errors<16:print("FEHLER   ",reason)
		errors+=1

func load_trial(index):
	pieces=[]
	var route=L.course(index)
	for row in route.obstacles:
		var it={"d":row.d,"node":Proxy.new(),"what":row.kind,"lane":row.lane,"width":row.width,"done":false}
		if row.get("narrow",false):it.narrow=true
		if row.has("enemy"):
			it.merge({"enemy":row.enemy,"boss":row.boss,"serial":row.serial,"locked":false})
		pieces.append(it)
	for cell in route.cells:
		pieces.append({"d":cell[0],"lane":cell[1],"height":cell[2],"what":0,"node":Proxy.new(),"done":false})
	pieces.sort_custom(func(a,b):return a.d<b.d)
	verify(route==L.course(index),"Reproduzierbare Strecke")
	var r=Race.new()
	r.configure(self,self,index,true,turbo)
	return r

func navigate(r,fps,reaction,boost,trace):
	var since=0.
	var old={}
	var shortest=99.
	var prev=0
	var claimed=false
	for frame in fps*125:
		var b=r.barrier
		if b!=old:
			old=b
			since=0.
			claimed=false
		var dt=1./fps
		if not b.is_empty():
			var arrive=(b.d-r.distance-1.12)/maxf(1.,r.speed)
			var enemy=b.has("enemy")
			if not enemy or b.locked:since+=dt
			if enemy and b.locked and not claimed:
				claimed=true
				shortest=minf(shortest,arrive)
				verify(arrive>.40,"Gegner kündigt sich früh genug an "+str(arrive))
				var hint=r.instruction()
				verify(hint.size()==3,"Warnung")
				tips+=1
			if since>=reaction:
				var lane=b.lane
				if enemy and b.enemy==L.HUNTER:
					if lane==r.lane:r.move_lane(1 if lane<0 else -1)
				elif lane!=r.lane and (not enemy or b.enemy==L.TWINS):
					r.move_lane(1 if lane>r.lane else -1)
				if arrive<=.39 and arrive>.08:
					if b.what==T.LOW and r.altitude<=0.:r.try_move(T.LOW)
					if b.what==T.HIGH and r.slide<=0.:r.try_move(T.HIGH)
		if boost and r.charge==6 and r.buff<=0.:
			if not timed or r.counters>=L.COUNTERS[r.stage_id] or (r.threat() and b.d-r.distance-1.12<r.speed*.24):r.dash()
		r.run_frame(dt)
		if prev<r.hits:
			if reaction<=.37 and "--daten" in OS.get_cmdline_user_args():
				var chars=L.LEVELS[r.stage_id].pattern.replace(" ","")
				var i=0
				for p in pieces:
					if p==b:break
					if p.what!=0:i+=1
				print("IMPACT ",r.stage_id+1," ",fps," ",reaction," ",i," ",chars.substr(maxi(i-2,0),3)," ",r.last_hit," x=",r.x," aim=",b.lane," t=",since)
			if trace:print(" TREFFER  ",r.stage_id," ",r.last_hit," d=",int(r.distance)," ",r.advice)
			prev=r.hits
		if r.phase!="run":break
	tackles+=r.counters
	visited+=r.passed
	runs+=1
	wins+=int(r.won)
	losses+=int(not r.won)
	return shortest

func _initialize():
	turbo="--vollgas" in OS.get_cmdline_user_args()
	timed="--konter" in OS.get_cmdline_user_args()
	for i in L.LEVELS.size():
		var still=load_trial(i)
		for frame in 3600:
			still.run_frame(1./60.)
			if still.phase!="run":break
		verify(still.phase=="crash" and still.lives==0,"Ohne Eingabe verloren "+str(i))
		var par=L.settings(i,turbo).par
		var best=999999
		var slow=0
		var fastest_lock=99.
		var count=0
		var close=0
		for fps in [20,30,60,120]:
			for boost in [false,true]:
				for reaction in [.19,.28,.37,.45]:
					var r=load_trial(i)
					var trace=fps==60 and is_equal_approx(reaction,.28)
					var shortest=navigate(r,fps,reaction,boost,trace)
					if "--daten" in OS.get_cmdline_user_args():
						print("PROBE ",i+1," ",fps," ",reaction," ",int(boost)," ",int(r.won)," ",r.result_ms," ",r.hits," ",r.counters," ",r.dodged," ",r.cells," ",shortest)
					if r.won:
						var player=preload("res://flux/echo.gd").new()
						player.init_course(r.info)
						verify(player.read_best({"trace":r.echo.pack(),"ms":r.result_ms,"name":"Zeit"}),"Zeitspur vollständig")
						player.evaluate(r.race_time,r.info.end-r.info.start)
						verify(absf(player.ahead)<.03 and absf(player.lead_time)<.001,"Zeitspur im Ziel")
					if trace:print("  ",fps," FPS  ",r.result_ms," ms   ",r.hits," Treffer   ",r.cells," Zellen   ",r.counters," Konter   ",r.dodged," Ausweichmanöver")
					if r.hits>0:close+=1
					if reaction<=.37:
						var title="Stufe %d, %d Hz, %.2f s, Boost %s"%[i+1,fps,reaction,str(boost)]
						verify(r.won and r.hits==0,"Fehlerfrei spielbar "+title+" "+r.last_hit)
						verify(r.next_piece==pieces.size(),"Alle Kontakte "+title)
						verify(r.dodged+r.counters==r.enemies,"Alle Gegner "+title)
						if i==5:verify(r.crown==3,"Drei Phasen "+title)
						if boost and timed:verify(r.counters>=L.COUNTERS[i],"Konter erreichbar "+title)
						if boost:verify(r.result_ms<=par,"Richtzeit erreichbar "+title+" Ist "+str(r.result_ms))
					fastest_lock=minf(fastest_lock,shortest)
					if r.won:
						best=mini(best,r.result_ms)
						slow=maxi(slow,r.result_ms)
					count=r.enemies
		print("LV %d   %d Gegner   Zeiten %d–%d / %d   kürzeste Warnung %.3f   mit Treffer %d/32"%[i+1,count,best,slow,par,fastest_lock,close])
	verify(tackles>0 and tips>0,"Konter und Warnungen")
	print("FLUX ",runs," Läufe   ",wins," Ziele   ",losses," Ausfälle  ",visited," Kontakte  ",tips," Warnungen  ",tackles," Konter")
	print("ENDE  ",errors)
	quit(1 if errors>0 else 0)
