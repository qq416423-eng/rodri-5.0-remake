extends Node
func _ready() -> void :
	var _ok: bool = GlobalSoundManager.sfx_config.has(SoundConstants.SFX_NAME.COIN_0001)
	var _node = GlobalSoundManager.sfx_config.get(SoundConstants.SFX_NAME.COIN_0001)
	print("SFX_CHECK has_key=", _ok, " node_valid=", _node != null and is_instance_valid(_node))
	if _ok and _node != null:
		print("SFX_CHECK stream=", _node.stream != null, " bus=", _node.bus)
		GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.COIN_0001)
		print("SFX_CHECK play_ok=true")
	get_tree().quit(0 if _ok else 1)
