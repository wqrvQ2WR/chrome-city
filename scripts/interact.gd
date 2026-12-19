class_name Interact
extends Node3D
## 상호작용 대상: NPC, 데이터 칩

var kind := "npc"          # npc | chip
var title := ""
var prompt := "대화"
var cb := Callable()
var _t := 0.0
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("interactable")
	if kind == "npc":
		var d := Util.humanoid(Color(0.12, 0.1, 0.2), Util.C_YEL, 1.82, 3.0)
		add_child(d.root)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 1.8
		cs.shape = cap
		cs.position.y = 0.9
		body.add_child(cs)
		add_child(body)
		var l := Util.label3d(title, Color(2.5, 2.3, 0.3), 0.006, 90, 10)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0, 2.5, 0)
		add_child(l)
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 0.98
		_ring.mesh = tm
		_ring.material_override = Util.glow(Util.C_YEL, 3.0)
		_ring.position.y = 0.06
		add_child(_ring)
		var light := OmniLight3D.new()
		light.light_color = Util.C_YEL
		light.light_energy = 1.8
		light.omni_range = 9.0
		light.position = Vector3(0, 2.2, 0)
		add_child(light)
	else:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.08, 0.35)
		m.mesh = bm
		m.material_override = Util.glow(Util.C_GRN, 5.0)
		m.position.y = 1.0
		add_child(m)
		_ring = m
		var light := OmniLight3D.new()
		light.light_color = Util.C_GRN
		light.light_energy = 2.5
		light.omni_range = 8.0
		light.position = Vector3(0, 1.4, 0)
		add_child(light)
		var l := Util.label3d(title, Color(0.5, 3.0, 1.5), 0.006, 90, 10)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0, 1.9, 0)
		add_child(l)


func _process(delta: float) -> void:
	_t += delta
	if kind == "chip":
		_ring.rotation.y += delta * 2.0
		_ring.position.y = 1.0 + sin(_t * 3.0) * 0.12
	elif _ring:
		_ring.scale = Vector3.ONE * (1.0 + sin(_t * 2.0) * 0.05)


func interact(p: Player) -> void:
	if cb.is_valid():
		cb.call()
