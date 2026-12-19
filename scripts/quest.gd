class_name Quest
extends Node
## 임무 진행: 픽서 -> 재칼 소탕 -> 칩 회수 -> 광인 K-9 -> 보고 -> 길거리 사건

var player: Player
var world: World
var hud: Hud
var stage := -1
var obj_title := ""
var obj_desc := ""
var obj_pos := Vector3.ZERO
var obj_has := false
var fixer: Interact
var chip: Interact
var camp_spawned := false
var camp_left := 0
var lair_spawned := false
var event_t := 70.0
var event_left := 0
var event_active := false
var events_done := 0


func setup(p: Player, w: World, h: Hud) -> void:
	player = p
	world = w
	hud = h
	fixer = Interact.new()
	fixer.kind = "npc"
	fixer.title = "렌  픽서"
	fixer.prompt = "대화"
	fixer.cb = _on_fixer
	world.add_child(fixer)
	fixer.position = world.fixer_pos
	fixer.rotation.y = PI * 0.25
	Game.enemy_killed.connect(_on_kill)
	_set_stage(0)


func _set_stage(s: int) -> void:
	stage = s
	obj_has = true
	match s:
		0:
			obj_title = "픽서 렌을 만나라"
			obj_desc = "광장 중앙에서 [F] 대화"
			obj_pos = world.fixer_pos
		1:
			obj_title = "네온 재칼 소탕"
			obj_desc = "재칼 구역의 조직원을 처치  %d 남음" % camp_left
			obj_pos = world.camp_center
		2:
			obj_title = "데이터 칩 회수"
			obj_desc = "구역 중앙의 칩을 [F] 회수"
			obj_pos = world.camp_center
		3:
			obj_title = "광인 K-9 제거"
			obj_desc = "북서쪽 폐창고 · 사이버사이코"
			obj_pos = world.lair_center
		4:
			obj_title = "렌에게 보고"
			obj_desc = "광장 중앙에서 [F] 대화"
			obj_pos = world.fixer_pos
		5:
			obj_title = "도시를 누벼라"
			obj_desc = "길거리 사건 대기 중"
			obj_has = false
	hud.objective_changed()


func _process(delta: float) -> void:
	if player == null or player.dead:
		return
	var pp := player.global_position
	if stage == 1 and not camp_spawned and pp.distance_to(world.camp_center) < 150.0:
		camp_spawned = true
		_spawn_camp()
	if stage == 3 and not lair_spawned and pp.distance_to(world.lair_center) < 150.0:
		lair_spawned = true
		_spawn_lair()
	if stage == 5:
		if not event_active:
			if player.combat_t < 0.0:
				event_t -= delta
			if event_t <= 0.0:
				_spawn_event()


func _free_spot(center: Vector3, radius: float) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	for i in 16:
		var p := center + Vector3(randf_range(-radius, radius), 0.1, randf_range(-radius, radius))
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.8
		cap.height = 2.0
		q.shape = cap
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.1, 0))
		q.collision_mask = 1 | 4
		if space.intersect_shape(q, 1).is_empty():
			return p
	return center + Vector3(0, 0.1, 0)


func _spawn(kind: String, tag: String, pos: Vector3, lv: int) -> Enemy:
	var e := Enemy.new()
	world.add_child(e)
	e.global_position = pos
	e.setup(kind, lv, tag, player)
	e.home = pos
	return e


func _spawn_camp() -> void:
	camp_left = 8
	var lv := maxi(2, Game.level)
	for i in 8:
		_spawn("heavy" if i % 4 == 3 else "grunt", "camp", _free_spot(world.camp_center, 16.0), lv)
	Game.say("재칼 구역 접근", Util.C_MAG)
	_set_stage(1)


func _spawn_lair() -> void:
	var lv := maxi(3, Game.level)
	_spawn("psycho", "lair", world.lair_center + Vector3(0, 0.1, 0), lv)
	for i in 4:
		_spawn("grunt", "lair_add", _free_spot(world.lair_center, 18.0), lv)
	Game.say("사이버사이코 신호 감지", Util.C_MAG)


func _spawn_event() -> void:
	event_active = true
	event_t = 80.0
	var a := randf() * TAU
	var spot := player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(60.0, 85.0)
	spot.x = clampf(spot.x, -300.0, 300.0)
	spot.z = clampf(spot.z, -300.0, 300.0)
	# 가장 가까운 도로 중앙으로 스냅
	spot.x = (roundf(spot.x / World.PITCH - 0.5) + 0.5) * World.PITCH
	event_left = 4
	var lv := maxi(1, Game.level)
	for i in 4:
		_spawn("heavy" if i == 0 and Game.level >= 3 else "grunt", "event", spot + Vector3(randf_range(-6, 6), 0.1, randf_range(-6, 6)), lv)
	obj_has = true
	obj_title = "길거리 사건"
	obj_desc = "무장 조직원 %d 남음" % event_left
	obj_pos = spot
	Game.say("길거리 사건 발생", Util.C_YEL)
	hud.objective_changed()


func _on_kill(e: Node) -> void:
	var t: String = e.tag
	if t == "camp":
		camp_left -= 1
		if camp_left <= 0:
			_set_stage(2)
			chip = Interact.new()
			chip.kind = "chip"
			chip.title = "데이터 칩"
			chip.prompt = "회수"
			chip.cb = _on_chip
			world.add_child(chip)
			chip.global_position = world.camp_center + Vector3(0, 0.2, 0)
			Game.say("구역 제압 완료", Util.C_GRN)
		else:
			_set_stage(1)
	elif t == "lair":
		_set_stage(4)
		Game.say("광인 K-9 사망", Util.C_GRN)
	elif t == "event":
		event_left -= 1
		obj_desc = "무장 조직원 %d 남음" % event_left
		hud.objective_changed()
		if event_left <= 0:
			event_active = false
			events_done += 1
			var cash := 350 + 80 * events_done
			Game.add_money(cash)
			Game.add_xp(90 + 20 * Game.level)
			Game.say("사건 해결  +%d ₵" % cash, Util.C_YEL)
			_set_stage(5)


func _on_chip() -> void:
	if stage != 2:
		return
	if chip:
		chip.queue_free()
		chip = null
	Sfx.play("pickup", 0.0, 0.6)
	Game.say("데이터 칩 획득", Util.C_GRN)
	_set_stage(3)


func _on_fixer() -> void:
	match stage:
		0:
			hud.dialog("렌 · 픽서", "비 오는 밤에 광장을 어슬렁거리는 놈은 둘 중 하나지. 돈이 급하거나, 죽고 싶거나.", ["일거리 줘. 돈이 급해.", "죽고 싶진 않아. 뭘 하면 되지?"], _fixer_0)
		4:
			hud.dialog("렌 · 픽서", "칩이 K-9의 손에 있었다니. 네 덕에 이 구역 장사가 다시 돌아가겠어.", ["보수는?"], _fixer_4)
		5:
			hud.dialog("렌 · 픽서", "지금은 조용해. 거리에서 소란이 생기면 가장 먼저 알려주지.", ["알았어."], Callable())
		_:
			hud.dialog("렌 · 픽서", "가서 일 끝내고 와. 시간 낭비하지 말고.", ["그래."], Callable())


func _fixer_0(i: int) -> void:
	if i == 1:
		Game.add_money(100)
		Game.say("+100 ₵", Util.C_YEL)
	hud.dialog("렌 · 픽서", "동쪽 재칼 구역. 놈들이 비싼 칩을 훔쳐 숨겨뒀어. 조직원부터 치우고 중앙의 칩을 가져와. 그 뒤엔 칩을 노리는 미친 놈이 하나 더 있을 거다.", ["맡지."], _fixer_0b)


func _fixer_0b(_i: int) -> void:
	camp_left = 8
	_set_stage(1)
	Game.say("임무 시작  네온 재칼 소탕", Util.C_YEL)


func _fixer_4(_i: int) -> void:
	Game.add_money(3500)
	Game.add_xp(450)
	Game.say("임무 완료  +3500 ₵", Util.C_YEL)
	_set_stage(5)
	hud.dialog("렌 · 픽서", "3500. 정산 끝. 거리에 일이 생기면 연락할게. 죽지 마.", ["또 보자."], Callable())
