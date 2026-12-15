extends SceneTree

const R=preload("res://learning/retention.gd")
const Grammar=preload("res://learning/grammar_practice.gd")
const Bank=preload("res://learning/check_bank.gd")
var checks=0
var failed=0
var rng=RandomNumberGenerator.new()

func check(value,key):
	checks+=1
	if not value:
		if failed<30:printerr("FAIL  ",key)
		failed+=1

func _init():
	rng.seed=123467
	valid_answers()
	for en in [false,true]:cases(en)
	calendar()
	arithmetic()
	metric()
	grammar()
	print("PERSONAL CHECKS    ",checks," assertions    ",failed," failed")
	quit(1 if failed>0 else 0)

func loaded(d):
	return JSON.parse_string(JSON.stringify(d))

func valid_answers():
	var form={"answers":["-0.5"],"kind":"number"}
	for v in ["−0,5"," -0.5 ","-0,5000","-.5"]:check(R.correct(v,form),v)
	for v in ["NaN","-0,51","-0.5.0","0.5","-0.5 kg","-5e-1","-.","-0.5e0","-0.5%","","-0,5 1"]:check(not R.correct(v,form),v)
	form.answers=["0"]
	for v in [".","-","+",",","0001","2+0","-0.1","0,","-0."]:check(not R.correct(v,form),v)
	form={"kind":"text","answers":["Gäste  šī","Luft"]}
	check(R.correct(" Ga"+char(776)+"ste  s"+char(780)+"i"+char(772),form),"combining marks")
	check(not R.correct("Gaste šī",form),"required diacritics")
	check(not R.correct("luft",form),"capitalisation")
	check(R.correct("Luft",form),"alternate key")

func cases(en):
	var bank=Bank.all(en)+Bank.all(en,"res://learning/judgement.json")
	check(bank.size()==24,"24 skills")
	var all_forms={}
	for skill in bank:
		check(skill.variants.size()==6,skill.id)
		for f in skill.variants:
			check(not all_forms.has(f.id) and not f.prompt.is_empty(),f.id+" globally unique")
			all_forms[f.id]=f
			for a in f.answers:
				check(a.length()<=32 and R.correct(a,f),f.id+" "+a)
			check(f.options.size()==3 and f.options[0]!=f.options[1] and f.options[0]!=f.options[2],f.id+" distinct")
	var keys=[[8,68,135,35,12,16],[3,2,15,12,4,20],[55,5,6,28,3,4],[18,10,24,4,9,15]]
	for j in 4:
		for i in 6:
			var item=bank[20+j].variants[i]
			check(R.correct(str(keys[j][i]),item),item.id+" key")
	for d in R.FIELDS:
		var s={}
		var seen={}
		for i in 5:
			var day=23000+[0,1,7,30,90][i]
			var p=R.begin(s,d,day,en,bank,rng)
			check(p.phase==R.PHASES[i] and p.deck.size()==4,d+" checkpoint")
			var ref=loaded(s)
			var again=R.begin(ref,d,day,not en,bank,rng)
			check(again.en==en and again.deck[0].id==p.deck[0].id,d+" stable language and form")
			for slot in p.deck:
				var order=slot.order.duplicate()
				order.sort()
				check(order==[0,1,2],"options")
				check(not seen.has(slot.id) and all_forms.has(slot.id),slot.id+" unseen")
				seen[slot.id]=true
				p.rows.append({"id":slot.id,"skill":slot.skill,"first":true,"reason":0,"hit":true,"skip":false,"ms":200})
			var result=R.finish(s,d,day)
			check(result.n==4 and result.hit==4 and result.first==4 and result.why==4,"joint scoring")
			check(R.finish(s,d,day).is_empty(),"no double commit")
			s=loaded(s)
			if i>0:
				var comp=R.comparison(s.checks[d].sessions.front(),result)
				check(comp.known==4 and comp.both==4 and not comp.new_hits and not comp.unknown,"matched by skill")
		check(seen.size()==20 and R.begin(s,d,24000,en,bank,rng).is_empty(),"exhausted series")
	var a={"rows":[{"skill":"a","hit":true,"id":"a"},{"skill":"b","hit":false,"id":"b"}]}
	var b={"rows":[{"skill":"b","hit":true,"id":"b2"},{"skill":"a","hit":false,"id":"a2"}]}
	var cmp=R.comparison(a,b)
	check(cmp.both==0 and cmp.known==1 and cmp.new_hits==1 and cmp.unknown==1,"same score, different skills")
	check(R.comparison(a,a).comparable==0,"identical items never count")

func calendar():
	var state={"checks":{"ma":{"sessions":[{"phase":"base","day":500},{"phase":"apply","day":501}]}}}
	for i in range(-1,121):
		var raw=R.status(state,"ma",500+i)
		check(raw.due==(i>=7),"due "+str(i))
		var code="" if i<7 else ("d7" if i<30 else ("d30" if i<90 else "d90"))
		check(raw.phase==code,"latest due only")
		check(raw.missed.size()==(0 if i<30 else (1 if i<90 else 2)),"missed")
		check(R.queue(state,500+i).size()==int(i>=7),"queue size")
	state.checks.ma.sessions.append({"phase":"d30","day":537})
	check(not R.status(state,"ma",537).due and R.status(state,"ma",537).next==590,"no catch-up stacking")
	check(R.status(state,"ma",590).due,"anchor fixed to baseline")
	state.checks.ma.sessions.append({"phase":"d90","day":597})
	check(R.status(state,"ma",901).closed and not R.status(state,"ma",901).due,"no stale alerts")
	check(not R.status(state,"ma",514).due,"clock rollback")
	check(R.status({},"ma",323).phase=="base" and R.queue({},323).is_empty(),"old saves")
	var started={"checks":{"ma":{"sessions":[],"pending":{"phase":"base"}}}}
	check(R.queue(started,1).front().pending,"resume is not completion")
	var late={"checks":{"de":{"sessions":[{"day":5,"phase":"base"}],"pending":{"phase":"d7"}}}}
	check(R.status(late,"de",100).phase=="d7","do not silently relabel unfinished task")
	late.checks.de.erase("pending")
	late.checks.de.sessions.append({"day":100,"phase":"d7"})
	check(R.status(late,"de",100).phase=="" and R.status(late,"de",101).phase=="d90","no two delayed checks after a stale resume")

func arithmetic():
	check(R.median([])==-1 and R.median([10])==10 and R.median([4,1,7,12])==6,"median")
	for n in 180:
		var state={}
		var seen={}
		for day in [0,7,30,90]:
			var p=R.begin(state,"arithmetic",20200+day,true,[],rng)
			check(p and p.deck.size()==16,"four matched blocks")
			if not p:continue
			var counts=[0,0,0,0]
			for item in p.deck:
				var i=R.OPS.find(item.skill)
				counts[i]+=1
				check(not seen.has(item.id),"no commuted duplicate")
				seen[item.id]=true
				var a=item.a
				var b=item.b
				var y=item.value
				check([y-b==a,y+b==a,y==a*b,y*b==a][i] and y>0,"arithmetic key")
				var k=p.rows.size()
				p.rows.append({"first":k!=0,"hit":k!=0,"skip":k==0,"reason":-1,"id":item.id,"ms":-1 if k==1 else 120+k})
			check(counts==[4,4,4,4],"matched operations")
			var record=R.finish(state,"arithmetic",20200+day)
			check(record.hit==15 and record.timed==14 and record.ms==129 and record.skips==1,"timed hits only")
		check(seen.size()==64,"distinct equations across days")

func metric():
	var d={}
	var m={"n":12,"late_n":4,"late":4,"hit":10,"stage":3}
	check(R.record_metric(d,"memory",234,"base",false,m).is_empty(),"memory wrong level")
	m.stage=1
	check(R.record_metric(d,"memory",234,"base",false,m).late==4,"memory accepted")
	check(R.record_metric(d,"memory",234,"base",false,m).is_empty(),"no overwrite")
	check(R.record_metric(d,"memory",240,"d7",false,m).is_empty(),"early")
	check(R.record_metric(d,"memory",241,"d7",false,m).n==12,"delayed")
	var r={"n":47,"device":"keyboard","protocol":1,"hit":40,"ms":312,"q1":224,"q3":356,"wrong":2,"early":1,"fast":0,"omitted":5,"invalid":1}
	check(R.record_metric(d,"reaction",234,"base",false,r).is_empty(),"reaction incomplete")
	r.n=48
	check(R.record_metric(d,"reaction",234,"base",false,r).ms==312,"reaction accepted")
	check(R.status(d,"reaction",235).phase=="","no early comparison")

func grammar():
	var all=Grammar.bank()
	check(all.size()==16,"16 structures")
	var seen={}
	var forms={}
	var test=Grammar.profile({})
	var key=all.front().id
	grammar_resume(all,key)
	Grammar.note_help(test,key,1)
	Grammar.begin(all,test,1,rng,key)
	check(not Grammar.record(test,1,true,false).hit,"reading a rule counts as help")
	Grammar.advance(test)
	Grammar.begin(all,test,8,rng,key)
	Grammar.record(test,31,true,false)
	Grammar.advance(test)
	check(Grammar.checkpoint(test.items[key],31)==0 and Grammar.checkpoint(test.items[key],32)==30,"no stacked overdue grammar")
	for topic in all:
		check(topic.cases.size()==7,"seven versions")
		var state={}
		var p=Grammar.profile(state)
		for i in 7:
			var now=21000+[0,0,1,3,7,30,90][i]
			var sess=Grammar.begin(all,p,now,rng,topic.id)
			check(sess.queue.size()==1,"focused drill")
			var card=sess.queue.front()
			var which=int(card.which)
			check((which<4 and card.offset==0) if i<4 else (which==i and card.offset==now-21000),"held back")
			var f=topic.cases[which]
			check(not seen.has(f.source),"unique source")
			seen[f.source]=true
			check(not Grammar.matches(f.source,f.answers),topic.id+" unchanged source")
			for a in f.answers:check(Grammar.matches(a,f.answers) and Grammar.contrast(a,f.answers).snippet=="","grammar key")
			check(Grammar.contrast("Mein Versuch ohne Lösung",f.answers).snippet!="","show location")
			if i==1:sess.hint=true
			var res=Grammar.record(p,now,true,false)
			check(res.hit==(i!=1),"assisted only practice")
			check(Grammar.record(p,now,false,true).is_empty(),"no overwriting")
			check(Grammar.advance(p),"single task finish")
			p=Grammar.profile(loaded(state))
			state.grammar=p
		var facts=Grammar.count(state,21091)
		check(facts.n==3 and facts.hit==3 and facts.base==1 and facts.checks==0,"independent totals")
		check(Grammar.next_cards(all,p,21400,rng,topic.id).front().which<4,"no replay as fresh")
	for text in JSON.parse_string(FileAccess.get_file_as_string("res://learning/de_writing.json")):
		for skill in text.skills:
			check(not forms.has(skill) and all.any(func(item):return item.id==skill),"writing skill "+skill)
			forms[skill]=text.id
	check(forms.size()==16 and seen.size()==112,"coverage")
	for i in 200:
		var problems=Grammar.next_cards(all,Grammar.profile({}),20300,rng)
		check(problems.size()==4 and problems.all(func(x):return x.which<4 and not x.offset),"fresh sequence")

func grammar_resume(all,id):
	var spacing=Grammar.profile({})
	for day in [20000,20001,20001]:
		Grammar.begin(all,spacing,day,rng,id)
		Grammar.record(spacing,day,true,false)
		Grammar.note_feedback(spacing,day)
		Grammar.advance(spacing)
	check(spacing.items[id].due==20004,"same-day correct repeat preserves spacing")
	for mode in ["attempt","hint","feedback"]:
		var p=Grammar.profile({})
		Grammar.begin(all,p,20000,rng,id)
		Grammar.record(p,20000,true,false)
		Grammar.advance(p)
		Grammar.begin(all,p,20006,rng,id)
		if mode=="feedback":Grammar.record(p,20006,true,false)
		p=Grammar.profile({"grammar":loaded(p)})
		check(Grammar.checkpoint(p.items[id],20007)==7,"day 7 due before resuming "+mode)
		if mode=="feedback":
			check(Grammar.note_feedback(p,20007),"resumed answer shows rule again")
			check(not Grammar.note_feedback(p,20007),"revisiting feedback needs no extra save")
		else:
			if mode=="hint":Grammar.note_help(p,id,20007)
			var warm=Grammar.record(p,20007,true,false)
			check(not warm.offset and warm.assisted==(mode=="hint"),"resumed ordinary exercise "+mode)
		Grammar.advance(p)
		var state={"grammar":loaded(p)}
		p=Grammar.profile(state)
		check(Grammar.count(state,20007).checks==0,"no sealed check after "+mode)
		check(Grammar.next_cards(all,p,20007,rng,id).front().which<4,"held-back form stays hidden "+mode)
		check(Grammar.count(state,20008).checks==1,"day 7 still available tomorrow "+mode)
		var fresh=Grammar.begin(all,p,20008,rng,id).queue.front()
		check(fresh.offset==7 and fresh.which==4,"original held-back form "+mode)
		check(Grammar.record(p,20008,true,false).hit,"independent delayed attempt "+mode)
		check(Grammar.count(state,20008).n==1,"one delayed result "+mode)
