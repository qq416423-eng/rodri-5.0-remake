extends Node

@onready var button_click_0001_node: AudioStreamPlayer = $SFX / ButtonClick0001
@onready var button_click_0002_node: AudioStreamPlayer = $SFX / ButtonClick0002
@onready var button_click_0003_node: AudioStreamPlayer = $SFX / ButtonClick0003
@onready var button_click_0004_node: AudioStreamPlayer = $SFX / ButtonClick0004
@onready var button_click_0005_node: AudioStreamPlayer = $SFX / ButtonClick0005
@onready var click_left_node: AudioStreamPlayer = $SFX / ClickLeft
@onready var click_right_node: AudioStreamPlayer = $SFX / ClickRight
@onready var draw_sword_node: AudioStreamPlayer = $SFX / DrawSword
# 经营支柱: 金币音效
@onready var coin_0001_node: AudioStreamPlayer = $SFX / Coin0001
@onready var rain_sfx_node: AudioStreamPlayer = $Environment / RainSFX
@onready var bg_music_node: AudioStreamPlayer = $MusicRoot / BGMusic

const HEAVY_RAIN_1 = preload("res://resource/sound/environment/heavy_rain_1.mp3")
const LIGHT_RAIN_1 = preload("res://resource/sound/environment/light_rain_1.mp3")

enum RAIN_SFX_ENUM{
    LIGHT_RAIN, 
    HEAVY_RAIN, 
    NO_RAIN
}
const LIGHT_RAIN_VOLUME_DB = -20
const HEAVY_RAIN_VOLUME_DB = -10

var sfx_config: = {}
var current_rain_sfx: = RAIN_SFX_ENUM.NO_RAIN
var target_rain_sfx: = RAIN_SFX_ENUM.NO_RAIN
var is_changing_rain_sfx: = false

enum BG_MUSIC_TYPE_ENUM{
    DEFAULT, 
    BATTLE
}

const BS_MUSIC_CONFIG: = {
    BG_MUSIC_TYPE_ENUM.DEFAULT: {
        "path_list": [
            "res://resource/sound/music/dawn_of_the_kingdom.mp3", 
            "res://resource/sound/music/town.mp3", 
            "res://resource/sound/music/623427__zhr__medieval-various-music.mp3", 
            "res://resource/sound/music/dawn_of_the_kingdom.mp3", 
            "res://resource/sound/music/588644__gertraut_hecher__mysterious-world-glittering-crystals.wav", 
            "res://resource/sound/music/769807__soundsandrebounds__shakespeare-lover-and-his-lass-lute-and-wood-flute.wav", 
        ]
    }, 
    BG_MUSIC_TYPE_ENUM.BATTLE: {
        "path_list": [
            "res://resource/sound/music/defencing_battle.mp3", 
            "res://resource/sound/music/sea_battle.mp3", 
            "res://resource/sound/music/sea_battle_2.mp3", 
            "res://resource/sound/music/trailer.mp3", 
        ]
    }
}

func _ready() -> void :
    sfx_config = {
        SoundConstants.SFX_NAME.BUTTON_CLICK_0001: button_click_0001_node, 
        SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH: button_click_0002_node, 
        SoundConstants.SFX_NAME.BUTTON_CLICK_0003_LIST: button_click_0003_node, 
        SoundConstants.SFX_NAME.BUTTON_CLICK_0004_BATTLE: button_click_0004_node, 
        SoundConstants.SFX_NAME.BUTTON_CLICK_0005_CHARGE: button_click_0005_node, 
        SoundConstants.SFX_NAME.CLICK_LEFT: click_left_node, 
        SoundConstants.SFX_NAME.CLICK_RIGHT: click_right_node, 
        SoundConstants.SFX_NAME.DRAW_SWORD: draw_sword_node, 
        SoundConstants.SFX_NAME.COIN_0001: coin_0001_node, 
    }

func play_sfx(_sfx_name: SoundConstants.SFX_NAME) -> void :
    sfx_config.get(_sfx_name).play()

# DATA-B: 音频系统 — 冲锋号随机音效列表（v60x 新增）
const CHARGE_HORN_PATH_LIST := [
    "res://resource/sound/sfx/charge_horn/raidhorn_01.mp3",
    "res://resource/sound/sfx/charge_horn/raidhorn_02.mp3",
    "res://resource/sound/sfx/charge_horn/raidhorn_03.mp3",
    "res://resource/sound/sfx/charge_horn/raidhorn_04.mp3",
]

var charge_horn_node: AudioStreamPlayer = null
var _last_charge_horn_index := -1

# DATA-B: 音频系统 — 播放冲锋号；播放节点懒创建，正在播放时直接忽略，避免多条叠音
func play_charge_horn_sfx() -> void:
    if charge_horn_node == null:
        charge_horn_node = AudioStreamPlayer.new()
        charge_horn_node.bus = "SFX"
        add_child(charge_horn_node)

    if charge_horn_node.playing:
        return

    _last_charge_horn_index = _play_random_raw_sfx(CHARGE_HORN_PATH_LIST, charge_horn_node, _last_charge_horn_index)

# DATA-B: 音频系统 — 皮/布类装备判定阈值：重量低于该值视为皮革布料（v60x 新增）
const LEATHER_CLOTH_MAX_WEIGHT_DIC := {
    "ARMOUR": 10,
    "HELMET": 2.5,
    "SHOULDER": 2.5,
    "SHOE": 2.5,
}

const LEATHER_CLICK_PATH_LIST := [
    "res://resource/sound/sfx/leather_equip/equip_leather1.mp3",
    "res://resource/sound/sfx/leather_equip/equip_leather2.mp3",
    "res://resource/sound/sfx/leather_equip/equip_leather3.mp3",
    "res://resource/sound/sfx/leather_equip/equip_leather4.mp3",
    "res://resource/sound/sfx/leather_equip/equip_leather5.mp3",
    "res://resource/sound/sfx/leather_equip/equip_leather6.mp3",
]

var leather_click_node: AudioStreamPlayer = null
var _last_leather_click_index := -1

# DATA-B: 音频系统 — 皮/布装备点击音（连续随机，不重复上一条）
func play_leather_click_sfx() -> void:
    if leather_click_node == null:
        leather_click_node = AudioStreamPlayer.new()
        leather_click_node.bus = "SFX"
        add_child(leather_click_node)

    _last_leather_click_index = _play_random_raw_sfx(LEATHER_CLICK_PATH_LIST, leather_click_node, _last_leather_click_index)

# DATA-B: 音频系统 — 判定是否皮/布类装备（供调用方决定走皮革点击音还是金属点击音）
static func is_leather_cloth_item(_goods_json) -> bool:
    if _goods_json == null or not (_goods_json is Dictionary):
        return false

    var _etype: String = _goods_json.get("etype", "")
    if not LEATHER_CLOTH_MAX_WEIGHT_DIC.has(_etype):
        return false

    var _weight = _goods_json.get("weight", 0)
    return _weight < LEATHER_CLOTH_MAX_WEIGHT_DIC[_etype]

# DATA-B: 音频系统 — 会触发装备点击音的装备类型（v60x 新增）
const EQUIP_CLICK_ETYPE_LIST := ["WEAPON", "HELMET", "SHOULDER", "ARMOUR", "SHOE", "HARMOUR"]

# DATA-B: 音频系统 — 判定该物品是否属于会响点击音的装备
static func is_click_equip_item(_goods_json) -> bool:
    if _goods_json == null or not (_goods_json is Dictionary):
        return false

    return EQUIP_CLICK_ETYPE_LIST.has(_goods_json.get("etype", ""))

# DATA-B: 音频系统 — 下界合金（强化星级≥5）装备点击音的星级阈值（v60x 新增）
const NETHERITE_MIN_STAR := 5

const DIAMOND_EQUIP_CLICK_PATH_LIST := [
    "res://resource/sound/sfx/armour_equip/equip_diamond1.mp3",
    "res://resource/sound/sfx/armour_equip/equip_diamond2.mp3",
    "res://resource/sound/sfx/armour_equip/equip_diamond3.mp3",
    "res://resource/sound/sfx/armour_equip/equip_diamond4.mp3",
    "res://resource/sound/sfx/armour_equip/equip_diamond5.mp3",
    "res://resource/sound/sfx/armour_equip/equip_diamond6.mp3",
]

const NETHERITE_EQUIP_CLICK_PATH_LIST := [
    "res://resource/sound/sfx/armour_equip/equip_netherite1.mp3",
    "res://resource/sound/sfx/armour_equip/equip_netherite2.mp3",
    "res://resource/sound/sfx/armour_equip/equip_netherite3.mp3",
    "res://resource/sound/sfx/armour_equip/equip_netherite4.mp3",
]

var equip_click_node: AudioStreamPlayer = null
var _last_diamond_click_index := -1
var _last_netherite_click_index := -1

# DATA-B: 音频系统 — 金属装备点击音：星级达到 NETHERITE_MIN_STAR 走下界合金音，否则走钻石音
func play_equip_click_sfx(_star: int = 0) -> void:
    if equip_click_node == null:
        equip_click_node = AudioStreamPlayer.new()
        equip_click_node.bus = "SFX"
        add_child(equip_click_node)

    if _star >= NETHERITE_MIN_STAR:
        _last_netherite_click_index = _play_random_raw_sfx(NETHERITE_EQUIP_CLICK_PATH_LIST, equip_click_node, _last_netherite_click_index)
    else:
        _last_diamond_click_index = _play_random_raw_sfx(DIAMOND_EQUIP_CLICK_PATH_LIST, equip_click_node, _last_diamond_click_index)

# DATA-B: 音频系统 — 从路径表随机取一条播放，避开上一条；load 失败时保持原状并返回旧索引
func _play_random_raw_sfx(_path_list: Array, _node: AudioStreamPlayer, _last_index: int) -> int:
    var _index := randi() % _path_list.size()
    while (_index == _last_index and _path_list.size() > 1):
        _index = randi() % _path_list.size()

    var _path: String = _path_list[_index]
    var _stream = load(_path)
    if _stream == null:
        return _last_index

    _node.stream = _stream
    _node.play()
    return _index

func handle_weather_sfx(_weather: MWorldConstants.WEATHER_TYPE_ENUM) -> void :
    match _weather:
        MWorldConstants.WEATHER_TYPE_ENUM.SMALL_RAIN:
            GlobalSoundManager.play_light_rain_sfx()
        MWorldConstants.WEATHER_TYPE_ENUM.BIG_RAIN:
            GlobalSoundManager.play_heavy_rain_sfx()
        MWorldConstants.WEATHER_TYPE_ENUM.CLEAR:
            GlobalSoundManager.stop_rain_sfx()

func play_light_rain_sfx() -> void :
    target_rain_sfx = RAIN_SFX_ENUM.LIGHT_RAIN
    _change_rain_sfx()

func play_heavy_rain_sfx() -> void :
    target_rain_sfx = RAIN_SFX_ENUM.HEAVY_RAIN
    _change_rain_sfx()

func stop_rain_sfx() -> void :
    target_rain_sfx = RAIN_SFX_ENUM.NO_RAIN
    _change_rain_sfx()






func _change_rain_sfx() -> void :
    if is_changing_rain_sfx:
        return

    if current_rain_sfx == target_rain_sfx:
        return

    is_changing_rain_sfx = true
    current_rain_sfx = target_rain_sfx

    var _tween: = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(rain_sfx_node, "volume_db", -80, 1.0)
    # FIX-A: 防卡死 — 不再 await tween.finished（tween 被 kill 时该 await 永不返回，is_changing_rain_sfx 会永久为 true）
    await get_tree().create_timer(1.0).timeout

    # FIX-A: 防卡死 — 淡出期间天气可能又变了，以最新目标为准；旧写法这里直接 return 会留下 is_changing_rain_sfx=true
    if target_rain_sfx == RAIN_SFX_ENUM.NO_RAIN:
        rain_sfx_node.stop()
        current_rain_sfx = RAIN_SFX_ENUM.NO_RAIN
        is_changing_rain_sfx = false
        _change_rain_sfx()
        return

    var _target_volume_db: = 0
    match target_rain_sfx:
        RAIN_SFX_ENUM.LIGHT_RAIN:
            rain_sfx_node.stream = LIGHT_RAIN_1
            _target_volume_db = LIGHT_RAIN_VOLUME_DB
        RAIN_SFX_ENUM.HEAVY_RAIN:
            rain_sfx_node.stream = HEAVY_RAIN_1
            _target_volume_db = HEAVY_RAIN_VOLUME_DB

    rain_sfx_node.stream.loop = true
    rain_sfx_node.play()
    # FIX-A: 防卡死 — 记录已生效的雨声，避免淡变期间天气变化后又多跑一轮
    current_rain_sfx = target_rain_sfx

    _tween = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(rain_sfx_node, "volume_db", _target_volume_db, 1.0)
    # FIX-A: 防卡死 — 同上，淡入也用定时器等待，避免 tween 被 kill 后协程永久挂起
    await get_tree().create_timer(1.0).timeout
    is_changing_rain_sfx = false
    _change_rain_sfx()

# DATA-B: 音频系统 — BOSS 战专属曲目表（敌方队伍码 → 曲目，v60x 新增）
const BOSS_MUSIC_CONFIG := {
    "ROBBER_LEADER": "res://resource/sound/music/boss/boss_battle_2.mp3",
    "FOREST_BANDIT_LEADER": "res://resource/sound/music/boss/boss_battle_2.mp3",
    "PIRATE_LEADER": "res://resource/sound/music/boss/boss_battle_2.mp3",
    "STEPPE_BANDIT_BOSS": "res://resource/sound/music/boss/boss_battle_1.mp3",
    "DESERT_BANDIT_BOSS": "res://resource/sound/music/boss/boss_battle_1.mp3",
    "IMPERIAL_UNION_ARMY_1": "res://resource/sound/music/boss/boss_battle_1.mp3",
    "IMPERIAL_UNION_ARMY_2": "res://resource/sound/music/boss/boss_battle_1.mp3",
    "CONQUEST_KNIGHT": "res://resource/sound/music/boss/boss_battle_3.mp3",
}

var current_boss_music_path := ""

# DATA-B: 音频系统 — BOSS 曲播放概率（未命中则退回普通战斗曲）
const BOSS_MUSIC_PLAY_CHANCE := 0.5

# DATA-B: 音频系统 — 平原地形默认曲替换概率与候选曲目
const WORLD_PLAINS_AMBIENT_PLAY_CHANCE := 0.5
const WORLD_PLAINS_AMBIENT_PATH_LIST := [
    "res://resource/sound/music/world_plains/plains_ambient_1.mp3",
    "res://resource/sound/music/world_plains/plains_ambient_2.mp3",
    "res://resource/sound/music/world_plains/plains_ambient_3.mp3",
    "res://resource/sound/music/world_plains/plains_ambient_4.mp3",
]

# DATA-B: 音频系统 — 平原战场曲替换概率与候选曲目
const PLAINS_BATTLE_MUSIC_PLAY_CHANCE := 0.5
const PLAINS_BATTLE_MUSIC_PATH_LIST := [
    "res://resource/sound/music/battle_plains/plains_battle_1.mp3",
    "res://resource/sound/music/battle_plains/plains_battle_2.mp3",
]

# DATA-B: 音频系统 — 战斗音乐入口：BOSS 曲 → 平原战场曲 → 普通战斗曲 三级回落
func change_battle_music(_enemy_npc_team_code: String) -> void:
    if BOSS_MUSIC_CONFIG.has(_enemy_npc_team_code) and randf() < BOSS_MUSIC_PLAY_CHANCE:
        change_music(BG_MUSIC_TYPE_ENUM.BATTLE, BOSS_MUSIC_CONFIG[_enemy_npc_team_code], true)
        return

    if WSData.get_player_terrain_type() == MWorldConstants.TERRAIN_TYPE_ENUM.FLATLANDS \
    and randf() < PLAINS_BATTLE_MUSIC_PLAY_CHANCE:
        change_music(BG_MUSIC_TYPE_ENUM.BATTLE, PLAINS_BATTLE_MUSIC_PATH_LIST.pick_random(), true)
        return

    change_music(BG_MUSIC_TYPE_ENUM.BATTLE)

var current_bg_music_path: = ""
var current_bg_music_type: = BG_MUSIC_TYPE_ENUM.DEFAULT

# DATA-B: 音频系统 — 支持指定曲目 _fixed_path 与强制重播 _force_restart（change_battle_music 的 BOSS/平原战曲需要）
func change_music(_type: BG_MUSIC_TYPE_ENUM, _fixed_path: String = "", _force_restart: bool = false) -> void :
    if not _force_restart and bg_music_node.playing and current_bg_music_type == _type and current_boss_music_path == _fixed_path:

        return
    # BUGFIX: 修女曲标志复位——对齐v60x, change_music 开头复位 _nun_music_playing, 避免修女曲播放期间被本函数切走后标志泄漏、教堂音乐永久哑
    _nun_music_playing = false

    var _path_list = BS_MUSIC_CONFIG.get(_type).path_list
    var _path = _fixed_path
    if _path == "":
        # DATA-B: 音频系统 — 平原地形播默认曲时按概率换成平原环境曲（v60x 新增）
        if _type == BG_MUSIC_TYPE_ENUM.DEFAULT \
        and not WSData.player_data.is_empty() \
        and WSData.get_player_terrain_type() == MWorldConstants.TERRAIN_TYPE_ENUM.FLATLANDS \
        and randf() < WORLD_PLAINS_AMBIENT_PLAY_CHANCE:
            _path = WORLD_PLAINS_AMBIENT_PATH_LIST.pick_random()
        elif _path_list.size() == 1:
            _path = _path_list[0]
        elif ArrayUtils.is_empty(_path_list):
            return
        else:
            _path = current_bg_music_path
            while (_path == current_bg_music_path):
                _path = _path_list.pick_random()

    # BUGFIX: 先load再淡出/写type——原顺序先淡出到-80再load, load失败return时音量停在-80且type已被改,
    # 导致该类型音乐永久静音+判重污染; 改为load成功后才淡出和写type, load失败时音量/type都不动(对齐v60x)
    var _new_stream: AudioStream = load(_path)
    if _new_stream == null:
        return
    current_bg_music_type = _type
    if bg_music_node.playing:
        var _tween: = get_tree().create_tween()
        _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tween.tween_property(bg_music_node, "volume_db", -80, 2.0)
        await _tween.finished

    # DATA-B: 音频系统 — 记录已生效曲目与 BOSS 曲目，供下次 change_music 判重与 change_battle_music 使用
    current_bg_music_path = _path
    current_boss_music_path = _fixed_path

    bg_music_node.stream = _new_stream
    bg_music_node.volume_db = -80
    bg_music_node.play()
    var _tween: = get_tree().create_tween()
    _tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween.tween_property(bg_music_node, "volume_db", -5, 2.0)

func _on_bg_music_finished() -> void :
    change_music(current_bg_music_type)

# 正在坠机的修改 - 修女对话背景乐
var _nun_music_playing: bool = false
var _saved_bg_music_type: int = BG_MUSIC_TYPE_ENUM.DEFAULT

func play_nun_music() -> void :
    if _nun_music_playing:
        return
    _nun_music_playing = true
    _saved_bg_music_type = current_bg_music_type
    # 快速淡出当前音乐(0.3秒)，同时加载修女音乐
    if bg_music_node.playing:
        var _tween_out: = get_tree().create_tween()
        _tween_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tween_out.tween_property(bg_music_node, "volume_db", -80, 0.3)
        await _tween_out.finished
    # 用load()通过import系统加载mp3str，与原版音乐加载方式一致
    var _path: String = "res://resource/sound/music/nun_church_miracle.mp3"
    var _stream: AudioStreamMP3 = load(_path)
    # FIX-A: 防崩 — 修女曲加载失败时把音量恢复到正常值，否则淡出后停在 -80 变成永久静音
    if _stream == null:
        _nun_music_playing = false
        bg_music_node.volume_db = -5
        return
    _stream.loop = true
    bg_music_node.stream = _stream
    bg_music_node.volume_db = -80
    bg_music_node.play()
    var _tween_in: = get_tree().create_tween()
    _tween_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tween_in.tween_property(bg_music_node, "volume_db", -5, 0.5)

func stop_nun_music() -> void :
    if not _nun_music_playing:
        return
    _nun_music_playing = false
    if bg_music_node.playing:
        var _tween_out: = get_tree().create_tween()
        _tween_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tween_out.tween_property(bg_music_node, "volume_db", -80, 0.3)
        await _tween_out.finished
    # 修复: 必须先停止播放，否则change_music会因为bg_music_node.playing==true且类型相同而直接return
    bg_music_node.stop()
    change_music(_saved_bg_music_type)
