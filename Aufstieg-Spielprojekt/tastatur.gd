extends RefCounted

## Each screen builds a fresh tree. Resolve controls on key press so a dialog,
## a disabled option or an off-screen row cannot leave stale focus neighbours.
const ACCEPT=[KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
const ARROWS=[KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]
const PAGE=[KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]
var g
var overlay:Control
var keyboard=false
var frame=Rect2()
var tip=""
var rows=[]

func setup(owner):
	g=owner
	overlay=Control.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.size=Vector2(1600,900)
	overlay.z_index=120
	g.add_child(overlay)
	overlay.draw.connect(draw_ring)
	g.get_viewport().gui_focus_changed.connect(focus_changed)

func owner():
	return g.get_viewport().gui_get_focus_owner()

func remember(e):
	if e is InputEventMouseButton and e.pressed:
		keyboard=false
		refresh()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_TAB or e.keycode in ARROWS or e.keycode in PAGE:
			keyboard=true

func focus_changed(_node):
	refresh()

func refresh():
	var node=owner()
	var rect=Rect2()
	var hint=""
	if keyboard and is_instance_valid(node) and node.is_visible_in_tree():
		rect=node.get_global_rect()
		hint=node.tooltip_text
		var sc=parent_scroll(node)
		if sc:rect=rect.intersection(sc.get_global_rect())
	if rect==frame and tip==hint:return
	frame=rect
	tip=hint
	overlay.queue_redraw()

func draw_ring():
	if not frame.has_area():return
	# Draw above the artwork of image buttons. The dark outer stroke is
	# visible on the yellow start button and the light newspaper page.
	var r=frame.grow(4.)
	overlay.draw_rect(r,g.INK,false,8.)
	overlay.draw_rect(r,g.SUN,false,3.)
	if tip.is_empty():return
	var font=g.face.strong
	var w=font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+30.
	var x=clampf(frame.end.x-w,12.,1588.-w)
	var y=frame.end.y+13.
	if y+43.>890.:y=frame.position.y-56.
	overlay.draw_rect(Rect2(x,y,w,42.),g.INK)
	overlay.draw_string(font,Vector2(x+15.,y+28.),tip,HORIZONTAL_ALIGNMENT_LEFT,-1,19,g.PAPER)

func append_controls(node):
	for child in node.get_children():
		if not child is Control or not child.is_visible_in_tree():continue
		if child is BaseButton or child is Slider or child is LineEdit or child is TextEdit:
			if child.focus_mode==Control.FOCUS_NONE:continue
			if child is BaseButton and child.disabled:continue
			if child is Slider and not child.editable:continue
			rows.append(child)
			continue
		if child is ScrollContainer:
			# Text-only lists also need a keyboard destination. Lists of
			# controls scroll automatically as each row receives focus.
			var count=rows.size()
			append_controls(child)
			if count==rows.size():rows.append(child)
		else:append_controls(child)

func controls():
	rows=[]
	append_controls(g.stage)
	if g.screen=="home":
		for key in ["landscape","season","route","language","quick","sound","options"]:
			var b=g.hooks.get(key)
			if b in rows:
				rows.erase(b)
				rows.append(b)
	return rows

func parent_scroll(node):
	var p=node.get_parent()
	while p and p!=g:
		if p is ScrollContainer:return p
		p=p.get_parent()
	return null

func initial():
	var key={"display":"native","updates":"check","training":"train_start","close_training":"back","training_result":"train_new","home":"sprint","games":"flight","options":"opt0","setup":"subject0","results":"sprint","study":"timing","reset_run":"back"}.get(g.screen,"")
	if g.screen=="sprint":
		if g.runner.paused:key="resume"
		elif g.runner.phase=="choice":key="gate"+str(g.runner.selected)
		elif g.runner.phase=="feedback":key="next_gate"
		else:key="launch"
	elif g.screen=="flight":
		key="resume" if g.activities.flight.paused else ("submit" if g.hooks.has("submit") else "start")
	elif g.screen=="press" and g.hooks.has("choice0"):key="choice0"
	elif g.screen=="radio":key="reply0" if g.hooks.has("reply0") else "part0"
	elif g.screen=="market":key="price0"
	elif g.screen=="play":
		for i in g.choice_order():
			if g.hooks.get("a"+str(i)) in rows:
				key="a"+str(i)
				break
	elif g.screen=="flux":
		key="flux_start" if g.flux.menu in ["levels","infinite"] else ("flux_next" if g.flux.menu in ["result","survived"] else "flux_back")
	elif g.screen=="chase":key="flux_resume" if g.runner.paused else "flux_next"
	var preferred=g.hooks.get(key)
	return preferred if preferred in rows else rows[0]

func select(node):
	if not is_instance_valid(node) or not node.is_visible_in_tree():return
	keyboard=true
	node.grab_focus()
	if parent_scroll(node):
		ensure_visible(node)
		ensure_visible.call_deferred(node)
	refresh()

func ensure_visible(node):
	if not is_instance_valid(node) or owner()!=node:return
	var sc=parent_scroll(node)
	if not sc:return
	# The container may still have the previous frame's child positions
	# when several Tab or repeat events arrive together. Use content space.
	var origin=sc.get_child(0)
	var top=node.global_position.y-origin.global_position.y
	var end=top+node.size.y
	if top<sc.scroll_vertical+11.:sc.scroll_vertical=maxi(0,floori(top)-11)
	elif end>sc.scroll_vertical+sc.size.y-11.:sc.scroll_vertical=ceili(end-sc.size.y)+11
	refresh.call_deferred()

func cycle(at,reverse):
	if at not in rows:return rows.back() if reverse else initial()
	return rows[posmod(rows.find(at)+(-1 if reverse else 1),rows.size())]

func neighbour(at,code):
	if at not in rows:return initial()
	var axis=Vector2.LEFT if code==KEY_LEFT else Vector2.RIGHT
	if code==KEY_UP:axis=Vector2.UP
	elif code==KEY_DOWN:axis=Vector2.DOWN
	var side=axis.orthogonal()
	var a=at.get_global_rect()
	var best=null
	var lowest=INF
	for b in rows:
		if b==at:continue
		var rect=b.get_global_rect()
		var delta=rect.get_center()-a.get_center()
		var forward=delta.dot(axis)
		var across=absf(delta.dot(side))
		if forward<3.:continue
		var half=(a.size+rect.size)*.5
		var gap=forward-absf(half.dot(axis))
		var miss=maxf(0.,across-absf(half.dot(side)))
		if gap< -3. and across>forward:continue
		var cost=maxf(0.,gap)+forward*.27+across*.42+miss*2.7
		if cost<lowest:
			lowest=cost
			best=b
	if best:return best
	return cycle(at,code in [KEY_LEFT,KEY_UP])

func scroll(sc,code):
	var delta=roundi(sc.size.y*.82)
	match code:
		KEY_UP:sc.scroll_vertical-=62
		KEY_DOWN:sc.scroll_vertical+=62
		KEY_PAGEUP:sc.scroll_vertical-=delta
		KEY_PAGEDOWN:sc.scroll_vertical+=delta
		KEY_HOME:sc.scroll_vertical=0
		KEY_END:sc.scroll_vertical=ceili(sc.get_v_scroll_bar().max_value)
	select(sc)

func activate(button):
	if button.disabled:return
	var old=g.stage
	var key=g.hooks.find_key(button)
	var screen=g.screen
	var pos=button.global_position
	var sc=parent_scroll(button)
	var offset=sc.scroll_vertical if sc else 0
	var local=button.position
	button.pressed.emit()
	# Redrawing a toggle, price or setting should keep the cursor on it.
	# Never carry the previous selection into a different page or question.
	if g.stage==old or screen!=g.screen or g.timing.paused or owner()!=null:return
	if screen=="press" and key=="tip":
		var cursor="word"+str(g.activities.press.cursor)
		if cursor in g.hooks:select(g.hooks[cursor])
		return
	if screen in ["radio","press","play","flight","sprint"] and key!=null:
		if str(key).begins_with("reply") or str(key).begins_with("word") or str(key).begins_with("a") and str(key).length()==2:return
	if key!=null and key in g.hooks:
		var b=g.hooks[key]
		if b.disabled or not b.is_visible_in_tree():return
		var next=parent_scroll(b)
		if next and sc and b.position.is_equal_approx(local):
			next.set_deferred("scroll_vertical",offset)
			select(b)
		elif pos.distance_to(b.global_position)<6.:select(b)
		return
	if key==null:
		for b in controls():
			if b is BaseButton and pos.distance_to(b.global_position)<4.:
				select(b)
				return

func playing_with_arrows(code):
	if g.screen=="flight" and g.activities.flight.menu=="relay":
		return g.activities.flight.relay.state=="review" and code in [KEY_LEFT,KEY_RIGHT]
	if g.screen in ["sprint","chase"] and not g.runner.paused:
		return g.runner.phase in ["ready","run","choice","launch","finish"]
	if g.screen=="market" and g.activities.market.selected<0:
		return g.activities.market.a.phase=="open" and code in [KEY_LEFT,KEY_RIGHT]
	if g.screen=="press":
		var a=g.activities.press
		return a.state=="read" and a.selected<0 and code in [KEY_LEFT,KEY_RIGHT]
	return false

func input(e):
	if not (e is InputEventKey and e.pressed):return false
	var code=e.keycode
	var at=owner()
	var editor=at is LineEdit or at is TextEdit
	if code==KEY_TAB:
		if e.echo:return true
		if g.screen in ["sprint","chase"] and not g.runner.paused and g.runner.phase in ["run","launch"]:
			g.pause_sprint()
			at=null
		if not controls().is_empty():select(cycle(at,e.shift_pressed))
		return true
	if editor:
		if code==KEY_ESCAPE and g.screen!="sprint":
			at.release_focus()
			refresh()
			return true
		return false
	if at is Slider and code in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		if code==KEY_HOME:at.value=at.min_value
		elif code==KEY_END:at.value=at.max_value
		else:at.value+=at.step*(-1 if code==KEY_LEFT else 1)
		return true
	if code in PAGE:
		var sc=at if at is ScrollContainer else (parent_scroll(at) if at else null)
		var list=controls()
		if not sc:
			for n in list:
				sc=n if n is ScrollContainer else parent_scroll(n)
				if sc:break
		if sc:scroll(sc,code)
		elif not list.is_empty():select(list[0] if code in [KEY_HOME,KEY_PAGEUP] else list.back())
		return true
	if code in ARROWS:
		if at==null and playing_with_arrows(code):return false
		if at is ScrollContainer and code in [KEY_UP,KEY_DOWN]:
			scroll(at,code)
		elif not controls().is_empty():select(neighbour(at,code))
		return true
	if keyboard and at is BaseButton and code in ACCEPT:
		if not e.echo:activate(at)
		return true
	if at and g.screen in ["sprint","press","market","flight","radio"] and (code in [KEY_A,KEY_D] or (code>=KEY_0 and code<=KEY_9) or (code>=KEY_KP_0 and code<=KEY_KP_9)):
		at.release_focus()
		refresh()
	return false
