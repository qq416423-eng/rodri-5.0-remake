extends Node
# 对比同一场景的原始动作库和 BSSoldier._ready 中实际安装的动作库。
# 方法轨道改接日志接收器，保留原关键帧时序及参数，避免触发战斗副作用。
# 运行：godot --headless --fixed-fps 60 res://tools/ProbeAnimEquivalence.tscn

const PARTS := [
	"Shape/Body", "Shape/Hair", "Shape/Armour", "Shape/Helmet",
	"Shape/ViceWeapon", "Shape/MainWeapon", "Shape/Blood", "Shape/BShield",
	"BackShape/MainWeapon", "ShapeBottom/Shadow",
]
const SOLDIER := "res://tscn/game/soldier/BSSoldier.tscn"
class Sink extends Node:
	var events := []
	func record(event) -> void:
		events.append(event)

var source: AnimationLibrary
var optimized: AnimationLibrary
var sinks: Array[Sink] = []
var controls: Array[AnimationPlayer] = []
var sprites: Array = []
var checks := 0
var failures := 0
var events := 0
var changed := 0
var saved := 0

func _fail(message: String) -> void:
	failures += 1
	if failures <= 12:
		print("ANIM_FAIL ", message)

func _recording_library(input: AnimationLibrary) -> AnimationLibrary:
	var result := AnimationLibrary.new()
	for key in input.get_animation_list():
		var clip = input.get_animation(key).duplicate() as Animation
		for i in clip.get_track_count():
			if clip.track_get_type(i) != Animation.TYPE_METHOD:
				continue
			for k in clip.track_get_key_count(i):
				var original = clip.track_get_key_value(i,k)
				clip.track_set_key_value(i,k,{"method":&"record","args":[[str(clip.track_get_path(i)), original]]})
			clip.track_set_path(i, ^"Log")
		result.add_animation(key, clip)
	return result

func _spawn(scene: PackedScene, original: bool) -> void:
	var soldier = scene.instantiate()
	var player = soldier.get_node("Animation/ActionAnimation") as AnimationPlayer
	if original:
		source = player.get_animation_library(&"")
	var log_sink := Sink.new()
	log_sink.name = "Log"
	soldier.add_child(log_sink)
	soldier.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(soldier)
	if not original:
		optimized = player.get_animation_library(&"")
	var parts = []
	for path in PARTS:
		parts.append(soldier.get_node(path))
	sprites.append(parts)
	sinks.append(log_sink)
	controls.append(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_recording_library(source if original else optimized))

func _check(tag) -> void:
	checks += 1
	if controls[0].current_animation != controls[1].current_animation or controls[0].is_playing() != controls[1].is_playing():
		_fail("playback changed at "+tag)
	if controls[0].is_playing() and controls[1].is_playing() and controls[0].current_animation_position != controls[1].current_animation_position:
		_fail("position changed at "+tag)
	if sinks[0].events != sinks[1].events:
		_fail("event change at %s %s / %s" % [tag,sinks[0].events,sinks[1].events])
	events += sinks[0].events.size()
	sinks[0].events.clear()
	sinks[1].events.clear()
	for i in PARTS.size():
		var a: Sprite2D = sprites[0][i]
		var b: Sprite2D = sprites[1][i]
		if a.frame != b.frame or a.self_modulate != b.self_modulate or a.modulate != b.modulate:
			_fail("%s %s  frame=%s/%s" % [tag,PARTS[i],a.frame,b.frame])

func _ready() -> void:
	var scene = load(SOLDIER) as PackedScene
	_spawn(scene,true)
	_spawn(scene,false)
	var names = source.get_animation_list()
	if names != optimized.get_animation_list():
		_fail("missing clips")
	for key in names:
		var old := source.get_animation(key)
		var new := optimized.get_animation(key)
		if old.get_track_count() != new.get_track_count():
			changed += 1
			saved += old.get_track_count() - new.get_track_count()
		if old.length != new.length or old.loop_mode != new.loop_mode:
			_fail("duration or loop changed "+key)
		for speed in [1.0, 1.91]:
			for p in controls:
				p.speed_scale = speed
				p.play(key)
			_check("%s play" % key)
			for tick in range(ceili(old.length * 60.0)+7):
				for p in controls:
					p.advance(0.0 if tick == 0 else 1.0/60)
				_check("%s tick %d" % [key,tick])
		for update in [false,true]:
			for pos in [0.0,0.07,0.5,0.913,1.0,0.0]:
				for p in controls:
					p.play(key)
					p.seek(pos * old.length, update)
				_check("%s seek %s,%s" % [key,pos,update])
				for p in controls:
					p.advance(1.0/9)
				_check("%s after seek" % key)
		for p in controls:
			p.play_backwards(key)
		for tick in range(ceil(old.length * 15.0)+3):
			for p in controls:
				p.advance(1.0/15)
			_check("%s reverse %d" % [key,tick])
		for p in controls:
			p.stop()
		_check("%s stop" % key)
	for first in names:
		for second in names:
			for p in controls:
				p.play(first)
				p.advance(0.035)
				p.play(second)
				p.seek(0.012, false)
				p.advance(0.23)
			_check("switch %s -> %s" % [first,second])
	if changed == 0 or events == 0:
		_fail("no changes or events observed")
	print("ANIM_SUMMARY clips=%d changed=%d tracks_saved=%d checks=%d events=%d failures=%d" % [names.size(),changed,saved,checks,events,failures])
	get_tree().quit(1 if failures else 0)
