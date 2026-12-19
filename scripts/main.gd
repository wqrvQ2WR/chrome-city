extends Node3D
## 부트스트랩. --shot 인자가 있으면 자동 촬영 후 종료한다.

var world: World
var player: Player
var hud: Hud
var quest: Quest


func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	Game.shot_mode = "--shot" in args
	world = World.new()
	add_child(world)
	world.build()
	player = Player.new()
	add_child(player)
	player.global_position = world.spawn_point + Vector3(0, 0.2, 0)
	hud = Hud.new()
	add_child(hud)
	quest = Quest.new()
	add_child(quest)
	hud.setup(player, world, quest)
	quest.setup(player, world, hud)
	player.yaw = 0.0
	Sfx.start_ambient()
	if Game.shot_mode:
		_run_shots()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s.png" % [dir, name])
	print("SHOT ", name, " fps=", Engine.get_frames_per_second())


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run_shots() -> void:
	await _wait(2.5)
	await _snap("1_street")
	# 전투: 광장 밖 도로에 적 배치
	player.global_position = Vector3(0, 0.2, 40)
	player.yaw = 0.0
	player.pitch = -0.12
	for i in 5:
		var e := Enemy.new()
		world.add_child(e)
		e.global_position = Vector3(-6 + i * 3.0, 0.2, 0 - i * 2.0)
		e.setup("heavy" if i == 2 else "grunt", 2, "shot", player)
		e._alert()
	await _wait(1.6)
	for k in 4:
		player.fire_cd = 0.0
		player._fire(Player.WEAPONS[1])
		await _wait(0.07)
	await _snap("2_combat")
	player.ram = 6.0
	player._set_scan(true)
	await _wait(0.6)
	await _snap("3_scan")
	player._set_scan(false)
	quest._on_fixer()
	await _wait(0.3)
	await _snap("4_dialog")
	hud._pick(0)
	player.global_position = Vector3(30, 0.2, 80)
	player.yaw = -0.6
	player.pitch = 0.05
	await _wait(1.0)
	await _snap("5_city")
	Game.points = 2
	hud._toggle_sheet()
	await _wait(0.4)
	await _snap("6_sheet")
	get_tree().quit()
