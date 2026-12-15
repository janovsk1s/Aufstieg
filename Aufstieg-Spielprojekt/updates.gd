extends RefCounted

## Offline by default. A one-shot credential is scoped to the original
## private repository and api.github.com. Never forward it across a redirect.
const Install=preload("res://release_install.gd")
const CAP=Install.CAP
const DEFAULT=Install.SOURCE
const ASSETS=["FLUX.exe","FLUX-Freunde.zip","FLUX.zip","Aufstieg-Freunde.zip","Aufstieg.zip","Aufstieg.exe"]
const TOKEN_INFO="https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens"
const ASSET_HOSTS=["release-assets.githubusercontent.com","objects.githubusercontent.com","github-releases.githubusercontent.com"]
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

var credential=""
var token
var forwarded=false

func t(de,en):
	return en if lang.english else de

func setup(game,locale=null):
	g=game
	if locale:lang=locale
	installed=str(ProjectSettings.get_setting("application/config/version","0.0.0"))
	repo=repository(str(g.s.get("github_repo","")))
	if repo.is_empty():repo=DEFAULT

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
	return Install.version(tag)

static func newer(tag:String,current:String):
	return Install.newer(tag,current)

static func names(tag):
	var n=tag.trim_prefix("v")
	return ["FLUX-"+n+".exe","FLUX-Freunde-"+n+".zip","FLUX-"+n+".zip","Aufstieg-"+n+".exe","Aufstieg-Freunde-"+n+".zip"]+ASSETS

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
	for name in names(tag):
		for item in payload.assets:
			if not item is Dictionary or item.get("name")!=name or item.get("state")!="uploaded":continue
			if typeof(item.get("size")) not in [TYPE_INT,TYPE_FLOAT] or item.size<=0 or item.size>CAP or int(item.size)!=item.size:continue
			if not item.get("digest") is String or not item.digest.begins_with("sha256:"):continue
			var hash=item.digest.trim_prefix("sha256:").to_lower()
			if not Install.valid_hash(hash):continue
			var url="https://github.com/"+source+"/releases/download/"+tag+"/"+name
			if not item.get("browser_download_url") is String or item.browser_download_url.to_lower()!=url.to_lower():continue
			var id=item.get("id",0)
			if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id<=0 or id>9007199254740991 or int(id)!=id:id=0
			info.merge({"source":source,"id":int(id),"phase":"ready","url":url,"file":name,"bytes":int(item.size),"hash":hash,
				"notice":tag+language.text(" ist verfügbar.    ")+name+"    /    "+megabytes(item.size,language.english)},true)
			return info
	return info

static func megabytes(bytes,english=false):
	var value="%.1f MB"%(float(bytes)/1048576.)
	return value if english else value.replace(".",",")

static func token_valid(value):
	if value=="":return true
	if value.length()<24 or value.length()>255 or not value.begins_with("github_pat_"):return false
	for c in value.to_lower():
		if c not in "abcdefghijklmnopqrstuvwxyz0123456789_":return false
	return true

static func redirect_url(headers):
	var value=""
	for line in headers:
		if not line is String or not line.to_lower().begins_with("location:"):continue
		if not value.is_empty():return ""
		value=line.substr(9).strip_edges()
	if value.length()>8192 or "\\" in value or "#" in value:return ""
	for i in value.length():
		if value.unicode_at(i)<33 or value.unicode_at(i)>126:return ""
	for host in ASSET_HOSTS:
		if value.begins_with("https://"+host+"/"):return value
	return ""

func api(path):
	return "https://api.github.com/repos/"+repo+"/releases/"+path

func open():
	g.layout_header("UPDATES",t("Nur auf Anfrage. Spielstand und Lernverlauf bleiben auf diesem PC.","Checks run only when you ask. Your saves and learning history stay on this PC."),"options")
	var p=g.box(54,199,1491,647,g.DARK,g.CLEAR,0)
	g.tag("FLUX    /    "+t("Installiert    ","Installed    ")+installed,31,20,721,p,g.SUN)
	g.btn(t("Token-Hilfe","Token help")+"    ↗",1160,11,294,49,token_help,"ghost",19,p,"token_help")
	g.txt(t("GitHub-Repository","GitHub repository"),32,67,773,47,26,g.PAPER,"strong",p)
	g.txt(t("Privat    /    Lesetoken, optional","Private    /    Optional read token"),791,67,654,47,26,g.PAPER,"strong",p)
	input=g.field(32,125,729,65,t("Besitzer/Projekt","Owner/repository"),repo,p)
	input.max_length=170
	input.editable=not busy
	input.text_submitted.connect(check.bind())
	input.text_changed.connect(edited)
	token=g.field(790,125,663,65,t("Für diesen Abruf vorgemerkt","Held for this download only") if credential else "github_pat_…", "",p)
	token.secret=true
	token.context_menu_enabled=false
	token.virtual_keyboard_enabled=false
	token.max_length=255
	token.editable=not busy
	token.text_changed.connect(edited_token)
	token.text_submitted.connect(func(_value):check_input())
	var hint=t("Privates Originalprojekt    /    Nur „Contents · Read-only“ zulassen. Das Token wird nicht gespeichert.","Original private repository    /    Grant only Contents · Read-only. Your token is never saved.")
	g.txt(hint,33,207,892,85,21,g.MUTED,"body",p)
	check_button=g.btn(lang.text("Nach Updates suchen"),967,209,486,77,check_input,"off" if busy else "teal",24,p,"check")
	g.line(33,310,1422,p)
	status=g.txt(notice if notice!="" else t("Noch keine Abfrage. Für öffentliche Releases lass das Token-Feld leer.","No request yet. For a public release, leave the token blank."),31,320,1417,83,27,g.RED if phase=="error" else g.PAPER,"strong",p)
	progress=g.box(32,417,1422,5,g.SUN,g.CLEAR,0,p)
	progress.scale.x=0.
	var explain=t("Automatisch startbar sind nur geprüfte Pakete von "+DEFAULT+". Die alte Datei bleibt erhalten.","Only verified packages from "+DEFAULT+" are eligible for in-app installation. Your original stays in place.")
	if phase in ["ready","loading"]:explain=t("Vor der Installation prüft FLUX Größe und SHA-256 anhand der GitHub-Angaben.","Before installation FLUX checks the file size and SHA-256 against GitHub’s release metadata.")
	if phase=="done":
		explain=t("Installieren legt eine zweite Datei an. Beim nächsten Start lädt auch die alte Verknüpfung diese Version.","Installing creates a separate copy. Your existing shortcut will open it next time.") if can_install() else t("Diese Quelle ist nur zum Herunterladen freigegeben. Prüfe das Paket selbst.","This source allows downloads only. Check the package yourself.")
	if phase=="confirm":explain=t("Nur fortfahren, wenn du dem Herausgeber vertraust. „Original verwenden“ hebt die Auswahl beim nächsten Start wieder auf.","Continue only if you trust the publisher. Use original lets you undo this selection at the next launch.")
	g.txt(explain,32,438,1416,72,21,g.MUTED,"body",p)
	var active=Install.read_active(folder())
	if active and not busy and phase!="confirm":
		g.btn(t("Original verwenden","Use original")+"    /    "+active.tag,32,517,414,49,reset,"ghost",18,p,"rollback")
	g.btn(lang.text("Zurück    /    Esc"),32,573,361,57,g.go.bind("options"),"ghost",21,p,"back_settings")
	if busy:g.btn(lang.text("Abbrechen"),957,549,495,81,cancel,"ghost",23,p,"cancel_transfer")
	elif phase=="confirm":
		g.btn(t("Abbrechen","Cancel"),409,548,438,82,ready_file,"ghost",22,p,"cancel_install")
		g.btn(t("Installieren und neu starten","Install and restart")+"    ›",864,548,588,82,apply_update,"gold",23,p,"install_now")
	elif phase=="done":
		g.btn(lang.text("Ordner öffnen    ›"),462,548,440,82,open_folder,"ghost",22,p,"update_folder")
		if can_install():g.btn(t("Installation prüfen","Review install")+"    ›",922,548,529,82,confirm,"gold",24,p,"apply")
	elif phase in ["manual","ready"]:
		g.btn(lang.text("Auf GitHub ansehen"),461,548,442,82,browse,"ghost",22,p,"release_page")
		if phase=="ready":g.btn(lang.text("Herunterladen    ›"),923,548,529,82,download,"gold",24,p,"download")

func edited(_text):
	if busy:return
	if is_instance_valid(token):token.clear()
	edited_token("")

func edited_token(_text):
	if busy:return
	credential=""
	if phase=="idle":return
	latest={}
	phase="idle"
	notice=""
	status.text=t("Eingabe geändert. Prüfe das Repository erneut.","Details changed. Check the repository again.")
	status.add_theme_color_override("font_color",g.MUTED)
	for k in ["release_page","download","update_folder","apply","install_now","cancel_install"]:
		if g.hooks.has(k):g.hooks[k].disabled=true

func check_input():
	check(input.text)

func check(raw):
	if busy:return
	var value=repository(raw)
	var key=token.text.strip_edges() if is_instance_valid(token) else ""
	if is_instance_valid(token):token.clear()
	credential=""
	if value=="" or not token_valid(key) or key!="" and value!=DEFAULT:
		notice=t("Gib ein GitHub-Projekt als Besitzer/Projekt ein.","Enter an owner/repository on GitHub.") if value=="" else t("Nur ein Fine-grained Token des Originalprojekts ist zulässig.","Use a fine-grained token for the original repository only.")
		phase="error"
		if is_instance_valid(status):
			status.text=notice
			status.add_theme_color_override("font_color",g.RED)
		return
	repo=value
	g.s.github_repo=repo
	g.save_game()
	latest={}
	forwarded=false
	credential=key
	phase="checking"
	notice=lang.text("Suche nach einer stabilen Veröffentlichung …")
	begin(api("latest"),false)

func auth_allowed(url,file):
	if credential.is_empty() or repo!=DEFAULT or forwarded:return false
	if not file:return url==api("latest")
	var id=int(latest.get("id",0))
	return id>0 and url==api("assets/"+str(id))

func begin(url:String,file:bool):
	var auth=auth_allowed(url,file)
	if not credential.is_empty() and not auth:
		fail(t("Unerwartete GitHub-Adresse.","Unexpected GitHub address."))
		return
	busy=true
	open()
	var headers=PackedStringArray(["User-Agent: FLUX/"+installed,"Accept: "+("application/octet-stream" if file else "application/vnd.github+json")])
	if auth:headers.append("Authorization: Bearer "+credential)
	if file:credential=""
	if g.auto:return
	request=HTTPRequest.new()
	g.add_child(request)
	request.timeout=180. if file else 18.
	# Follow one validated asset redirect manually with NEW anonymous headers.
	request.max_redirects=0
	request.body_size_limit=latest.bytes if file else 2*1024*1024
	request.accept_gzip=not file
	request.use_threads=true
	if file:request.download_file=temp
	request.request_completed.connect(completed)
	var code=request.request(url,headers)
	if code!=OK:fail(lang.text("Die Verbindung zu GitHub konnte nicht gestartet werden."))

func tick():
	if not busy or phase!="loading" or not is_instance_valid(request):return
	var n=maxi(0,request.get_downloaded_bytes())
	if is_instance_valid(progress):progress.scale.x=clampf(float(n)/latest.bytes,0.,1.)
	if is_instance_valid(status):status.text=lang.text("Lade ")+latest.tag+"    /    "+megabytes(n,lang.english)+lang.text(" von ")+megabytes(latest.bytes,lang.english)

func completed(result,response_code,headers,body):
	if not busy:return
	stop_request()
	if phase=="loading" and response_code==302 and not forwarded and result in [HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED,HTTPRequest.RESULT_SUCCESS]:
		var next=redirect_url(headers)
		if next!="":
			forwarded=true
			credential=""
			begin(next,true)
			return
	if result!=HTTPRequest.RESULT_SUCCESS:
		fail(lang.text("Abruf fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut."))
		return
	if response_code!=200:
		var desc=lang.text("GitHub ist gerade nicht erreichbar.")
		if response_code in [401,403,404]:desc=t("Prüfe Projekt, Release und bei privaten Projekten den Lesezugriff.","Check the repository, release and read access for private projects.")
		elif response_code==429:desc=lang.text("GitHub begrenzt die Anfragen. Versuche es später erneut.")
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
	if phase!="ready":credential=""
	if credential!="" and latest.get("id",0)==0:
		credential=""
		phase="manual"
		notice=t("Keine gültige Datei-ID. Prüfe das Release direkt auf GitHub.","No valid asset ID. Review the release on GitHub.")
	if g.screen=="updates":open()

func folder():
	return ProjectSettings.globalize_path(g.dir+"Updates")

func download():
	if busy or phase!="ready" or latest.is_empty() or latest.source!=repo:return
	if DirAccess.make_dir_recursive_absolute(folder())!=OK:
		fail(lang.text("Der Ordner für Updates lässt sich nicht anlegen."))
		return
	destination=Install.path_for_download(folder(),latest)
	temp=destination+".part"
	if FileAccess.file_exists(destination):
		if verify_file(destination,latest):
			ready_file()
			return
		fail(lang.text("Eine andere Datei hat bereits diesen Namen. Prüfe den Update-Ordner."))
		return
	phase="loading"
	notice=lang.text("Lade ")+latest.tag+" …"
	forwarded=false
	var url=api("assets/"+str(int(latest.id))) if credential!="" else latest.url
	begin(url,true)

static func verify_file(path:String,meta:Dictionary):
	return Install.verify_file(path,meta)

func complete_file():
	if not verify_file(temp,latest):
		fail(lang.text("Die geladene Datei passt nicht zu Größe oder SHA-256. Der Download wurde verworfen."))
		return
	if FileAccess.file_exists(destination) or DirAccess.rename_absolute(temp,destination)!=OK:
		fail(lang.text("Die geprüfte Datei konnte nicht gespeichert werden."))
		return
	ready_file()

func ready_file():
	credential=""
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
	credential=""
	stop_request()
	if temp!="" and FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
	temp=""
	phase="error"
	notice=reason
	latest={}
	if g.screen=="updates":open()

func cancel():
	credential=""
	if is_instance_valid(token):token.clear()
	if busy:fail(lang.text("Abruf abgebrochen. Dein Spiel bleibt unverändert."))
	elif phase in ["ready","confirm"]:
		phase="idle"
		notice=""
		latest={}

func token_help():
	if not g.auto:OS.shell_open(TOKEN_INFO)

func can_install():
	return repo==DEFAULT and latest.get("source","")==DEFAULT and newer(latest.get("tag",""),installed) and latest.get("hash","")!="" and destination!=""

func confirm():
	if phase!="done" or not can_install():return
	phase="confirm"
	notice=t("Wechsel zu ","Switch to ")+latest.tag+"    /    "+repo+"    /    "+latest.file
	open()

func reset():
	if busy:return
	var success=Install.reset(folder())
	credential=""
	phase="idle" if success else "error"
	notice=t("Öffne beim nächsten Mal die ursprüngliche EXE. Beide Dateien bleiben erhalten.","Next time, open your original executable. Both files are kept.") if success else t("Auswahl konnte nicht zurückgesetzt werden.","Couldn’t reset the selection.")
	open()

func apply_update():
	if phase!="confirm" or busy or not can_install():return
	g.save_game()
	if not g.saved_ok:
		fail(t("Speichern fehlgeschlagen. Das Spiel läuft weiter.","Save failed. Your game will stay open."))
		return
	var root=folder()
	var previous=Install.read_active(root)
	var record=Install.prepare(root,destination,latest,repo,installed)
	if not record or not Install.choose(root,record):
		fail(t("Paket nicht installierbar. Die bisherige Version bleibt aktiv.","Cannot install this bundle. The existing version stays active."))
		return
	if g.auto:
		phase="tested"
		return
	if Install.launch(Install.executable(root,record)):
		# Save has completed. Do not write again while the new process starts.
		g.stopping=true
		g.set_process(false)
		g.set_process_input(false)
		g.get_tree().quit()
		return
	if previous.is_empty() or not Install.choose(root,previous):Install.reset(root)
	fail(t("Start fehlgeschlagen. Öffne bei Bedarf den Update-Ordner.","Launch failed. Your existing copy is still open."))

func browse():
	if not g.auto and phase in ["ready","manual"]:OS.shell_open(latest.page)

func open_folder():
	if not g.auto and phase=="done":OS.shell_open(folder())
