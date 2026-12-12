extends SceneTree
const Math=preload("res://arcade/rechnen.gd")
var s={}
var stamp=27598
var day="2045-07-24"
var failures=0
var engine=Math.new()
var checks=0
func save_game():pass
func verify(condition,message):
	checks+=1
	if not condition:
		if failures<30:print("FEHLER   ",message)
		failures+=1

func _initialize():
	engine.setup(self)
	engine.rng.seed=1234
	var all={}
	for track in range(1,8):
		for level in 3:
			for n in 600:
				var q=engine.make_problem(track,level)
				var a=q.numbers[0]
				var b=q.numbers[1]
				var c=q.numbers[2]
				var mode=q.numbers[3]
				var v=int(q.value)
				var expected=false
				match track:
					1:expected=v-b-c==a
					2:expected=v==a*b if mode==0 else v*b==a*b
					3:expected=v*a==100*c if level==2 and mode==1 else v*100==a*b
					4:expected=v*a==b*c*a if level==2 and mode==1 else v*b==b*c*a
					5:
						var other=q.form.split(" = ")[1].replace(" ","").replace("−","-")
						if c>0:other=other.split("x")[1]
						expected=(a*v+b==c*v+int(other)) and (a>c)
					6:expected=v==a+b*c if level==0 else v+a*int(level==2)==c*(a+b)
					7:
						# Symmetric difference quotient is exact on a quadratic.
						expected=v*a==a*b if level==0 else v*2==a*(c+1)*(c+1)+b*(c+1)-a*(c-1)*(c-1)-b*(c-1)
				verify(expected and int(q.value)==q.value and not q.why.is_empty() and not q.form.is_empty(),str(q))
				all[q.form]=1
	print("GENERATED ",checks," calculations, ",all.size()," different forms")
	var p=engine.profile
	p.config.warm=false
	for correct in range(11):
		var total=correct*1000
		if correct<10:verify((correct+1)*1000>total+correct*60,"Bonus überwiegt Treffer")
	for speed in [1,2,0,Math.MINUTE]:
		p.config.timer=speed
		for track in 8:
			p.config.track=track
			for level in 3:
				p.config.level=level
				for count in [0,6,8,10]:
					engine.start()
					engine.start_clock()
					var r=engine.race
					for i in 10:
						verify(r.limit>0. if speed else r.limit==0.,"Uhr")
						verify(track==0 or r.q.type==track,"Fach")
						r.age=(1.+i*.1)
						r.draft=str(int(r.q.value)+int(i>=count))
						verify(engine.check(i>=count and i%2==0 and speed>0),"Antwort")
						verify(not engine.check(),"Doppelte Antwort")
						engine.advance()
					var last=p.last
					verify(last.correct==count and last.n==10 and last.misses+last.timeouts==10-count,"Auswertung")
					verify(last.won==(count>=8) and last.score>=count*1000 and last.score<=(count*1060),"Wertung")
					verify(last.median==-1 if count==0 else is_equal_approx(last.median,1.+(count-1)*.05),"Median")
					verify(p.current.is_empty(),"Ende")
					if speed==1 and count<8:verify(last.next_factor>last.factor,"Mehr Zeit")
					if speed==1 and count>=9:verify(last.next_factor<last.factor,"Weniger Zeit")
	p.config.timer=Math.MINUTE
	for trial in 320:
		p.config.track=trial%8
		p.config.level=trial%3
		engine.start()
		engine.start_clock()
		for j in 10:
			var current=engine.race
			verify(current.limit>=6. and current.limit<=12. and current.limit+current.used<=60.00001,"Guthaben maximal 60 s")
			var timeout=trial==0 or engine.rng.randf()<.23
			var right=not timeout and engine.rng.randf()>.3
			var bank=current.bank
			current.age=current.limit if timeout else current.limit*engine.rng.randf_range(.15,.9999)
			current.draft=str(current.q.value+int(not right))
			engine.check(timeout)
			verify(right or current.bank<=bank,"Keine Gutschrift auf Fehler")
			verify(current.used+current.bank<=(j+1)*6.+.000001,"Zeitbilanz")
			engine.advance()
		verify(p.last.seconds<=60.00001 and p.last.n==10,"Höchstens eine Minute")
		if trial==0:verify(p.last.seconds==60. and p.last.timeouts==10,"Zehn Zeitüberschreitungen")
	p.config.track=0
	p.config.timer=1
	p.config.warm=true
	engine.start()
	var r=engine.race
	verify(r.warm==2 and r.phase=="solve" and r.limit==0.,"Warmstart")
	var old=r.q.type
	r.draft=str(int(r.q.value)+1)
	engine.check()
	engine.advance()
	verify(r.warm==2 and r.q.type==old,"Wiederholen")
	for j in 2:
		r.draft=str(int(r.q.value))
		engine.check()
		engine.advance()
	verify(r.log.size()==0 and r.phase=="count" and r.warm==0 and r.score==0,"Aufwärmen zählt nicht")
	verify(p.rounds==704 and p.history.size()==80,"Historie")
	print("RACES ",p.rounds,"   CHECKS ",checks,"   FAILURES ",failures)
	quit(1 if failures>0 else 0)
