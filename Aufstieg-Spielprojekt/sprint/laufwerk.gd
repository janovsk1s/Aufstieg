extends RefCounted

## Keep the run simulation independent of HUD redraws. Every crossing uses the
## same metre coordinate as its mesh. Substeps keep tall gates solid at low FPS.
const Track=preload("res://sprint/kurs.gd")
const Learn=preload("res://sprint/gedaechtnis.gd")
const GRAVITY=21.4
const LAUNCH_SPEED=9.38
const DASH=2.2
const BOOST_GAIN=10.
const ACCELERATION=35.
const BRAKING=24.

const PALE=Color("f7f7ef")
const ENERGY=Color("d4ff30")
const WARM=Color("ff8c63")
# Response parameters default to the original learning sprint. FLUX tunes
# these per runner, leaving all existing learning routes and saves intact.
var jump_speed:=LAUNCH_SPEED
var gravity:=GRAVITY
var side_speed:=12.
var side_extra:=11.
var crouch_speed:=8.6
var rush_fov:=0.
var game
# The simulation also runs headless without any UI.
var language
var city
var memory
var lap={}
var option={}
var phase="ready"
var elapsed=0.
var paused=false
var section=0
var distance=0.
var gate_d=Track.LENGTH
var speed=0.
var x=0.
var lane=0
var altitude=0.
var air=0.
var slide=0.
var duck=0.
var lean=0.
var kick=0.
var buff=0.
var damage=0.
var flash=0.
var sprint_bonus=0.
var score=0
var cells=0
var combo=0
var best_chain=0
var charge=0
var perfect=0
var passed=0
var next_piece=0
var target_lane=0
var selected=1
var foot=0.
var footstep=0
var blocked=0.
var jump_buffer=0.
var instinct=false
var typing=false
var auto_answer=false
var continuous=false
var racing=false
var fox_m=0.
var split=""
var early_action=0
var message=""
var message_color=ENERGY
var message_left=0.
var barrier={}
var first_run=false
var assist_on=false
var dash_trail=0.
var closed=false
var timer=0.

func create(g,scene,long_run:=false):
	continuous=long_run
	game=g
	city=scene
	memory=game.memory
	option=memory.profile.config
	assist_on=option.assist
	lap=memory.profile.practice if continuous else memory.profile.current
	if lap.is_empty():lap=memory.create_run(continuous)
	lap.assist=assist_on or lap.assist
	first_run=lap.first
	city.populate(Track.route(int(lap.seed),first_run))
	city.set_training(continuous)
	city.light_mode(int(option.sky))
	city.runner.equip(int(option.suit),city.solid,city.neon)
	section=lap.results.size()-(1 if lap.has("feedback") else 0)
	distance=section*Track.LENGTH
	gate_d=distance+Track.LENGTH
	for k in ["score","cells","combo","charge","perfect","best_chain"]:
		set(k,int(lap[k]))
	while next_piece<city.pieces.size() and city.pieces[next_piece].d<distance:
		city.pieces[next_piece].node.hide()
		next_piece+=1
	if lap.has("question"):
		distance=gate_d-Track.STOP
		while next_piece<city.pieces.size() and city.pieces[next_piece].d<distance:
			city.pieces[next_piece].node.hide()
			next_piece+=1
		selected=int(lap.question.get("selected",1))
		typing=not lap.question.draft.is_empty()
		instinct=true
		if lap.has("feedback"):
			phase="feedback"
			selected=int(lap.feedback.lane)
			city.select_gate(section,selected,int(lap.question.correct))
		elif lap.question.revealed:
			phase="choice"
			city.select_gate(section,selected)
		else:phase="think"
	elif section>0 or not first_run:
		phase="run"
		game.play("launch")
		if section==Track.STAGES:buff=3.
	else:phase="ready"
	begin_race()
	game.save_game()
	find_barrier()
	visualize(0.)

func enter_phase(value):
	phase=value
	elapsed=0.
	game.sprint_hud()

func launch():
	if phase!="ready":return
	enter_phase("run")
	game.play("launch")

func buffer_moves():
	return option.signals

## Small input buffer for the matching obstacle. An early tap can be
## registered before the ideal window even if the player is still landing.
func try_move(kind:int):
	if phase!="run" or paused:return
	early_action=0
	if not barrier.is_empty() and barrier.what==kind and buffer_moves() and not assist_on:
		var eta=(barrier.d-distance-1.12)/maxf(1.,speed)
		if eta>.63 and eta<=1.19 and (barrier.width==3 or lane==barrier.lane):
			early_action=kind
			return
	if kind==Track.LOW:sprint_jump()
	else:sprint_slide()

func sprint_jump(auto_move:=false):
	if phase!="run" or paused:return
	if altitude>.01:
		if not auto_move:jump_buffer=.15
		return
	if slide>0.:
		slide=0.
		duck=0.
	jump_buffer=0.
	air=jump_speed
	altitude=.01
	game.play("jump",-4.,randf_range(.96,1.05))

func sprint_slide():
	if phase!="run" or paused or slide>.0:return
	slide=.84
	if altitude>.02:air=minf(-9.,air)
	game.play("slide",-4.)

func move_lane(dir:int):
	if phase=="choice":
		select_lane(clampi(selected+dir,0,2))
		return
	if phase!="run" or paused or assist_on:return
	var dest=clampi(lane+dir,-1,1)
	if dest!=lane:
		lane=dest
		game.play("move",-4.,1.+.06*lane)

func select_lane(idx:int):
	if phase!="choice" or paused or idx==selected:return
	selected=idx
	lap.question.selected=idx
	city.select_gate(section,selected)
	game.update_select()
	game.play("hoover",-6.)

func dash():
	if phase!="run" or paused:return
	if charge>=6 and buff<=0.:
		buff=DASH
		charge=0
		score+=50
		game.play("dash")
		shout("BOOST  +50")
	elif buff<=0.:shout(loc("Noch %d Zellen")%(6-charge),PALE,.7)

func loc(source:String) -> String:
	return language.text(source) if language else source

func shout(value,color=ENERGY,duration=.88):
	message=value
	message_color=color
	message_left=duration

func catch_cell(piece):
	var across=absf(x-piece.lane*Track.LANE)
	var high=piece.height
	# Slight magnetism at speed. You still need the right lane on a boost.
	if across>(1.95 if buff>0 else 1.53):return
	var reach=altitude+(.66 if duck>.6 else 1.16)
	if absf(reach-high)>1.65 and buff<=.0:return
	piece.node.hide()
	cells+=1
	combo+=1
	best_chain=maxi(best_chain,combo)
	var previous=charge
	charge=mini(6,charge+1)
	var multiplier=mini(4,1+int(combo/6))
	score+=10*multiplier
	flash=.19
	if charge==6 and previous<6:
		shout(loc("BOOST BEREIT   /   STRG"),ENERGY,1.24)
		game.play("full",-5.)
	else:
		var step=[0,3,5,7,10,12][(combo-1)%6]
		game.play("cell",-10,2.0**(step/12.))
	game.fly_cell(piece.node.global_position,10*multiplier)

func encounter(piece):
	var kind=piece.what
	var aligned=absf(x-piece.lane*Track.LANE)<1.55
	if kind==0:
		catch_cell(piece)
		return
	var at=piece.width==3 or aligned
	early_action=0
	if kind==Track.RAMP:
		if aligned:
			air=11.58
			altitude=.19
			slide=0.
			score+=75
			flash=.46
			shout(loc("HÖHENFLUG  +75"))
			game.play("dash",-3.,1.24)
		return
	var touched=false
	if kind==Track.LOW:touched=at and altitude<.79
	if kind==Track.HIGH:touched=at and not (duck>.42 and altitude<.31)
	if kind==Track.WALL:touched=not aligned
	if touched:
		collision(piece)
	else:
		passed+=1
		if kind==Track.WALL or at:
			perfect+=1
			score+=35
			if not assist_on:
				var desc={Track.LOW:loc("SPRUNG"),Track.WALL:loc("AUSGEWICHEN"),Track.HIGH:"SLIDE"}[kind]
				shout(desc+"  +35",PALE,.64)
			game.play("hoover",-8.,.83)

func collision(piece):
	piece.node.hide()
	if buff>0.:
		score+=60
		flash=.46
		shout(loc("DURCHBRUCH  +60"))
		game.play("full",-4.,.91)
	else:
		damage=.58
		speed*=.43
		combo=0
		kick=.85
		shout(loc("Abgefedert"),WARM,.68)
		game.play("hit",-3.)
	game.fragments(buff<=0.)

func find_barrier():
	barrier={}
	for i in range(next_piece,city.pieces.size()):
		var it=city.pieces[i]
		if it.d>gate_d:return
		if it.what==0:continue
		barrier=it
		return

func assist():
	if barrier.is_empty():return
	var delta=barrier.d-distance
	if delta<31. and delta>0. and lane!=int(barrier.lane):
		lane=int(barrier.lane)
	if delta<speed*.4+1.1 and delta>1.:
		if barrier.what==Track.LOW and altitude<.01:sprint_jump(true)
		if barrier.what==Track.HIGH and slide<=0.:sprint_slide()
	if charge==6 and buff<=0. and gate_d-distance>82.:dash()

func begin_race(launching=false):
	racing=option.pace==2 and section<Track.STAGES and (launching or phase in ["ready","run"])
	city.fox.visible=racing
	city.fox.flags.visible=racing
	split=""
	if racing:
		fox_m=section*Track.LENGTH+9.
		city.fox.position_flag(section)

func race_result():
	if not racing:return
	racing=false
	city.fox.visible=false
	city.fox.flags.visible=false
	lap.races=int(lap.races)+1
	if distance>fox_m:
		score+=100
		lap.wins=int(lap.wins)+1
		split="Fuchs überholt   +100 PKT"
		game.play("full",-5.,1.16)
	else:split="Fuchs war %.1f m vorn"%(fox_m-distance)

func start_thinking():
	race_result()
	early_action=0
	instinct=option.recall
	typing=false
	auto_answer=false
	selected=1
	var q=memory.deal(lap)
	q.split=split
	q.revealed=false
	q.draft=""
	city.select_gate(section,-1)
	# Lane and view are recentered during the last clean stretch of road.
	lane=0
	slide=0.
	buff=0.
	message_left=0.
	game.play("slow",-6.)
	snapshot()
	enter_phase("think")

func snapshot():
	for k in ["score","cells","combo","charge","perfect","best_chain"]:
		lap[k]=int(get(k))
	game.save_game()

func hold():
	if phase!="think":return
	instinct=true
	game.refresh_think()

func reveal():
	if phase!="think":return
	distance=gate_d-Track.STOP
	speed=0.
	x=0.
	altitude=0.
	air=0.
	duck=0.
	lean=0.
	lap.question.revealed=true
	typing=false
	city.select_gate(section,selected)
	game.play("touch")
	visualize(0.)
	game.save_game()
	enter_phase("choice")

func commit_answer(idx:int,input=""):
	if paused or phase not in ["choice","think"]:return
	if phase=="think" and input=="" and idx!=-2:return
	if not game.auto:
		game.day=Time.get_date_string_from_system()
		game.stamp=game.dnum(game.day)
	var entry=memory.commit(lap,idx,input)
	if entry.is_empty():
		game.setmsg(loc("Bitte nur die Zahl eingeben. Komma oder Punkt ist möglich."))
		return
	var pace=game.timing.finish("skip" if entry.skipped else ("hit" if entry.correct else "miss"))
	if not pace.is_empty():entry.pace=pace
	Learn.Trainer.note(memory,lap,entry)
	distance=gate_d-Track.STOP
	speed=0.
	x=0.
	air=0.
	altitude=0.
	duck=0.
	lean=0.
	selected=entry.lane
	score=lap.score
	charge=lap.charge
	city.select_gate(section,selected,int(lap.question.correct))
	game.play("gate" if entry.correct else "think")
	game.save_game()
	visualize(0.)
	enter_phase("feedback")

func guess():
	if phase!="feedback" or not lap.feedback.correct or lap.feedback.guess:return
	game.timing.guessed(lap.feedback)
	memory.mark_guess(lap)
	if continuous:score=lap.score
	game.save_game()
	game.sprint_hud()

func advance():
	if phase!="feedback":return
	target_lane=int(lap.question.correct)-1
	sprint_bonus=2. if lap.feedback.correct and not lap.feedback.guess else 0.
	game.play("launch",-3.)
	memory.close_gate(lap)
	section+=1
	gate_d=(section+1)*Track.LENGTH
	snapshot()
	enter_phase("launch")

func run_frame(dt:float):
	if paused or closed:return
	elapsed+=dt
	timer+=dt
	flash=maxf(0.,flash-dt)
	message_left=maxf(0.,message_left-dt)
	damage=maxf(0.,damage-dt)
	kick=maxf(0.,kick-dt*3.8)
	jump_buffer=maxf(0.,jump_buffer-dt)
	if phase=="launch":
		var raw=minf(1.,elapsed/.58)
		var slide_to=smoothstep(.0,.68,raw)
		x=Track.LANE*target_lane*slide_to
		# Do not cross the pillars until the wrist camera has lined up.
		distance=section*Track.LENGTH-Track.STOP+8.4*raw*raw
		speed=raw*26.
		lean=-target_lane*sin(raw*PI)*.048
		if raw>=1.:
			lane=target_lane
			if section==Track.STAGES:
				buff=3.1
				shout(loc("NÄCHSTE RUNDE") if continuous else loc("ZIELSPRINT"),ENERGY,1.34)
			begin_race(true)
			find_barrier()
			enter_phase("run")
	elif phase=="think":
		var left=gate_d-Track.STOP-distance
		speed=minf(speed,5.1+left*.54)
		distance=minf(gate_d-Track.STOP,distance+speed*dt)
		x=lerpf(x,0.,1.-exp(-dt*5.7))
		altitude=move_toward(altitude,0.,dt*6.5)
		air=0.
		duck=move_toward(duck,0.,dt*6.)
		lean=lerpf(lean,0.,1.-exp(-dt*9.))
		if distance>=gate_d-Track.STOP-.001:
			speed=0.
			if not instinct and not typing:reveal()
	elif phase=="run":
		var rest=minf(.16,dt)
		while rest>.00001 and phase=="run":
			var substep=minf(.011,rest)
			rest-=substep
			step(substep)
	elif phase=="finish":
		speed=move_toward(speed,.0,dt*22.)
		distance+=speed*dt
		if elapsed>=1.04:
			closed=true
			game.end_sprint()
			return
	else:speed=0.
	visualize(dt)

func step(dt):
	if assist_on:assist()
	if early_action!=0:
		if barrier.is_empty() or barrier.what!=early_action or assist_on:
			early_action=0
		elif barrier.d-distance-1.12<speed*.57:
			var kind=early_action
			early_action=0
			if kind==Track.LOW:sprint_jump()
			else:sprint_slide()
	if racing:fox_m+=dt*(25.25+section*.61)
	var goal=target_speed()
	if buff>0.:goal+=BOOST_GAIN
	if sprint_bonus>0.:goal+=3.
	if damage>0.:goal*=.81
	speed=move_toward(speed,goal,(ACCELERATION if speed<goal else BRAKING)*dt)
	buff=maxf(0.,buff-dt)
	sprint_bonus=maxf(0.,sprint_bonus-dt)
	distance+=dt*speed
	var side_delta=lane*Track.LANE-x
	lean=lerpf(lean,-.045*clampf(side_delta/1.26,-1.,1.),1.-exp(-dt*12.))
	x=move_toward(x,lane*Track.LANE,dt*(side_speed+minf(side_extra,absf(side_delta)*4.8)))
	if slide>0.:slide=maxf(0.,slide-dt)
	duck=move_toward(duck,1. if slide>.105 else 0.,dt*crouch_speed)
	if altitude>.0 or air>0.:
		air-=gravity*dt
		altitude=maxf(0.,altitude+air*dt)
		if altitude<=.0 and air<0.:
			air=0.
			kick=.62
			game.play("land",-8.)
			if jump_buffer>0.:sprint_jump()
	if altitude<=0. and duck<.01:
		foot+=dt*(2.28+speed*.071)
		if foot>=1.:
			foot-=1.
			footstep=1-footstep
			game.play("step"+str(footstep),-14.,randf_range(.92,1.09))
	# Collisions are resolved before the near plane touches a solid object.
	while next_piece<city.pieces.size():
		var piece=city.pieces[next_piece]
		var ahead=1.12 if piece.what!=0 else 1.53
		if piece.d-distance>ahead:break
		piece.done=true
		next_piece+=1
		encounter(piece)
		if phase!="run":return
		if piece.what!=0:find_barrier()
	after_travel(dt)

func target_speed():
	return Learn.SPEED[option.pace]+minf(2.4,combo*.085)

func after_travel(_dt):
	if section<Track.STAGES and gate_d-distance<Track.APPROACH:
		start_thinking()
	elif section==Track.STAGES and distance>=Track.FINISH:
		charge=0
		score+=100
		flash=.72
		game.play("finish")
		enter_phase("finish")
		game.fragments(false)

func visualize(delta):
	var moving=game.moving
	var choice=phase in ["feedback","choice","think"]
	var power=clampf(float(buff)*3.,0.,1.)
	dash_trail=lerpf(dash_trail,power,1.-exp(-delta*11.))
	var near_gate=clampf(1.-(gate_d-Track.STOP-distance)/(Track.APPROACH-Track.STOP),0.,1.) if choice else 0.
	var roll=lean if moving else .0
	var lift=clampf(altitude*.73,0.,1.)
	var offset=sin(foot*TAU)*.024*clampf(speed*.068,0.,1.) if moving and altitude<=0. and duck==0 else .0
	var y=1.74+altitude*.93-duck*1.07+offset
	if moving:y-=kick*.105
	var fov=70.0
	if moving:fov+=3.*clampf(speed/21.,0.,1.)+dash_trail*8.+rush_fov
	var angle=-.067-.087*lift+.079*duck if moving else -.051
	if choice:
		angle=lerpf(angle,.17,near_gate)
		fov=lerpf(fov,69.,near_gate)
	elif phase=="launch":
		angle=lerpf(.17,angle,smoothstep(.0,.58,elapsed))
		fov=lerpf(69.,fov,smoothstep(.0,.58,elapsed))
	city.look(distance,x,y,roll,angle,0.,fov)
	city.runner.pose(delta,speed,lift,duck,roll/.045,power,kick,moving)
	city.runner.visible=phase!="feedback" and phase!="choice" and (phase!="think" or near_gate<.95)
	if racing:city.fox.fly(fox_m,section,delta,moving)
	city.tick(delta*(.33 if choice else 1.),moving)
	game.gate_mix=choice or phase=="ready"
	game.music_volume=-19.0 if choice else (-14. if phase=="ready" else -9.5)
	game.weather_volume=-52. if speed<2. else minf(-18.,-38.+speed*.58)
