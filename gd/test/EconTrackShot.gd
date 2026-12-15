# 经营支柱 M3 前置: 追踪面板和地图标记截图
#
# 用法（需要 Xvfb 和软件渲染）：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconTrackShot.tscn
#
# 截图存到 user:// 下，路径会打印出来。环境变量 ECON_SHOT_PATH 可以改保存位置。
# 环境变量 ECON_SHOT_EXPAND=1 时把第一条目标展开。
extends Node


func _ready() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    if OS.get_environment("ECON_SHOT_STANDALONE") == "1":
        await _shot_standalone()
        return

    var _mworld: Node = load("res://tscn/game/MWorldScene.tscn").instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    WSData.system_counter = 0.0
    WSData.economy_data = {}

    # 调试入口：加两条假目标
    _mworld._econ_track_panel_node._on_debug_add_pressed()
    EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
        EconomyTrackConstants.FIELD_TITLE: "击败森林强盗",
        EconomyTrackConstants.FIELD_TEAM_CODE: NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER,
        EconomyTrackConstants.FIELD_DUE_DAY: 25,
        EconomyTrackConstants.FIELD_DETAIL: "悬赏目标，赏金 1200 德里。",
    })
    if OS.get_environment("ECON_SHOT_EXPAND") == "1":
        _mworld._econ_track_panel_node.press_row(0)

    await get_tree().create_timer(1.5, true).timeout
    await RenderingServer.frame_post_draw

    var _path: String = OS.get_environment("ECON_SHOT_PATH")
    if _path == "":
        _path = "user://econ_track_shot.png"
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_SHOT saved=", _path, " size=", _image.get_size())
    get_tree().quit(0)


# 不搭大地图，只把追踪面板挂在一个灰底上截图（软件渲染下很快）
func _shot_standalone() -> void :
    # 固定成工程视口 1408×704，否则 headless/Xvfb 下拿到 2816×1408，图里大片空白
    get_window().size = Vector2i(1408, 704)
    var _background: ColorRect = ColorRect.new()
    _background.color = Color(0.25, 0.3, 0.25, 1.0)
    _background.custom_minimum_size = Vector2(1408, 704)
    _background.size = Vector2(1408, 704)
    add_child(_background)

    var _panel: EconomyTrackPanel = load("res://tscn/game/interface/ws/EconomyTrackPanel.tscn").instantiate()
    add_child(_panel)
    _panel._on_debug_add_pressed()
    # 第九轮补拍：期限改成「今天 + N 天」（验期限标红），N 用 ECON_SHOT_DUE_DAYS
    var _due_day: int = 25
    var _env_due: String = OS.get_environment("ECON_SHOT_DUE_DAYS")
    if _env_due != "":
        _due_day = EconomyTrackUtils.get_today() + int(_env_due)
    EconomyTrackUtils.add_target({
        EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
        EconomyTrackConstants.FIELD_TITLE: "击败森林强盗",
        EconomyTrackConstants.FIELD_TEAM_CODE: NpcTeamConstants.NPC_TEAM_CODE.FOREST_BANDIT_LEADER,
        EconomyTrackConstants.FIELD_DUE_DAY: _due_day,
        EconomyTrackConstants.FIELD_DETAIL: "悬赏目标，赏金 1200 德里。",
    })
    if OS.get_environment("ECON_SHOT_EXPAND") == "1":
        _panel.press_row(0)
    if OS.get_environment("ECON_SHOT_COLLAPSE") == "1":
        _panel.press_header()
    # 第九轮补拍：收起之后再添一条目标，窄条上就会贴「新」（验「新」标）
    if OS.get_environment("ECON_SHOT_NEW") == "1":
        EconomyTrackUtils.add_target({
            EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_BOUNTY,
            EconomyTrackConstants.FIELD_TITLE: "护商队到霜堡",
            EconomyTrackConstants.FIELD_DUE_DAY: _due_day,
            EconomyTrackConstants.FIELD_DETAIL: "商队等着出发，路上要打三仗。",
        })
        await get_tree().process_frame
        await get_tree().process_frame
    print(
        "ECON_SHOT new_tag=", _panel.is_new_tag_visible(),
        " due_warn=", _panel.is_due_warning(),
        " title=", _panel.title_node.text
    )

    await get_tree().process_frame
    await get_tree().process_frame
    await RenderingServer.frame_post_draw

    var _path: String = OS.get_environment("ECON_SHOT_PATH")
    if _path == "":
        _path = "user://econ_track_shot.png"
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_SHOT saved=", _path, " size=", _image.get_size())
    get_tree().quit(0)
