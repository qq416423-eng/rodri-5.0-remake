# 经营支柱 M1: 账本界面截图
#
# 用法（需要 Xvfb 和软件渲染）：
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path /root/workspace/rodri-5.0-remake res://tscn/test/EconLedgerShot.tscn
#
# 截图存到 user:// 下，路径会打印出来。环境变量 ECON_SHOT_PATH 可以改保存位置。
extends Node

const INCOME_DETAIL_MASK = preload("res://tscn/game/interface/ws/IncomeDetailMaskInterface.tscn")


func _ready() -> void :
    WSData.player_data = {"money": 100000, "team": [], "goods": [], "morale": 60.0}
    WSData.system_counter = 10.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}

    # 上期
    EconomyUtils.record_income(6600, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(300, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(1200, EconomyConstants.CATEGORY_BUILD)
    WSData.player_data["money"] = 100000 + 6600 - 300 - 1200
    WSData.system_counter = 20.0
    EconomyUtils.close_period_if_needed()

    # 本期
    EconomyUtils.record_income(2000, EconomyConstants.CATEGORY_TAX)
    EconomyUtils.record_spend(400, EconomyConstants.CATEGORY_WAGE)
    EconomyUtils.record_spend(500, EconomyConstants.CATEGORY_BUILD)
    WSData.player_data["money"] = WSData.get_player_money() + 2000 - 400 - 500 + 300
    WSData.system_counter = 37.0
    WSData.unpaid_wages = 500

    var _mask: = INCOME_DETAIL_MASK.instantiate()
    add_child(_mask)
    _mask.init()

    # 等数字滚完；ECON_SHOT_DELAY 可以改等待秒数（想抓飘字就设 0.3）
    var _delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _delay <= 0.0:
        _delay = 1.4
    await get_tree().create_timer(_delay, true).timeout
    await RenderingServer.frame_post_draw

    var _path: String = OS.get_environment("ECON_SHOT_PATH")
    if _path == "":
        _path = "user://econ_ledger_shot.png"
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_SHOT saved=", _path, " size=", _image.get_size())
    get_tree().quit(0)
