class_name Player
extends CharacterBody3D
## 3인칭 플레이어: 이동, 대시, 사격, 퀵핵(스캔), 메드킷

signal died
signal hit_confirm(killed: bool, head: bool)

const WEAPONS := [
	{"name": "미라지  권총", "dmg": 26.0, "rate": 0.2, "mag": 15, "spread": 0.005, "pellets": 1, "auto": false, "reload": 1.1, "snd": "shot_pistol", "kick": 0.012, "col": Color(0.0, 0.94, 1.0)},
	{"name": "스콜피온  SMG", "dmg": 11.0, "rate": 0.075, "mag": 32, "spread": 0.015, "pellets": 1, "auto": true, "reload": 1.6, "snd": "shot_smg", "kick": 0.006, "col": Color(1.0, 0.2, 0.5)},
	{"name": "하운드  샷건", "dmg": 9.0, "rate": 0.72, "mag": 6, "spread": 0.05, "pellets": 8, "auto": false, "reload": 2.0, "snd": "shot_shotgun", "kick": 0.035, "col": Color(1.0, 0.7, 0.2)},
]
const HACKS := {
	"short": {"name": "단락", "cost": 2, "key": "1"},
	"burn": {"name": "과열", "cost": 3, "key": "2"},
	"reboot": {"name": "재부팅", "cost": 3, "key": "3"},
}

var hp := 100.0
var max_hp := 100.0
var ram := 4.0
var max_ram := 4.0
var dmg_mul := 1.0
var speed_mul := 1.0
var yaw := 0.0
var pitch := -0.18
var sens := 0.0024
var cur_w := 0
var ammo := [15, 32, 6]
var reserve := [90, 192, 36]
var fire_cd := 0.0
var reload_t := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.ZERO
var jumps := 0
var invuln := 0.0
var medkits := 3
var med_cd := 0.0
var scan := false
var scan_target: Enemy = null
var aiming := false
var dead := false
var trauma := 0.0
var combat_t := 0.0
var controls_locked := false
var fx_hurt := 0.0

var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var model: Node3D
var parts: Dictionary
var walk_t := 0.0
var _ram_acc := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	parts = Util.humanoid(Color(0.26, 0.24, 0.36), Util.C_YEL, 1.8, 3.0)
	model = parts.root
	add_child(model)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.7, 0.6, 1.0)
	fill.light_energy = 2.2
	fill.omni_range = 10.0
	fill.position = Vector3(0.5, 2.6, 2.0)
	add_child(fill)
	_make_rain()
	pivot = Node3D.new()
	pivot.position = Vector3(0, 1.55, 0)
	add_child(pivot)
	spring = SpringArm3D.new()
	spring.spring_length = 4.2
	spring.margin = 0.3
	spring.collision_mask = 1
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	spring.shape = sph
	spring.add_excluded_object(get_rid())
	pivot.add_child(spring)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.1
	cam.far = 900.0
	cam.cull_mask = 0xFFFFF & ~World.MINIMAP_LAYER
	cam.h_offset = 0.75
	spring.add_child(cam)
	cam.current = true
	Game.leveled.connect(_on_level)
	recalc(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func recalc(full := false) -> void:
	max_hp = 100.0 + 14.0 * (Game.level - 1) + 14.0 * Game.attr.body
	max_ram = 4.0 + Game.attr.hack
	dmg_mul = 1.0 + 0.09 * Game.attr.gun + 0.025 * (Game.level - 1)
	speed_mul = 1.0 + 0.05 * Game.attr.reflex
	if full:
		hp = max_hp
		ram = max_ram
	hp = minf(hp, max_hp)
	ram = minf(ram, max_ram)


func _on_level(_l: int) -> void:
	recalc(true)
	Game.say("레벨 %d  능력치 포인트 +1" % Game.level, Util.C_YEL)


func add_trauma(a: float) -> void:
	trauma = minf(1.0, trauma + a)


func _unhandled_input(event: InputEvent) -> void:
	if dead or controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := 0.55 if aiming else 1.0
		if scan:
			k *= 3.0   # 슬로우 중에도 시점은 정상 속도
		yaw -= event.relative.x * sens * k
		pitch = clampf(pitch - event.relative.y * sens * k, -1.2, 0.9)
	if event.is_action_pressed("w1") and not scan:
		_switch(0)
	elif event.is_action_pressed("w2") and not scan:
		_switch(1)
	elif event.is_action_pressed("w3") and not scan:
		_switch(2)
	elif event.is_action_pressed("wheel_up") and not scan:
		_switch((cur_w + 1) % 3)
	elif event.is_action_pressed("wheel_down") and not scan:
		_switch((cur_w + 2) % 3)
	if scan:
		if event.is_action_pressed("w1"):
			upload("short")
		elif event.is_action_pressed("w2"):
			upload("burn")
		elif event.is_action_pressed("w3"):
			upload("reboot")


func _switch(i: int) -> void:
	if i == cur_w:
		return
	cur_w = i
	reload_t = 0.0
	Sfx.play("click")


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y -= 24.0 * delta
		velocity.x = move_toward(velocity.x, 0, 20 * delta)
		velocity.z = move_toward(velocity.z, 0, 20 * delta)
		move_and_slide()
		_camera(delta)
		return
	var rdelta := delta / maxf(Engine.time_scale, 0.01) if scan else delta   # 슬로우 중에도 플레이어는 정상 속도
	fire_cd -= rdelta
	dash_cd -= rdelta
	med_cd -= rdelta
	invuln -= rdelta
	combat_t -= rdelta
	fx_hurt = maxf(0.0, fx_hurt - rdelta * 2.0)
	if not controls_locked:
		aiming = Input.is_action_pressed("aim") and not scan
		if Input.is_action_just_pressed("hack"):
			_set_scan(not scan)
		_hack_target()
	else:
		aiming = false
		if scan:
			_set_scan(false)
	# RAM 회복
	if not scan:
		_ram_acc += rdelta
		if _ram_acc >= 6.0:
			_ram_acc = 0.0
			ram = minf(max_ram, ram + 1.0)
	# 이동
	var inp := Vector2.ZERO
	if not controls_locked:
		inp = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_yaw := Basis(Vector3.UP, yaw)
	var dir3 := (basis_yaw * Vector3(inp.x, 0, inp.y)).normalized() * minf(inp.length(), 1.0)
	var sprint := Input.is_action_pressed("sprint") and inp.y <= 0.1 and not aiming and not controls_locked
	var spd := (7.8 if sprint else 4.6) * speed_mul * (0.55 if aiming else 1.0)
	if dash_t > 0.0:
		dash_t -= rdelta
		velocity.x = dash_dir.x * 36.0
		velocity.z = dash_dir.z * 36.0
		velocity.y = 0.0
		if int(dash_t * 90.0) % 2 == 0:
			Util.burst(get_parent(), global_position + Vector3(0, 1, 0), Util.C_CYAN, 3, 1.5, 0.35, 0.12)
	else:
		var acc := 55.0 if is_on_floor() else 18.0
		velocity.x = move_toward(velocity.x, dir3.x * spd, acc * rdelta)
		velocity.z = move_toward(velocity.z, dir3.z * spd, acc * rdelta)
		if is_on_floor():
			jumps = 0
			velocity.y = -0.5
		else:
			velocity.y -= 24.0 * rdelta
		if Input.is_action_just_pressed("jump") and not controls_locked and (is_on_floor() or jumps < 2):
			velocity.y = 8.6 if is_on_floor() else 7.6
			jumps += 1
			if jumps == 2:
				Util.burst(get_parent(), global_position, Util.C_VIO, 10, 4.0, 0.4, 0.1)
				Sfx.play("dash", -12.0, 1.4)
		if Input.is_action_just_pressed("dash") and dash_cd <= 0.0 and not controls_locked:
			_dash(dir3)
	if scan:
		# 슬로우 시간 보정: 속도에 time_scale이 곱해지지 않게 위치를 직접 보정
		velocity.x /= maxf(Engine.time_scale, 0.05)
		velocity.z /= maxf(Engine.time_scale, 0.05)
		if velocity.y > 0:
			velocity.y /= maxf(Engine.time_scale, 0.05)
	move_and_slide()
	if scan:
		velocity.x *= maxf(Engine.time_scale, 0.05)
		velocity.z *= maxf(Engine.time_scale, 0.05)
	# 모델 회전과 애니메이션
	var face_dir := dir3
	var shooting := Input.is_action_pressed("fire") and not controls_locked
	if shooting or aiming or scan:
		face_dir = -basis_yaw.z
	if face_dir.length() > 0.1:
		var target := atan2(-face_dir.x, -face_dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, 1.0 - exp(-14.0 * delta))
	_animate(delta, dir3.length() * (spd / 4.6))
	# 사격과 재장전
	if not controls_locked and not scan:
		_weapons(rdelta)
		if Input.is_action_just_pressed("medkit") and medkits > 0 and med_cd <= 0.0 and hp < max_hp:
			medkits -= 1
			med_cd = 5.0
			hp = minf(max_hp, hp + max_hp * 0.55)
			Sfx.play("pickup", 0.0, 0.8)
			Util.burst(get_parent(), global_position + Vector3(0, 1, 0), Util.C_GRN, 18, 3.0, 0.7, 0.08)
			Game.say("맥스닥 사용", Util.C_GRN)
		if Input.is_action_just_pressed("interact"):
			var it := nearest_interactable()
			if it:
				it.interact(self)
	_camera(delta)


func _animate(delta: float, moving: float) -> void:
	walk_t += delta * (6.0 + moving * 4.0) * (1.0 if moving > 0.05 else 0.0)
	var sw := sin(walk_t) * 0.8 * clampf(moving, 0, 1.6)
	parts.legL.rotation.x = sw
	parts.legR.rotation.x = -sw
	parts.armL.rotation.x = -sw * 0.6
	var aim_up := -0.2 if not (Input.is_action_pressed("fire") or aiming or scan) else (-PI / 2.0 + 0.1 + pitch * 0.6)
	parts.armR.rotation.x = lerpf(parts.armR.rotation.x, aim_up, 1.0 - exp(-16.0 * delta))
	parts.torso.rotation.x = lerpf(parts.torso.rotation.x, 0.12 * clampf(moving, 0, 1.5), 1.0 - exp(-8.0 * delta))
	model.visible = not (invuln > 0.0 and int(invuln * 20.0) % 2 == 0 and dash_t <= 0.0)


func _camera(delta: float) -> void:
	pivot.rotation = Vector3(pitch, yaw, 0)
	var target_len := 2.6 if aiming else 4.2
	spring.spring_length = lerpf(spring.spring_length, target_len, 1.0 - exp(-10.0 * delta))
	var sprint_fov := 80.0 if (velocity.length() > 7.0 or dash_t > 0.0) else 70.0
	var tf := 52.0 if aiming else sprint_fov
	if scan:
		tf = 62.0
	cam.fov = lerpf(cam.fov, tf, 1.0 - exp(-9.0 * delta))
	trauma = maxf(0.0, trauma - delta * 1.8)
	var sh := trauma * trauma
	cam.h_offset = (0.45 if aiming else 0.75) + (randf() - 0.5) * sh * 0.5
	cam.v_offset = (randf() - 0.5) * sh * 0.4
	cam.rotation.z = (randf() - 0.5) * sh * 0.05


func _dash(dir3: Vector3) -> void:
	var d := dir3
	if d.length() < 0.1:
		d = -Basis(Vector3.UP, yaw).z
	dash_dir = d.normalized()
	dash_t = 0.2
	dash_cd = 1.8
	invuln = maxf(invuln, 0.3)
	Sfx.play("dash")
	add_trauma(0.12)


# ------------------------------------------------------------ 무기
func _weapons(rdelta: float) -> void:
	var w: Dictionary = WEAPONS[cur_w]
	if reload_t > 0.0:
		reload_t -= rdelta
		if reload_t <= 0.0:
			var need: int = w.mag - ammo[cur_w]
			var take: int = mini(need, reserve[cur_w])
			ammo[cur_w] += take
			reserve[cur_w] -= take
		return
	if Input.is_action_just_pressed("reload") and ammo[cur_w] < w.mag and reserve[cur_w] > 0:
		_start_reload()
		return
	var trig: bool = Input.is_action_pressed("fire") if w.auto else Input.is_action_just_pressed("fire")
	if trig and fire_cd <= 0.0:
		if ammo[cur_w] <= 0:
			if reserve[cur_w] > 0:
				_start_reload()
			else:
				Sfx.play("click", -6.0)
				fire_cd = 0.3
			return
		_fire(w)


func _start_reload() -> void:
	reload_t = WEAPONS[cur_w].reload
	Sfx.play("reload")


func _fire(w: Dictionary) -> void:
	ammo[cur_w] -= 1
	fire_cd = w.rate
	combat_t = 4.0
	var space := get_world_3d().direct_space_state
	var ct := cam.global_transform
	var muzzle: Marker3D = parts.muzzle
	var mpos := muzzle.global_position
	var fwd := -ct.basis.z
	for p in int(w.pellets):
		var sp: float = w.spread * (0.45 if aiming else 1.0) * (1.0 + velocity.length() * 0.05)
		var dir := (fwd + ct.basis.x * randf_range(-sp, sp) + ct.basis.y * randf_range(-sp, sp)).normalized()
		var from := ct.origin + dir * (spring.get_hit_length() + 0.6)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 140.0, 1 | 4, [get_rid()])
		var hit := space.intersect_ray(q)
		var end_p: Vector3 = hit.position if not hit.is_empty() else from + dir * 140.0
		Util.tracer(get_parent(), mpos, end_p, w.col, 0.02 if w.pellets == 1 else 0.012, 0.05)
		if not hit.is_empty():
			var col: Object = hit.collider
			if col is Enemy:
				var head: bool = hit.position.y > col.global_position.y + 1.5 * col.scale.y
				var dmg: float = w.dmg * dmg_mul * (2.2 if head else 1.0)
				var killed: bool = col.take_damage(dmg, self, head)
				hit_confirm.emit(killed, head)
				Util.burst(get_parent(), hit.position, Color(1, 0.3, 0.4), 5, 3.0, 0.3, 0.05)
				Util.float_text(get_parent(), hit.position + Vector3(0, 0.5, 0), str(int(dmg)), Util.C_YEL if head else Color(1, 1, 1), 70)
			else:
				Util.burst(get_parent(), hit.position, w.col, 4, 5.0, 0.25, 0.04)
	Util.flash_light(get_parent(), mpos, w.col, 3.5, 9.0, 0.05)
	Sfx.play(w.snd, -4.0, randf_range(0.95, 1.06))
	pitch += w.kick * (0.5 if aiming else 1.0)
	add_trauma(0.07 + (0.12 if w.pellets > 1 else 0.0))
	parts.torso.rotation.x -= 0.05


# ------------------------------------------------------------ 퀵핵
func _set_scan(on: bool) -> void:
	if on == scan:
		return
	scan = on
	Engine.time_scale = 0.12 if on else 1.0
	AudioServer.playback_speed_scale = 0.4 if on else 1.0
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_scan_visible(on)
	if on:
		Sfx.play("scan")
	else:
		scan_target = null


func _hack_target() -> void:
	if not scan:
		scan_target = null
		return
	var best: Enemy = null
	var best_dot := 0.965
	var ct := cam.global_transform
	var fwd := -ct.basis.z
	var space := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.state == 2:
			continue
		var to: Vector3 = (e.global_position + Vector3(0, 1.2, 0)) - ct.origin
		var dist := to.length()
		if dist > 55.0:
			continue
		var d := fwd.dot(to.normalized())
		if d > best_dot:
			var q := PhysicsRayQueryParameters3D.create(ct.origin, ct.origin + to, 1)
			if space.intersect_ray(q).is_empty():
				best_dot = d
				best = e
	scan_target = best


func upload(kind: String) -> void:
	if not scan or scan_target == null:
		return
	var h: Dictionary = HACKS[kind]
	if ram < h.cost:
		Game.say("RAM 부족", Util.C_MAG)
		Sfx.play("click")
		return
	ram -= h.cost
	_ram_acc = 0.0
	Sfx.play("hack")
	scan_target.hack(kind, self)
	Game.say("%s 업로드" % h.name, Util.C_CYAN)


# ------------------------------------------------------------ 피해
func take_damage(amount: float, from: Vector3 = Vector3.ZERO) -> void:
	if dead or invuln > 0.0:
		return
	hp -= amount
	combat_t = 4.0
	fx_hurt = 1.0
	add_trauma(0.4)
	Sfx.play("hurt", -3.0)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		if scan:
			_set_scan(false)
		Engine.time_scale = 0.35
		Sfx.play("die")
		Util.burst(get_parent(), global_position + Vector3(0, 1, 0), Util.C_CYAN, 50, 9.0, 1.0, 0.1)
		died.emit()
		await get_tree().create_timer(0.9, true, false, true).timeout
		Engine.time_scale = 1.0
		model.rotation.x = -PI / 2.0
		model.position.y = 0.3


func nearest_interactable() -> Node:
	var best: Node = null
	var bd := 3.6
	for n in get_tree().get_nodes_in_group("interactable"):
		var d := global_position.distance_to((n as Node3D).global_position)
		if d < bd:
			bd = d
			best = n
	return best


func add_ammo_all(frac: float) -> void:
	for i in 3:
		reserve[i] += int(WEAPONS[i].mag * 3 * frac)


func _make_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.amount = 6000
	rain.lifetime = 1.0
	rain.visibility_aabb = AABB(Vector3(-32, -26, -32), Vector3(64, 40, 64))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30, 0.5, 30)
	pm.direction = Vector3(0.12, -1.0, 0.04)
	pm.spread = 0.0
	pm.initial_velocity_min = 27.0
	pm.initial_velocity_max = 31.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	rain.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 0.85, 1.0, 0.4)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.disable_fog = true
	qm.material = m
	rain.draw_pass_1 = qm
	rain.position = Vector3(0, 24, 0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
