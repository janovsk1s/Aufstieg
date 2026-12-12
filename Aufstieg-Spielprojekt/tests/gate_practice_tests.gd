extends SceneTree

const GateBank=preload("res://learning/gate_practice.gd")
const MathDesk=preload("res://learning/math_desk.gd")
var checked=0
var bad=0
var gate=GateBank.new()

func check(ok,note):
	checked+=1
	if not ok:
		bad+=1
		if bad<20:printerr("FEHLER ",note)

# Use the values visible in each problem, and checks at adjacent points for
# inequalities, spread, factors and turning points. Avoid assuming key == x.
func verify(id,v):
	var k=v.key
	match id:
		"gate-total":return k-v.x==v.y*v.z
		"gate-meet":return v.base+v.z*k==v.x+v.price*k
		"gate-less":return v.base+v.z*k<v.x+v.price*k and v.base+v.z*(k-1)>=v.x+v.price*(k-1)
		"gate-count":return v.x+v.z*k==v.total
		"gate-discount":return k*100==v.price*(100-v.rate)
		"gate-before":return k*(100-v.rate)==100*v.reduced
		"gate-twice":return k*10000==v.start*(100-v.rate)*(100-v.rate)
		"gate-thousand":return k*v.total==v.n*1000
		"gate-up","gate-down":return k*v.duration+v.start==v.end and ((k<0)==(id=="gate-down"))
		"gate-instant":return (v.z*pow(v.x+1,2)-v.z*pow(v.x-1,2))/2==k
		"gate-median":
			var ordered=[v["1"],v["2"],v["3"],v["4"],v["5"]]
			ordered.sort()
			return ordered[2]==k
		"gate-mean":return k*4==v["1"]+v["2"]+v["3"]+v["4"]
		"gate-relative":return k*v.total==v.n*100
		"gate-sector":return k*v.total==v.n*360
		"gate-spread":
			for i in range(1,8):
				if v[str(i)]>v[str(i+1)]:return false
			return k*2==v["6"]+v["7"]-v["2"]-v["3"]
		"gate-cross":return -v.x+k==v.y
		"gate-distance":return k==abs(v.measured-v.goal)
		"gate-inverse":return k*v.after==v.hours*v.before
		"gate-square":return sqrt(k)==v.x
		"gate-root":return pow(k,2)==v.factor
		"gate-maximum":return k*2==v.coefficient
		"gate-minimum":return pow(v.x-v.x,2)+v.y==k and v.x in range(11)
		"gate-axis":return pow(k+1-v.x,2)==pow(k-1-v.x,2)
		"gate-product":
			var h=.00001
			var central=((h+v.x)*exp(-v.z*h)-(v.x-h)*exp(v.z*h))/(2*h)
			return abs(central-k)<.00001
		"gate-turn":return 6*(k-.5)-2*v.coefficient<0 and 6*(k+.5)-2*v.coefficient>0
		"gate-add":
			var count=v.y
			for i in v.n-1:count+=v.z
			return k==count
		"gate-double":
			var count=v.y
			for i in v.n-1:count+=count
			return k==count
		"gate-sum":
			var count=0
			for i in 5:count+=v.y+v.z*i
			return k==count
		"gate-decay":return k==v.start*.75*.75
	return false

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	var cases=JSON.parse_string(FileAccess.get_file_as_string("res://learning/gate_practice.json"))
	var library=JSON.parse_string(FileAccess.get_file_as_string("res://sprint/fragen.json"))
	gate.setup(cases)
	gate.rng.seed=1234
	check(cases.size()==30 and gate.targets.size()==35,"method links")
	for r in cases:
		var id=r.id
		for k in r.gates:
			var key={"id":k.get_slice(".",0),"variant":int(k.get_slice(".",1))}
			check(gate.target(key)==id and key.variant<library[key.id].size(),k+" matching gate")
		for x in range(3,10):
			for y in range(4,14):
				for z in range(2,7):
					var v=GateBank.values(id,x,y,z)
					check(verify(id,v),id+" math "+str(v))
					for page in 2:
						for en in [false,true]:
							var rendered=GateBank.render(r.en if en else r.de,v,page,en)
							var words=" ".join(rendered)
							check("{" not in words and "}" not in words and "___" in rendered[3],id+" "+words)
		var history={"answers":[],"attempts":0}
		for i in 70:
			var q=gate.generate(r,history,library)
			check(q.kind=="short" and not history.answers.any(func(prior):return float(prior)==float(q.key)),id+" distinct "+str(history.answers)+" vs "+str(q.key))
			for k in r.gates:
				var prior=library[k.get_slice(".",0)][int(k.get_slice(".",1))]
				check(prior.size()<6 or prior[5]!=q.key,id+" avoid old key")
			check(MathDesk.grade(q,str(q.key).replace(".",","),[]) and not MathDesk.grade(q,str(q.key+1),[]),id+" accepts a complete answer")
			history.answers.append(q.key)
			if history.answers.size()>3:history.answers.pop_front()
			history.attempts+=1
			history=JSON.parse_string(JSON.stringify(history))
	var wrong={"id":"ma2","variant":1,"correct":false,"guess":false,"typed":true,"token":1}
	var right=wrong.merged({"correct":true,"token":2,"variant":0},true)
	var pick=right.merged({"typed":false,"token":3,"variant":1},true)
	var seen={"gate-before":{"through":1}}
	check(gate.suggest([wrong,right,pick],{})=="gate-before","recognition and sibling cannot cancel a reverse-percent check")
	check(gate.suggest([wrong,right,pick],seen)=="","specific practice took over")
	check(gate.suggest([wrong,pick.merged({"typed":true},true)],{})=="","newer independent typed success")
	check(gate.suggest([pick.merged({"guess":true},true)],seen)=="gate-before","guessed after a check")
	check(gate.suggest([wrong.merged({"typed":false,"skipped":true},true)],{})=="gate-before","skip")
	check(gate.tally([wrong,right,pick,pick.merged({"guess":true},true),wrong.merged({"skipped":true},true)])=={"typed":2,"typed_ok":1,"chosen":2,"chosen_ok":1,"skipped":1},"denominators")
	print("TARGETS   ",checked," checks, 10500 sets, ",bad," failures")
	quit(1 if bad>0 else 0)
