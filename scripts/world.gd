class_name World
extends Node3D
## 절차적 사이버펑크 도시: 도로망, 빌딩, 네온, 교통, 인파, 거점

const GRID := 4                 # 블록 -4..4 (9x9)
const PITCH := 76.0
const ROAD := 18.0
const BLOCK := PITCH - ROAD
const LOT := 25.0
const MINIMAP_LAYER := 2

var rng := RandomNumberGenerator.new()
var spawn_point := Vector3(0, 0, 26)
var fixer_pos := Vector3(0, 0, -2)
var camp_center := Vector3(PITCH * 2, 0, 0)
var lair_center := Vector3(-PITCH * 3, 0, -PITCH * 2)
var spire_pos := Vector3(PITCH * 2, 0, PITCH * 3)
var cars: Array = []
var flyers: Array = []
var walkers: Array = []
var _bmats: Array = []
var _building_shader: Shader
var _special := {}
var _pool_tex: Texture2D


func build() -> void:
	rng.seed = 2087
	_building_shader = load("res://shaders/building.gdshader")
	for i in 6:
		var m := ShaderMaterial.new()
		m.shader = _building_shader
		m.set_shader_parameter("seed", float(i) * 3.1 + 1.0)
		m.set_shader_parameter("density", [0.34, 0.42, 0.5, 0.38, 0.46, 0.3][i])
		m.set_shader_parameter("tint", [Color(0.05, 0.06, 0.11), Color(0.07, 0.06, 0.1), Color(0.04, 0.07, 0.1), Color(0.08, 0.07, 0.12), Color(0.05, 0.05, 0.09), Color(0.06, 0.08, 0.12)][i])
		_bmats.append(m)
	_special = {Vector2i(0, 0): "plaza", Vector2i(2, 0): "camp", Vector2i(-3, -2): "lair", Vector2i(2, 3): "spire"}
	_environment()
	_ground()
	_blocks()
	_plaza()
	_camp()
	_lair()
	_spire()
	_lights()
	_traffic()
	_walkers()
	_minimap_base()


func _process(delta: float) -> void:
	for c in cars:
		var n: Node3D = c.node
		n.position += c.dir * c.speed * delta
		if absf(n.position.x) > 360.0 or absf(n.position.z) > 360.0:
			n.position -= c.dir * 720.0
	for f in flyers:
		var n: Node3D = f.node
		n.position += f.dir * f.speed * delta
		if absf(n.position.x) > 420.0 or absf(n.position.z) > 420.0:
			n.position -= f.dir * 840.0
	for w in walkers:
		var n: Node3D = w.node
		n.position += w.dir * w.speed * delta
		w.t += delta
		n.position.y = absf(sin(w.t * 7.0)) * 0.04
		if absf(n.position.x) > 330.0 or absf(n.position.z) > 330.0:
			w.dir = -w.dir
			n.rotation.y += PI


# ---------------------------------------------------------------- 환경
func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.02, 0.01, 0.09)
	sm.sky_horizon_color = Color(0.34, 0.08, 0.32)
	sm.ground_horizon_color = Color(0.22, 0.05, 0.22)
	sm.ground_bottom_color = Color(0.01, 0.0, 0.03)
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.22, 0.55)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_strength = 1.1
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 2.0
	env.ssao_intensity = 2.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.07, 0.3)
	env.fog_density = 0.0032
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.011
	env.volumetric_fog_albedo = Color(0.6, 0.4, 0.95)
	env.volumetric_fog_length = 85.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.18
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.42, 0.95)
	moon.light_energy = 0.5
	moon.rotation_degrees = Vector3(-48, -28, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 130.0
	add_child(moon)
	# 거대한 달
	var mm := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 70.0
	sp.height = 140.0
	mm.mesh = sp
	var mmat := Util.glow(Color(1.0, 0.3, 0.55), 2.2)
	mmat.disable_fog = true
	mm.material_override = mmat
	mm.position = Vector3(-330, 210, -560)
	mm.layers = 1
	add_child(mm)


func _ground() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1000, 2, 1000)
	cs.shape = bs
	cs.position.y = -1.0
	body.add_child(cs)
	add_child(body)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	var nt := NoiseTexture2D.new()
	nt.noise = noise
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(0.06, 0.06, 0.06), Color(0.1, 0.1, 0.1), Color(0.75, 0.75, 0.75)])
	nt.color_ramp = grad
	var rm := Util.mat(Color(0.075, 0.08, 0.11), 0.5, 1.0)
	rm.roughness_texture = nt
	rm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	rm.uv1_scale = Vector3(20, 20, 1)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 1000)
	mi.mesh = pm
	mi.material_override = rm
	mi.layers = 1
	add_child(mi)
	var ov := MeshInstance3D.new()
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(1000, 1000)
	ov.mesh = pm2
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/ground.gdshader")
	sh.set_shader_parameter("pitch", PITCH)
	sh.set_shader_parameter("road", ROAD)
	ov.material_override = sh
	ov.position.y = 0.03
	ov.layers = 1
	add_child(ov)


# ---------------------------------------------------------------- 건물
func _blocks() -> void:
	var holo_idx := 0
	for i in range(-GRID, GRID + 1):
		for j in range(-GRID, GRID + 1):
			var key := Vector2i(i, j)
			if _special.has(key):
				continue
			var center := Vector3(i * PITCH, 0, j * PITCH)
			var dist := Vector2(i, j).length()
			var merged := rng.randf() < 0.18
			if merged:
				var h := rng.randf_range(35, 70) + maxf(0.0, 5.0 - dist) * rng.randf_range(10, 22)
				_building(center, Vector2(BLOCK - 6, BLOCK - 6), h, Vector2i(0, 0), 1.0)
			else:
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						var h := rng.randf_range(24, 58) + maxf(0.0, 5.0 - dist) * rng.randf_range(8, 24)
						var c := center + Vector3(sx * (LOT / 2.0 + 2.0), 0, sz * (LOT / 2.0 + 2.0))
						_building(c, Vector2(LOT, LOT), h, Vector2i(int(sx), int(sz)), 0.0)
			if (i + j) % 3 == 0 and holo_idx < 10:
				_holo_ad(center + Vector3(0, rng.randf_range(28, 46), BLOCK / 2.0 - 2.5), holo_idx)
				holo_idx += 1


func _building(center: Vector3, size: Vector2, h: float, side: Vector2i, merged: float) -> void:
	var mat: ShaderMaterial = _bmats[rng.randi() % _bmats.size()]
	var body := Util.solid_box(self, Vector3(size.x, h, size.y), center + Vector3(0, h / 2.0, 0), mat)
	body.get_child(1).layers = 1
	# 상단 단
	var top_h := 0.0
	if h > 40.0 and rng.randf() < 0.7:
		top_h = h * rng.randf_range(0.18, 0.4)
		var ts := Vector2(size.x * 0.66, size.y * 0.66)
		Util.solid_box(self, Vector3(ts.x, top_h, ts.y), center + Vector3(0, h + top_h / 2.0, 0), mat)
	var total := h + top_h
	# 모서리 네온 기둥
	if rng.randf() < 0.4:
		var col: Color = Util.NEON[rng.randi() % Util.NEON.size()]
		var em := Util.glow(col, 3.2)
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				if rng.randf() < 0.5:
					Util.box(self, Vector3(0.45, total, 0.45), center + Vector3(cx * (size.x / 2.0 + 0.1), total / 2.0, cz * (size.y / 2.0 + 0.1)), em)
	# 옥상 안테나와 경고등
	if total > 50.0 and rng.randf() < 0.8:
		var ant := Util.box(self, Vector3(0.3, 14, 0.3), center + Vector3(rng.randf_range(-4, 4), total + 7, rng.randf_range(-4, 4)), Util.mat(Color(0.1, 0.1, 0.14)))
		var red := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		red.mesh = sm
		red.material_override = Util.glow(Color(1, 0.1, 0.12), 5.0)
		red.position = Vector3(0, 7.2, 0)
		ant.add_child(red)
	# 간판
	if merged > 0.5 or (side.x != 0 and rng.randf() < 0.55):
		_sign_for(center, size, side, total)
	# 미니맵 풋프린트
	_minimap_quad(center, size, Color(0.07, 0.2, 0.34))


func _sign_for(center: Vector3, size: Vector2, side: Vector2i, h: float) -> void:
	var faces: Array = []
	if side.x >= 0:
		faces.append(Vector3(1, 0, 0))
	if side.x <= 0:
		faces.append(Vector3(-1, 0, 0))
	if side.y >= 0:
		faces.append(Vector3(0, 0, 1))
	if side.y <= 0:
		faces.append(Vector3(0, 0, -1))
	var f: Vector3 = faces[rng.randi() % faces.size()]
	var texts := ["네온 라멘", "사이버웨어 24H", "CHROME", "NIGHT MARKET", "넷러너 바", "NO FUTURE", "DATA PORT", "사이보그 클리닉", "SYNTH", "무기상 · 총기", "HOTEL 2087", "마약 약국", "BLADE", "OVERDRIVE", "크롬 레인"]
	var col: Color = Util.NEON[rng.randi() % Util.NEON.size()]
	var big := Color(col.r * 2.6, col.g * 2.6, col.b * 2.6)
	var l := Util.label3d(texts[rng.randi() % texts.size()], big, 0.045, 110, 18)
	var along := rng.randf_range(-size.x * 0.25, size.x * 0.25)
	var y := rng.randf_range(7.0, minf(h - 4.0, 30.0))
	var vertical := rng.randf() < 0.3
	if vertical:
		l.text = "\n".join(Array(l.text.split("")).slice(0, 4))
		l.pixel_size = 0.05
	var out := center + Vector3(f.x * (size.x / 2.0 + 0.2), y, f.z * (size.y / 2.0 + 0.2))
	if absf(f.x) > 0.5:
		out.z += along
		l.rotation.y = PI / 2.0 * signf(f.x)
	else:
		out.x += along
		l.rotation.y = 0.0 if f.z > 0 else PI
	l.position = out
	add_child(l)
	# 간판 뒤 발광 패널
	var panel := Util.box(self, Vector3(0.4, 0.4, 0.4), out, Util.glow(col, 0.0))
	panel.visible = false


func _holo_ad(pos: Vector3, idx: int) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(rng.randf_range(16, 26), rng.randf_range(10, 16))
	mi.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/holo.gdshader")
	var a: Color = Util.NEON[idx % Util.NEON.size()]
	var b: Color = Util.NEON[(idx + 2) % Util.NEON.size()]
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("seed", float(idx))
	m.set_shader_parameter("energy", 2.2)
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rng.randi_range(0, 3) * PI / 2.0
	mi.layers = 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- 거점
func _plaza() -> void:
	var c := Vector3.ZERO
	# 바닥 패널과 링
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 9.0
	tm.outer_radius = 9.3
	ring.mesh = tm
	ring.material_override = Util.glow(Util.C_CYAN, 3.0)
	ring.position = Vector3(0, 0.1, 0)
	add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 9.0
	cm.bottom_radius = 9.0
	cm.height = 0.1
	disc.mesh = cm
	disc.material_override = Util.mat(Color(0.03, 0.06, 0.1), 0.9, 0.08)
	disc.position = Vector3(0, 0.06, 0)
	add_child(disc)
	# 홀로 기둥
	var pillar := Util.box(self, Vector3(1.2, 9, 1.2), Vector3(0, 4.5, -14), Util.mat(Color(0.05, 0.05, 0.1), 0.9, 0.25))
	_holo_ad(Vector3(0, 12.5, -14), 3)
	# 벤치와 가로등 느낌의 네온 화분
	for k in 8:
		var a := k * TAU / 8.0
		var p := Vector3(cos(a) * 15.0, 0.0, sin(a) * 15.0)
		Util.solid_box(self, Vector3(2.6, 0.8, 1.0), p + Vector3(0, 0.4, 0), Util.mat(Color(0.1, 0.1, 0.16), 0.5, 0.5), -a + PI / 2.0)
		Util.box(self, Vector3(2.4, 0.06, 0.06), p + Vector3(0, 0.85, 0), Util.glow(Util.NEON[k % 6], 3.0)).rotation.y = -a + PI / 2.0
	# 컨테이너 상점
	for k in 3:
		var p := Vector3(-24 + k * 3.6, 0, -24)
		Util.solid_box(self, Vector3(3.2, 3.2, 6.0), p + Vector3(0, 1.6, 0), Util.mat(Color(0.12, 0.08, 0.16), 0.7, 0.4))
		Util.box(self, Vector3(3.3, 0.2, 5.8), p + Vector3(0, 3.3, 0), Util.glow(Util.NEON[k], 3.0))
	_minimap_quad(Vector3.ZERO, Vector2(BLOCK - 4, BLOCK - 4), Color(0.05, 0.14, 0.2))


func _camp() -> void:
	var c := camp_center
	var wall_m := Util.mat(Color(0.14, 0.1, 0.12), 0.7, 0.5)
	var warn := Util.glow(Util.C_MAG, 2.5)
	var half := 22.0
	# 울타리: 북, 남은 전체, 서/동은 문 틈을 둔다
	Util.solid_box(self, Vector3(half * 2, 4, 0.6), c + Vector3(0, 2, -half), wall_m)
	Util.solid_box(self, Vector3(half * 2, 4, 0.6), c + Vector3(0, 2, half), wall_m)
	Util.solid_box(self, Vector3(0.6, 4, half * 2 - 16), c + Vector3(half, 2, -8), wall_m)
	Util.solid_box(self, Vector3(0.6, 4, half * 2 - 16), c + Vector3(-half, 2, -8), wall_m)
	for sgn in [-1.0, 1.0]:
		Util.box(self, Vector3(half * 2, 0.2, 0.2), c + Vector3(0, 4.1, sgn * half), warn)
	# 컨테이너와 드럼통
	var cols := [Color(0.3, 0.06, 0.12), Color(0.08, 0.16, 0.24), Color(0.22, 0.14, 0.05), Color(0.12, 0.2, 0.12)]
	for k in 8:
		var p := c + Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16))
		if p.distance_to(c) < 6.0:
			continue
		Util.solid_box(self, Vector3(6, 2.6, 2.4), p + Vector3(0, 1.3, 0), Util.mat(cols[k % 4], 0.6, 0.5), rng.randf_range(0, PI))
	for k in 6:
		var p := c + Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(-18, 18))
		var drum := Util.solid_box(self, Vector3(0.9, 1.1, 0.9), p + Vector3(0, 0.55, 0), Util.mat(Color(0.2, 0.05, 0.05), 0.6, 0.4))
		var fire := OmniLight3D.new()
		fire.light_color = Util.C_ORG
		fire.light_energy = 3.0
		fire.omni_range = 11.0
		fire.position = Vector3(0, 1.8, 0)
		drum.add_child(fire)
		Util.box(drum, Vector3(0.7, 0.1, 0.7), Vector3(0, 0.6, 0), Util.glow(Util.C_ORG, 5.0))
	var l := Util.label3d("재칼 구역", Color(2.6, 0.4, 1.0), 0.06, 110, 18)
	l.position = c + Vector3(0, 7, half + 0.5)
	add_child(l)
	_minimap_quad(c, Vector2(half * 2, half * 2), Color(0.3, 0.08, 0.14))


func _lair() -> void:
	var c := lair_center
	var wall_m := Util.mat(Color(0.1, 0.07, 0.1), 0.8, 0.45)
	var half := 24.0
	for s in [Vector3(0, 0, -half), Vector3(0, 0, half)]:
		Util.solid_box(self, Vector3(half * 2, 9, 1.0), c + s + Vector3(0, 4.5, 0), wall_m)
	Util.solid_box(self, Vector3(1.0, 9, half * 2), c + Vector3(-half, 4.5, 0), wall_m)
	Util.solid_box(self, Vector3(1.0, 9, half * 2 - 18), c + Vector3(half, 4.5, -9), wall_m)
	for k in 6:
		var a := k * TAU / 6.0
		var p := c + Vector3(cos(a) * 12, 0, sin(a) * 12)
		Util.solid_box(self, Vector3(1.4, 9, 1.4), p + Vector3(0, 4.5, 0), Util.mat(Color(0.12, 0.08, 0.14), 0.8, 0.3))
		Util.box(self, Vector3(1.5, 0.3, 1.5), p + Vector3(0, 0.6, 0), Util.glow(Util.C_MAG, 4.0))
		Util.box(self, Vector3(1.5, 0.3, 1.5), p + Vector3(0, 8.6, 0), Util.glow(Util.C_ORG, 4.0))
	var arena := Util.box(self, Vector3(18, 0.05, 18), c + Vector3(0, 0.1, 0), Util.glow(Color(1.0, 0.1, 0.15), 0.9))
	var red := OmniLight3D.new()
	red.light_color = Color(1, 0.1, 0.2)
	red.light_energy = 6.0
	red.omni_range = 40.0
	red.position = c + Vector3(0, 6, 0)
	add_child(red)
	var l := Util.label3d("광인 K-9", Color(3.0, 0.3, 0.4), 0.07, 120, 20)
	l.position = c + Vector3(half + 0.7, 6.5, -9)
	l.rotation.y = PI / 2.0
	add_child(l)
	_minimap_quad(c, Vector2(half * 2, half * 2), Color(0.3, 0.06, 0.1))


func _spire() -> void:
	var c := spire_pos
	var shader_m: ShaderMaterial = _bmats[1]
	var body := StaticBody3D.new()
	body.position = c
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 12
	sh.height = 300
	cs.shape = sh
	cs.position.y = 150
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.0
	cm.bottom_radius = 13.0
	cm.height = 300.0
	cm.radial_segments = 6
	mi.mesh = cm
	mi.material_override = shader_m
	mi.position.y = 150
	body.add_child(mi)
	add_child(body)
	for k in 5:
		var tor := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 14.0 - k * 1.5
		tm.outer_radius = 14.6 - k * 1.5
		tor.mesh = tm
		tor.material_override = Util.glow(Util.NEON[k % 6], 3.5)
		tor.position = c + Vector3(0, 60 + k * 45, 0)
		add_child(tor)
	var l := Util.label3d("CHROME\nCITY", Color(3.0, 0.5, 2.0), 0.4, 120, 20)
	l.position = c + Vector3(0, 280, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = false
	add_child(l)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.4
	bm.bottom_radius = 0.4
	bm.height = 500
	beam.mesh = bm
	beam.material_override = Util.glow(Util.C_CYAN, 2.0)
	beam.position = c + Vector3(0, 550, 0)
	add_child(beam)
	_minimap_quad(c, Vector2(BLOCK - 6, BLOCK - 6), Color(0.1, 0.2, 0.4))


# ---------------------------------------------------------------- 조명과 거리
func _lights() -> void:
	var count := 0
	for i in range(-GRID - 1, GRID + 1):
		for j in range(-GRID - 1, GRID + 1):
			if (i + j * 3 + 100) % 2 != 0 and count > 28:
				continue
			var l := OmniLight3D.new()
			l.light_color = Util.NEON[rng.randi() % Util.NEON.size()]
			l.light_energy = 3.2
			l.omni_range = 40.0
			l.position = Vector3((i + 0.5) * PITCH, 7.0, (j + 0.5) * PITCH)
			add_child(l)
			count += 1
			# 신호등/가로등 기둥
			var post := Util.box(self, Vector3(0.3, 9, 0.3), l.position + Vector3(ROAD / 2.0 - 1.0, -2.5, ROAD / 2.0 - 1.0), Util.mat(Color(0.08, 0.08, 0.12), 0.8, 0.3))
			Util.box(post, Vector3(1.4, 0.25, 0.25), Vector3(-0.7, 4.4, 0), Util.glow(l.light_color, 5.0))
	# 도로변 가로등 (불빛 없이 발광체만)
	for i in range(-GRID - 1, GRID + 1):
		for k in range(-9, 10):
			var z := k * 38.0 + 19.0
			var x := (i + 0.5) * PITCH + (ROAD / 2.0 - 0.6)
			if absf(fmod(absf(z), PITCH) - PITCH / 2.0) < ROAD / 2.0 + 2.0:
				continue
			var col: Color = Util.NEON[(i + k + 10) % 3]
			var p := Util.box(self, Vector3(0.18, 8, 0.18), Vector3(x, 4, z), Util.mat(Color(0.08, 0.08, 0.12), 0.8, 0.3))
			Util.box(p, Vector3(1.0, 0.18, 0.4), Vector3(-0.5, 3.9, 0), Util.glow(col, 4.0))
			_pool(Vector3(x - 3.0, 0.05, z), col, 16.0, 0.5)


func _pool(pos: Vector3, col: Color, size: float, alpha: float) -> void:
	if _pool_tex == null:
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		gt.gradient = g
		gt.width = 128
		gt.height = 128
		_pool_tex = gt
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _pool_tex
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.disable_fog = true
	mi.material_override = m
	mi.rotation.x = -PI / 2.0
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _minimap_quad(center: Vector3, size: Vector2, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	mi.material_override = m
	mi.rotation.x = -PI / 2.0
	mi.position = Vector3(center.x, 100.0, center.z)
	mi.layers = MINIMAP_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _minimap_base() -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1000, 1000)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.015, 0.02, 0.05)
	mi.material_override = m
	mi.rotation.x = -PI / 2.0
	mi.position = Vector3(0, 50.0, 0)
	mi.layers = MINIMAP_LAYER
	add_child(mi)


# ---------------------------------------------------------------- 교통과 인파
func _car_node(col: Color, flying := false) -> Node3D:
	var n := Node3D.new()
	var bm := Util.mat(col, 0.85, 0.25)
	Util.box(n, Vector3(2.0, 0.7, 4.4), Vector3(0, 0.65, 0), bm)
	Util.box(n, Vector3(1.7, 0.55, 2.1), Vector3(0, 1.25, 0.3), Util.mat(Color(0.02, 0.03, 0.05), 0.95, 0.08))
	var tl := Util.glow(Color(1, 0.08, 0.15), 5.0)
	var hl := Util.glow(Color(0.85, 0.95, 1.0), 6.0)
	for sx in [-0.7, 0.7]:
		Util.box(n, Vector3(0.45, 0.14, 0.06), Vector3(sx, 0.75, 2.22), tl)
		Util.box(n, Vector3(0.4, 0.14, 0.06), Vector3(sx, 0.7, -2.22), hl)
	var ug: Color = Util.NEON[rng.randi() % Util.NEON.size()]
	Util.box(n, Vector3(1.8, 0.05, 4.0), Vector3(0, 0.22, 0), Util.glow(ug, 3.0 if not flying else 6.0))
	return n


func _traffic() -> void:
	for k in 46:
		var axis := rng.randi() % 2
		var line := rng.randi_range(-GRID - 1, GRID)
		var sign_dir := 1.0 if rng.randf() < 0.5 else -1.0
		var lane := 4.5 * sign_dir
		var n := _car_node(Color(rng.randf_range(0.03, 0.3), rng.randf_range(0.03, 0.2), rng.randf_range(0.05, 0.3)))
		var along := rng.randf_range(-350, 350)
		var dir := Vector3.ZERO
		if axis == 0:   # x 방향 도로 (z 고정)
			n.position = Vector3(along, 0, (line + 0.5) * PITCH + lane * -sign_dir * -1.0)
			dir = Vector3(sign_dir, 0, 0)
			n.rotation.y = -PI / 2.0 * sign_dir
		else:
			n.position = Vector3((line + 0.5) * PITCH + lane * sign_dir, 0, along)
			dir = Vector3(0, 0, sign_dir)
			n.rotation.y = 0.0 if sign_dir < 0 else PI
		add_child(n)
		cars.append({"node": n, "dir": dir, "speed": rng.randf_range(9, 17)})
	for k in 14:
		var n := _car_node(Color(0.08, 0.1, 0.18), true)
		var a := rng.randf_range(0, TAU)
		var dir := Vector3(cos(a), 0, sin(a)).normalized()
		n.position = Vector3(rng.randf_range(-400, 400), rng.randf_range(35, 110), rng.randf_range(-400, 400))
		n.scale = Vector3.ONE * 1.8
		add_child(n)
		n.look_at(n.position + dir, Vector3.UP)
		n.rotate_y(PI)
		flyers.append({"node": n, "dir": dir, "speed": rng.randf_range(18, 34)})


func _walkers() -> void:
	for k in 60:
		var axis := rng.randi() % 2
		var line := rng.randi_range(-GRID - 1, GRID)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var dirsign := 1.0 if rng.randf() < 0.5 else -1.0
		var off := side * (ROAD / 2.0 + 1.2)
		var along := rng.randf_range(-300, 300)
		var col := Color(rng.randf_range(0.03, 0.2), rng.randf_range(0.03, 0.15), rng.randf_range(0.05, 0.22))
		var d := Util.humanoid(col, Util.NEON[rng.randi() % Util.NEON.size()], rng.randf_range(1.6, 1.95), 2.0)
		var n: Node3D = d.root
		var dir := Vector3.ZERO
		if axis == 0:
			n.position = Vector3(along, 0, (line + 0.5) * PITCH + off)
			dir = Vector3(dirsign, 0, 0)
		else:
			n.position = Vector3((line + 0.5) * PITCH + off, 0, along)
			dir = Vector3(0, 0, dirsign)
		n.rotation.y = atan2(-dir.x, -dir.z)
		add_child(n)
		walkers.append({"node": n, "dir": dir, "speed": rng.randf_range(0.9, 1.7), "t": rng.randf_range(0, 6)})
	# 광장 인파 (거의 정지)
	for k in 10:
		var d := Util.humanoid(Color(0.1, 0.07, 0.15), Util.NEON[k % 6], rng.randf_range(1.65, 1.9), 2.0)
		var n: Node3D = d.root
		var a := rng.randf_range(0, TAU)
		n.position = Vector3(cos(a) * rng.randf_range(6, 14), 0, sin(a) * rng.randf_range(6, 14))
		n.rotation.y = rng.randf_range(0, TAU)
		add_child(n)
