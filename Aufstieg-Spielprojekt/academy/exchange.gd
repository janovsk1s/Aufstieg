extends RefCounted

const Packet = preload("res://academy/transfer.gd")
const SAVE_KEY = "academy_before_transfer"
var owner
var a:
	get: return owner.get_ref()
var g
var incoming = {}
var dialog
var message = ""
var action = ""

func setup(controller):
	owner = weakref(controller)
	g = controller.g

func t(de,en):
	return en if g.english else de

func show_menu(note=""):
	incoming = {}
	action = ""
	message = note
	a.view = "transfer"
	a.draw()

func close():
	if is_instance_valid(dialog):
		dialog.hide()
		dialog.queue_free()
	dialog = null
	incoming = {}
	action = ""
	message = ""

func back():
	if is_instance_valid(dialog): return
	if incoming or action:
		show_menu()
	else:
		close()
		a.index()

func draw():
	a.pages.begin()
	g.btn("‹   Academy    /    Esc",56,44,274,60,back,"ghost",21,null,"exchange_back")
	g.tag("FLUX    /    "+t("LOKAL","LOCAL")+"    /    JSON",369,59,700,null,g.GREEN)
	g.txt(t("AUF DEM HANDY WEITERLERNEN","TAKE YOUR LESSONS WITH YOU"),55,124,1490,84,66,g.PAPER,"race")
	if incoming or action=="undo":
		preview()
		return
	var count = Packet.packet(a.book).items.size()
	var actions = [
		[t("Vom PC aufs Handy","From PC to phone"),t("Speichere eine Datei mit deinen Academy-Lektionen, Entwürfen, Lesezeichen und Wiederholungsterminen.","Save one file with your Academy lessons, notes, bookmarks, drafts and review dates."),t("Exportieren","Export lessons"),pick_file.bind(true),"exchange_write"],
		[t("Vom Handy auf den PC","From phone to PC"),t("Wähle am Handy unter Einstellungen die Academy-Datei. Kopiere sie auf diesen PC und prüfe hier die Vorschau.","In Settings on the phone, export an Academy file. Copy it to this PC and review the preview before importing."),t("Datei auswählen","Choose a file"),pick_file.bind(false),"exchange_read"]]
	for i in 2:
		var r = actions[i]
		var p = g.box(56+i*756,239,731,344,Color("192a3d"))
		g.txt(r[0],28,25,685,67,40,g.PAPER,"title",p)
		g.txt(r[1],28,104,660,122,24,Color("c4d2e3"),"body",p)
		g.btn(r[2]+"    ›",28,245,672,72,r[3],"off" if i==0 and count==0 else "gold" if i==0 else "teal",24,p,r[4])
	g.txt(t("Lernstände","Lessons")+"    /    "+str(count),58,601,332,58,27,g.GREEN,"strong")
	g.txt(t("Keine Cloud. Kopiere die Datei privat. Andere Spielmodi und Schlüssel bleiben auf dem Gerät.","Transfer the file privately. There is no cloud sync. Other modes and keys stay on this device."),420,595,1098,82,23,g.MUTED,"body")
	var note = message if message else t("Öffne zuerst eine Lektion, damit du sie übertragen kannst.","Open a lesson first to enable export.") if not count else ""
	if note: g.txt(note,56,686,1476,66,23,g.SUN,"strong")
	if g.s.get(SAVE_KEY) is Dictionary:
		g.btn(t("Letzten Import rückgängig machen","Undo last import"),56,772,665,76,undo_preview,"ghost",23,null,"undo_import")
	g.btn(t("Zur Academy","Back to Academy")+"    ›",933,772,609,76,back,"gold",23,null,"exchange_done")

func preview():
	var undoing = action=="undo"
	var p = g.box(56,240,1486,373,Color("192a3d"))
	var heading = t("Letzten Import rückgängig machen?","Undo the last import?") if undoing else t("Neu    %d      /      Bereits auf dem PC    %d","New    %d      /      Already on this PC    %d")%[incoming.added,incoming.overlap]
	g.txt(heading,35,29,1412,75,46,g.PAPER,"title",p)
	var text = t("Du stellst den Academy-Stand unmittelbar vor dem letzten Import wieder her. Auch spätere Änderungen an Lektionen und Notizen werden zurückgesetzt. Exportiere sie bei Bedarf zuerst.","This restores Academy to the moment before the last import. Any lesson work and note edits since then will be lost. Export them first if you need them.") if undoing else t("„Nur neue“ behält bestehende Lektionen. „Auch ersetzen“ übernimmt für gemeinsame Themen die Datei samt Notizen und Wiederholungsterminen. Andere Lektionen bleiben erhalten.","Add new keeps your existing lessons intact. Replace matches also uses the file’s notes, drafts and review dates for overlapping lessons. All unrelated lessons stay as they are.")
	g.txt(text,35,120,1392,142,27,g.PAPER,"body",p)
	var notice = t("Alle anderen Spielstände bleiben unverändert.","All other modes stay unchanged.") if undoing else t("Der vorherige Academy-Stand bleibt zum Rückgängigmachen gespeichert.","The previous Academy profile will be kept for one-step undo.")
	g.txt(notice,35,283,1385,65,23,g.GREEN,"strong",p)
	g.btn(t("Abbrechen","Cancel"),56,705,410,84,back,"ghost",24,null,"exchange_cancel")
	if undoing:
		g.btn(t("Wiederherstellen","Restore previous lessons"),890,705,654,84,restore,"teal",24,null,"exchange_undo")
	else:
		g.btn(t("Nur neue","Add new only"),480,705,507,84,accept.bind(false),"gold" if incoming.added else "off",24,null,"exchange_add")
		g.btn(t("Auch ersetzen","Replace matches too"),1001,705,543,84,accept.bind(true),"teal" if incoming.overlap else "off",24,null,"exchange_replace")

func pick_file(write):
	if g.auto or is_instance_valid(dialog): return
	dialog = FileDialog.new()
	dialog.use_native_dialog = true
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if write else FileDialog.FILE_MODE_OPEN_FILE
	dialog.title = t("Academy speichern","Save Academy") if write else t("Academy laden","Load Academy")
	dialog.filters = PackedStringArray(["*.json ; FLUX Academy"])
	g.add_child(dialog)
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if write: dialog.current_file = "FLUX-Academy-"+Time.get_date_string_from_system()+".json"
	dialog.canceled.connect(close_dialog)
	dialog.file_selected.connect(chosen.bind(write))
	dialog.popup_centered_ratio(0.8)

func close_dialog():
	if is_instance_valid(dialog): dialog.queue_free()
	dialog = null

func chosen(path,write):
	close_dialog()
	if a.view!="transfer" or g.screen!="academy": return
	if write and path.get_extension().is_empty(): path += ".json"
	if path.get_extension().to_lower()!="json":
		show_menu(t("Bitte wähle eine JSON-Datei.","Choose a JSON file.")); return
	if write:
		var name = path.get_file().to_lower()
		if name in ["stand.json","flux.json","flux2.json"]:
			show_menu(t("Bitte behalte deine Spielstanddatei und wähle einen anderen Namen.","Choose a different file name to preserve your game save.")); return
		var text = JSON.stringify(Packet.packet(a.book))
		var f = FileAccess.open(path,FileAccess.WRITE)
		if f:
			f.store_string(text)
			f.flush()
			var ok = f.get_error()==OK
			f.close()
			if ok:
				show_menu(t("Datei gespeichert. Am Handy unter Einstellungen importieren.","File saved. On the phone, import it in Settings."))
				return
		show_menu(t("Speichern fehlgeschlagen. Prüfe den Zielordner.","Unable to save. Check the destination folder."))
		return
	var f = FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>Packet.MAX_BYTES:
		show_menu(t("Datei nicht lesbar oder zu groß.","File unreadable or too large.")); return
	var raw = f.get_as_text()
	f.close()
	receive(raw)

func receive(raw):
	incoming = Packet.parse(a.book,raw)
	if not incoming:
		show_menu(t("Keine gültige Academy-Datei. Wähle den Lektionsexport anstelle des Handy-Backups.","Choose an Academy lesson export. A full phone backup cannot be used here.")); return
	a.draw()

func undo_preview():
	action = "undo"
	a.draw()

func commit(candidate,undoing):
	var old = a.book.progress
	var safety = g.s.get(SAVE_KEY)
	if undoing: g.s.erase(SAVE_KEY)
	else: g.s[SAVE_KEY] = old
	g.s.academy = candidate
	g.save_game()
	if not g.saved_ok:
		g.s.academy = old
		if safety is Dictionary: g.s[SAVE_KEY] = safety
		else: g.s.erase(SAVE_KEY)
		show_menu(t("Speichern fehlgeschlagen. Import verworfen.","Could not save. No changes were applied.")); return
	a.book.progress = candidate
	show_menu(t("Vorheriger Stand wiederhergestellt.","Previous lessons restored.") if undoing else t("Lektionen übernommen.","Lessons imported."))

func accept(replace):
	if not incoming or (not replace and not incoming.added): return
	commit(Packet.merge(a.book.progress,incoming,replace),false)

func restore():
	if not g.s.get(SAVE_KEY) is Dictionary: return
	commit(g.s[SAVE_KEY],true)
