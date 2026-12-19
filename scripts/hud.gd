class_name Hud
extends CanvasLayer
## 모든 UI: 상태, 탄약, 나침반, 미니맵, 퀵핵 카드, 대화, 일시정지, 사이버덱, 사망 화면

const CYAN := Color(0.0, 0.94, 1.0)
const MAG := Color(1.0, 0.16, 0.43)
const YEL := Color(0.99, 0.93, 0.04)
const DIM := Color(0.5, 0.56, 0.7)
const PANEL_BG := Color(0.02, 0.03, 0.08, 0.62)

var player: Player
var world: World
var quest: Quest
var root: Control
# 상태
var hp_fill: ColorRect
var hp_bg: ColorRect
var hp_text: Label
var ram_pips: Array = []
var xp_fill: ColorRect
var xp_bg: ColorRect
var money_l: Label
var lvl_l: Label
# 무기
var wpn_name: Label
var ammo_l: Label
var med_l: Label
var dash_fill: ColorRect
var reload_l: Label
# 나침반
var compass: Control
var comp_items: Array = []
var comp_obj: Label
# 미니맵
var mm_view: SubViewport
var mm_cam: Camera3D
var mm_pool: Array = []
var mm_obj: MeshInstance3D
var obj_t: Label
var obj_d: Label
var obj_dist: Label
# 중앙
var cross: Array = []
var hitmark: Label
var prompt_l: Label
var scan_layer: Control
var scan_card: Panel
var scan_name: Label
var scan_hp: ColorRect
var scan_hacks: Array = []
var scan_hint: Label
var hurt_rect: TextureRect
var toasts: VBoxContainer
# 대화
var dlg: Panel
var dlg_speaker: Label
var dlg_text: Label
var dlg_choices: VBoxContainer
var dlg_cb := Callable()
var dlg_open := false
# 메뉴
var pause_p: Panel
var sheet_p: Panel
var sheet_rows: VBoxContainer
var death_p: Panel
var death_stats: Label
var post: ColorRect
var post_mat: ShaderMaterial
var t := 0.0
var hit_t := 0.0
var slow_v := 0.0


func setup(p: Player, w: World, q: Quest) -> void:
	player = p
	world = w
	quest = q
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_post()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hurt()
	_build_status()
	_build_weapon()
	_build_compass()
	_build_minimap()
	_build_center()
	_build_scan()
	_build_toasts()
	_build_dialog()
	_build_pause()
	_build_sheet()
	_build_death()
	Game.toast.connect(_toast)
	Game.xp_changed.connect(func(): pass)
	p.hit_confirm.connect(_on_hit)
	p.died.connect(_on_died)
	objective_changed()


# ------------------------------------------------------------ 도우미
func _lbl(text: String, size := 16, col := Color.WHITE, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l


func _rect(col: Color, pos: Vector2, size: Vector2, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _panel(size: Vector2, border := CYAN, bg := PANEL_BG) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	p.size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(border.r, border.g, border.b, 0.55)
	sb.set_border_width_all(1)
	sb.border_width_left = 3
	sb.set_corner_radius_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _place(c: Control, preset: int, margin: int = 24) -> void:
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE, margin)


func _btn(text: String, size := Vector2(300, 44)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.BLACK)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.04, 0.06, 0.12, 0.9)
	n.border_color = CYAN
	n.set_border_width_all(1)
	n.border_width_left = 4
	var h := n.duplicate()
	h.bg_color = YEL
	h.border_color = YEL
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", n)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


# ------------------------------------------------------------ 구성
func _build_post() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post.material = post_mat
	cl.add_child(post)


func _build_hurt() -> void:
	hurt_rect = TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 0.05, 0.15, 0.0), Color(1, 0.05, 0.15, 0.7)])
	gt.gradient = g
	gt.width = 256
	gt.height = 256
	hurt_rect.texture = gt
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.stretch_mode = TextureRect.STRETCH_SCALE
	hurt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_rect.modulate.a = 0.0
	root.add_child(hurt_rect)


func _build_status() -> void:
	var p := _panel(Vector2(360, 118))
	root.add_child(p)
	_place(p, Control.PRESET_TOP_LEFT)
	lvl_l = _lbl("LV 1", 16, YEL, p)
	lvl_l.position = Vector2(16, 8)
	money_l = _lbl("₵ 500", 16, YEL, p)
	money_l.position = Vector2(250, 8)
	money_l.size = Vector2(96, 22)
	money_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_bg = _rect(Color(1, 1, 1, 0.1), Vector2(16, 36), Vector2(328, 16), p)
	hp_fill = _rect(CYAN, Vector2(16, 36), Vector2(328, 16), p)
	hp_text = _lbl("100", 13, Color.WHITE, p)
	hp_text.position = Vector2(20, 34)
	var rl := _lbl("RAM", 12, DIM, p)
	rl.position = Vector2(16, 60)
	for i in 12:
		var pip := _rect(CYAN, Vector2(52 + i * 24, 63), Vector2(20, 10), p)
		ram_pips.append(pip)
	xp_bg = _rect(Color(1, 1, 1, 0.1), Vector2(16, 90), Vector2(328, 5), p)
	xp_fill = _rect(YEL, Vector2(16, 90), Vector2(0, 5), p)
	var xl := _lbl("XP", 11, DIM, p)
	xl.position = Vector2(16, 94)


func _build_weapon() -> void:
	var p := _panel(Vector2(300, 118), YEL)
	root.add_child(p)
	_place(p, Control.PRESET_BOTTOM_RIGHT)
	wpn_name = _lbl("", 15, DIM, p)
	wpn_name.position = Vector2(16, 8)
	ammo_l = _lbl("15 / 90", 44, Color.WHITE, p)
	ammo_l.position = Vector2(16, 28)
	reload_l = _lbl("", 14, YEL, p)
	reload_l.position = Vector2(190, 44)
	med_l = _lbl("H  맥스닥 x3", 14, Color(0.3, 1.0, 0.6), p)
	med_l.position = Vector2(16, 90)
	_rect(Color(1, 1, 1, 0.1), Vector2(180, 96), Vector2(104, 5), p)
	dash_fill = _rect(CYAN, Vector2(180, 96), Vector2(104, 5), p)
	var dl := _lbl("E 대시", 11, DIM, p)
	dl.position = Vector2(180, 76)


func _build_compass() -> void:
	compass = Control.new()
	compass.custom_minimum_size = Vector2(560, 30)
	compass.size = Vector2(560, 30)
	compass.clip_contents = true
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(compass)
	_place(compass, Control.PRESET_CENTER_TOP, 18)
	_rect(Color(0.02, 0.03, 0.08, 0.5), Vector2.ZERO, Vector2(560, 30), compass)
	_rect(YEL, Vector2(279, 24), Vector2(2, 6), compass)
	var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	for b in range(0, 360, 15):
		var s: String = names.get(b, "")
		var l := _lbl(s if s != "" else "·", 15 if s != "" else 11, Color.WHITE if s != "" and b % 90 == 0 else DIM, compass)
		l.size = Vector2(40, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		comp_items.append({"b": float(b), "l": l})
	comp_obj = _lbl("◆", 18, YEL, compass)
	comp_obj.size = Vector2(30, 24)
	comp_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_minimap() -> void:
	mm_view = SubViewport.new()
	mm_view.size = Vector2i(256, 256)
	mm_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mm_view.transparent_bg = false
	add_child(mm_view)
	mm_cam = Camera3D.new()
	mm_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	mm_cam.size = 170.0
	mm_cam.cull_mask = World.MINIMAP_LAYER
	mm_cam.far = 400.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mm_cam.environment = env
	mm_view.add_child(mm_cam)
	for i in 24:
		var m := _mm_disc(Color(1.0, 0.15, 0.3), 3.2)
		m.visible = false
		mm_view.add_child(m)
		mm_pool.append(m)
	mm_obj = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(9, 1, 9)
	mm_obj.mesh = bm
	mm_obj.material_override = _mm_mat(YEL)
	mm_obj.rotation.y = PI / 4.0
	mm_obj.layers = World.MINIMAP_LAYER
	mm_view.add_child(mm_obj)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(220, 220)
	holder.size = Vector2(220, 220)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	_place(holder, Control.PRESET_TOP_RIGHT)
	var ring := Panel.new()
	ring.size = Vector2(228, 228)
	ring.position = Vector2(-4, -4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(114)
	ring.add_theme_stylebox_override("panel", sb)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(ring)
	var tr := TextureRect.new()
	tr.texture = mm_view.get_texture()
	tr.size = Vector2(220, 220)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/circle_mask.gdshader")
	tr.material = cm
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tr)
	var arrow := _lbl("▲", 20, CYAN, holder)
	arrow.size = Vector2(30, 30)
	arrow.position = Vector2(95, 94)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 임무 텍스트
	var op := VBoxContainer.new()
	op.custom_minimum_size = Vector2(260, 80)
	op.size = Vector2(260, 80)
	op.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(op)
	_place(op, Control.PRESET_TOP_RIGHT, 24)
	op.position.y += 244
	op.position.x -= 20
	op.alignment = BoxContainer.ALIGNMENT_BEGIN
	obj_t = _lbl("", 18, YEL, op)
	obj_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	obj_d = _lbl("", 14, Color(0.8, 0.85, 0.95), op)
	obj_d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	obj_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_d.custom_minimum_size = Vector2(260, 0)
	obj_dist = _lbl("", 14, CYAN, op)
	obj_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _mm_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func _mm_disc(col: Color, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.scale = Vector3(1, 0.1, 1)
	mi.material_override = _mm_mat(col)
	mi.layers = World.MINIMAP_LAYER
	return mi


func _build_center() -> void:
	for i in 4:
		var r := ColorRect.new()
		r.color = Color(1, 1, 1, 0.85)
		r.size = Vector2(10, 2) if i < 2 else Vector2(2, 10)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
		cross.append(r)
	hitmark = _lbl("✕", 28, Color.WHITE, root)
	hitmark.modulate.a = 0.0
	hitmark.size = Vector2(40, 40)
	hitmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_l = _lbl("", 18, YEL, root)
	prompt_l.size = Vector2(500, 30)
	prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(prompt_l, Control.PRESET_CENTER, 0)
	prompt_l.position.y += 120


func _build_scan() -> void:
	scan_layer = Control.new()
	scan_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	scan_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan_layer.visible = false
	root.add_child(scan_layer)
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.0, 0.25, 0.4, 0.28)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan_layer.add_child(tint)
	var title := _lbl("QUICKHACK", 22, CYAN, scan_layer)
	title.size = Vector2(300, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(title, Control.PRESET_CENTER_TOP, 0)
	title.position.y += 70
	scan_hint = _lbl("", 16, DIM, scan_layer)
	scan_hint.size = Vector2(400, 24)
	scan_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(scan_hint, Control.PRESET_CENTER_TOP, 0)
	scan_hint.position.y += 102
	scan_card = _panel(Vector2(300, 190), CYAN, Color(0.0, 0.06, 0.1, 0.8))
	scan_layer.add_child(scan_card)
	_place(scan_card, Control.PRESET_CENTER_RIGHT, 0)
	scan_card.position += Vector2(-340, 0)
	scan_name = _lbl("", 18, Color.WHITE, scan_card)
	scan_name.position = Vector2(16, 10)
	_rect(Color(1, 1, 1, 0.1), Vector2(16, 40), Vector2(268, 8), scan_card)
	scan_hp = _rect(MAG, Vector2(16, 40), Vector2(268, 8), scan_card)
	var i := 0
	for k in ["short", "burn", "reboot"]:
		var h: Dictionary = Player.HACKS[k]
		var l := _lbl("", 17, Color.WHITE, scan_card)
		l.position = Vector2(16, 62 + i * 40)
		l.size = Vector2(268, 34)
		scan_hacks.append({"k": k, "l": l, "h": h})
		i += 1


func _build_toasts() -> void:
	toasts = VBoxContainer.new()
	toasts.custom_minimum_size = Vector2(380, 160)
	toasts.size = Vector2(380, 160)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)
	_place(toasts, Control.PRESET_TOP_LEFT, 24)
	toasts.position.y += 140


func _build_dialog() -> void:
	dlg = _panel(Vector2(860, 240), YEL, Color(0.02, 0.03, 0.08, 0.88))
	dlg.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg.visible = false
	root.add_child(dlg)
	_place(dlg, Control.PRESET_CENTER_BOTTOM, 50)
	dlg_speaker = _lbl("", 20, YEL, dlg)
	dlg_speaker.position = Vector2(24, 14)
	dlg_text = _lbl("", 19, Color.WHITE, dlg)
	dlg_text.position = Vector2(24, 48)
	dlg_text.size = Vector2(810, 80)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_choices = VBoxContainer.new()
	dlg_choices.position = Vector2(24, 140)
	dlg_choices.size = Vector2(810, 90)
	dlg.add_child(dlg_choices)


func _build_pause() -> void:
	pause_p = _panel(Vector2(520, 420), CYAN, Color(0.02, 0.03, 0.08, 0.92))
	pause_p.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_p.visible = false
	root.add_child(pause_p)
	pause_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var t := _lbl("일시정지", 26, CYAN, pause_p)
	t.position = Vector2(28, 18)
	var keys := _lbl("WASD 이동   Shift 달리기   Space 점프 (공중 한 번 더)\nE 대시   마우스 사격   우클릭 조준   R 재장전\n1 2 3 / 휠 무기 교체   H 맥스닥   F 상호작용\nQ 퀵핵 (누르는 동안 시간 감속, 1 2 3 업로드)\nTab 사이버덱 (능력치)   Esc 일시정지", 15, Color(0.85, 0.9, 1.0), pause_p)
	keys.position = Vector2(28, 66)
	keys.add_theme_constant_override("line_spacing", 8)
	var b1 := _btn("재개")
	pause_p.add_child(b1)
	b1.position = Vector2(28, 270)
	b1.pressed.connect(func(): _set_pause(false))
	var b2 := _btn("처음부터 다시")
	pause_p.add_child(b2)
	b2.position = Vector2(28, 324)
	b2.pressed.connect(_restart)


func _build_sheet() -> void:
	sheet_p = _panel(Vector2(640, 470), YEL, Color(0.02, 0.03, 0.08, 0.94))
	sheet_p.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet_p.visible = false
	root.add_child(sheet_p)
	sheet_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var t := _lbl("사이버덱", 26, YEL, sheet_p)
	t.position = Vector2(28, 18)
	sheet_rows = VBoxContainer.new()
	sheet_rows.position = Vector2(28, 70)
	sheet_rows.size = Vector2(584, 380)
	sheet_rows.add_theme_constant_override("separation", 10)
	sheet_p.add_child(sheet_rows)


func _build_death() -> void:
	death_p = _panel(Vector2(560, 380), MAG, Color(0.04, 0.01, 0.04, 0.9))
	death_p.mouse_filter = Control.MOUSE_FILTER_STOP
	death_p.visible = false
	root.add_child(death_p)
	death_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var t := _lbl("SIGNAL LOST", 44, MAG, death_p)
	t.position = Vector2(28, 22)
	death_stats = _lbl("", 22, Color.WHITE, death_p)
	death_stats.position = Vector2(30, 100)
	death_stats.add_theme_constant_override("line_spacing", 12)
	var b := _btn("재시작", Vector2(300, 48))
	death_p.add_child(b)
	b.position = Vector2(30, 300)
	b.pressed.connect(_restart)


# ------------------------------------------------------------ 동작
func objective_changed() -> void:
	obj_t.text = quest.obj_title
	obj_d.text = quest.obj_desc


func _toast(text: String, col: Color) -> void:
	var l := _lbl(text, 17, col, toasts)
	var tw := l.create_tween()
	tw.tween_interval(2.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	while toasts.get_child_count() > 5:
		toasts.get_child(0).queue_free()
		break


func _on_hit(killed: bool, head: bool) -> void:
	hit_t = 0.18
	hitmark.add_theme_color_override("font_color", MAG if killed else (YEL if head else Color.WHITE))
	Sfx.play("click", -10.0, 1.8)


func _on_died() -> void:
	await get_tree().create_timer(1.6, true, false, true).timeout
	death_stats.text = "처치        %d\n레벨        %d\n크레딧      ₵ %s\n생존 시간   %d:%02d" % [Game.kills, Game.level, str(Game.money), int(Game.play_time) / 60, int(Game.play_time) % 60]
	death_p.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	Game.reset()
	get_tree().reload_current_scene()


func dialog(speaker: String, text: String, choices: Array, cb: Callable) -> void:
	dlg_open = true
	player.controls_locked = true
	dlg_speaker.text = speaker
	dlg_text.text = text
	dlg_cb = cb
	for c in dlg_choices.get_children():
		c.queue_free()
	var i := 0
	for ch in choices:
		var b := _btn("%d   %s" % [i + 1, ch], Vector2(810, 38))
		dlg_choices.add_child(b)
		b.pressed.connect(_pick.bind(i))
		i += 1
	dlg.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui")


func _pick(i: int) -> void:
	Sfx.play("ui", -4.0, 1.2)
	dlg.visible = false
	dlg_open = false
	var cb := dlg_cb
	dlg_cb = Callable()
	if cb.is_valid():
		cb.call(i)
	if not dlg_open:
		player.controls_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_pause(on: bool) -> void:
	get_tree().paused = on
	pause_p.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	Sfx.set_music_duck(on)


func _toggle_sheet() -> void:
	var on := not sheet_p.visible
	sheet_p.visible = on
	get_tree().paused = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if on:
		_refresh_sheet()


func _refresh_sheet() -> void:
	for c in sheet_rows.get_children():
		c.queue_free()
	var head := _lbl("레벨 %d      능력치 포인트 %d      ₵ %d" % [Game.level, Game.points, Game.money], 18, Color.WHITE)
	sheet_rows.add_child(head)
	var info := {
		"body": ["신체", "최대 체력 +14"],
		"gun": ["총기", "무기 피해 +9%"],
		"hack": ["해킹", "최대 RAM +1"],
		"reflex": ["반사", "이동 속도 +5%"],
	}
	for k in ["body", "gun", "hack", "reflex"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var nl := _lbl("%s  %d" % [info[k][0], Game.attr[k]], 20, YEL)
		nl.custom_minimum_size = Vector2(150, 0)
		row.add_child(nl)
		var dl := _lbl(info[k][1], 15, DIM)
		dl.custom_minimum_size = Vector2(250, 0)
		row.add_child(dl)
		var b := _btn("+ 올리기", Vector2(140, 38))
		b.disabled = Game.points <= 0
		b.pressed.connect(func():
			if Game.points > 0:
				Game.points -= 1
				Game.attr[k] += 1
				player.recalc()
				Sfx.play("pickup")
				_refresh_sheet())
		row.add_child(b)
		sheet_rows.add_child(row)
	var tip := _lbl("Tab 으로 닫기", 14, DIM)
	sheet_rows.add_child(tip)


func _unhandled_input(event: InputEvent) -> void:
	if player.dead or dlg_open:
		return
	if event.is_action_pressed("pause") and not sheet_p.visible:
		_set_pause(not pause_p.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("sheet") and not pause_p.visible:
		_toggle_sheet()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not pause_p.visible and not sheet_p.visible and not dlg_open and not death_p.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------ 매 프레임
func _process(delta: float) -> void:
	if player == null:
		return
	t += delta
	_post(delta)
	_status()
	_weapon()
	_compass_update()
	_minimap_update()
	_center_update(delta)
	_scan_update()


func _post(delta: float) -> void:
	post_mat.set_shader_parameter("time_s", fmod(t, 100.0))
	post_mat.set_shader_parameter("hurt", player.fx_hurt)
	var slow := 1.0 if player.scan else 0.0
	slow_v = lerpf(slow_v, slow, 1.0 - exp(-10.0 * delta))
	post_mat.set_shader_parameter("slow", slow_v)
	hurt_rect.modulate.a = clampf(player.fx_hurt, 0.0, 1.0) * 0.9 + (0.45 if player.hp < player.max_hp * 0.25 and not player.dead else 0.0) * (0.6 + 0.4 * sin(t * 6.0))


func _status() -> void:
	var r := clampf(player.hp / player.max_hp, 0.0, 1.0)
	hp_fill.size.x = 328.0 * r
	hp_fill.color = CYAN if r > 0.3 else MAG
	hp_text.text = "%d / %d" % [ceili(player.hp), int(player.max_hp)]
	xp_fill.size.x = 328.0 * clampf(float(Game.xp) / float(Game.xp_needed()), 0.0, 1.0)
	lvl_l.text = "LV %d" % Game.level + ("   + %d 포인트 (Tab)" % Game.points if Game.points > 0 else "")
	money_l.text = "₵ %d" % Game.money
	for i in ram_pips.size():
		var pip: ColorRect = ram_pips[i]
		pip.visible = i < int(player.max_ram)
		pip.color = CYAN if float(i) < player.ram else Color(1, 1, 1, 0.12)


func _weapon() -> void:
	var w: Dictionary = Player.WEAPONS[player.cur_w]
	wpn_name.text = w.name
	ammo_l.text = "%d / %d" % [player.ammo[player.cur_w], player.reserve[player.cur_w]]
	ammo_l.add_theme_color_override("font_color", MAG if player.ammo[player.cur_w] <= 2 else Color.WHITE)
	reload_l.text = "재장전" if player.reload_t > 0.0 else ""
	med_l.text = "H  맥스닥 x%d" % player.medkits
	dash_fill.size.x = 104.0 * (1.0 - clampf(player.dash_cd / 1.8, 0.0, 1.0))


func _compass_update() -> void:
	var heading := rad_to_deg(-player.yaw)
	var w := 560.0
	for it in comp_items:
		var d := wrapf(it.b - heading, -180.0, 180.0)
		var l: Label = it.l
		l.visible = absf(d) < 85.0
		l.position = Vector2(w / 2.0 + d / 90.0 * (w / 2.0) - 20.0, 2.0)
	comp_obj.visible = quest.obj_has
	if quest.obj_has:
		var v := quest.obj_pos - player.global_position
		var b := rad_to_deg(atan2(v.x, -v.z))
		var d := wrapf(b - heading, -180.0, 180.0)
		d = clampf(d, -88.0, 88.0)
		comp_obj.position = Vector2(w / 2.0 + d / 90.0 * (w / 2.0) - 15.0, 2.0)
		obj_dist.text = "%d m" % int(v.length())
	else:
		obj_dist.text = ""


func _minimap_update() -> void:
	var pp := player.global_position
	var fwd := -Basis(Vector3.UP, player.yaw).z
	mm_cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, fwd), Vector3(pp.x, 150.0, pp.z))
	var idx := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if idx >= mm_pool.size():
			break
		var ep: Vector3 = e.global_position
		if e.state == 1 or ep.distance_to(pp) < 70.0:
			var m: MeshInstance3D = mm_pool[idx]
			m.visible = true
			m.global_position = Vector3(ep.x, 120.0, ep.z)
			idx += 1
	for i in range(idx, mm_pool.size()):
		mm_pool[i].visible = false
	mm_obj.visible = quest.obj_has
	if quest.obj_has:
		var o := quest.obj_pos - pp
		o.y = 0.0
		var lim := 74.0
		if o.length() > lim:
			o = o.normalized() * lim
		mm_obj.global_position = Vector3(pp.x + o.x, 130.0, pp.z + o.z)


func _center_update(delta: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var c := vs / 2.0
	var spread := 7.0 + player.velocity.length() * 1.2 + (0.0 if player.aiming else 8.0)
	if player.fire_cd > 0.0:
		spread += 6.0
	var vis := not player.scan and not player.dead and not player.controls_locked
	for i in 4:
		var r: ColorRect = cross[i]
		r.visible = vis
		match i:
			0: r.position = c + Vector2(-spread - 10, -1)
			1: r.position = c + Vector2(spread, -1)
			2: r.position = c + Vector2(-1, -spread - 10)
			3: r.position = c + Vector2(-1, spread)
	hit_t -= delta
	hitmark.position = c - Vector2(20, 20)
	hitmark.modulate.a = clampf(hit_t / 0.18, 0.0, 1.0)
	# 상호작용 안내
	var it := player.nearest_interactable() if not dlg_open and not player.dead else null
	if it:
		prompt_l.text = "[F]  %s  ·  %s" % [it.prompt, it.title]
	else:
		prompt_l.text = ""


func _scan_update() -> void:
	scan_layer.visible = player.scan
	if not player.scan:
		return
	var tgt: Enemy = player.scan_target
	scan_card.visible = tgt != null
	scan_hint.text = "대상을 조준하고 1 2 3 으로 업로드" if tgt == null else ""
	if tgt == null:
		return
	scan_name.text = "%s  LV%d" % [tgt.title, tgt.level]
	scan_hp.size.x = 268.0 * clampf(tgt.hp / tgt.max_hp, 0.0, 1.0)
	for h in scan_hacks:
		var d: Dictionary = h.h
		var l: Label = h.l
		var ok: bool = player.ram >= float(d.cost)
		l.text = "%s   %s      RAM %d" % [d.key, d.name, d.cost]
		l.add_theme_color_override("font_color", Color.WHITE if ok else Color(0.4, 0.45, 0.55))
