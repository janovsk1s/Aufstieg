extends SceneTree

const Book = preload("res://academy/book.gd")
const Transfer = preload("res://academy/transfer.gd")

class Host:
	extends RefCounted
	var s = {"marks":{"old":true},"notes":{"work":"test"}}
	var syllabus = JSON.parse_string(FileAccess.get_file_as_string("res://stoff.json"))
	var english = false
	var stamp = 20890
	func save_game(): pass

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or OS.has_feature("template"):
		quit(1)
		return
	var dir = OS.get_environment("FLUX_BUILD")
	if not dir: dir = ProjectSettings.globalize_path("res://../FLUX-Mobile/build").simplify_path()
	for lang in ["de","en"]:
		var host = Host.new()
		host.english = lang=="en"
		var b = Book.new()
		b.setup(host)
		var filename = dir.path_join("phone-"+lang+".json")
		var incoming = Transfer.parse(b,FileAccess.get_file_as_string(filename))
		if incoming.is_empty() or incoming.added!=6: return fail("invalid fixture "+lang)
		b.progress = Transfer.merge(b.progress,incoming,false)
		var o = b.get_item("19")
		if not o.get("pin") or not o.notes.ends_with("−3"): return fail("lost note "+lang)
		if o.has("open") or o.checks.size()!=3 or o.checks[-1].lang!=lang: return fail("history "+lang)
		if not o.checks[-1].counted or o.checks[1].counted: return fail("assisted score "+lang)
		if b.task("19") or b.next_date("19")!=-1: return fail("duplicate check "+lang)
		if not host.s.marks.old or not host.s.notes.work=="test": return fail("unrelated changes")
		print("PHONE ROUND TRIP ",lang," / 6 lessons / draft solved / 3 windows / no unrelated changes")
	if "--native" in OS.get_cmdline_user_args():
		var host = Host.new()
		var b = Book.new()
		b.setup(host)
		var filename = dir.path_join("android.json")
		var incoming = Transfer.parse(b,FileAccess.get_file_as_string(filename))
		if incoming.is_empty() or incoming.added!=1: return fail("invalid Android fixture")
		b.progress = Transfer.merge(b.progress,incoming,false)
		var o = b.get_item("19")
		if not o.get("pin") or not o.has("solo"): return fail("missing Android bookmark or solo")
		host.stamp = o.solo+6
		if b.task("19"): return fail("early Android review")
		host.stamp += 1
		if b.task("19").slot!=2: return fail("Android review not due")
		print("ANDROID DOCUMENT / bookmark / first solo / review due on day 7")
	quit(0)

func fail(s):
	print("FAIL ",s)
	quit(1)
