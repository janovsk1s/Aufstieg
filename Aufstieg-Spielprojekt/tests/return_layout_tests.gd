extends "res://tests/checks_layout_tests.gd"

## Render the whole return desk. All source material goes through the
## original archive, then a JSON round trip, never an actual player save.
const Book=preload("res://aurora/returns.gd")
const Search=preload("res://aurora/search.gd")
const Numbers=preload("res://aurora/numbers.gd")

func run_all():
	g=Game.new()
	root.add_child(g)
	test=preload("res://probe.gd").new()
	root.add_child(test)
	test.game=g
	test.testfile=FileAccess.open(g.dir+"return-layout.txt",FileAccess.WRITE)
	await process_frame
	g.go("aurora")
	a=g.aurora
	c=a.game
	c.rng.seed=17705
	var data=c.calls.duplicate(true)
	for id in ["ma","bw"]:
		for family in Numbers.count(id):
			for rank in [0,2,4]:data.append(Numbers.make(id,family,rank,g.english,c.rng))
	var radars={}
	for i in 60:
		var message=Search.make(i%5,int(i/5)%2,g.english,c.rng,radars.keys())
		radars[message.id]=message
		data.append(message)
	test.verify(radars.size()==20,"all 20 dispatches")
	var post=a.post
	var ids={}
	for i in data.size():
		var card=data[i]
		var fake={"seed":723,"day":"2027-12-17","en":g.english,"results":[]}
		for k in 5:fake.results.append({"radio":Book.record(card),"first":bool(k%2),"storm":k%2})
		c.info.wins=i+1
		test.verify(Book.archive(c.info,fake),"stored")
		c.info.charts=JSON.parse_string(JSON.stringify(c.info.charts))
		post.from_page="menu"
		post.page_num=0
		post.board()
		inspect("map")
		post.select(i%5)
		var queue=post.questions
		test.verify(queue.size()==(2 if card.has("scan") else 1),"number of parts "+card.id)
		for j in queue.size():
			var m=queue[j]
			ids[card.id]=true
			var key=card.id+"-"+str(j)
			inspect("question "+key)
			post.original()
			inspect("original "+key)
			post.restore()
			test.verify(a.view=="post_task" and post.part==j,"restore task")
			post.editor.text="unsuitable answer to be corrected by the learner ".repeat(3)
			post.submit()
			test.verify(post.result=="repair","repair "+key)
			inspect("correction "+key)
			post.proceed()
			inspect("retry "+key)
			post.editor.text=m.answers.back()
			post.submit()
			test.verify(post.result==("signal" if j+1<queue.size() else "star"),"answer "+key)
			inspect("result "+key)
			if j+1<queue.size():post.proceed()
		post.board(i%5)
		post.select(i%5)
		test.verify(post.result=="review","read-only replay")
		inspect("read-only")
		if i%6==5:await process_frame
	test.verify(ids.size()==116,"all 116 original questions revisited")
	var saved=c.info.charts[0]
	for job in saved.stations:job.done=job.parts
	c.info.constellations=1
	post.board(4)
	inspect("collection")
	post.turn(1)
	inspect("earlier trip")
	post.turn(-1)
	inspect("latest trip")
	post.equip()
	inspect("comet")
	test.verify(c.info.paint==4,"Comet selected")
	var options=[]
	for page in c.info.charts:page.day=g.day
	g.today.offer_return(options)
	test.verify(options.is_empty(),"no same-day practice prompt")
	var yesterday=g.dt(g.stamp-1)
	for page in c.info.charts:page.day=yesterday
	g.today.offer_return(options)
	test.verify(options.size()==1,"only the oldest unfinished route")
	g.go("today")
	inspect("next-day suggestion")
	options[0].action.call()
	test.verify(g.screen=="aurora" and a.view=="post_map" and post.page_num==2,"open the right chart from Today")
	post.close()
	test.verify(g.screen=="today","direct return to Today")
	g.go("home")
	await process_frame
	print("RETURN LAYOUTS  ",test.nav_views," screens, ",test.nav_count," controls, failures ",test.fail)
	quit(1 if test.fail else 0)
