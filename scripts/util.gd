class_name Util
extends RefCounted
## 재질, 인체 모형, 이펙트 도구

const C_CYAN := Color(0.0, 0.94, 1.0)
const C_MAG := Color(1.0, 0.16, 0.43)
const C_YEL := Color(0.99, 0.93, 0.04)
const C_ORG := Color(1.0, 0.54, 0.12)
const C_VIO := Color(0.65, 0.3, 1.0)
const C_GRN := Color(0.22, 1.0, 0.61)
const NEON := [C_CYAN, C_MAG, C_YEL, C_VIO, C_ORG, C_GRN]

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load("res://fonts/Pretendard-Bold.otf")
	return _font


static func mat(col: Color, metal := 0.5, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


static func glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi


static func solid_box(parent: Node, size: Vector3, pos: Vector3, material: Material, rot_y := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	body.add_child(mi)
	parent.add_child(body)
	return body


static func label3d(text: String, col: Color, px := 0.02, size := 96, outline := 14) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = outline
	l.outline_modulate = Color(0.02, 0.0, 0.05, 1)
	l.shaded = false
	l.double_sided = true
	return l


## 인체 모형. 반환: {root, legL, legR, armL, armR, head, torso, muzzle, mats(Array)}
static func humanoid(cloth: Color, glow_col: Color, height := 1.8, energy := 3.0) -> Dictionary:
	var s := height / 1.8
	var root := Node3D.new()
	var cloth_m := mat(cloth, 0.6, 0.45)
	var skin_m := mat(Color(0.55, 0.42, 0.38), 0.1, 0.7)
	var glow_m := glow(glow_col, energy)
	var d := {"root": root, "mats": [glow_m]}
	var legs := []
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.16 * sx * s, 0.92 * s, 0)
		root.add_child(leg)
		box(leg, Vector3(0.2, 0.92, 0.24) * s, Vector3(0, -0.46 * s, 0), cloth_m)
		box(leg, Vector3(0.21, 0.05, 0.25) * s, Vector3(0, -0.2 * s, 0), glow_m)
		legs.append(leg)
	d["legL"] = legs[0]
	d["legR"] = legs[1]
	var torso := Node3D.new()
	torso.position = Vector3(0, 0.92 * s, 0)
	root.add_child(torso)
	box(torso, Vector3(0.58, 0.62, 0.32) * s, Vector3(0, 0.34 * s, 0), cloth_m)
	box(torso, Vector3(0.6, 0.05, 0.34) * s, Vector3(0, 0.5 * s, 0), glow_m)
	box(torso, Vector3(0.06, 0.5, 0.02) * s, Vector3(0.18 * s, 0.34 * s, 0.17 * s), glow_m)
	d["torso"] = torso
	var head := Node3D.new()
	head.position = Vector3(0, 0.74 * s, 0)
	torso.add_child(head)
	var hm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15 * s
	sm.height = 0.3 * s
	hm.mesh = sm
	hm.material_override = skin_m
	hm.position = Vector3(0, 0.15 * s, 0)
	head.add_child(hm)
	box(head, Vector3(0.26, 0.07, 0.12) * s, Vector3(0, 0.17 * s, -0.12 * s), glow_m)
	d["head"] = head
	var arms := []
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.37 * sx * s, 0.62 * s, 0)
		torso.add_child(arm)
		box(arm, Vector3(0.14, 0.58, 0.16) * s, Vector3(0, -0.27 * s, 0), cloth_m)
		arms.append(arm)
	d["armL"] = arms[0]
	d["armR"] = arms[1]
	# 총: 오른팔 끝
	var gun := box(arms[1], Vector3(0.09, 0.12, 0.5) * s, Vector3(0, -0.5 * s, -0.22 * s), mat(Color(0.08, 0.08, 0.12), 0.9, 0.3))
	box(gun, Vector3(0.1, 0.03, 0.3) * s, Vector3(0, 0.07 * s, -0.02), glow_m)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0, -0.3 * s)
	gun.add_child(muzzle)
	d["muzzle"] = muzzle
	return d


static func burst(parent: Node, pos: Vector3, col: Color, amount := 14, speed := 6.0, life := 0.5, size := 0.07) -> void:
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size, size)
	p.mesh = bm
	p.material_override = glow(col, 4.0)
	p.top_level = true
	parent.add_child(p)
	p.global_position = pos
	p.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


static func flash_light(parent: Node, pos: Vector3, col: Color, energy := 4.0, rng := 10.0, dur := 0.08) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.top_level = true
	parent.add_child(l)
	l.global_position = pos
	l.get_tree().create_timer(dur, true, false, true).timeout.connect(l.queue_free)


static func tracer(parent: Node, a: Vector3, b: Vector3, col: Color, thick := 0.025, dur := 0.06) -> void:
	var len := a.distance_to(b)
	if len < 0.1:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = thick
	cm.bottom_radius = thick
	cm.height = len
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = glow(col, 6.0)
	mi.top_level = true
	parent.add_child(mi)
	var mid := (a + b) * 0.5
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	var basis := Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, PI / 2.0)
	mi.global_transform = Transform3D(basis, mid)
	mi.get_tree().create_timer(dur, true, false, true).timeout.connect(mi.queue_free)


static func float_text(parent: Node, pos: Vector3, text: String, col: Color, size := 80) -> void:
	var l := label3d(text, col, 0.012, size, 10)
	l.no_depth_test = true
	l.top_level = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", pos.y + 1.4, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)
