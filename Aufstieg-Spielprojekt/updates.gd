extends RefCounted

## Optional, user-initiated GitHub Releases client. It never authenticates,
## sends save data, runs a download or overwrites the active game.
const CAP=300*1024*1024
const ASSETS=["Aufstieg-Freunde.zip","Aufstieg.zip","Aufstieg.exe"]
const Language=preload("res://i18n/language.gd")
var lang=Language.new()
var g
var repo=""
var phase="idle"
var notice=""
var latest={}
var input
var status
var progress
var check_button
var request
var temp=""
var destination=""
var busy=false
var installed=""

func setup(game,locale=null):
	g=game
	if locale:lang=locale
	installed=str(ProjectSettings.get_setting("application/config/version","0.0.0"))
	repo=repository(str(g.s.get("github_repo","")))

static func repository(value:String):
	var text=value.strip_edges().trim_prefix("https://github.com/").trim_suffix("/").trim_suffix(".git")
	var parts=text.split("/")
	if parts.size()!=2 or parts[0].length()>39 or parts[1].length()>100:return ""
	for part in parts:
		if part in ["",".",".."] or part.begins_with("-") or part.ends_with("-"):return ""
		for ch in part.to_lower():
			if ch not in "abcdefghijklmnopqrstuvwxyz0123456789-_.":return ""
	if "." in parts[0] or "_" in parts[0]:return ""
	return text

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

static func interpret(payload,source:String,current:String,language=Language.new()):
	var error={"phase":"error","notice":language.text("GitHub hat keine passende stabile Version gemeldet.")}
	if not payload is Dictionary or payload.get("draft")!=false or payload.get("prerelease")!=false:return error
	if not payload.get("tag_name") is String or repository(source)!=source or source.is_empty():return error
	var tag:String=payload.tag_name
	if version(tag).is_empty():return error
	if not newer(tag,current):
		return {"phase":"current","notice":language.text("Deine Version ist aktuell. Letzte Veröffentlichung auf GitHub    ")+tag}
	var link="https://github.com/"+source+"/releases/tag/"+tag
	var info={"phase":"manual","notice":tag+language.text(" ist verfügbar. Ein Paket mit SHA-256 fehlt. Prüfe die Veröffentlichung auf GitHub."),"page":link,"tag":tag}
	if not payload.get("assets") is Array:return info
	for name in ASSETS:
		for item in payload.assets:
			if not item is Dictionary or item.get("name")!=name or item.get("state")!="uploaded":continue
			if typeof(item.get("size")) not in [TYPE_INT,TYPE_FLOAT] or item.size<=0 or item.size>CAP:continue
			if not item.get("digest") is String or not item.digest.begins_with("sha256:"):continue
			var hash=item.digest.trim_prefix("sha256:").to_lower()
			if hash.length()!=64 or not hash.is_valid_hex_number(false) or "-" in hash or "+" in hash:continue
			var url="https://github.com/"+source+"/releases/download/"+tag+"/"+name
			if not item.get("browser_download_url") is String or item.browser_download_url.to_lower()!=url.to_lower():continue
			info.merge({"phase":"ready","url":url,"file":name,"bytes":int(item.size),"hash":hash,
				"notice":tag+language.text(" ist verfügbar.    ")+name+"    /    "+megabytes(item.size,language.english)},true)
			return info
	return info

static func megabytes(bytes,english=false):
	var value="%.1f MB"%(float(bytes)/1048576.)
	return value if english else value.replace(".",",")

func open():
	g.layout_header("UPDATES",lang.text("Du entscheidest, wann das Spiel GitHub kontaktiert. Spielen und Lernen funktionieren vollständig offline."),"options")
	var p=g.box(54,213,1490,609,g.DARK,g.CLEAR,0)
	g.tag(lang.text("Aufstieg    /    Installiert   ")+installed,36,25,858,p,g.SUN)
	g.txt(lang.text("GitHub-Repository"),35,72,836,65,41,g.PAPER,"title",p)
	g.txt(lang.text("Gib den Besitzer und das öffentliche Projekt ein. Verwende nur ein Repository, dem du vertraust."),37,146,1392,55,23,g.MUTED,"body",p)
	input=g.field(36,219,939,70,lang.text("Besitzer/Projekt oder https://github.com/Besitzer/Projekt"),repo,p)
	input.max_length=170
	input.editable=not busy
	input.text_submitted.connect(check.bind())
	input.text_changed.connect(edited)
	check_button=g.btn(lang.text("Nach Updates suchen"),991,219,462,70,check_input,"off" if busy else "teal",24,p,"check")
	g.line(37,320,1415,p)
	status=g.txt(notice if notice!="" else lang.text("Noch keine Abfrage. Für öffentliche Releases brauchst du keinen Schlüssel."),37,342,1393,73,25,g.RED if phase=="error" else g.PAPER,"strong",p)
	progress=g.box(38,425,1404,5,g.SUN,g.CLEAR,0,p)
	progress.scale.x=0.
	var explain=lang.text("Beim Abruf übermittelt das Spiel nur eine normale Webanfrage an GitHub. Lernverlauf und Spielstand bleiben hier.")
	if phase in ["ready","loading"]:explain=lang.text("Das Spiel prüft Größe und SHA-256 gegen die Angaben von GitHub. Du öffnest die neue Version selbst.")
	if phase=="done":explain=lang.text("Die bisherige Version bleibt erhalten. Entpacke die ZIP vor dem Start und schließe zuerst das alte Spiel.") if destination.ends_with(".zip") else lang.text("Die bisherige Version bleibt erhalten. Schließe zuerst das alte Spiel und öffne dann die neue Datei.")
	g.txt(explain,38,443,1391,63,21,g.MUTED,"body",p)
	g.btn(lang.text("Zurück    /    Esc"),36,521,392,65,g.go.bind("options"),"ghost",23,p,"back_settings")
	if busy:g.btn(lang.text("Abbrechen"),952,521,498,65,cancel,"ghost",23,p,"cancel_transfer")
	elif phase=="done":g.btn(lang.text("Ordner öffnen    ›"),952,521,498,65,open_folder,"gold",23,p,"update_folder")
	elif phase in ["manual","ready"]:
		g.btn(lang.text("Auf GitHub ansehen"),454,521,479,65,browse,"ghost",22,p,"release_page")
		if phase=="ready":g.btn(lang.text("Herunterladen    ›"),952,521,498,65,download,"gold",23,p,"download")

func edited(_text):
	if busy or phase=="idle":return
	latest={}
	phase="idle"
	notice=""
	status.text=lang.text("Quelle geändert. Prüfe zuerst das neue Repository.")
	status.add_theme_color_override("font_color",g.MUTED)
	for k in ["release_page","download","update_folder"]:
		if g.hooks.has(k):g.hooks[k].disabled=true

func check_input():
	check(input.text)

func check(raw):
	if busy:return
	var value=repository(raw)
	if value=="":
		notice=lang.text("Gib Besitzer/Projekt oder eine öffentliche GitHub-Projektadresse ein.")
		phase="error"
		status.text=notice
		status.add_theme_color_override("font_color",g.RED)
		return
	repo=value
	g.s.github_repo=repo
	g.save_game()
	latest={}
	phase="checking"
	notice=lang.text("Suche nach einer stabilen Veröffentlichung …")
	begin("https://api.github.com/repos/"+repo+"/releases/latest",false)

func begin(url:String,file:bool):
	busy=true
	open()
	# The packaged diagnostic suite injects local fixtures only.
	if g.auto:return
	request=HTTPRequest.new()
	g.add_child(request)
	request.timeout=180. if file else 12.
	request.max_redirects=5 if file else 0
	request.body_size_limit=latest.bytes if file else 2*1024*1024
	request.accept_gzip=not file
	request.use_threads=true
	if file:request.download_file=temp
	request.request_completed.connect(completed)
	var headers=PackedStringArray(["User-Agent: Aufstieg/"+installed,"Accept: "+("application/octet-stream" if file else "application/vnd.github+json")])
	var code=request.request(url,headers)
	if code!=OK:fail(lang.text("Die Verbindung zu GitHub konnte nicht gestartet werden."))

func tick():
	if not busy or phase!="loading" or not is_instance_valid(request):return
	var n=maxi(0,request.get_downloaded_bytes())
	if is_instance_valid(progress):progress.scale.x=clampf(float(n)/latest.bytes,0.,1.)
	if is_instance_valid(status):status.text=lang.text("Lade ")+latest.tag+"    /    "+megabytes(n,lang.english)+lang.text(" von ")+megabytes(latest.bytes,lang.english)

func completed(result,response_code,_headers,body):
	if not busy:return
	stop_request()
	if result!=HTTPRequest.RESULT_SUCCESS:
		fail(lang.text("Abruf fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut."))
		return
	if response_code!=200:
		var desc=lang.text("GitHub ist gerade nicht erreichbar.")
		if response_code==404:desc=lang.text("Projekt oder Veröffentlichung nicht gefunden. Prüfe die Adresse und ob das Release öffentlich ist.")
		elif response_code in [403,429]:desc=lang.text("GitHub begrenzt die Anfragen. Versuche es später erneut.")
		fail(desc+"    /    HTTP "+str(response_code))
		return
	if phase=="loading":
		complete_file()
		return
	var json=JSON.new()
	if json.parse(body.get_string_from_utf8())!=OK:
		fail(lang.text("GitHub hat keine lesbare Veröffentlichung geliefert."))
		return
	latest=interpret(json.data,repo,installed,lang)
	phase=latest.phase
	notice=latest.notice
	if g.screen=="updates":open()

func folder():
	return ProjectSettings.globalize_path(g.dir+"Updates")

func download():
	if busy or phase!="ready" or latest.is_empty():return
	if DirAccess.make_dir_recursive_absolute(folder())!=OK:
		fail(lang.text("Der Ordner für Updates lässt sich nicht anlegen."))
		return
	var filename="Aufstieg-"+latest.tag+"-"+latest.hash.left(10)+"."+latest.file.get_extension()
	destination=folder().path_join(filename)
	temp=destination+".part"
	if FileAccess.file_exists(destination):
		if verify_file(destination,latest):
			ready_file()
			return
		fail(lang.text("Eine andere Datei hat bereits diesen Namen. Prüfe den Update-Ordner."))
		return
	phase="loading"
	notice=lang.text("Lade ")+latest.tag+" …"
	begin(latest.url,true)

static func verify_file(path:String,meta:Dictionary):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:return false
	var size=file.get_length()
	file.close()
	return size==meta.bytes and FileAccess.get_sha256(path).to_lower()==meta.hash

func complete_file():
	if not verify_file(temp,latest):
		fail(lang.text("Die geladene Datei passt nicht zu Größe oder SHA-256. Der Download wurde verworfen."))
		return
	if FileAccess.file_exists(destination) or DirAccess.rename_absolute(temp,destination)!=OK:
		fail(lang.text("Die geprüfte Datei konnte nicht gespeichert werden."))
		return
	ready_file()

func ready_file():
	phase="done"
	temp=""
	notice=lang.text("Geprüft und gespeichert    /    ")+destination.get_file()
	if g.screen=="updates":open()

func stop_request():
	busy=false
	if is_instance_valid(request):
		if request.request_completed.is_connected(completed):request.request_completed.disconnect(completed)
		request.cancel_request()
		request.queue_free()
	request=null

func fail(reason):
	stop_request()
	if temp!="" and FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
	temp=""
	phase="error"
	notice=reason
	latest={}
	if g.screen=="updates":open()

func cancel():
	if busy:fail(lang.text("Abruf abgebrochen. Dein Spiel bleibt unverändert."))

func browse():
	if not g.auto and phase in ["ready","manual"]:OS.shell_open(latest.page)

func open_folder():
	if not g.auto and phase=="done":OS.shell_open(folder())
