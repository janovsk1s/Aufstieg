extends SceneTree

const Learn=preload("res://sprint/gedaechtnis.gd")
const Face=preload("res://art/fonts/Barlow-Bold.ttf")
var failures=0
var checks=0

func expect(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15:print("FEHLER   ",msg)

func get_json(path):
	return JSON.parse_string(FileAccess.get_file_as_string("res://"+path+".json"))

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	test_probes()
	for lang in ["de","en"]:test_language(lang)
	print("PRAXIS   ",checks," Prüfungen, ",failures," Fehler")
	quit(1 if failures>0 else 0)

# Sum the individual probabilities via the binomial recurrence rather
# than using the two cumulative probabilities from the model answer.
func binomial_percent(n:int,p:float,lower:int,upper:int):
	var mass=pow(1.-p,n)
	var sum=0.
	for i in range(upper+1):
		if i>=lower:sum+=mass
		mass*=float(n-i)/(i+1)*p/(1.-p)
	return snappedf(100.*sum,.1)

# Numerically integrate the standard normal density out from its centre.
func interval_sigma():
	var z=0.
	var cdf=.5
	while cdf<.95 and z<4.:
		cdf+=exp(-.5*pow(z+.000005,2.))*.00001/sqrt(TAU)
		z+=.00001
	return snappedf((28.-12.)/(2.*z),.01)

func test_probes():
	var course=get_json("stoff")
	var exercises=get_json("praxis")
	var questions=get_json("sprint/fragen")
	var notes=get_json("sprint/irrwege")
	# Calculate the numerical keys independently of the displayed answers.
	var starter={
		0:floori(-sqrt(12.)),1:roundi(log(.00072/7.2)/log(10.)),2:1e4/250,3:1.275*8,4:15./3000*1000,
		5:abs(-10-(-7)),6:sqrt(9.),8:log(1e5/1e2)/log(10.),9:(22.-7.)/2.5,
		10:3*3*8./3,11:pow(2.,2),12:int(6==10),13:(9.+11-12)/2,14:sqrt(24.+1)-1,
		15:log(.512)/log(.8),16:2,17:snappedf(rad_to_deg(atan(.1)),.1),18:3+2*ceil(1./60),19:(37.-49)/(6-2),
		20:3.*8/4,21:-(-4.)/2,22:20+80*pow(.5,2),24:(3.+sqrt(9.+16))/2,25:1+sqrt(1.+3),
		26:8*20-60-2*20-.0005*pow(20.,3.),27:sin(3*PI/2),28:2+2,29:-3./3,
		30:exp(0.)*(1-2*3),31:12./6,32:12-5,33:pow(2.,3)+4+5,34:1*(0+2),35:3*4-2*5,
		36:360.*45/180,37:(12.+14)/2-(4.+6)/2,38:60./6,39:2*3./5*2/4*100,
		40:100.*5*pow(.5,4),41:(100.-90)/2,42:42-12,43:3./sqrt(9+16),44:6.*8*sin(PI/6)/2,
		45:4.-pow(1.,4)/4,46:80.*.75*.75,47:10.*log(100.)/log(10.),48:6./2,
		50:.5*pow(-5.,2)+.5*pow(5.,2),65:520-495,67:500./200,68:(108.+12)/2,69:100.*24/600,
		71:12.+80./40,75:8*150,77:100*(40./100-60./200),79:8*25+60,85:800./2,86:6000.*120/300,
		87:2400+570,90:18*5+25,91:900./30,92:100.*(30000-12000)/30000
	}
	var follow={
		1:-.00072*1000,2:2*250.*.000001*1000,3:roundi((1.28-1.275)*8*100),4:18/.006,
		7:80*pow(16.,-.75),8:log(1e5*1e5*1e2)/log(10.),10:(4.*27/3)/(9.*8/3),11:36./pow(1.2,2),
		13:(9.+9-12)/2,15:ceili(log(.50)/log(.8)),16:2*2,17:1.2/.05,19:49+2*3,
		21:2+sqrt(9./4),22:25+.5*(100-25),23:roundi(100*pow(1.2,4)),24:3,25:0,
		26:1000.*(pow(1.03,2)-1),28:2+2,29:-2*2,30:pow(3,3)+6*pow(3,2),31:3*4-12*2+10,
		32:5+16+4,33:16-4+6,34:.5*(0+1+2+3),35:3*4+2*5,37:60-2,38:snappedf(100.*14/60,.1),
		39:100.*2*2/5*3/5,40:binomial_percent(40,.8,30,35),41:interval_sigma(),42:80-42-30+12,43:-4./5,
		44:180-30,45:5./pow(2.,4),47:snappedf(exp(2.),.01),48:4-2-3,49:3*pow(2.,4),
		79:(8+2)*25+60-300,81:1+2+(45.+30)/60,85:4000-4000./5,86:(2400+1600)*100./8000,
		87:2400-480,90:18*7+25,91:30*22-900
	}
	var used={}
	expect(course.size()==93 and exercises.size()==93,"Anzahl der Stofffelder")
	for i in course.size():
		var topic=course[i]
		var code=topic.f+"-"+str(i)
		var p=exercises[code]
		var id=p.id+"."+str(int(p.variant))
		var q=questions[p.id][int(p.variant)]
		expect(id not in used and int(p.variant)>=3,"Eigene Varianten "+code)
		used[id]=true
		expect(p.id.begins_with(topic.f) and float(p.id.substr(2)) in topic.cases,"Feldbezug "+code)
		expect(notes[id].size()==2 and notes[id][0]!=notes[id][1],"Hinweise "+code)
		expect(p.change.length()>35 and p.reason.length()>60 and p.reason!=q[4],"Neue Bedingung "+code)
		expect((q.size()==6)==starter.has(i) and p.has("number")==follow.has(i),"Typ "+code)
		for a in [0,1]:
			var table=starter if a==0 else follow
			if i not in table:continue
			var key=q[5] if a==0 else p.number
			expect(absf(key-table[i])<.000001,"Rechnung "+code+"/"+str(a))
			for sep in [",","."]:
				var correct=("%.4f"%table[i]).replace(".",sep).replace("-","−")
				expect(Learn.matches_number(correct,key),"Schreibweise "+code+" "+correct)
				for delta in [.0001,-.0001,.01,-.01]:
					var wrong=("%.4f"%(table[i]+delta)).replace(".",sep)
					expect(not Learn.matches_number(wrong,key),"Zahl zu großzügig "+code+" "+wrong)
	print("RECHNUNGEN   ",starter.size()," Aufgaben + ",follow.size()," Folgerechnungen")

func test_language(lang):
	var content=get_json(lang)
	var later=get_json("more_"+lang)
	var bias=[0,0,0]
	var short=[0,0,0]
	var recall=[0,0,0]
	for i in content.size():
		var c=content[i]
		var r=later[i]
		for row in [[c.choices,c.right],[c.opts,c.correct],[c.answers,c.key],[r.answers,r.key]]:
			var options=row[0]
			var key=int(row[1])
			expect(options.size()==3 and key in range(3),"Antwortschema "+lang)
			expect(options[0]!=options[1] and options[0]!=options[2] and options[1]!=options[2],"Doppelte Wahl "+lang)
			for index in 3:
				var sizes=[]
				for opt in options:
					sizes.append([opt.length(),opt.split(" ",false).size(),Face.get_string_size(opt,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x][index])
				var a=sizes[key]
				if a>sizes[(key+1)%3] and a>sizes[(key+2)%3]:
					bias[index]+=1
					if index==2 and "--details" in OS.get_cmdline_user_args():print(lang,i," ",sizes," ",options[key])
					if options==c.answers or options==r.answers:recall[index]+=1
				if a<sizes[(key+1)%3] and a<sizes[(key+2)%3]:short[index]+=1
	print(lang,"   48 Aufgaben. Einzig längste / kürzeste in Zeichen, Wörtern, Pixeln ",bias," / ",short,". Davon längste im Abruf ",recall)
	for i in 3:
		expect(bias[i]<=20 and short[i]<=20 and recall[i]<=11,"Längenhinweis "+lang+" "+str(i))
