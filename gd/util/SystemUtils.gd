class_name SystemUtils


static func generate_save_code() -> String:
    return CommonUtils.generate_uuid("save_")

static func generate_import_save_code() -> String:
    return CommonUtils.generate_uuid("import_save_")


static func set_sfx_volume(_value: int, _need_try: = false) -> void :
    var _db: = linear_to_db(float(_value) / 100)
    AudioServer.set_bus_volume_db(1, _db)
    if _need_try:
        GlobalSoundManager.play_sfx(SoundConstants.SFX_NAME.BUTTON_CLICK_0001)

static func set_bg_music_volume(_value: int) -> void :
    var _db: = linear_to_db(float(_value) / 100)
    AudioServer.set_bus_volume_db(2, _db)


static func enable_screen_rotation(_enable_screen_rotation: bool) -> void :
    if _enable_screen_rotation:
        DisplayServer.screen_set_orientation(DisplayServer.ScreenOrientation.SCREEN_SENSOR_LANDSCAPE)
    else:
        DisplayServer.screen_set_orientation(DisplayServer.ScreenOrientation.SCREEN_LANDSCAPE)

static func get_save_name(_save_summary_json: Dictionary) -> String:
    if _save_summary_json.has("save_name") and StringUtils.is_not_empty(_save_summary_json.save_name):
        return _save_summary_json.save_name

    return _save_summary_json.player_hero_json.name
