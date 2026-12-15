# 第十四轮 · 块 4: 追踪面板「货铺行」实拍
#
# 用法（需要 Xvfb 和软件渲染）：
#   ECON_SHOT_DIR=<目录> LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconShopTrackRowShot.tscn
#
# 这一张要看的是：3 条目标 + 雇佣兵行 + 寄售行 + 派遣行 + 货铺行同时存在时，
# 货铺这一行没被截断、没盖住上面几行、也没把面板撑出屏幕。
extends Node


const SOLDIER_UID: String = "regular_soldier_0039"
const SQUAD_SOLDIER_COUNT: int = 8
const SQUAD_HERO_UID: String = CreateCharacterConstants.PLAYER_HERO_CODE
const MERCENARY_UID: String = "wild_soldier_0010"
const MERCENARY_COUNT: int = 4
const TARGET_COUNT: int = 3
const GOODS: String = "commodity_0001"
# 原版 HUD：面板不压这几个东西
const ORIGINAL_HUD_PATH_LIST: Array = [
    "CanvasLayer/ModuleRoot/MWTopBox",
    "CanvasLayer/ModuleRoot/MWorldLeftInfoArea",
    "CanvasLayer/ModuleRoot/Tip",
    "CanvasLayer/ButtonRoot/RBSpace",
    "CanvasLayer/ButtonRoot/RTSpace",
]

var _mworld: Node = null
var _city_code_list: Array = []
var _squad_uid: String = ""
var _squad_node = null
var _shop_city: String = ""


func _ready() -> void :
    await _setup_world()
    if _mworld == null:
        print("ECON_SHOT_FAILED 大地图没搭起来")
        get_tree().quit(1)
        return

    _add_targets(TARGET_COUNT)
    _add_consignment()
    var _hire: Dictionary = EconomyHireUtils.hire(MERCENARY_UID, MERCENARY_COUNT)
    print("  [准备] 雇佣兵合同：", "ok" if not EconomyHireUtils.get_hires().is_empty() else str(_hire))
    var _escort: Dictionary = _start_escort()
    print("  [准备] 押运：", _escort)
    _prepare_shop_row()

    var _panel: EconomyTrackPanel = _mworld.get("_econ_track_panel_node")
    _panel.refresh()
    await get_tree().process_frame
    await get_tree().process_frame
    var _delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _delay <= 0.0:
        _delay = 0.0
    print("  [拍] 等 ", _delay, " 秒再截（软渲染一帧很慢，只等几帧）")
    if _delay > 0.0:
        await get_tree().create_timer(_delay, true).timeout
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    print("  [拍] 画面画完了（", Time.get_ticks_msec(), " ms），开始量版面")
    _report(_panel)

    var _dir: String = OS.get_environment("ECON_SHOT_DIR")
    var _path: String = OS.get_environment("ECON_SHOT_PATH")
    if _path == "":
        _path = ("user://econ_shop_track_row_shot.png" if _dir == "" else _dir + "/econ_shop_track_row_shot.png")
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_path)
    print("ECON_SHOT saved=", _path, " size=", _image.get_size())
    get_tree().quit(0)


# ------------------------------------------------------------------ 环境

func _setup_world() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "测试"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        return
    _mworld = _scene_res.instantiate()
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
            _city_code_list.append(_location_code)

    WSData.player_data.money = 100000
    WSData.system_counter = 1.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}
    _create_squad(GlobalLocationData.get_location_point(_first_city_code()))


func _first_city_code() -> String:
    return str(_city_code_list[0]) if not _city_code_list.is_empty() else ""


func _create_squad(_position: Vector2, _soldier_count: int = SQUAD_SOLDIER_COUNT) -> void:
    var _hero_json: Dictionary = {
        "uid": SQUAD_HERO_UID,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
    }
    for _member in WSData.player_data.team:
        if _member is Dictionary and str(_member.get("uid", "")) == SQUAD_HERO_UID:
            _hero_json = _member.duplicate(true)
            break

    var _team_list: Array = [_hero_json]
    for _index in range(_soldier_count):
        _team_list.append({
            "uid": SOLDIER_UID,
            "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
        })

    var _json: Dictionary = {
        "team_role": MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER,
        "position": _position,
        "behavior_data": {
            "patrol_origin_position": _position,
            "patrol_radius": 150.0,
            "move_distance_interval": [30, 80],
        },
        "money": 100,
        "goods": [],
        "team": _team_list,
        "origin_location_code": "",
        "belong_country": "",
        "ignore_food_consume": true,
        "current_food_morale": 20,
        "food_stock_value": 100,
        "leader_uid": SQUAD_HERO_UID,
        "team_name": "测试分队",
        "appointed_leader_uid": SQUAD_HERO_UID,
        "looting_level": 1,
        "battle_win_count": 0,
    }
    _mworld.create_team(_json)
    _squad_uid = str(_json.get("uid", ""))
    _squad_node = WSData.get_team_node(_squad_uid)


func _start_escort() -> Dictionary:
    var _option_list: Array = EconomyDispatchUtils.get_escort_options(SQUAD_HERO_UID)
    if _option_list.is_empty():
        return {"ok": false, "reason": "没有可押运的城"}
    var _option: Dictionary = _option_list[0]
    var _result: Dictionary = EconomyDispatchUtils.start_dispatch(
        SQUAD_HERO_UID, EconomyDispatchConstants.KIND_ESCORT, str(_option.get("location_code", ""))
    )
    _result["text"] = "押运 → %s · 期限 %d 天" % [
        _option.get("name", ""),
        EconomyOrderUtils.make_due_days(int(_option.get("travel_days", 0))),
    ]
    return _result


func _add_targets(_count: int) -> void :
    for _index in range(_count):
        EconomyTrackUtils.add_target({
            EconomyTrackConstants.FIELD_TYPE: EconomyTrackConstants.TYPE_DEBUG,
            EconomyTrackConstants.FIELD_TITLE: "测试目标" + str(_index + 1),
            EconomyTrackConstants.FIELD_LOCATION_CODE: _first_city_code(),
            EconomyTrackConstants.FIELD_DUE_DAY: 30 + _index,
            EconomyTrackConstants.FIELD_DETAIL: "测试目标的详情。",
        })


func _add_consignment() -> void :
    WSData.economy_data[EconomyConsignUtils.DATA_KEY_CONSIGNMENTS] = [
        {"id": "shot1", "team_uid": "t1", "location_code": _first_city_code(),
         "commodity_uid": "commodity_0001", "count": 10, "start_day": 1, "arrive_day": 3,
         "cut": 0, "settled_day": 0},
    ]


# 货铺这一行：租一家店、雇掌柜、钱箱留够，直接摆上攒满 3 天的待演出账（最长的那句文案）
func _prepare_shop_row() -> void :
    var _candidate_list: Array = []
    for _code in EconomyPriceUtils.get_grocery_location_code_list():
        if _city_code_list.has(_code):
            _candidate_list.append(str(_code))
    _candidate_list.sort_custom(func(_a: String, _b: String) -> bool:
        return int(CommonUtils.get_value(WSLocationData.get_city_data(_a), "population_total", 0)) \
                > int(CommonUtils.get_value(WSLocationData.get_city_data(_b), "population_total", 0))
    )
    if _candidate_list.is_empty():
        print("  [准备] 没有带杂货铺的城，货铺这一行拍不到")
        return
    _shop_city = str(_candidate_list[0])
    var _rent: Dictionary = EconomyShopUtils.rent(_shop_city)
    print("  [准备] 租店：", _shop_city, " ", _rent)
    EconomyShopUtils.deposit(_shop_city, 20000)
    var _hire: Dictionary = EconomyShopUtils.hire_clerk(_shop_city, 1)
    print("  [准备] 雇掌柜：", _hire)
    var _shop: Dictionary = EconomyShopUtils.get_shop(_shop_city)
    _shop[EconomyShopConstants.FIELD_WAGE_PAID_DAY] = \
            int(WSData.get_system_counter()) - TeamConfig.WAGES_INTERVAL_DAYS
    var _pending: Array = []
    for _index in range(EconomyShopConstants.PENDING_SHOW_MAX_DAYS):
        _pending.append({"day": int(WSData.get_system_counter()) - _index, "goods_uid": GOODS, "unit_price": 100})
    _shop[EconomyShopConstants.FIELD_PENDING_SHOW] = _pending
    print("  [准备] 追踪行文案：", EconomyShopUtils.get_track_lines())


# ------------------------------------------------------------------ 拍之前把版面数字打出来

func _report(_panel: EconomyTrackPanel) -> void :
    var _viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var _panel_rect: Rect2 = _panel.panel_node.get_global_rect()
    print("  [版面] 视口 ", _viewport_size)
    print("  [版面] 面板 ", _panel_rect)
    print("  [版面] 目标 ", _panel.get_row_count(), " 行")
    for _path in ["Panel/Margin/VBox/HireRow", "Panel/Margin/VBox/ConsignRow"]:
        var _node = _panel.get_node_or_null(_path)
        if _node is Control:
            print("  [版面] ", str(_path).get_file(), " ", _node.get_global_rect(),
                " visible=", _node.visible, " 文字=", str(_node.text).replace("\n", " ／ "))
    var _dispatch_row: Label = _panel.get_dispatch_row_node()
    if _dispatch_row != null:
        print("  [版面] DispatchRow ", _dispatch_row.get_global_rect(),
            " visible=", _dispatch_row.visible, " 文字=", _dispatch_row.text)
    var _shop_row: Label = _panel.get_shop_row_node()
    if _shop_row != null:
        print("  [版面] ShopRow ", _shop_row.get_global_rect(),
            " visible=", _shop_row.visible, " 文字=", _shop_row.text)
        # 文字有没有被行宽截掉：需要的宽度和行宽比
        var _font: Font = _shop_row.get_theme_font("font")
        var _font_size: int = _shop_row.get_theme_font_size("font_size")
        var _need: float = _font.get_string_size(
                str(_shop_row.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
        print("  [版面] ShopRow 文字要 ", _need, " 像素，行宽 ", _shop_row.size.x,
            " 截断=", _need > _shop_row.size.x + 1.0)
        print("  [版面] ShopRow 在面板里=", _panel_rect.encloses(_shop_row.get_global_rect()))
        # 和上面几行有没有叠
        for _other: Label in [_panel.get_node("Panel/Margin/VBox/HireRow"),
                _panel.get_node("Panel/Margin/VBox/ConsignRow"), _dispatch_row]:
            if _other == null or not _other.visible:
                continue
            print("  [版面] 与 ", _other.name, " 重叠=",
                _other.get_global_rect().intersects(_shop_row.get_global_rect()))

    for _path: String in ORIGINAL_HUD_PATH_LIST:
        var _node = _mworld.get_node_or_null(_path)
        if not (_node is Control):
            print("  [原版] ", _path, " 找不到")
            continue
        var _rect: Rect2 = _node.get_global_rect()
        print("  [原版] ", _path, " ", _rect, " visible=", _node.is_visible_in_tree(),
            " 与面板相交=", _rect.intersects(_panel_rect))
