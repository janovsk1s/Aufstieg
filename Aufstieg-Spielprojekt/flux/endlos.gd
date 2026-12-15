extends "res://flux/jagd.gd"

const Waves=preload("res://flux/wellen.gd")
var waves=Waves.new()
var reaction=preload("res://flux/reaktion.gd").new()
var wave=1
var completed=0
var covered=0.
var wave_start=0.
var wave_finish=0.
var next_finish=0.
var last_trim=0.
var banked=false
var simulated_time=false
var decisions=RandomNumberGenerator.new()

func create_infinite(g,scene,signals:bool,fast:bool,seed_value:=0):
	endless=true
	simulated_time="--testlauf" in OS.get_cmdline_user_args()
	waves.setup(fast,seed_value,[] if seed_value else g.flux.records.openings)
	decisions.seed=waves.rng.seed^586238
	var first=waves.build()
	if not seed_value:g.flux.records.remember_opening(waves.opening)
	wave_finish=waves.finish
	scene.populate([first],true)
	scene.looping=true
	configure(g,scene,0,signals,fast)
	info=info.duplicate()
	info.name=loc("Endlos")
	info.end=INF
	gate_d=INF
	speed=Waves.cruise(wave,turbo)
	scene.fox.hide()
	scene.fox.flags.hide()
	scene.runner.equip(3,scene.solid,scene.neon)
	game.flux.world.dress(scene,self)
	visualize(0.)
	game.play("launch")
	shout(loc("WELLE  01"),ENERGY,.68)

func total_metres():
	return floori(covered+distance)

func intensity():
	return Waves.pressure(wave)

func ratio():
	return clampf((distance-wave_start)/(wave_finish-wave_start),0.,1.)

func target_speed():
	return Waves.cruise(wave,turbo)+minf(Routes.MAX_COMBO,combo*.075)

func warning_lead():
	var p=intensity()
	match barrier.get("enemy",0):
		Routes.RUNNER:return lerpf(.54,.446,p)
		Routes.GLIDER:return lerpf(.505,.411,p)
		_:return lerpf(.79,.445,p)

func warning_distance():
	return travel_for(warning_lead())

func twins_lane():
	return 1 if decisions.randi_range(0,1)==1 else -1

func response_time():
	# Live timing uses the monotonic clock between drawing a cue and
	# receiving the input event. Offline simulations use their fixed step.
	return race_time if simulated_time else Time.get_ticks_usec()/1000000.

func visualize(dt):
	super(dt)
	if phase=="run" and threat() and reaction.current!=barrier.serial:
		reaction.open(barrier,response_time())
		# A lane change queued before lock-on can already be carrying the
		# runner to safety. No new key is required, so omit this trial.
		if (barrier.enemy==Routes.HUNTER and lane!=barrier.lane) or (barrier.enemy==Routes.TWINS and lane==barrier.lane):
			reaction.invalid=true

func try_move(kind:int):
	if not paused and phase=="run" and threat():reaction.respond(barrier,response_time(),kind,lane,lane)
	super(kind)

func move_lane(dir:int):
	if not paused and phase=="run" and threat():reaction.respond(barrier,response_time(),Track.WALL,lane,clampi(lane+dir,-1,1))
	super(dir)

func encounter(piece):
	var before=hits
	super(piece)
	if piece.what==0:return
	completed+=1
	if piece.has("enemy"):
		reaction.close(piece,before==hits,guard>0.)
		if reaction.last_ms>0:
			shout("%d MS    /    ×%d"%[reaction.last_ms,reaction.streak],ICE,.40)
		elif before==hits and guard<=0. and reaction.response>=0 and reaction.response<100 and not reaction.invalid:
			shout(loc("ZU FRÜH"),ALERT,.48)
	if completed%Waves.SIZE==0 and lives>0:
		wave+=1
		wave_start=wave_finish
		wave_finish=next_finish
		crown=0
		game.play("full",-5.,1.04+intensity()*.25)
		shout(loc("WELLE  %02d")%wave,ENERGY,.60)
		if wave%3==1:
			game.flux.world.light(city,waves.next_sky())
			city.env.fog_density=.0029
			city.env.adjustment_saturation=1.12

func after_travel(_dt):
	if waves.finish-distance<155.:
		var layout=waves.build()
		next_finish=waves.finish
		city.append_layout([layout])
		game.flux.world.bind_foes()
		enemies+=layout.foes
		if barrier.is_empty():find_barrier()
	if distance>last_trim+64.:
		last_trim=distance
		remove_passed()
	if distance>=Track.LOOP_END:rebase()

func remove_passed():
	var cutoff=distance-9.
	var count=0
	while count<next_piece and city.pieces[count].d<cutoff:
		city.pieces[count].node.queue_free()
		count+=1
	if count==0:return
	next_piece-=count
	city.pieces=city.pieces.slice(count)
	city.spinners=city.spinners.filter(func(item):return item[1]>=cutoff)

## Rebase the road, collision entries and pickups together. The skyline
## tiles are reused while the public distance remains monotonic.
func rebase():
	var span=Track.LOOP_SPAN
	covered+=span
	distance-=span
	waves.finish-=span
	wave_start-=span
	wave_finish-=span
	next_finish-=span
	last_trim-=span
	for piece in city.pieces:
		piece.d-=span
		piece.node.position.z+=span
	for item in city.spinners:item[1]-=span

func bank():
	if closed or phase!="run":return
	banked=true
	closed=true
	result_ms=roundi(race_time*1000.)
	game.end_sprint()
