# 经营支柱: 还没看过渲染的界面，独立截图（不启动大地图，Xvfb 软件渲染）
#
# 1. 02_ledger  账本带领地明细（税率按钮、每日税金、幸福度）
# 2. 05_bounty  布告栏（3 张悬赏卡）
#
# 2a 之后临时雇佣兵没有独立界面了（并进原版野生雇佣兵对话），所以 07_hire 这张截图删掉。
#
# 用法：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe ECON_SHOT_DIR=/tmp/econ_ui_shots \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconUiShots.tscn
#
# 环境变量：
#   ECON_SHOT_DIR    截图保存目录，默认 /tmp/econ_ui_shots
#   ECON_SHOT_DELAY  每张截图前等几秒，默认 0.5
#   ECON_SHOT_ONLY   只截指定名字（逗号隔开），默认全截
extends Control

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")
const BOUNTY_BOARD = preload("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")

const FIEF_CODE_LIST: Array = ["MWCity0001", "MWCity0002"]
const SHOT_LOCATION_CODE: String = "MWCity0001"

var _out_dir: String = "/tmp/econ_ui_shots"
var _delay: float = 0.5
var _only: Array = []


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)

    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _env_delay > 0.0:
        _delay = _env_delay
    var _env_only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _env_only != "":
        _only = _env_only.split(",")

    _setup_data()
    await _shot_ledger()
    await _shot_bounty()

    print("ECON_UI_SHOT done dir=", _out_dir)
    get_tree().quit(0)


func _shot(_name: String) -> void :
    if not _only.is_empty() and not _only.has(_name):
        return
    await get_tree().create_timer(_delay, true).timeout
    await RenderingServer.frame_post_draw
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _out_dir + "/" + _name + ".png"
    _image.save_png(_path)
    print("ECON_UI_SHOT saved=", _path, " size=", _image.get_size())


# ------------------------------------------------------------------ 账本

func _shot_ledger() -> void :
    if not _only.is_empty() and not _only.has("02_ledger"):
        return
    var _mask: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask)
    _mask.init()
    await _shot("02_ledger")
    _mask.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 布告栏

func _shot_bounty() -> void :
    if not _only.is_empty() and not _only.has("05_bounty"):
        return
    var _board: = BOUNTY_BOARD.instantiate()
    add_child(_board)
    _board.init(SHOT_LOCATION_CODE)
    _board.show()
    await _shot("05_bounty")
    _board.queue_free()
    await get_tree().process_frame


# ------------------------------------------------------------------ 数据

func _setup_data() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    # 两块领地：账本的领地明细一段要放得下两块地的税率按钮和幸福度行
    var _hero: Dictionary = SoldierUtils.get_player_hero_json()
    _hero["fief_info"] = FIEF_CODE_LIST.duplicate()
    for _code: String in FIEF_CODE_LIST:
        var _data: Dictionary = LocationUtils.get_location_data(_code)
        _data["tax_ratio"] = 0.2
        _data["happiness_level"] = 500.0
        _data["pending_income"] = 330

    # 上一期和本期各记几笔，让账本有内容
    WSData.system_counter = 7.0
    EconomyUtils.record_income(6600, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(1200, EconomyConstants.CATEGORY_BUILD)
    EconomyUtils.record_income(240, EconomyConstants.CATEGORY_STALL)
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()
    WSData.system_counter = 27.0
    EconomyUtils.record_income(3300, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(180, EconomyConstants.CATEGORY_STALL)
