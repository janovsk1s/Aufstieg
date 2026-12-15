extends SceneTree

const I=preload("res://release_install.gd")
const U=preload("res://updates.gd")
var failures=0
var checks=0
var folder=""

func verify(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func _initialize():
	var args=OS.get_cmdline_user_args()
	if "--testlauf" not in args or OS.has_feature("template"):
		quit(1)
		return
	folder=ProjectSettings.globalize_path("res://../../work/learning26/update-units").simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	var selected=folder.path_join(I.ACTIVE)
	if FileAccess.file_exists(selected):I.reset(folder)
	for url in ["https://release-assets.githubusercontent.com/download?name=test","https://objects.githubusercontent.com/item","https://github-releases.githubusercontent.com/d"]:
		verify(U.redirect_url(["LOCATION: "+url])==url,"allowed signed CDN")
	for url in ["http://objects.githubusercontent.com/a","https://objects.githubusercontent.com.example.org/download","https://other.invalid/download","https://objects.githubusercontent.com@other.invalid/path","https://objects.githubusercontent.com/path#anchor","https://objects.githubusercontent.com/x\r\n","https://objects.githubusercontent.com/x\ny","https://objects.githubusercontent.com:443/x","https://objects.githubusercontent.com\\.example.org/x"]:
		verify(U.redirect_url(["Location: "+url]).is_empty() or url.ends_with("\r\n"),"HTTPS allowlist")
	verify(U.redirect_url(["Location: https://objects.githubusercontent.com/x","Location: https://objects.githubusercontent.com/y"]).is_empty(),"ambiguous redirect")
	verify(U.token_valid("") and U.token_valid("github_pat_"+"test".repeat(12)) and not U.token_valid("abcde") and not U.token_valid("github_pat_"+"x".repeat(24)+"\n"),"token shape")
	verify(I.executable(folder,{"source":I.SOURCE,"tag":"../new.exe","hash":"c".repeat(64)})=="","tag never a path")
	verify(I.executable(folder,{"source":"x/y","tag":"v4.0.0","hash":"c".repeat(64)})=="","pinned source")
	verify(not I.launch("not-a-game.exe"),"testing cannot start a process")
	var base=ProjectSettings.globalize_path("res://../../work/surface25/update-fixtures").simplify_path()
	if "--bundle" in args:
		for file in ["extra.zip","folder.zip","large.zip","empty.zip"]:
			verify(I.archive_entry(base.path_join(file))=={},file)
		if "--current" in args:
			var version=ProjectSettings.get_setting("application/config/version")
			var release=ProjectSettings.globalize_path("res://../").simplify_path()
			var exe=release.path_join("FLUX-"+version+".exe")
			staged(release.path_join("FLUX-Freunde-"+version+".zip"),"zip",exe)
			staged(exe,"exe",exe)
		else:
			staged(base.path_join("game.zip"),"zip")
			staged(base.path_join("game.exe"),"exe")
	print("UPDATE INSTALL ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func staged(original,ext,expected=""):
	var f=FileAccess.open(original,FileAccess.READ)
	if not f:
		verify(false,"fixture missing")
		return
	var actual=f.get_length()
	f.close()
	var meta={"tag":"v11.2.3","source":I.SOURCE,"bytes":actual,"file":"FLUX."+ext,"hash":FileAccess.get_sha256(original)}
	var local=I.path_for_download(folder,meta)
	verify(DirAccess.copy_absolute(original,local)==OK,"fixture copied")
	if ext=="zip":verify(I.archive_entry(local).get("size",0)>1000000,"expected zip")
	verify(not I.prepare(folder,local,meta,"example/fork","2.5.0"),"other repo blocked")
	verify(not I.prepare(folder,local,meta,I.SOURCE,"11.2.3"),"equal version blocked")
	var record=I.prepare(folder,local,meta,I.SOURCE,"2.5.0")
	verify(not record.is_empty(),"staged "+ext)
	if record.is_empty():return
	verify(I.choose(folder,record),"install pointer")
	verify(I.choose(folder,record),"replace pointer atomically")
	var game=I.executable(folder,record)
	for invalid in ["1234",null,true,10.5,{},[],0,I.CAP+1]:
		var broken=record.duplicate()
		broken.bytes=invalid
		verify(not I.verify_file(game,broken),"malformed size refused")
	verify(I.target(folder,"2.5.0")==game and I.target(folder,record.tag)=="","only hand off to newer")
	if expected=="":expected=original.get_base_dir().path_join("game.exe")
	verify(FileAccess.get_sha256(expected)==FileAccess.get_sha256(game),"EXE matches original")
	var data=FileAccess.open(game,FileAccess.READ_WRITE)
	data.seek(512)
	var v=data.get_8()
	data.seek(512)
	data.store_8(v^1)
	data.close()
	verify(I.target(folder,"2.5.0")=="" and not I.choose(folder,record),"modified copy refused")
	verify(I.reset(folder) and I.read_active(folder).is_empty(),"rollback")
	DirAccess.remove_absolute(game)
	DirAccess.remove_absolute(local)
