extends Node
## 합성한 wav 재생기

var _cache := {}
var _pool: Array[AudioStreamPlayer] = []
var _idx := 0
var _music: AudioStreamPlayer
var _rain: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.stream = _loop("music")
	_music.volume_db = -9.0
	add_child(_music)
	_rain = AudioStreamPlayer.new()
	_rain.stream = _loop("rain")
	_rain.volume_db = -20.0
	add_child(_rain)


func start_ambient() -> void:
	if Game.shot_mode:
		return
	if not _music.playing:
		_music.play()
	if not _rain.playing:
		_rain.play()


func set_music_duck(on: bool) -> void:
	create_tween().tween_property(_music, "volume_db", -18.0 if on else -9.0, 0.3)


func _loop(name: String) -> AudioStream:
	var s: AudioStreamWAV = (load("res://audio/%s.wav" % name) as AudioStreamWAV).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.data.size() / 2)
	return s


func _get_stream(name: String) -> AudioStream:
	if not _cache.has(name):
		var path := "res://audio/%s.wav" % name
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	if Game.shot_mode:
		return
	var st := _get_stream(name)
	if st == null:
		return
	var p := _pool[_idx]
	_idx = (_idx + 1) % _pool.size()
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func play3d(name: String, pos: Vector3, vol_db := 0.0, pitch := 1.0) -> void:
	if Game.shot_mode:
		return
	var st := _get_stream(name)
	if st == null:
		return
	var root := get_tree().current_scene
	if root == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.unit_size = 12.0
	p.max_distance = 140.0
	root.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
