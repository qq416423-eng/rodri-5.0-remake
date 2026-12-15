# 经营支柱 M0.5: 调试面板截图
#
# 用法（需要 Xvfb 和软件渲染）：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path /root/workspace/rodri-5.0-remake res://tscn/test/EconDebugShot.tscn
#
# 截图存到 user:// 下，路径会打印出来。环境变量 ECON_SHOT_PATH 可以改保存位置。
extends Node

const DEBUG_INTERFACE = preload("res://tscn/game/interface/ws/EconomyDebugInterface.tscn")


func _ready() -> void :
    # 真实的新游戏流程，再给一个领地、几个士兵，让读数不为 0
    WSData.clear_data()
    WSLocationData.init_data()
    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)
    WSData.economy_data = {}
    WSData.system_counter = 17.0

    SoldierUtils.get_player_hero_json()["fief_info"] = ["MWCity0002"]
    for _day in range(1, 18):
        LocationUtils.handle_pending_income("MWCity0002")
    for _index in range(50):
        WSData.player_data.team.append(
            {"uid": "regular_soldier_0039", "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER}
        )
    WSData.refresh_wages()

    var _panel: EconomyDebugInterface = DEBUG_INTERFACE.instantiate()
    add_child(_panel)
    _panel.toggle()

    # 点几下按钮，让结果行有内容
    (_panel.find_child("AddMoney_10000", true, false) as Button).pressed.emit()
    (_panel.find_child("SpendMoney_1000", true, false) as Button).pressed.emit()
    (_panel.find_child("AddReputation_5", true, false) as Button).pressed.emit()

    var _delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _delay <= 0.0:
        _delay = 1.2
    await get_tree().create_timer(_delay, true).timeout
    await RenderingServer.frame_post_draw

    var _path: String = OS.get_environment("ECON_SHOT_PATH")
    if _path == "":
        _path = "user://econ_debug_shot.png"
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_SHOT saved=", _path, " size=", _image.get_size())
    get_tree().quit(0)
