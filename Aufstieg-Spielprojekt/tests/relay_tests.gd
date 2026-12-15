extends SceneTree

const Relay=preload("res://arcade/relay.gd")
var checks:=0
var errors:=0

func check(ok,msg):
	checks+=1
	if not ok:
		if errors<8:print("FEHLER   ",msg)
		errors+=1

func _initialize():
	var data={}
	var game=Relay.new()
	game.setup(data)
	game.rng.seed=5027
	var questions=0
	var signs=[0,0,0,0]
	var negative=0
	for level in 3:
		for trial in 24:
			game.start(level)
			var r=game.run
			var last=0
			var refill={}
			var cap=INF
			for i in 300:
				var q=r.q
				var answer=int(q.a)
				check(i==0 or answer==last,"Voriger Wert ist der Einsatz")
				check(q.steps.size()==(2 if i%4==3 else 1),"Vierter Schritt ist doppelt")
				check(game.capacity()<=cap and game.capacity()>=4.5 and r.time<=game.capacity(),"Zeitreserve")
				cap=game.capacity()
				var op=game.operation()
				check(game.refill()<=refill.get(op,INF) and game.refill()>=1.05,"Gleiche Rechenart, fehlerfreie Kette")
				refill[op]=game.refill()
				for step in q.steps:
					var v=int(step.b)
					signs[step.op]+=1
					check(v>1,"Kein neutrales Element")
					match int(step.op):
						0:answer+=v
						1:answer-=v
						2:answer*=v
						3:
							check(answer%v==0,"Teilbarkeit")
							answer=int(answer/v)
					check(answer==step.value,"Zwischenwert")
				negative+=int(answer<0)
				check(answer==q.value and absi(answer)<=780 and absi(answer)>=3,"Ergebnis")
				check(answer!=q.a,"Keine Nullrunde")
				if i%101==57:
					var draft=JSON.stringify(data)
					data=JSON.parse_string(draft)
					game=Relay.new()
					game.setup(data)
					game.rng.seed=5027+questions
					r=game.run
					check(r.hits==i and r.q.value==answer and r.phase=="solve","Fortsetzen")
				last=answer
				game.tick(.53)
				var result=""
				for ch in str(answer):result=game.type_key(ch)
				check(result=="hit" and r.hits==i+1 and r.draft=="" and r.age==0.,"Sofort weiter")
				check(r.tail.size()<=12 and r.times.size()<=101 and r.recent.size()<=14,"Begrenzte Historie")
				questions+=1
			for j in 3:
				game.tick(.35)
				var old=Relay.expression(r.q)
				var missed=r.q.a
				if j==1:
					game.type_key("0")
					check(game.submit(),"Falsche Antwort zählt")
				else:check(game.tick(r.time+.2),"Zeit vorbei")
				var snapshot=JSON.stringify(r)
				game.tick(.5)
				check(r.lives==2-j and r.phase=="feedback" and snapshot==JSON.stringify(r),"Korrektur friert Zeit ein")
				game.continue_after_miss()
				if j<2:check(r.q.a==missed and Relay.expression(r.q)!=old,"Neues Beispiel")
			check(game.run.is_empty() and game.profile.last.timeouts==2 and game.profile.last.mistakes.size()==3,"Ende und Archiv")
			check(game.best(level).hits==300 and game.profile.last.attempts==303,"Treffer und Versuche")
	for n in signs:check(n>800,"Alle vier Grundrechnungsarten")
	check(negative>200,"Negative Lösungen")
	print("RELAY  ",questions," Aufgaben / ",signs," / ",negative," negative Ergebnisse / ",checks," Prüfungen / ",errors," Fehler")
	quit(1 if errors>0 else 0)
