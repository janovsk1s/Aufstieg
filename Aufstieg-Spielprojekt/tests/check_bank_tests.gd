extends SceneTree

## Read-only checks. Never open a player save or generate an assessment deck.
const Bank=preload("res://learning/check_bank.gd")
const Retention=preload("res://learning/retention.gd")
const Bold=preload("res://art/fonts/Barlow-Bold.ttf")
const Body=preload("res://art/fonts/Barlow-Medium.ttf")
const DOMAINS=["ma","de","en","bw","lv"]
const LENGTHS={"prompt":310,"ask":95,"why":280}
const TARGETS={
	"ma_rate":"ma-29","ma_base":"ma-4","ma_cross":"ma-25","ma_branch":"ma-39",
	"de_report":"de-63","de_analysis":"de-61","de_task":"de-64","de_edit":"de-55",
	"en_negotiate":"en-78","en_chart":"en-77","en_source":"en-74","en_conditions":"en-68",
	"bw_inventory":"bw-90","bw_campaign":"bw-91","bw_margin":"bw-86","bw_period":"bw-85",
	"lv_relative":"relative","lv_agreement":"agreement","lv_report":"reported","lv_clause":"participle"
}
var checks=0
var failures=0
var practice_text={}
var show_details=false
var number_pattern=RegEx.new()

func expect(ok,what):
	checks+=1
	if not ok:
		failures+=1
		if failures<=35:printerr("FAIL  ",what)

func load_json(name):
	return JSON.parse_string(FileAccess.get_file_as_string("res://"+name+".json"))

func collect_practice(value):
	if value is Dictionary:
		for v in value.values():collect_practice(v)
	elif value is Array:
		for v in value:collect_practice(v)
	elif value is String and value.length()>30:
		practice_text[value.to_lower().strip_edges()]=true

func _initialize():
	if "--testlauf" not in OS.get_cmdline_user_args():
		quit(1)
		return
	show_details="--details" in OS.get_cmdline_user_args()
	number_pattern.compile(r"[-+]?[0-9]+(?:\.[0-9]+)?")
	for file in ["praxis","sprint/fragen","i18n/gates.en","i18n/practice.en","i18n/missions.en",
			"ma","de","en","bw","more_ma","more_de","more_en","more_bw","learning/math","learning/latvian",
			"learning/cases","learning/speaking","learning/writing","learning/gate_practice","learning/mixed"]:
		collect_practice(load_json(file))
	var de=Bank.all(false)
	var en=Bank.all(true)
	test_contract(de,en)
	test_bank(de,"DE")
	test_bank(en,"EN")
	var copy=Bank.all(false,Bank.SOURCE)
	expect(copy==de,"overriding the default source preserves content")
	copy[0].variants[0].options.reverse()
	expect(copy!=de and Bank.all(false)==de,"no shuffling or key changes leak into another run")
	print("CHECK BANK   ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)

func test_contract(de,en):
	var targets=load_json("praxis")
	var lv=load_json("learning/latvian").map(func(rule):return rule.id)
	var second=follow_up_figures()
	var unique={}
	expect(de.size()==20 and en.size()==20,"20 skills in both languages")
	for d in DOMAINS:
		expect(de.filter(func(s):return s.domain==d).size()==4,"four skills in "+d)
	for i in de.size():
		var s=de[i]
		var t=en[i]
		expect(not unique.has(s.id) and s.id.begins_with(s.domain+"_"),"unique skill "+s.id)
		unique[s.id]=true
		expect(TARGETS.get(s.id)==s.target,"stable target "+s.id)
		if s.domain=="lv":expect(s.target in lv,"Latvian rule for "+s.id)
		else:expect(s.target in targets and s.target.begins_with(s.domain+"-"),"practice link "+s.id)
		expect([s.domain,s.target,s.id]==[t.domain,t.target,t.id],"same practice target "+s.id)
		expect(s.practice!=t.practice,"translated advice "+s.id)
		expect(s.variants.size()==6 and t.variants.size()==6,"six independent cases for "+s.id)
		for j in s.variants.size():
			var a=s.variants[j]
			var b=t.variants[j]
			expect(a.id=="%s_%02d"%[s.id,j+1] and not unique.has(a.id),"stable case "+a.id)
			unique[a.id]=true
			expect([a.id,a.kind,a.answers]==[b.id,b.kind,b.answers],"same typed key "+a.id)
			if s.domain in ["ma","bw"]:
				for key in ["prompt","ask","why","options"]:
					expect(a[key]!=b[key],"translated "+a.id+" "+key)
				for key in ["prompt","ask"]:
					check_parallel_numbers(a.id,a[key],b[key])
				for k in 3:
					check_parallel_numbers(a.id,a.options[k],b.options[k])
				var figures=second[s.id][j]
				if figures:
					var actual=numbers(a.options[0],false)
					expect(actual.size()==figures.size(),"second-step figures "+a.id)
					for k in mini(actual.size(),figures.size()):
						expect(absf(actual[k]-figures[k])<.000001,"second-step calculation "+a.id)
			else:expect(a==b,"subject-language task "+a.id)
	expect(unique.size()==140,"all 20 skills and 120 forms distinct")

func numbers(line,english):
	# Compare the printed quantities of parallel DE/EN questions after
	# normalising decimal separators, thousands groups and clock times.
	var text=line.replace("−","-").replace(" ","").replace(":",".")
	text=text.replace(",","" if english else ".")
	return number_pattern.search_all(text).map(func(m):return m.get_string().to_float())

func check_parallel_numbers(id,de,en):
	expect(numbers(de,false)==numbers(en,true),"matching DE/EN figures "+id+" "+de.left(40))

func test_bank(bank,language):
	var prompts={}
	var numeric=0
	var ranges={}
	var keys=expected_keys()
	for s in bank:
		if not ranges.has(s.domain):ranges[s.domain]=[[0,0,0],[0,0,0]]
		expect(not s.title.is_empty() and s.practice.length()>=40,"review advice "+s.id)
		check_fit(s.id,s.practice,Body,21,695,102)
		for j in s.variants.size():
			var item=s.variants[j]
			var label=item.id
			var norm=item.prompt.to_lower().strip_edges()
			expect(not prompts.has(norm) and not practice_text.has(norm),"held out "+label)
			prompts[norm]=true
			for key in LENGTHS:
				var value=item[key]
				expect(value.length()>=10 and value.length()<=LENGTHS[key] and value.strip_edges()==value,key+" "+label)
			expect(item.options.size()==3 and item.answers.size()>0,"response structure "+label)
			check_fit(label,item.prompt,Bold,30,1476,192)
			check_fit(label,item.prompt,Body,24,1480,132)
			check_fit(label,item.ask,Body,20,667,87)
			check_fit(label,item.options[0],Bold,22,665,94)
			check_fit(label,item.why,Body,23,693,173)
			var seen={}
			for option in item.options:
				expect(not option.is_empty() and option.length()<=118 and option.strip_edges()==option,"option length "+label)
				expect(not seen.has(option.to_lower()),"distinct choices "+label)
				seen[option.to_lower()]=true
				check_fit(label,option,Bold,25,1321,93)
			record_lengths(item,ranges[s.domain])
			var expected=keys[s.id][j]
			var is_number=s.domain in ["ma","bw"]
			expect(item.kind==("number" if is_number else "text"),"input type "+label)
			for ans in item.answers:
				expect(ans is String and not ans.is_empty() and ans.length()<=32,"answer fits input "+label)
				expect(Retention.correct(ans,item) and Retention.correct(" "+ans+" ",item),"accepted answer "+label)
				if is_number:
					expect(ans.is_valid_float() and absf(float(ans)-expected)<0.000001,"recalculation "+label)
				else:expect(ans==expected,"spelling and capitalization "+label)
			expect(not Retention.correct("",item),"no blank answers "+label)
			if is_number:
				numeric+=1
				var canonical=str(roundi(expected))
				expect(Retention.correct(canonical.replace("-","−")+",0",item),"signed comma decimal "+label)
				for delta in [-1,1]:
					expect(not Retention.correct(str(roundi(expected)+delta),item),"near miss "+label)
			else:
				expect(not Retention.correct(expected.to_upper(),item),"case sensitive "+label)
				if s.id in ["de_analysis","de_task","en_source","lv_clause"]:
					expect(expected in item.prompt,"extractable answer "+label)
	expect(prompts.size()==120 and numeric==48,"48 numeric and 72 written prompts")
	var totals=[[0,0,0],[0,0,0]]
	for d in ranges:
		if show_details:print(language," ",d,"   longest / shortest (characters, words, pixels)   ",ranges[d])
		for side in 2:
			for i in 3:
				var count=ranges[d][side][i]
				totals[side][i]+=count
				expect(count<=11,"length cue in "+d+"  "+str(ranges[d]))
	print(language,"   120 items. Unique longest / shortest (characters, words, pixels)   ",totals)

func check_fit(id,value,font,px,width,height):
	# The UI can reduce text to 15 px. Keep these tasks legible near design size.
	var flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var size=font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,width,px-2,-1,flags)
	expect(size.y<=height+3 and size.x<=width+3,"layout "+id+" "+str(size)+" "+value.left(42))

func record_lengths(item,counts):
	var dimensions=[[],[],[]]
	for option in item.options:
		dimensions[0].append(option.length())
		dimensions[1].append(option.split(" ",false).size())
		dimensions[2].append(Bold.get_string_size(option,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x)
	for i in 3:
		var lengths=dimensions[i]
		if lengths[0]>max(lengths[1],lengths[2]):counts[0][i]+=1
		if lengths[0]<min(lengths[1],lengths[2]):counts[1][i]+=1
	if "--ranks" in OS.get_cmdline_user_args():print(item.id," ",dimensions[2])

func follow_up_figures():
	# Compute quantities printed in the second-step key independently.
	# Empty entries are qualitative decisions reviewed against the scenario.
	return {
		"ma_rate":[[51-15],[60*.5],[],[],[(62.-38)/2],[2+15./5]],
		"ma_base":[[160-136*1.15],[],[9000*.005],[100.*(40+60)/200,40+60,50+150],
			[snappedf(100.*4/76,.1),80-76,76],[.4*750-225,.4*750]],
		"ma_cross":[[(6+4*15)-(18+3*15)],[96+24-9*(5-3),5-3],[12.*16/(16-12)],
			[2*sqrt(9.-5)],[13./2],[]],
		"ma_branch":[[60*.7,100-30],[100.*2/5],[100*.2*.4,100*(1-.8*.6)],[],[500*.2,100-80],[]],
		"bw_inventory":[[186-7*26],[5*54+32],[18+32+22+15-84],[140-36-11,100-93],
			[360.*600/4800,360.*800/4800],[47+4*30-135-20]],
		"bw_campaign":[[240./12-360./24],[ceili(36./13),21*13-270],[100.*32/2000,2000],
			[100.*(42-30)/300],[],[10+(420-10*15)/18.,(420-10*15)/18.]],
		"bw_margin":[[32*(42-14-9-2)-510],[80.*2100/6000],[24./4*14],[180-150],[5+720./200],[6+360./180]],
		"bw_period":[[1200.*9/12],[960,960.*3/8],[14400*(1.-1.5/6),14400.*1.5/6],[700*.6],
			[280+920-450-60],[480+320]]
	}

func expected_keys():
	# Recompute the numeric answers from the original quantities. Keep spelling,
	# case and word order here as independent fixtures for the language prompts.
	return {
		"ma_rate":[(15.-51)/9,(162.-138)/4,(-10.+1)/3,(pow(6.,2)-pow(2.,2))/4,(62.-62)/3,(15.-22.5)/(2.-.5)],
		"ma_base":[136/.85,100.*(40.-32)/32,45./7500*1000,(.8*50+.4*50)/100*100,(76.-16)/.75*.25,225./750*100],
		"ma_cross":[(18.-6)/(4-3),(96.-24)/(5+3),16./(16-12),3+sqrt(9.-5),floori(13./(4-2))+1,3+sqrt(4.-4)],
		"ma_branch":[60*.3,100.*(1.-3./6*2/5),100*(.2+.4-2*.2*.4),75*.08+25*.16,100*(1-.2*.3),40*.9+60*.2],
		"bw_inventory":[26*6+30,(272.-32)/48,84-18-32-22,140-36-11,4800./600,ceili((135.+20-47)/30)],
		"bw_campaign":[360./24,18*13-270,32./400*100,42-30,80-9-27,420./15],
		"bw_margin":[42-14-9-2,2100./6000*100,18./6,50*(19-14)-100,720./(8-5),(360.+6*120)/120],
		"bw_period":[1200.*3/12,960.*(8-3)/8,14400./6*.5,700*.6,280+920-450,800-320],
		"de_report":["sei","habe","könne","werde","liege","dürfe"],
		"de_analysis":["Wieder","schluckt","wir","wohl","Bezahlt","nur"],
		"de_task":["Vergleichen","Begründen","Analysieren","Erörtern","Bewerten","Appellieren"],
		"de_edit":["Ihnen","deren","ob","dem","Ihre","Als"],
		"en_negotiate":["the room is available","moving","what you mean","were","have misunderstood","to confirm"],
		"en_chart":["rose","by","accounted","remained","than","peaked"],
		"en_source":["residents","caused","might","sponsor","expects","median"],
		"en_conditions":["unless","arrives","Despite","had left","provided","whether"],
		"lv_relative":["kura","kuriem","kurām","kurā","kuru","kuras"],
		"lv_agreement":["salīdzinādama","pētīdami","tulkodams","šķērsodamas","braukdama","rakstīdams"],
		"lv_report":["pieaugot","gatavojoties","pietiekot","mainoties","saņemot","notiekot"],
		"lv_clause":["lapaspusi","teātra","maršrutu","vēstuli","cenu","ziņām"]
	}
