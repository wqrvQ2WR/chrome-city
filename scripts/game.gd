extends Node
## 전역 상태: 돈, 경험치, 레벨, 능력치, 입력 등록

signal money_changed
signal xp_changed
signal leveled(level: int)
signal toast(text: String, color: Color)
signal enemy_killed(enemy: Node)

var money := 500
var xp := 0
var level := 1
var points := 0
var attr := {"body": 0, "gun": 0, "hack": 0, "reflex": 0}
var kills := 0
var play_time := 0.0
var shot_mode := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()


func _process(delta: float) -> void:
	play_time += delta


func xp_needed() -> int:
	return 80 + level * 60


func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		points += 1
		leveled.emit(level)
		Sfx.play("levelup")
	xp_changed.emit()


func add_money(n: int) -> void:
	money += n
	money_changed.emit()


func say(text: String, color: Color = Color(0, 0.94, 1)) -> void:
	toast.emit(text, color)


func reset() -> void:
	money = 500; xp = 0; level = 1; points = 0; kills = 0; play_time = 0.0
	attr = {"body": 0, "gun": 0, "hack": 0, "reflex": 0}


func _key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = key
	InputMap.action_add_event(action, e)


func _mouse(action: String, btn: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventMouseButton.new()
	e.button_index = btn
	InputMap.action_add_event(action, e)


func _register_inputs() -> void:
	_key("move_forward", KEY_W); _key("move_forward", KEY_UP)
	_key("move_back", KEY_S); _key("move_back", KEY_DOWN)
	_key("move_left", KEY_A); _key("move_left", KEY_LEFT)
	_key("move_right", KEY_D); _key("move_right", KEY_RIGHT)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_SHIFT)
	_key("dash", KEY_E)
	_key("reload", KEY_R)
	_key("hack", KEY_Q)
	_key("interact", KEY_F)
	_key("medkit", KEY_H)
	_key("pause", KEY_ESCAPE)
	_key("sheet", KEY_TAB)
	_key("w1", KEY_1); _key("w2", KEY_2); _key("w3", KEY_3)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_mouse("aim", MOUSE_BUTTON_RIGHT)
	_mouse("wheel_up", MOUSE_BUTTON_WHEEL_UP)
	_mouse("wheel_down", MOUSE_BUTTON_WHEEL_DOWN)
