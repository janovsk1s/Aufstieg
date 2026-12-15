extends "res://tests/checks_layout_tests.gd"

## Every radio and 3 number variants per family. Also verify the keyboard
## tree with partial messages, hints and in both states of the workshop.
const Search=preload("res://aurora/search.gd")
const Model=preload("res://aurora/expedition.gd")
const Trails=preload("res://aurora/trails.gd")
const Numbers=preload("res://aurora/numbers.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"aurora.txt",FileAccess.WRITE)
	await process_frame
	g.go("aurora")
	a=g.aurora
	c=a.game
	c.rng.seed=17705
	for i in 7:
		a.focus(i)
		test.verify(g.hooks["aur_focus"+str(i)].get_child(0).text.begins_with(str(i+1)),"correct channel key "+str(i))
		inspect("menu "+str(i))
		a.logbook()
		inspect("hangar "+str(i))
	a.trails()
	inspect("locked")
	c.info.trails=Trails.IDS.duplicate()
	c.info.stars=99
	for code in Trails.IDS:
		a.equip(code)
		inspect("workshop "+code)
	for i in 4:
		a.paint(i)
		inspect("paint "+str(i))
	a.menu()
	c.start()
	a.menu()
	inspect("continue")
	var deck=c.calls.duplicate(true)
	for id in ["ma","bw"]:
		for family in Numbers.count(id):
			for rank in [0,2,4]:
				deck.append(Numbers.make(id,family,rank,g.english,c.rng))
	for i in deck.size():
		var m=deck[i]
		var leg=i%5
		c.run.leg=leg
		c.run.subjects[leg]=m.domain
		m.order=[2,0,3,1]
		c.run.offers=[m,m]
		c.run.choice=0
		c.run.status="problem"
		c.run.tiles=[]
		c.run.help=false
		a.routes()
		inspect(m.id+" route")
		a.problem()
		inspect(m.id+" problem")
		if m.kind=="tiles":
			c.run.tiles=[3,0,1]
			a.problem()
			inspect(m.id+" tiles")
		a.reveal()
		inspect(m.id+" help")
		a.repair()
		inspect(m.id+" repair")
		a.ready()
		inspect(m.id+" ready")
		if i%6==5:await process_frame
	await search_board()
	g.go("home")
	await process_frame
	print("AURORA LAYOUTS  ",test.nav_views," screens, ",test.nav_count," controls, failures ",test.fail)
	quit(1 if test.fail else 0)

func search_board():
	c.reset()
	c.info.focus=Search.CHANNEL
	c.start()
	var seen={}
	for i in 40:
		c.run.leg=i%5
		c.run.subjects[c.run.leg]=Search.NAME
		c.offer()
		a.routes()
		inspect("search route")
		for risk in 2:
			var card=c.run.offers[risk]
			seen[card.id]=true
			c.run.choice=risk
			c.run.subjects[c.run.leg]=card.domain
			c.run.status="scan"
			c.run.scan_help=false
			a.radar()
			inspect(card.id+" radar")
			a.reveal()
			inspect(card.id+" hints")
			a.pin((Search.key(card.scan)+1)%9)
			inspect(card.id+" feedback")
			a.retry_pin()
			inspect(card.id+" retry")
			a.pin(Search.key(card.scan))
			inspect(card.id+" question")
			a.reveal()
			inspect(card.id+" radio hint")
			a.repair()
			inspect(card.id+" repair")
			a.ready()
			inspect(card.id+" ready")
			c.run.help=false
		await process_frame
	test.verify(seen.size()==20,"all 20 dispatches")
