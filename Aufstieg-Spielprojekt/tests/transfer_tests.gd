extends SceneTree

class TimerSpy:
	extends RefCounted
	var outcome=""
	func finish(kind):
		outcome=kind

class Session:
	extends "res://play.gd"
	func fault():pass
	func log_event(_kind,_result,_assist=false,_answer="",_pattern=""):pass
	func save_game():pass
	func setmsg(_s):pass
	func play(_what="touch",_volume=0.,_pitch=1.):pass
	func progress_step(next):run.phase=next

var errors=0
var checks=0

func expect(ok,msg):
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:print("FEHLER   ",msg)

func response(raw):
	return {"trial":0,"phase":"transfer","num":raw,"answer":"Mein eigener Rechenweg."}

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	var cases=JSON.parse_string(FileAccess.get_file_as_string("res://ma.json"))
	var app=Session.new()
	app.timing=TimerSpy.new()
	app.auto=true
	app.active="ma"
	# These computations are independent of the stored numeric answers.
	var slope=((-1.5)*(-3)+(-.5)*(-2)+.5*2+1.5*3)/5.
	var expected=[
		(57.-30.)/(5.-2.),2.4e6/1000.,180./1.2,3*26-60,sqrt(5./.2),
		(3.+sqrt(9.+16.))/2.,6.*tan(PI/4.),1000.*pow(.9,3),
		snappedf(log(2.)/log(1.25),.01),15.+4.*sin(5.*PI/6.),3+2*2,12./2.,
		10+12*2+3*4,(6*5+3*10+20)/10.,100.*3./5.*2./4.,100.*4.*pow(.6,3)*.4,
		35+5*2,60-32-24+9,sqrt(12*12+5*5),sqrt(2.*100./3.*(1.-cos(2.*PI/3.))),
		14*24-12*22,5*pow(2,5),exp(log(2.)+log(15.)),((10-2-2*2)/4.)*9.+2.*3.+2.,
		7.+slope*(3.5-2.5),.3*2+.3*7,roundi(-sqrt(8.)),roundi(234*375/100.)/100.,
		absf(2.25-(-5.25)),pow(64.,2./3.),34.-3.*(112.-34.*3.)/(2.*2.+6.-3.*3.),
		snappedf(log(50./150.)/log(.8),.01),sqrt(9.*4.),3+3+1
	]
	expect(cases.size()==expected.size(),"Vollständiger Antwortsatz")
	for i in expected.size():
		var ideal=expected[i]
		var code="ma"+str(i)
		app.task=cases[i]
		expect(absf(ideal-app.task.value)<.000001,code+" Lösung")
		for sep in [".",","]:
			var exact=("%.2f"%ideal).replace(".",sep).replace("-","−")
			app.timing.outcome=""
			app.run=response(exact)
			app.submit_transfer()
			expect(app.run.math_ok and app.run.phase=="judge" and app.timing.outcome=="hit",code+" Zahl "+exact)
			for offset in [-.01,-.001,.001,.01]:
				var wrong=("%.3f"%(ideal+offset)).replace(".",sep)
				app.timing.outcome=""
				app.run=response(wrong)
				app.submit_transfer()
				expect(not app.run.math_ok and app.run.phase=="transfer" and app.run.trial==1 and app.timing.outcome=="",code+" darf "+wrong+" nicht werten")
				app.run.num=exact
				app.submit_transfer()
				expect(app.run.math_ok and app.run.phase=="judge" and app.timing.outcome=="miss",code+" erster Versuch bleibt falsch")
	for raw in ["","-","12 €","1,5,0","INF","nan"]:
		app.run=response(raw)
		app.submit_transfer()
		expect(app.run.phase=="transfer" and not app.run.has("math_ok") and app.run.trial==0,"Ungültige Eingabe "+raw)
	app.free()
	print("TRANSFER   ",expected.size()," Fälle, ",checks," Prüfungen, ",errors," Fehler")
	quit(0 if errors==0 else 1)
