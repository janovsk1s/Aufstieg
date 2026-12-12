extends SceneTree

const Check=preload("res://learning/mixed.gd")
var c=Check.new()
var checks=0
var failures=0

func verify(ok,reason):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:print("FEHLER   ",reason)

func validate(r):
	var p=r.args
	var k=r.key
	match int(r.skill):
		1:verify(k+p[1]==p[0]+p[2],"balance")
		2:verify(k*p[1]==p[0],"groups")
		3:verify(k-k*p[0]/100==p[1] and k>p[1],"reverse percent")
		4:verify(k*5==p[0]*3,"remaining fraction")
		5:verify(k*p[1]+p[0]==p[2],"fixed charge")
		6:verify(k==p[0]*p[1]+p[0]*p[2],"per item")
		7:verify(k<0 and p[0]+p[1]*k==p[2],"negative rate")
		_:verify(false,"bad topic")

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args():
		quit(1)
		return
	c.patterns=JSON.parse_string(FileAccess.get_file_as_string("res://learning/mixed.json"))
	var total=0
	for skill in range(1,8):
		for x in range(3,10):
			for y in range(11,20):
				for z in range(2,8):
					var row=c.build(skill,x,y,z)
					total+=1
					validate(row)
					for form in 2:
						var te=c.question(row,form,"en")
						var td=c.question(row,form,"de")
						verify(te.text!=td.text and te.explanation!=td.explanation and not te.text.contains("%d") and not td.text.contains("%d"),"languages")
						verify(te.explanation.contains(str(row.key)) and td.explanation.contains(str(row.key)),"answer in explanation")
						for arg in row.args:verify(str(arg) in te.text and str(arg) in td.text,"all task operands")
	c.rng.seed=298756
	var logs=[]
	for n in 1200:
		var rows=c.generate(logs)
		var skills=[]
		for row in rows:
			validate(row)
			verify(row.skill not in skills,"one item per skill")
			skills.append(row.skill)
			for old in logs:
				for prev in old.rows:
					if prev.skill==row.skill:verify(prev.key!=row.key,"avoid recent answers")
		verify(skills.size()==7,"full block")
		logs.append(JSON.parse_string(JSON.stringify({"rows":rows})))
		if logs.size()>3:logs.pop_front()
	print("MIXED   ",total," combinations   1200 sets   ",checks," checks   ",failures," failures")
	quit(1 if failures>0 else 0)
