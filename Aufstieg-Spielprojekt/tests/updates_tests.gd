extends SceneTree

## Explicit smoke test of the HTTPS path. Reads only the metadata of the
## public GitHub CLI project and its small plain-text checksum list.
## No app, credential, external write or player save is involved.
class Stub:
	extends "res://updates.gd"
	func open():pass

class Host:
	extends Node
	var screen="fake"
	var s={}
	var dir=""
	var auto=false
	func save_game():pass

func _initialize():
	if not "--testlauf" in OS.get_cmdline_user_args() or not "--public" in OS.get_cmdline_user_args():
		quit(1)
		return
	call_deferred("exercise")

func exercise():
	var node=Host.new()
	root.add_child(node)
	var u=Stub.new()
	u.setup(node)
	u.check("cli/cli")
	var response=-1
	if is_instance_valid(u.request):
		var message=await u.request.request_completed
		response=message[1]
		var json=JSON.parse_string(message[3].get_string_from_utf8()) if response==200 else {}
		print("HTTPS    ",response,"   ",message[0],"   Freigabe   ",json.get("tag_name","–"),"   Assets   ",json.get("assets",[]).size())
		print("Versionsfilter    ",u.phase,"    ",u.notice)
		if u.busy:response=-3
		if u.phase!="manual":response=-4
		if response==200:
			response=-5
			for asset in json.assets:
				if not asset.name.ends_with("_checksums.txt") or asset.size>100000 or asset.digest==null:continue
				if not asset.browser_download_url.begins_with("https://github.com/cli/cli/releases/download/"):continue
				var temp=ProjectSettings.globalize_path("res://../../work/")+"probe-checksums-"+str(Time.get_ticks_usec())
				u.latest={"tag":json.tag_name,"bytes":int(asset.size),"hash":asset.digest.trim_prefix("sha256:")}
				u.temp=temp+".part"
				u.destination=temp+".txt"
				u.phase="loading"
				u.begin(asset.browser_download_url,true)
				if not u.busy:break
				var got=await u.request.request_completed
				if got[1]==302 and u.busy:got=await u.request.request_completed
				print("TEXT    ",got[1],"   ",got[0],"   ",u.phase,"   ",u.notice)
				if got[1]==200 and u.phase=="done" and u.verify_file(u.destination,u.latest):response=200
				break
	else:print(u.notice)
	await process_frame
	quit(0 if response==200 else 1)
