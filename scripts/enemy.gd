class_name Enemy
extends CharacterBody3D
## 적: 재칼 조직원 / 중무장 / 광인(보스)

const KINDS := {
	"grunt": {"name": "재칼 조직원", "hp": 70.0, "dmg": 6.0, "speed": 4.3, "rate": 1.1, "range": 17.0, "scale": 1.0, "col": Color(0.9, 0.15, 0.5), "cloth": Color(0.3, 0.12, 0.3), "xp": 22, "cash": 40},
	"heavy": {"name": "재칼 중장갑", "hp": 190.0, "dmg": 5.5, "speed": 3.4, "rate": 0.22, "range": 20.0, "scale": 1.18, "col": Color(1.0, 0.5, 0.1), "cloth": Color(0.34, 0.2, 0.1), "xp": 45, "cash": 90},
	"psycho": {"name": "광인 K-9", "hp": 1300.0, "dmg": 30.0, "speed": 5.6, "rate": 2.0, "range": 4.0, "scale": 1.75, "col": Color(1.0, 0.12, 0.15), "cloth": Color(0.3, 0.06, 0.1), "xp": 600, "cash": 1500},
}

var kind := "grunt"
var tag := ""
var title := ""
var level := 1
var hp := 70.0
var max_hp := 70.0
var dmg := 6.0
var speed := 4.3
var fire_rate := 1.0
var range_pref := 17.0
var state := 0          # 0 대기, 1 교전, 2 사망
var player: Player
var fire_cd := 1.0
var stun_t := 0.0
var burn_t := 0.0
var strafe := 1.0
var strafe_t := 1.0
var parts: Dictionary
var hbar_bg: MeshInstance3D
var hbar: MeshInstance3D
var name_l: Label3D
var scan_mark: Label3D
var is_boss := false
var boss_state := 0
var boss_t := 2.0
var boss_dir := Vector3.ZERO
var walk_t := 0.0
var home := Vector3.ZERO
var wander_t := 0.0
var wander_dir := Vector3.ZERO
var flash_t := 0.0
var glow_mat: StandardMaterial3D
var _burn_tick := 0.0


func setup(p_kind: String, p_level: int, p_tag: String, p: Player) -> void:
	kind = p_kind
	level = p_level
	tag = p_tag
	player = p
	var k: Dictionary = KINDS[kind]
	var lv := 1.0 + 0.13 * (level - 1)
	max_hp = k.hp * lv
	hp = max_hp
	dmg = k.dmg * (1.0 + 0.08 * (level - 1))
	speed = k.speed
	fire_rate = k.rate
	range_pref = k.range
	title = k.name
	is_boss = kind == "psycho"
	scale = Vector3.ONE * k.scale
	parts = Util.humanoid(k.cloth, k.col, 1.8, 3.5)
	add_child(parts.root)
	glow_mat = parts.mats[0]
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	add_to_group("enemy")
	# 체력바와 이름표
	hbar_bg = Util.box(self, Vector3(1.0, 0.07, 0.02), Vector3(0, 2.25, 0), Util.mat(Color(0.05, 0.02, 0.05)))
	hbar = Util.box(hbar_bg, Vector3(1.0, 0.07, 0.025), Vector3.ZERO, Util.glow(Color(1.0, 0.15, 0.3), 3.0))
	for m in [hbar_bg, hbar]:
		m.visible = false
	name_l = Util.label3d("%s  LV%d" % [title, level], Color(1.0, 0.5, 0.7), 0.0045, 80, 8)
	name_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_l.position = Vector3(0, 2.5, 0)
	name_l.no_depth_test = true
	name_l.visible = false
	add_child(name_l)
	scan_mark = Util.label3d("◆", Color(0.2, 2.5, 3.0), 0.01, 90, 6)
	scan_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	scan_mark.position = Vector3(0, 2.9, 0)
	scan_mark.no_depth_test = true
	scan_mark.visible = false
	add_child(scan_mark)
	home = global_position
	wander_dir = Vector3.ZERO


func set_scan_visible(on: bool) -> void:
	if state == 2:
		return
	scan_mark.visible = on
	name_l.visible = on or state == 1
	hbar_bg.visible = on or state == 1


func _physics_process(delta: float) -> void:
	if state == 2 or player == null:
		return
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.5
	flash_t -= delta
	if flash_t > 0.0:
		glow_mat.emission_energy_multiplier = 9.0
	else:
		glow_mat.emission_energy_multiplier = 3.5
	# 상태이상
	if burn_t > 0.0:
		burn_t -= delta
		_burn_tick += delta
		if _burn_tick >= 0.25:
			_burn_tick = 0.0
			take_damage(max_hp * 0.018 + 3.0, player, false, true)
			Util.burst(get_parent(), global_position + Vector3(0, 1.4, 0), Util.C_ORG, 3, 2.0, 0.4, 0.07)
		if state == 2:
			return
	if stun_t > 0.0:
		stun_t -= delta
		velocity.x = move_toward(velocity.x, 0, 30 * delta)
		velocity.z = move_toward(velocity.z, 0, 30 * delta)
		parts.torso.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.12
		move_and_slide()
		return
	parts.torso.rotation.z = 0.0
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dirp := to_p.normalized() if dist > 0.01 else Vector3.FORWARD
	if player.dead:
		state = 0
	if state == 0:
		_idle(delta, dist)
	else:
		_combat(delta, dist, dirp)
	move_and_slide()
	_animate(delta)


func _idle(delta: float, dist: float) -> void:
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(1.5, 4.0)
		wander_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() if randf() < 0.6 else Vector3.ZERO
		if global_position.distance_to(home) > 6.0:
			wander_dir = (home - global_position).normalized()
	velocity.x = move_toward(velocity.x, wander_dir.x * 1.4, 10 * delta)
	velocity.z = move_toward(velocity.z, wander_dir.z * 1.4, 10 * delta)
	if wander_dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-wander_dir.x, -wander_dir.z), 1.0 - exp(-6.0 * delta))
	if dist < 34.0 and _los(player.global_position + Vector3(0, 1.2, 0)) or dist < 8.0:
		_alert()


func _alert() -> void:
	if state == 1:
		return
	state = 1
	name_l.visible = true
	hbar_bg.visible = true
	hbar.visible = true
	# 주변 동료 경보
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self and e.state == 0 and e.global_position.distance_to(global_position) < 28.0:
			e._alert()


func _los(target: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 1.6 * scale.y, 0)
	var q := PhysicsRayQueryParameters3D.create(from, target, 1)
	return space.intersect_ray(q).is_empty()


func _combat(delta: float, dist: float, dirp: Vector3) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-dirp.x, -dirp.z), 1.0 - exp(-9.0 * delta))
	if is_boss:
		_boss(delta, dist, dirp)
		return
	strafe_t -= delta
	if strafe_t <= 0.0:
		strafe_t = randf_range(1.0, 2.5)
		strafe = -strafe if randf() < 0.6 else strafe
	var want := Vector3.ZERO
	if dist > range_pref + 3.0:
		want = dirp
	elif dist < range_pref - 6.0:
		want = -dirp * 0.8
	else:
		want = dirp.cross(Vector3.UP) * strafe * 0.7
	want = _avoid(want)
	velocity.x = move_toward(velocity.x, want.x * speed, 22 * delta)
	velocity.z = move_toward(velocity.z, want.z * speed, 22 * delta)
	fire_cd -= delta
	if fire_cd <= 0.0 and dist < 46.0 and _los(player.global_position + Vector3(0, 1.1, 0)):
		_shoot(dist)
		fire_cd = fire_rate * randf_range(0.8, 1.4) + (0.0 if kind == "heavy" else 0.2)


func _avoid(want: Vector3) -> Vector3:
	if want.length() < 0.1:
		return want
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + want.normalized() * 3.0, 1)
	if space.intersect_ray(q).is_empty():
		return want
	var side := want.cross(Vector3.UP).normalized() * strafe
	return (side * 1.2 + want * 0.1).normalized()


func _shoot(dist: float) -> void:
	var muzzle: Marker3D = parts.muzzle
	var from := muzzle.global_position
	var target := player.global_position + Vector3(0, 1.1, 0)
	var acc := clampf(0.7 - dist * 0.012 - (0.2 if player.dash_t > 0.0 else 0.0), 0.12, 0.75)
	var hit := randf() < acc
	var end_p := target if hit else target + Vector3(randf_range(-1.6, 1.6), randf_range(-0.8, 0.8), randf_range(-1.6, 1.6))
	Util.tracer(get_parent(), from, end_p, Color(1.0, 0.25, 0.5), 0.02, 0.07)
	Sfx.play3d("enemy_shot", from, -6.0, randf_range(0.9, 1.1))
	Util.flash_light(get_parent(), from, Color(1, 0.3, 0.5), 2.5, 6.0, 0.05)
	if hit:
		player.take_damage(dmg, global_position)


# ------------------------------------------------------------ 보스: 돌진과 내려찍기
func _boss(delta: float, dist: float, dirp: Vector3) -> void:
	boss_t -= delta
	match boss_state:
		0:  # 추격
			var want := _avoid(dirp)
			velocity.x = move_toward(velocity.x, want.x * speed, 26 * delta)
			velocity.z = move_toward(velocity.z, want.z * speed, 26 * delta)
			if boss_t <= 0.0:
				boss_state = 1 if dist > 7.0 else 3
				boss_t = 0.8
				boss_dir = dirp
				glow_mat.emission = Color(1.0, 0.9, 0.2)
				Sfx.play3d("scan", global_position, 0.0, 1.6)
		1:  # 돌진 예고
			velocity.x = move_toward(velocity.x, 0, 40 * delta)
			velocity.z = move_toward(velocity.z, 0, 40 * delta)
			boss_dir = boss_dir.lerp(dirp, 0.1)
			if boss_t <= 0.0:
				boss_state = 2
				boss_t = 0.7
				Sfx.play3d("dash", global_position, 4.0, 0.7)
		2:  # 돌진
			velocity.x = boss_dir.x * 24.0
			velocity.z = boss_dir.z * 24.0
			if dist < 2.6 and not player.dead:
				player.take_damage(dmg, global_position)
			if boss_t <= 0.0:
				boss_state = 0
				boss_t = randf_range(2.0, 3.4)
				glow_mat.emission = KINDS[kind].col
		3:  # 내려찍기 예고
			velocity.x = move_toward(velocity.x, 0, 40 * delta)
			velocity.z = move_toward(velocity.z, 0, 40 * delta)
			parts.armL.rotation.x = lerpf(parts.armL.rotation.x, -2.6, 0.2)
			parts.armR.rotation.x = lerpf(parts.armR.rotation.x, -2.6, 0.2)
			if boss_t <= 0.0:
				_slam()
				boss_state = 0
				boss_t = randf_range(2.0, 3.0)
				glow_mat.emission = KINDS[kind].col
	# 광폭화: 체력 40% 아래에서 사격 병행
	if hp < max_hp * 0.4 and boss_state == 0:
		fire_cd -= delta
		if fire_cd <= 0.0 and _los(player.global_position + Vector3(0, 1.1, 0)):
			fire_cd = 0.5
			_shoot(dist)


func _slam() -> void:
	Sfx.play3d("slam", global_position, 6.0)
	player.add_trauma(0.6)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.9
	ring.mesh = tm
	ring.material_override = Util.glow(Color(1.0, 0.2, 0.2), 4.0)
	ring.top_level = true
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.2, 0)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(9, 1, 9), 0.4)
	tw.tween_property(ring, "scale:y", 0.1, 0.4)
	tw.chain().tween_callback(ring.queue_free)
	Util.burst(get_parent(), global_position, Color(1, 0.3, 0.2), 30, 10.0, 0.7, 0.12)
	if global_position.distance_to(player.global_position) < 8.0:
		player.take_damage(dmg * 1.2, global_position)


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	walk_t += delta * spd * 2.0
	var sw := sin(walk_t) * 0.7 * clampf(spd / 4.0, 0, 1.2)
	parts.legL.rotation.x = sw
	parts.legR.rotation.x = -sw
	if boss_state != 3:
		parts.armL.rotation.x = -sw * 0.5
	if state == 1 and not (is_boss and boss_state != 0):
		parts.armR.rotation.x = lerpf(parts.armR.rotation.x, -PI / 2.0 + 0.1, 0.25)
	elif not is_boss:
		parts.armR.rotation.x = -sw * 0.5


# ------------------------------------------------------------ 피해와 해킹
func take_damage(amount: float, from: Node = null, head := false, silent := false) -> bool:
	if state == 2:
		return false
	hp -= amount
	flash_t = 0.07
	if state == 0:
		_alert()
	hbar_bg.visible = true
	hbar.visible = true
	var r := clampf(hp / max_hp, 0.0, 1.0)
	hbar.scale.x = maxf(r, 0.001)
	hbar.position.x = -0.5 * (1.0 - r)
	if not silent:
		Sfx.play3d("headshot" if head else "hit", global_position, -4.0)
	if hp <= 0.0:
		_die()
		return true
	return false


func hack(k: String, p: Player) -> void:
	var col := Color(0.3, 1.0, 1.0)
	Util.burst(get_parent(), global_position + Vector3(0, 1.4, 0), col, 20, 5.0, 0.6, 0.08)
	match k:
		"short":
			take_damage(55.0 * p.dmg_mul + level * 6.0, p, false, true)
			stun_t = maxf(stun_t, 0.9)
			Util.float_text(get_parent(), global_position + Vector3(0, 2.4, 0), "단락", Util.C_CYAN, 90)
		"burn":
			burn_t = 6.0
			Util.float_text(get_parent(), global_position + Vector3(0, 2.4, 0), "과열", Util.C_ORG, 90)
		"reboot":
			stun_t = 5.0
			Util.float_text(get_parent(), global_position + Vector3(0, 2.4, 0), "재부팅", Util.C_VIO, 90)
	if state == 0 and hp > 0.0:
		_alert()


func _die() -> void:
	state = 2
	remove_from_group("enemy")
	collision_layer = 0
	collision_mask = 1
	Game.kills += 1
	Game.add_xp(int(KINDS[kind].xp * (1.0 + 0.1 * (level - 1))))
	Game.enemy_killed.emit(self)
	Sfx.play3d("die" if not is_boss else "explosion", global_position, 0.0)
	Util.burst(get_parent(), global_position + Vector3(0, 1.0, 0), KINDS[kind].col, 30 if not is_boss else 90, 8.0 if not is_boss else 14.0, 0.8, 0.09)
	Util.flash_light(get_parent(), global_position + Vector3(0, 1, 0), KINDS[kind].col, 6.0, 14.0, 0.15)
	for m in [hbar_bg, hbar, name_l, scan_mark]:
		m.visible = false
	_drop()
	var tw := create_tween()
	tw.tween_property(parts.root, "rotation:x", -PI / 2.0, 0.35)
	tw.parallel().tween_property(parts.root, "position:y", 0.2, 0.35)
	tw.tween_interval(6.0)
	tw.tween_callback(queue_free)
	glow_mat.emission_energy_multiplier = 0.5


func _drop() -> void:
	var pos := global_position + Vector3(0, 0.6, 0)
	var cash: int = KINDS[kind].cash
	var n := 1 if not is_boss else 8
	for i in n:
		var pk := Pickup.new()
		pk.kind = "money"
		pk.amount = int(cash / n)
		pk.player = player
		get_parent().add_child(pk)
		pk.global_position = pos + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
	if randf() < 0.45 or is_boss:
		var pk := Pickup.new()
		pk.kind = "ammo"
		pk.amount = 1
		pk.player = player
		get_parent().add_child(pk)
		pk.global_position = pos + Vector3(0.6, 0, 0)
	if randf() < 0.2 or is_boss:
		var pk := Pickup.new()
		pk.kind = "med"
		pk.amount = 1
		pk.player = player
		get_parent().add_child(pk)
		pk.global_position = pos + Vector3(-0.6, 0, 0.3)
