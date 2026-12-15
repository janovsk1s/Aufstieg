extends SceneTree

const Journal=preload("res://learning/answer_journal.gd")

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or OS.has_feature("template"):
		quit(1)
		return
	var groups=JSON.parse_string(FileAccess.get_file_as_string("res://learning/canonical.json"))
	var journal=Journal.new()
	var path=ProjectSettings.globalize_path("res://../../work/")+"probe-canonical-"+str(OS.get_process_id())+"-"
	journal.setup(path)
	var n=0
	var ok=groups.size()==100
	for primary in groups:
		for id in groups[primary]:
			n+=1
			ok=ok and Journal.canonical(id)==primary
			ok=ok and journal.watch(id,"de") and journal.append(id,true,1.,false)
	ok=ok and n==203 and Journal.canonical("other/1")=="other/1"
	var rows=FileAccess.get_file_as_string(journal.folder.path_join("answers-"+journal.session+"-0.jsonl")).split("\n",false)
	ok=ok and rows.size()==n*2
	var serial=0
	for line in rows:
		var r=JSON.parse_string(line)
		serial+=1
		ok=ok and r.id in groups[r.canonical] and r.event==journal.session+"-"+str(serial)
		if serial%2==0:ok=ok and int(r.display)==serial-1
	print("Canonical presentations ",n,", raw journal rows ",rows.size(),", retained joins ",ok)
	quit(0 if ok else 1)
