extends RefCounted

## A portable, side-by-side installation. The existing EXE is never replaced.
## Only an explicit install from the original release feed can select a build.
const SOURCE="janovsk1s/Aufstieg"
const CAP=300*1024*1024
const ALLOWED=["FLUX.exe","Aufstieg.exe"]
const ACTIVE="active.json"

static func version(tag:String):
	var pieces=tag.trim_prefix("v").split(".")
	if pieces.size()!=3:return []
	var numbers=[]
	for block in pieces:
		if block.is_empty() or block.length()>8 or str(int(block))!=block or int(block)<0:return []
		numbers.append(int(block))
	return numbers

static func newer(tag:String,current:String):
	var target=version(tag)
	var here=version(current)
	if target.is_empty() or here.is_empty():return false
	for i in 3:
		if target[i]!=here[i]:return target[i]>here[i]
	return false

static func valid_hash(digest):
	if not digest is String or digest.length()!=64:return false
	for ch in digest:
		if ch not in "0123456789abcdef":return false
	return true

static func verify_file(path,expected):
	if not valid_hash(expected.get("hash")):return false
	var count=expected.get("bytes")
	if typeof(count) not in [TYPE_INT,TYPE_FLOAT] or count<1 or count>CAP or int(count)!=count:return false
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:return false
	var size=file.get_length()
	file.close()
	return size==count and FileAccess.get_sha256(path).to_lower()==expected.hash

static func game_exe(file):
	# A Windows x64 Godot export must carry its own embedded resources.
	# This format check supplements the hash from the trusted feed.
	var f=FileAccess.open(file,FileAccess.READ)
	if not f:return false
	var length=f.get_length()
	if length<1024 or length>CAP or f.get_16()!=0x5a4d:return false
	f.seek(60)
	var offset=f.get_32()
	if offset<64 or offset>length-24:return false
	f.seek(offset)
	if f.get_32()!=0x4550 or f.get_16()!=0x8664:return false
	var sections=f.get_16()
	f.seek(offset+20)
	var header=f.get_16()
	if f.get_16()&0x2000 or f.get_16()!=0x20b:return false
	var first=offset+24+header
	if sections<1 or sections>96 or header<112 or first+sections*40>length:return false
	for i in sections:
		f.seek(first+40*i)
		if f.get_32()!=0x006b6370:continue
		f.seek(first+40*i+16)
		var count=f.get_32()
		var start=f.get_32()
		if start<first+sections*40 or count<128 or start+count>length:return false
		f.seek(start)
		return f.get_32()==0x43504447
	return false

static func archive_entry(path):
	# Support the exact one-EXE friends bundle. Verify the local header,
	# central directory and EOCD before ZIPReader can allocate the output.
	# Other packaging remains a normal verified download for manual use.
	var f=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	var n=f.get_length()
	if n<100 or n>CAP:return {}
	f.seek(n-22)
	if f.get_32()!=0x06054b50 or f.get_32()!=0 or f.get_16()!=1 or f.get_16()!=1:return {}
	var size=f.get_32()
	var pos=f.get_32()
	if f.get_16()!=0 or pos<30 or size<46 or pos+size!=n-22:return {}
	f.seek(pos)
	if f.get_32()!=0x02014b50:return {}
	f.seek(pos+8)
	var flags=f.get_16()
	var method=f.get_16()
	if flags not in [0,2048] or method not in [0,8]:return {}
	f.seek(pos+16)
	var crc=f.get_32()
	var packed=f.get_32()
	var total=f.get_32()
	var chars=f.get_16()
	if total<1024 or total>CAP or packed<=0 or packed>CAP:return {}
	if method==0 and total!=packed:return {}
	if chars not in [8,12] or size!=46+chars or pos!=30+chars+packed:return {}
	if f.get_16()!=0 or f.get_16()!=0 or f.get_16()!=0:return {}
	f.seek(pos+42)
	if f.get_32()!=0:return {}
	var name=f.get_buffer(chars).get_string_from_ascii()
	if name not in ALLOWED or name.length()!=chars:return {}
	f.seek(0)
	if f.get_32()!=0x04034b50:return {}
	f.seek(6)
	if f.get_16()!=flags or f.get_16()!=method:return {}
	f.seek(14)
	if f.get_32()!=crc or f.get_32()!=packed or f.get_32()!=total or f.get_16()!=chars or f.get_16()!=0:return {}
	if f.get_buffer(chars).get_string_from_ascii()!=name:return {}
	return {"name":name,"size":total}

static func executable(folder:String,info):
	if not info is Dictionary or info.get("source")!=SOURCE:return ""
	if not info.get("tag") is String or version(info.tag).is_empty() or not valid_hash(info.get("hash")):return ""
	return folder.path_join("FLUX-"+info.tag+"-"+info.hash.left(16)+".exe")

static func path_for_download(folder,info):
	return folder.path_join("Release-"+info.tag+"-"+info.hash.left(16)+"."+info.file.get_extension())

static func prepare(folder,download,meta,source,current):
	if source!=SOURCE or meta.get("source")!=SOURCE or not newer(str(meta.get("tag","")),current):return {}
	if not meta.get("file") is String or meta.file.get_extension() not in ["zip","exe"]:return {}
	if not valid_hash(meta.get("hash")) or path_for_download(folder,meta)!=download or not verify_file(download,meta):return {}
	var partial=folder.path_join("install-"+meta.hash.left(16)+".part")
	if meta.file.ends_with(".zip"):
		var entry=archive_entry(download)
		if entry.is_empty():return {}
		var zip=ZIPReader.new()
		if zip.open(download)!=OK:return {}
		var contents=zip.get_files()
		if contents.size()!=1 or contents[0]!=entry.name:
			zip.close()
			return {}
		var bytes=zip.read_file(entry.name)
		zip.close()
		if bytes.size()!=entry.size:return {}
		var f=FileAccess.open(partial,FileAccess.WRITE)
		if not f:return {}
		f.store_buffer(bytes)
		f.flush()
		var ok=f.get_error()==OK
		f.close()
		if not ok:
			DirAccess.remove_absolute(partial)
			return {}
	else:
		if DirAccess.copy_absolute(download,partial)!=OK:return {}
		if not verify_file(partial,meta):
			DirAccess.remove_absolute(partial)
			return {}
	if not game_exe(partial):
		DirAccess.remove_absolute(partial)
		return {}
	var f=FileAccess.open(partial,FileAccess.READ)
	if not f:return {}
	var count=f.get_length()
	f.close()
	var record={"source":SOURCE,"tag":meta.tag,"hash":FileAccess.get_sha256(partial).to_lower(),"bytes":count}
	var file=executable(folder,record)
	if file=="":
		DirAccess.remove_absolute(partial)
		return {}
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(partial)
		if not verify_file(file,record):return {}
	elif DirAccess.rename_absolute(partial,file)!=OK:
		DirAccess.remove_absolute(partial)
		return {}
	return record

static func read_active(folder):
	var path=folder.path_join(ACTIVE)
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>1024:return {}
	var data=JSON.new()
	if data.parse(f.get_as_text())!=OK or executable(folder,data.data)=="":return {}
	return data.data

static func choose(folder,record):
	var file=executable(folder,record)
	if file=="" or not verify_file(file,record) or not game_exe(file):return false
	var tmp=folder.path_join(ACTIVE+".tmp")
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(record))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(tmp,folder.path_join(ACTIVE))==OK

static func reset(folder):
	var path=folder.path_join(ACTIVE)
	return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path)==OK

static func target(folder,current):
	var info=read_active(folder)
	if info.is_empty() or not newer(info.tag,current):return ""
	var file=executable(folder,info)
	if not verify_file(file,info) or not game_exe(file):return ""
	return file

static func launch(file):
	var flags=OS.get_cmdline_user_args()
	if "--testlauf" in flags or not OS.has_feature("template") or OS.get_name()!="Windows":return false
	if file=="" or OS.get_executable_path().to_lower()==file.to_lower():return false
	var args=PackedStringArray(["--","--flux-updated"])
	if "--flux-endless" in flags:args.append("--flux-endless")
	return OS.create_process(file,args)>0

static func start_selected():
	var args=OS.get_cmdline_user_args()
	if "--testlauf" in args or "--flux-updated" in args or "--original" in args or not OS.has_feature("template"):return false
	var folder=ProjectSettings.globalize_path("user://Updates")
	var current=str(ProjectSettings.get_setting("application/config/version","0.0.0"))
	var file=target(folder,current)
	return file!="" and launch(file)
