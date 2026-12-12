extends "res://sprint/laufwerk.gd"

## Share the sprint's collision loop, while keeping FLUX input, pace and
## score independent from the learning sprint and its saved checkpoint.
const Routes=preload("res://flux/strecken.gd")
const ALERT=Color("ff765c")
const ICE=Color("6ffbff")
var stage_id=0
var info={}
var lives=0
var hits=0
var dodged=0
var counters=0
var enemies=0
var crown=0
var won=false
var race_time=0.
var result_ms=0
var last_hit=""
var advice=""
var locked_for=0.
var lock_distance=0.
var echo=preload("res://flux/echo.gd").new()
var streak=0
var enemy_flash=0.
const PARRY=.42
const BOOST=1.28
var guard=0.
var surge=false
var endless=false
var turbo=false

func configure(g,scene,level:int,signals:bool,full_speed:=false):
	game=g
	city=scene
	turbo=full_speed
	info=Routes.settings(level,turbo)
	stage_id=level
	phase="run"
	# Start already moving. The first obstacle has its own approach.
	speed=float(info.speed)
	jump_speed=11.15
	gravity=32.
	side_speed=22.
	side_extra=16.
	crouch_speed=13.8
	option={"signals":signals}
	distance=info.start
	gate_d=info.end
	lives=info.armor
	echo.init_course(info)
	for p in city.pieces:
		if p.has("enemy"):enemies+=1
	find_barrier()

func create_trial(g,scene,level:int,signals:bool):
	scene.populate([Routes.course(level)],true)
	configure(g,scene,level,signals,g.flux.records.turbo)
	scene.fox.hide()
	scene.fox.flags.hide()
	scene.runner.equip(info.suit,scene.solid,scene.neon)
	game.flux.world.dress(scene,self)
	var board=game.flux.records.boards[level]
	echo.enabled=game.flux.records.show_echo
	if not board.is_empty() and echo.read_best(board[0]):echo.build(scene)
	visualize(0.)
	game.play("launch")
	shout(loc("VOLLGAS!") if turbo else loc("LOS!"),ENERGY,.59)

func ratio():
	return clampf((distance-info.start)/(info.end-info.start),0.,1.)

func buffer_moves():
	# A press is an instruction to move now, even when a hint is visible.
	return false

func sprint_jump(auto_move:=false):
	var pose=duck
	super(auto_move)
	# Start the jump on this input, then unfold from the crouch over 72 ms.
	duck=pose

func sprint_slide():
	if phase!="run" or paused:return
	jump_buffer=0.
	var initial=slide<=.08
	slide=.645
	if altitude>.0 or air>0.:air=minf(-16.,air)
	if initial:game.play("slide",-4.)

func target_speed():
	var progress=ratio()
	var push=smoothstep(.745,.825,progress)
	return float(info.speed)+float(info.gain)*progress+minf(Routes.MAX_COMBO,combo*.075)+push*Routes.FINISH_GAIN

## Compute how far the runner will travel during the action prompt.
## A boost may be starting or ending inside that interval.
func cue_distance(kind:int) -> float:
	return travel_for(.54 if kind==Track.LOW else .505)

func travel_for(horizon:float) -> float:
	var cruise=target_speed()
	var velocity=speed
	var metres=0.
	var powered=minf(horizon,buff)
	for part in 2:
		var dt=powered if part==0 else horizon-powered
		if dt<=0.:continue
		var goal=cruise+(BOOST_GAIN if part==0 else 0.)
		var rate=ACCELERATION if goal>velocity else BRAKING
		var ramp=minf(dt,absf(goal-velocity)/rate)
		var end=move_toward(velocity,goal,rate*ramp)
		metres+=.5*(velocity+end)*ramp+end*(dt-ramp)
		velocity=end
	return maxf(metres,1.)

func dash():
	var was=buff
	super()
	if was<=0. and buff>0.:
		# Speed outlasts the counter. Charging early cannot clear a whole set.
		buff=BOOST
		guard=PARRY

func threat():
	return barrier.has("enemy") and barrier.locked and not barrier.done

func warning_lead():
	return [.94,.85,.77,.71,.67,.635][stage_id]

func warning_distance():
	return maxf(speed,target_speed())*warning_lead()

func twins_lane():
	return 1 if int(barrier.serial)%2==0 else -1

func mark_target():
	if not barrier.has("enemy") or barrier.locked:return
	var incoming=barrier.d-distance-1.12
	if incoming>warning_distance():return
	barrier.locked=true
	var tracked=clampi(roundi(x/Track.LANE),-1,1)
	match barrier.enemy:
		Routes.HUNTER:barrier.lane=tracked
		Routes.TWINS:
			# One adjacent lane always stays open, even on the last course.
			barrier.lane=0 if tracked!=0 else twins_lane()
	locked_for=0.
	lock_distance=maxf(.01,incoming)
	game.play("lock",-4.,[1.,.8,1.24,.94][int(barrier.enemy)-1])

func instruction():
	var kind=barrier.enemy
	if kind==Routes.GLIDER:return ["SHIFT",loc("RUTSCHEN"),ICE]
	if kind==Routes.RUNNER:return [loc("LEER"),loc("SPRINGEN"),Color("ffae4a")]
	var target=barrier.lane
	if kind==Routes.HUNTER:
		if lane!=target:return ["✓",loc("SPUR HALTEN"),ENERGY]
		return ["A  /  D" if target==0 else ("D" if target<0 else "A"),loc("AUSWEICHEN"),ALERT]
	if lane==target:return ["✓",loc("SPUR HALTEN"),ENERGY]
	return ["A" if target<lane else "D",loc("ZUR LÜCKE"),ALERT]

func step(dt):
	guard=maxf(0.,guard-dt)
	if not endless and not surge and ratio()>=.75:
		surge=true
		shout(loc("ENDSPURT"),ENERGY,.86)
		game.play("full",-3.,1.24)
	mark_target()
	if threat():locked_for+=dt
	race_time+=dt
	super(dt)

func after_travel(_dt):
	echo.record(self)
	if distance<info.end:return
	race_time-=maxf(0.,distance-info.end)/maxf(1.,speed)
	result_ms=roundi(race_time*1000.)
	won=true
	score+=250*lives+maxi(0,roundi((info.par-result_ms)*.06))
	charge=0
	buff=0.
	game.play("finish")
	enter_phase("finish")
	game.fragments(false)

func encounter(piece):
	if not piece.has("enemy"):
		if piece.get("narrow",false) and absf(x-piece.lane*Track.LANE)>=1.55:
			collision(piece)
			return
		super(piece)
		return
	var aligned=absf(x-piece.lane*Track.LANE)<1.55
	var hurt=false
	match piece.enemy:
		Routes.HUNTER:hurt=aligned
		Routes.TWINS:hurt=not aligned
		Routes.GLIDER:hurt=duck<=.42 or altitude>=.31
		Routes.RUNNER:hurt=altitude<.79
	early_action=0
	piece.node.hide()
	if hurt and guard<=0.:
		collision(piece)
		return
	var repel=guard>0.
	if piece.boss:crown+=1
	if repel:counters+=1
	else:dodged+=1
	passed+=1
	perfect+=1
	streak+=1
	combo+=1
	best_chain=maxi(best_chain,combo)
	var gain=(225 if repel else 100)+mini(5,streak-1)*15+(125 if piece.boss else 0)
	score+=gain
	enemy_flash=.37
	game.play("repel" if repel else "dodge",-4.,1.+.035*mini(streak,6))
	if repel:game.fragments(false)
	var label=loc("KONTER") if repel else loc("AUSGETRICKST")
	if piece.boss:label=loc("KRONE   %d/3")%crown
	shout(label+"   +"+str(gain),ENERGY if repel or piece.boss else ICE,.56)

func collision(piece):
	if guard>0.:
		super(piece)
		return
	piece.node.hide()
	hits+=1
	lives-=1
	combo=0
	streak=0
	charge=maxi(0,charge-2)
	speed*=.69
	buff=0.
	damage=.36
	kick=.85
	var foe=piece.get("enemy",0)
	last_hit=Routes.NAMES[foe] if foe else {Track.LOW:loc("HÜRDE"),Track.HIGH:loc("BALKEN"),Track.WALL:loc("SPERRE")}[piece.what]
	if piece.get("boss",false):last_hit=loc("KRONE")
	match piece.what:
		Track.LOW:advice=loc("Mit der Leertaste kurz vor dem Kontakt abspringen.")
		Track.HIGH:advice=loc("Mit Shift unter dem Hindernis durchrutschen.")
		Track.WALL:advice=loc("Mit A oder D in die freie Spur wechseln.")
	if piece.get("narrow",false):
		advice=loc("Mit A oder D zur Lücke und mit ")+(loc("Leertaste springen.") if piece.what==Track.LOW else loc("Shift rutschen."))
	if foe==Routes.HUNTER:advice=loc("Warte auf die rote Markierung. Wechsle dann mit A oder D die Spur.")
	if foe==Routes.TWINS:advice=loc("Die Zwillinge lassen eine grüne Spur frei. Folge der Lücke.")
	game.play("hit",-1.)
	game.fragments(true)
	if lives>0:
		shout(loc("TREFFER   /   −1"),ALERT,.64)
		return
	result_ms=roundi(race_time*1000.)
	phase="crash"
	elapsed=0.
	buff=0.
	message_left=0.
	game.play("out",-3.)

func run_frame(dt:float):
	if paused or closed:return
	enemy_flash=maxf(0.,enemy_flash-dt)
	if phase=="crash":
		elapsed+=dt
		speed=move_toward(speed,.0,dt*36.)
		damage=maxf(.0,damage-dt)
		kick=move_toward(kick,0.,dt*1.6)
		visualize(dt)
		if elapsed>=.44:
			closed=true
			game.end_sprint()
		return
	super(dt)

func visualize(dt):
	rush_fov=1.6+3.4*smoothstep(27.,48.,speed)
	super(dt)
	game.flux.world.animate(self,dt)
	echo.animate(self)
