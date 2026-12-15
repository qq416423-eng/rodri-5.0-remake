# 经营支柱 M7 第 2 步: 派遣对话实拍
#
# 四张图（存到 ECON_SHOT_DIR，默认 /tmp/econ_dispatch_shots）：
#   10_top_menu        顶层选项：行动指令 / 派遣 / 兵力调配 / 分队驻扎 / 离开
#   11_escort_list     押运的城市列表（城名 · 赏金 N 德里）
#   12_busy_status     有差事时的「差事」：状态台词 + 取消差事 / 返回
#   13_map_message     点城市派出之后的地图消息
#
# 跑法（要虚拟显示，单独跑，别和别的实拍并发）：
#   ECON_SHOT_DIR=/root/workspace/design_round5/证据/m7-dialogue \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path . res://tscn/test/EconDispatchShots.tscn
#
# 用真大地图、真对话界面、真的点选项（DialogueOptionButton._on_pressed），
# 不另画界面，所以图里看到的就是玩家看到的样子。
extends Control

const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]
const SOLDIER_UID: String = "regular_soldier_0039"
const SQUAD_SOLDIER_COUNT: int = 8

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _squad_node = null
var _squad_hero_uid: String = ""
var _city_code_list: Array = []
var _out_dir: String = "/tmp/econ_dispatch_shots"
var _delay: float = 0.6


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)
    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)

    await _setup_world()
    if _mworld == null or _squad_node == null:
        print("ECON_DISPATCH_SHOTS 失败：大地图或分队没起来")
        get_tree().quit(1)
        return

    await _shot_top_menu()
    await _shot_escort_list()
    await _shot_guard_list()
    await _shot_clear_list()
    await _shot_map_message()
    await _shot_busy_status()

    print("ECON_DISPATCH_SHOTS pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        print("  FAIL ", _name, " ", _detail)


# ------------------------------------------------------------------ 四张图

func _shot_top_menu() -> void :
    await _meet()
    var _names: Array = _option_names()
    print("SHOT 顶层选项：", _names)
    _check("顶层有「派遣」", _names.has("派遣"), str(_names))
    _check("顶层顺序：行动指令 → 派遣 → 兵力调配 → 分队驻扎 → 离开",
        _names == ["行动指令", "派遣", "兵力调配", "分队驻扎", "离开"], str(_names))
    await _wait()
    _save("10_top_menu")


func _shot_escort_list() -> void :
    if not await _press_option("派遣"):
        _check("能点「派遣」", false)
        return
    await _advance_line()
    var _names: Array = _option_names()
    print("SHOT 派遣子菜单：", _names)
    _check("派遣子菜单：押运 → 守店 → 清剿 → 返回",
        _names == ["押运", "守店", "清剿", "返回"], str(_names))
    if not await _press_option("押运"):
        _check("能点「押运」", false)
        return
    await _advance_line()
    var _city_names: Array = _option_names()
    print("SHOT 押运城市列表：", _city_names)
    _check("押运列表有 1~3 座城", _city_names.size() >= 1 and _city_names.size() <= 3,
        str(_city_names))
    # 这张图只看列表，先把消息清掉，免得顶上一行无关的消息干扰
    _clear_messages()
    await _wait()
    _save("11_escort_list")


# 守店列表：写的是守满期限的总数（400），不是每天多少；这一张专门看有没有被截断
func _shot_guard_list() -> void :
    await _meet()
    if not await _press_option("派遣"):
        _check("守店：能点「派遣」", false)
        return
    await _advance_line()
    if not await _press_option("守店"):
        _check("守店：能点「守店」", false)
        return
    var _line: String = _content_text()
    await _advance_line()
    var _shop_names: Array = _option_names()
    print("SHOT 守店列表：", _shop_names, " 台词：", _line)
    _check("守店台词带每天德里数", _line.contains("德里"), _line)
    _check("守店列表有 1~3 座城", _shop_names.size() >= 1 and _shop_names.size() <= 3,
        str(_shop_names))
    _clear_messages()
    await _wait()
    _save("14_guard_list")


# 清剿列表：{村名} · {N} 人
func _shot_clear_list() -> void :
    await _meet()
    if not await _press_option("派遣"):
        _check("清剿：能点「派遣」", false)
        return
    await _advance_line()
    if not await _press_option("清剿"):
        _check("清剿：能点「清剿」", false)
        return
    await _advance_line()
    var _village_names: Array = _option_names()
    print("SHOT 清剿列表：", _village_names)
    _check("清剿列表有 1~3 个村", _village_names.size() >= 1 and _village_names.size() <= 3,
        str(_village_names))
    _clear_messages()
    await _wait()
    _save("15_clear_list")
    # 拍完把对话关掉：不然下一段「地图消息」会接着在清剿列表上点第一项，派出的是清剿
    if _dialogue() != null:
        _dialogue().chide()
    await _frames(3)


# 点第一座城 → 真的派出 → 关掉对话拍地图消息
func _shot_map_message() -> void :
    await _meet()
    if not await _press_option("派遣"):
        _check("地图消息：能点「派遣」", false)
        return
    await _advance_line()
    if not await _press_option("押运"):
        _check("地图消息：能点「押运」", false)
        return
    await _advance_line()
    var _names: Array = _option_names()
    var _first_option: String = str(_names[0]) if not _names.is_empty() else ""
    _clear_messages()
    if not await _press_option(_first_option):
        _check("能点列表里的第一座城", false)
        return
    await _frames(2)
    # 台词放完再关对话，否则会拍到半截的一句
    if not _dialogue().is_content_show_finish:
        _dialogue()._confirm()
        await _frames(2)
    _dialogue().chide()
    # 消息在 _physics_process 里挂上屏幕，等这条出现就立刻拍（一条只挂 30 帧）
    for _index in range(40):
        if _last_message_text().contains("的分队出发"):
            break
        await _frames(1)
    _check("出发后地图上有消息", _message_box_count() > 0, str(_message_box_count()))
    print("SHOT 地图消息：", _last_message_text())
    _check("地图消息是「…的分队出发押运了」",
        _last_message_text().contains("的分队出发") and _last_message_text().contains("押运"),
        _last_message_text())
    _check("派出后有进行中的差事", EconomyDispatchUtils.has_active_dispatch())
    await RenderingServer.frame_post_draw
    _save("13_map_message", false)


func _shot_busy_status() -> void :
    await _meet()
    var _names: Array = _option_names()
    print("SHOT 有差事时顶层：", _names)
    _check("有差事时顶层是「差事」", _names.has("差事") and not _names.has("派遣"), str(_names))
    if not await _press_option("差事"):
        _check("能点「差事」", false)
        return
    var _status_text: String = _content_text()
    await _advance_line()
    var _names_2: Array = _option_names()
    print("SHOT 差事子菜单：", _names_2, " 状态台词：", _status_text)
    _check("差事子菜单：取消差事 → 返回", _names_2 == ["取消差事", "返回"], str(_names_2))
    _check("状态台词是「我正在押运，期限 N 天。」",
        _status_text.begins_with("我正在押运，期限 ") and _status_text.ends_with(" 天。"),
        _status_text)
    await _wait()
    _save("12_busy_status")


# ------------------------------------------------------------------ 对话操作

func _frames(_count: int) -> void :
    for _index in range(_count):
        await get_tree().process_frame


func _wait(_seconds: float = -1.0) -> void :
    await get_tree().create_timer(_delay if _seconds < 0.0 else _seconds, true).timeout
    await RenderingServer.frame_post_draw


func _save(_name: String, _typed_wait: bool = true) -> void :
    if _typed_wait:
        await RenderingServer.frame_post_draw
    var _path: String = _out_dir + "/" + _name + ".png"
    get_viewport().get_texture().get_image().save_png(_path)
    print("SHOT saved=", _path)


func _dialogue() -> Node:
    return _mworld.dialogue_interface_node


func _content_text() -> String:
    return str(_dialogue().content_node.text)


# 像原版会面那样起对话：队伍自己的模板 + 两边对话信息
func _meet() -> void :
    var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
    var _b_info: Dictionary = _squad_node.get_dialogue_info()
    GlobalTempData.update_dialogue_info(_a_info, _b_info)
    var _template: Dictionary = _squad_node.get_dialogue_template(_a_info, _b_info)
    _dialogue().cshow()
    _dialogue().init(_template, _a_info, _b_info)
    await _frames(3)
    # 选项面板滑入要 0.2 秒，等它停稳再读选项名
    await _wait(0.35)


func _option_names() -> Array:
    var _names: Array = []
    var _root: Node = _dialogue().dialogue_option_interface_node
    if _root == null:
        return _names
    for _node in _root.find_children("*", "Label", true, false):
        var _label := _node as Label
        if _label != null and _label.is_visible_in_tree() and _label.text.strip_edges() != "":
            _names.append(_label.text)
    return _names


# 只按下去（对话里点选项就是这一步）
func _press_option(_keyword: String) -> bool:
    if _keyword == "":
        return false
    var _root: Node = _dialogue().dialogue_option_interface_node
    if _root == null:
        return false
    for _node in _root.find_children("*", "DialogueOptionButton", true, false):
        var _button := _node as DialogueOptionButton
        if _button == null or not _button.is_visible_in_tree():
            continue
        for _label in _button.find_children("*", "Label", true, false):
            if str((_label as Label).text).contains(_keyword):
                _button._on_pressed()
                await _frames(3)
                return true
    return false


# 选项说完那句台词之后，再点一下才进下一步
func _advance_line() -> void :
    if not _dialogue().is_content_show_finish:
        _dialogue()._confirm()
        await _frames(2)
    _dialogue()._confirm()
    await _frames(4)
    await _wait(0.3)


# ------------------------------------------------------------------ 消息

func _message_root() -> Node:
    if GlobalMessageInterface == null:
        return null
    return GlobalMessageInterface.get_node_or_null("Control/MessageRoot")


func _clear_messages() -> void :
    if GlobalMessageInterface == null:
        return
    GlobalMessageInterface.message_list.clear()
    GlobalMessageInterface.current_message_info = {}
    GlobalMessageInterface.counter = 0.0
    var _root: Node = _message_root()
    if _root == null:
        return
    # 屏幕上已经挂着的那条也收掉（只留「关闭当前消息」按钮和 FPS 那几个原版节点）
    for _child in _root.get_children():
        if not (_child is Control):
            continue
        var _child_name: String = str(_child.name)
        if _child_name.contains("RemoveAllButton") or _child_name.begins_with("FPS"):
            continue
        _child.visible = false
        _child.queue_free()


func _message_box_count() -> int:
    var _root: Node = _message_root()
    if _root == null:
        return 0
    var _count: int = 0
    for _child in _root.get_children():
        if _child is Control and _child.is_visible_in_tree():
            _count += 1
    return _count


func _last_message_text() -> String:
    var _root: Node = _message_root()
    if _root == null:
        return ""
    var _text: String = ""
    for _node in _root.find_children("*", "Label", true, false):
        var _label := _node as Label
        if _label != null and _label.is_visible_in_tree() and _label.text.strip_edges() != "":
            _text = _label.text
    if _text != "":
        return _text
    for _node in _root.find_children("*", "RichTextLabel", true, false):
        var _rich := _node as RichTextLabel
        if _rich != null and _rich.is_visible_in_tree() and _rich.text.strip_edges() != "":
            _text = _rich.text
    return _text


# ------------------------------------------------------------------ 搭世界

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
        print("ECON_DISPATCH_SHOTS 失败：MWorldScene.tscn 加载不了")
        return
    _mworld = _scene_res.instantiate()
    for _node_name: String in HIDE_BEFORE_TREE:
        var _node: Node = _mworld.get_node_or_null(_node_name)
        if _node is CanvasItem:
            _node.visible = false

    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    _mworld.mw_clock_and_day_light_controller_node.stop()

    # 世界初始化时已经堆了几条消息（强盗出现之类），先清掉，拍到的才是派遣那条
    _clear_messages()

    for _location_code in LocationUtils.get_location_code_list_by_type(
            LocationConstants.LOCATION_TYPE_ENUM.CITY
    ):
        if GlobalLocationData.get_location_point(_location_code) != Vector2.ZERO:
            _city_code_list.append(_location_code)
    if _city_code_list.is_empty():
        print("ECON_DISPATCH_SHOTS 失败：没找到城")
        return

    WSData.system_counter = 30.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    # 小商人执照（押运的门槛）
    WSData.economy_data[EconomyOrderConstants.KEY_LICENSE] = {"tier": 1, "bought_day": 0}
    var _money_now: int = WSData.get_player_money()
    if _money_now < 100000:
        WSData.update_money(100000 - _money_now, false)

    # 站在第一座城的门口，附近才有可押运的城
    _create_squad(GlobalLocationData.get_location_point(_city_code_list[0]))
    # 守店要有自己的货铺
    for _code: String in _city_code_list:
        var _result: Dictionary = EconomyShopUtils.rent(_code)
        if bool(_result.get("ok", false)):
            break


# 分队长：优先用队伍里另一个英雄（对话两边头像不同）；没有就用玩家英雄
func _pick_squad_hero_uid() -> String:
    var _player_leader: String = ""
    if _mworld.player_team_node != null:
        _player_leader = _mworld.player_team_node.get_leader_uid()
    for _member in WSData.player_data.team:
        if not (_member is Dictionary):
            continue
        if int(_member.get("htype", -1)) != BSSoldierConstants.H_TYPE_ENUM.HERO:
            continue
        var _uid: String = str(_member.get("uid", ""))
        if _uid == "" or _uid == _player_leader or _uid.begins_with("mod_"):
            continue
        return _uid
    return CreateCharacterConstants.PLAYER_HERO_CODE


func _create_squad(_position: Vector2) -> void :
    _squad_hero_uid = _pick_squad_hero_uid()

    var _hero_json: Dictionary = {
        "uid": _squad_hero_uid,
        "htype": BSSoldierConstants.H_TYPE_ENUM.HERO,
    }
    for _member in WSData.player_data.team:
        if _member is Dictionary and str(_member.get("uid", "")) == _squad_hero_uid:
            _hero_json = _member.duplicate(true)
            break

    var _team_list: Array = [_hero_json]
    for _index in range(SQUAD_SOLDIER_COUNT):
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
        "leader_uid": _squad_hero_uid,
        "team_name": "测试分队",
        "appointed_leader_uid": _squad_hero_uid,
        "looting_level": 1,
        "battle_win_count": 0,
    }
    _mworld.create_team(_json)
    _squad_node = WSData.get_team_node(str(_json.get("uid", "")))
    print("SHOT 分队长=", _squad_hero_uid, " 兵=", EconomyDispatchUtils.count_soldiers(_squad_node))
