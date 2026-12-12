extends SceneTree

## Exercise the same loaded, shuffled, committed and reopened records as a
## player changing languages mid-campaign. Never read or write a player save.
const Memory=preload("res://sprint/gedaechtnis.gd")
var s={}
var day="2026-12-12"
var stamp=5300
var checks=0
var failed=0
var mem=Memory.new()
var ranks=[0,0,0]
var math_ranks=[0,0,0]
var questions=0

func verify(pass_check,what):
	checks+=1
	if not pass_check:
		failed+=1
		if failed<30:printerr("FEHLER ",what)

func parsed(label):
	return Memory.parse_entry(label,Memory.unit_of(label))

func numeric_order(key,item):
	var values=[]
	for i in [1,2,3]:
		var val=parsed(item[i])
		verify(val!=null,key+" numeric choice "+item[i])
		if val==null:return -1
		verify(not val in values,key+" alternatives must be distinct")
		values.append(val)
	verify(absf(values[0]-item[5])<.00001,key+" numeric key")
	values.sort()
	return values.find(float(item[5]))

func check_item(id,n):
	var key=id+"."+str(n)
	var item=mem.library[id][n]
	var old=mem.archived_232.get(key,{})
	questions+=1
	verify(mem.hints[key].size()==2,key+" two hints")
	if item.size()==6:
		var rank=numeric_order(key,item)
		if rank>=0:
			ranks[rank]+=1
			if id.begins_with("ma"):
				math_ranks[rank]+=1
				var translated=mem.lang.gates[key].slice(0,5)
				translated.append(item[5])
				verify(rank==numeric_order(key+" EN",translated),key+" same rank in English")
	if old.is_empty():return
	verify(key not in mem.PREVIOUS and key not in mem.PRACTICE_231,key+" archive conflict")
	verify(old.item[1]==item[1] and old.item[5]==item[5],key+" unchanged key")
	for legacy in [true,false]:
		var base=old.item if legacy else item
		var notes=old.hints if legacy else mem.hints[key]
		var en=old.get("en",[]) if legacy else mem.lang.gates.get(key,[])
		if id.begins_with("ma"):verify(en.size()==7,key+" has EN record")
		for english in [false,true]:
			mem.lang.english=english
			var words=en if english and not en.is_empty() else base
			var hints=en.slice(5,7) if english and not en.is_empty() else notes
			for order in [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]:
				var q={"id":id,"variant":n,"options":order.map(func(i):return base[i]),"correct":order.find(1),"text":base[0],"number":base[5],"draft":"-0,","revealed":false}
				var unmodified=q.duplicate(true)
				var view=mem.display_question(q)
				verify(mem.from_232(q,key)==legacy and mem.item_for(q)==base,key+" live edition")
				verify(view.text==words[0] and view.options==order.map(func(i):return words[i]),key+" ordered choices")
				verify(view.draft=="-0," and q==unmodified,key+" unchanged draft")
				for slot in [1,2,3]:
					var lap=mem.create_run()
					lap.question=q
					var row=mem.commit(lap,order.find(slot))
					verify(row.correct==(slot==1) and row.edition==(1 if legacy else 2),key+" committed")
					var saved=JSON.parse_string(JSON.stringify(row))
					verify(mem.item_for(saved)==base and mem.display_item(saved)[0]==words[0],key+" saved item")
					verify(mem.display_answer(saved)==words[slot],key+" saved answer")
					if slot>1:
						verify(saved.hint==notes[slot-2] and mem.display_hint(saved)==hints[slot-2],key+" saved hint")
						saved.typed=true
						saved.answer=str(parsed(base[slot])).replace(".",",")
						verify(mem.display_hint(saved)==hints[slot-2],key+" number hint")
					if legacy:
						saved.erase("edition")
						verify(mem.item_for(saved)==old.item,key+" before edition tags")

func _initialize():
	mem.setup(self)
	mem.lang.gates=mem.lang.load_table("gates")
	verify(mem.archived_232.size()==37,"all archived items present")
	for id in mem.library:
		for n in mem.library[id].size():check_item(id,n)
	verify(questions==324,"all sprint questions")
	verify(ranks==[54,55,57] and math_ranks==[42,38,43],"numeric ranks "+str(ranks)+" "+str(math_ranks))
	print("BANK  ",checks," checks, ",questions," items, ",mem.archived_232.size()," archived, ranks ",ranks," / math ",math_ranks,", issues ",failed)
	quit(1 if failed>0 else 0)
