class_name Pickup
extends Node3D
## 전리품: 크레딧, 탄약, 맥스닥

var kind := "money"
var amount := 1
var player: Player
var t := 0.0
var mesh: MeshInstance3D
var vel := Vector3(randf_range(-2, 2), 4.0, randf_range(-2, 2))
var life := 40.0


func _ready() -> void:
	mesh = MeshInstance3D.new()
	var col := Util.C_YEL
	match kind:
		"money":
			var m := BoxMesh.new()
			m.size = Vector3(0.28, 0.28, 0.28)
			mesh.mesh = m
			col = Util.C_YEL
		"ammo":
			var m := BoxMesh.new()
			m.size = Vector3(0.4, 0.22, 0.26)
			mesh.mesh = m
			col = Util.C_CYAN
		"med":
			var m := SphereMesh.new()
			m.radius = 0.2
			m.height = 0.4
			mesh.mesh = m
			col = Util.C_GRN
	mesh.material_override = Util.glow(col, 4.0)
	add_child(mesh)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.2
	l.omni_range = 4.0
	add_child(l)


func _process(delta: float) -> void:
	t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if vel != Vector3.ZERO:
		vel.y -= 14.0 * delta
		global_position += vel * delta
		if global_position.y < 0.5:
			global_position.y = 0.5
			vel = Vector3.ZERO
	else:
		mesh.position.y = sin(t * 4.0) * 0.08
	mesh.rotation.y += delta * 3.0
	if player == null or player.dead:
		return
	var d := global_position.distance_to(player.global_position + Vector3(0, 0.9, 0))
	if d < 7.0 and vel == Vector3.ZERO:
		global_position = global_position.move_toward(player.global_position + Vector3(0, 0.9, 0), delta * (6.0 + (7.0 - d) * 4.0))
	if d < 1.3:
		_collect()


func _collect() -> void:
	match kind:
		"money":
			Game.add_money(amount)
			Sfx.play("pickup", -6.0, 1.0 + randf() * 0.2)
			Util.float_text(get_parent(), global_position + Vector3(0, 0.5, 0), "+%d" % amount, Util.C_YEL, 60)
		"ammo":
			player.add_ammo_all(0.45)
			Sfx.play("pickup", -4.0, 0.8)
			Game.say("탄약 획득", Util.C_CYAN)
		"med":
			player.medkits = mini(player.medkits + 1, 5)
			Sfx.play("pickup", -4.0, 0.7)
			Game.say("맥스닥 획득", Util.C_GRN)
	queue_free()
