# 经营支柱 第三轮: 三个行情来源的对话实拍
#
# 情报修复后，老板娘 / 商队 / 村民的回话都换了新文案。这个场景在真实大世界里
# 用真实的对话界面把它们走一遍并截图：文字有没有被截断、选项有没有被截成省略号、
# 回话里有没有「未知地点」。
#
# 跑法（要虚拟显示）：
#   ECON_SHOT_DIR=/tmp/econ_intel_shots LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe \
#   GODOT_SILENCE_ROOT_WARNING=1 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path . res://tscn/test/EconIntelDialogueShots.tscn
extends Control

const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]
const TAVERN_HERO_UID: String = "minor_hero_0001"

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _location_code: String = ""
var _out_dir: String = "/tmp/econ_intel_shots"
var _delay: float = 0.5


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)
    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _env_delay > 0.0:
        _delay = _env_delay

    await _setup_world()
    if _mworld == null or _location_code == "":
        print("ECON_INTEL_SHOTS 失败：大地图或据点没起来")
        get_tree().quit(1)
        return

    # 老板娘这一轮没改，她的两张图默认不拍（软渲染下每帧要 3~4 秒，拍了会超时）；
    # 要拍就把 ECON_SHOT_TAVERN 设成 1
    var _only: String = OS.get_environment("ECON_SHOT_ONLY")
    if OS.get_environment("ECON_SHOT_TAVERN") == "1" and (_only == "" or _only == "tavern"):
        await _shot_tavern()
    if _only == "" or _only.begins_with("convoy"):
        await _shot_convoy()
    if _only == "" or _only.begins_with("villager"):
        await _shot_villager()

    print("ECON_INTEL_SHOTS_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
    else:
        _fail += 1
        print("INTELSHOT 失败 ", _name, " ", _detail)


func _wait(_seconds: float = -1.0) -> void :
    await get_tree().create_timer(_delay if _seconds < 0.0 else _seconds, true).timeout
    await RenderingServer.frame_post_draw


func _shot(_name: String) -> void :
    # 打字机没放完就截，会拍到半截台词，先把动画放完再等一帧
    var _dlg = _dialogue()
    if _dlg != null and not _dlg.is_content_show_finish:
        _dlg._confirm()
        await _frames(1)
    if DisplayServer.get_name() == "headless":
        return
    await _wait()
    get_viewport().get_texture().get_image().save_png(_out_dir + "/" + _name + ".png")
    print("INTELSHOT saved=", _out_dir + "/" + _name + ".png")


# ------------------------------------------------------------------ 对话操作

func _frames(_count: int) -> void :
    for _index in range(_count):
        await get_tree().process_frame


func _dialogue() -> Node:
    return _mworld.dialogue_interface_node


func _content_text() -> String:
    return str(_dialogue().content_node.text)


# 选项名写在 DialogueOptionButton 里的 Label 上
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


# 点一个名字里含 _keyword 的选项；点不到返回 false。
# 选项按钮是 DialogueOptionButton（不是 Button），按下时发 cpressed 信号
func _click_option(_keyword: String) -> bool:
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


# 把当前这段台词点完，直到出现选项
func _advance_to_options(_max_clicks: int = 6) -> void :
    for _index in range(_max_clicks):
        if not _option_names().is_empty():
            return
        _dialogue()._confirm()
        await _frames(3)


func _close_dialogue() -> void :
    _dialogue().chide()
    await _frames(3)


# ------------------------------------------------------------------ 三个来源

func _shot_tavern() -> void :
    GlobalTempData.set_current_location_code(_location_code)
    _dialogue().cshow()
    _dialogue().interact_with_charactar(TAVERN_HERO_UID)
    await _frames(3)
    await _advance_to_options()
    await _shot("40_tavern_options")
    var _names: Array = _option_names()
    _check("酒馆选项里有打听行情", _names.any(func(_n: String) -> bool: return _n.contains("打听行情")), str(_names))

    if await _click_option("打听行情"):
        await _advance_to_options()
        var _buy_text: String = _content_text()
        print("INTELSHOT 老板娘行情回话=", _buy_text)
        _check("行情回话没有未知地点", not _buy_text.contains("未知地点"), _buy_text)
        await _shot("41_tavern_buy_tip")
        if await _click_option("打听销路"):
            await _advance_to_options()
            var _sell_text: String = _content_text()
            print("INTELSHOT 老板娘销路回话=", _sell_text)
            _check("销路回话没有未知地点", not _sell_text.contains("未知地点"), _sell_text)
            await _shot("42_tavern_sell_tip")
    _close_dialogue()


func _shot_convoy() -> void :
    var _team_node = _find_team_by_role(MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY)
    if _team_node == null:
        _team_node = await _spawn_convoy()
    if _team_node == null:
        _check("地图上有商队", false)
        return
    # 软渲染下每帧要好几秒，一次跑完会超时，所以可以只跑一半
    var _only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _only == "" or _only == "convoy" or _only == "convoy_direct":
        await _shot_convoy_direct(_team_node)
    if _only == "" or _only == "convoy" or _only == "convoy_paid":
        await _shot_convoy_paid(_team_node)


func _shot_convoy_direct(_team_node: Node) -> void :
    # 第一张：直接打听（免费，40% 会编）
    await _meet(_team_node)
    await _frames(3)
    await _shot("43_convoy_options")
    _print_ask_debug(EconomyIntelConstants.ASK_KIND_CONVOY)
    await _open_market()
    var _names: Array = _option_names()
    _check("商队选项里有直接打听",
        _names.any(func(_n: String) -> bool: return _n.contains("直接打听")), str(_names))
    _check("商队选项里有付费打听",
        _names.any(func(_n: String) -> bool: return _n.contains("付费打听")), str(_names))
    if await _click_option("直接打听"):
        var _text: String = await _next_line()
        print("INTELSHOT 商队直接打听=", _text)
        _check("商队直接打听没有遗忘之水", not _text.contains("遗忘之水"), _text)
        _check("商队直接打听没有未知地点", not _text.contains("未知地点"), _text)
        await _shot("44_convoy_direct")
    _close_dialogue()


func _shot_convoy_paid(_team_node: Node) -> void :
    # 第二张：付费打听（先报金额，扣钱，再给正确版本）
    await _meet(_team_node)
    await _frames(3)
    var _money_before: int = WSData.get_player_money()
    await _open_market()
    if await _click_option("付费打听"):
        var _fee_text: String = await _next_line()
        print("INTELSHOT 商队付费打听·报金额=", _fee_text)
        _check("商队付费打听先说出金额", _fee_text.contains("德里"), _fee_text)
        await _shot("45_convoy_paid_fee")
        var _paid_text: String = await _next_line()
        print("INTELSHOT 商队付费打听·回话=", _paid_text)
        _check("商队付费打听没有未知地点", not _paid_text.contains("未知地点"), _paid_text)
        _check("商队付费打听扣了钱", WSData.get_player_money() < _money_before,
            str(_money_before) + " -> " + str(WSData.get_player_money()))
        await _shot("46_convoy_paid")
    _close_dialogue()


func _shot_villager() -> void :
    var _team_node = await _spawn_villager()
    if _team_node == null:
        _check("地图上有村民队", false)
        return
    var _only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _only == "" or _only == "villager" or _only == "villager_direct":
        await _shot_villager_direct(_team_node)
    if _only == "" or _only == "villager" or _only == "villager_paid":
        await _shot_villager_paid(_team_node)


func _shot_villager_direct(_team_node: Node) -> void :
    # 第一张：直接打听
    await _meet(_team_node)
    await _frames(3)
    await _shot("47_villager_options")
    _print_ask_debug(EconomyIntelConstants.ASK_KIND_VILLAGER)
    await _open_market()
    var _names: Array = _option_names()
    _check("村民选项里有直接打听",
        _names.any(func(_n: String) -> bool: return _n.contains("直接打听")), str(_names))
    _check("村民选项里有付费打听",
        _names.any(func(_n: String) -> bool: return _n.contains("付费打听")), str(_names))
    print("INTELSHOT 准备点村民「直接打听」")
    if await _click_option("直接打听"):
        var _text: String = await _next_line()
        print("INTELSHOT 村民直接打听=", _text)
        _check("村民直接打听没有未知地点", not _text.contains("未知地点"), _text)
        await _shot("48_villager_direct")
    _close_dialogue()


func _shot_villager_paid(_team_node: Node) -> void :
    # 第二张：付费打听
    await _meet(_team_node)
    await _frames(3)
    var _money_before: int = WSData.get_player_money()
    await _open_market()
    if await _click_option("付费打听"):
        var _fee_text: String = await _next_line()
        print("INTELSHOT 村民付费打听·报金额=", _fee_text)
        _check("村民付费打听先说出金额", _fee_text.contains("德里"), _fee_text)
        await _shot("49_villager_paid_fee")
        var _paid_text: String = await _next_line()
        print("INTELSHOT 村民付费打听·回话=", _paid_text)
        _check("村民付费打听没有未知地点", not _paid_text.contains("未知地点"), _paid_text)
        _check("村民付费打听扣了钱", WSData.get_player_money() < _money_before,
            str(_money_before) + " -> " + str(WSData.get_player_money()))
        await _shot("50_villager_paid")
    _close_dialogue()


# 像原版会面那样起对话：队伍自己的模板 + 两边对话信息
func _meet(_team_node: Node) -> void :
    var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
    var _b_info: Dictionary = _team_node.get_dialogue_info()
    GlobalTempData.update_dialogue_info(_a_info, _b_info)
    var _template: Dictionary = _team_node.get_dialogue_template(_a_info, _b_info)
    _dialogue().cshow()
    _dialogue().init(_template, _a_info, _b_info)
    await _frames(3)
    await _advance_to_options()


# 点一下推进台词，返回新台词。
# DialogueInterface._confirm()：打字动画没放完时第一下只放完动画，第二下才推进；
# 所以先看 is_content_show_finish，没放完就补一下，再点一下真正推进（别死等动画，太慢）
func _next_line() -> String:
    var _dlg = _dialogue()
    if not _dlg.is_content_show_finish:
        _dlg._confirm()
        await _frames(3)
    _dlg._confirm()
    await _frames(3)
    return _content_text()

# 把队伍放上场并返回它的节点（_init_mw_team 会返回节点）
func _put_team_on_map(_team_json: Dictionary, _role: int) -> Node:
    var _node: Node = _mworld._init_mw_team(_team_json)
    WSData.save_other_team(_team_json)
    await _frames(3)
    if _node != null and is_instance_valid(_node):
        return _node
    return _find_team_by_role(_role)


# 在场上找一支指定角色的队伍
func _find_team_by_role(_role: int) -> Node:
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null:
        return null
    var _roles: Array = []
    for _child in _team_root.get_children():
        if not is_instance_valid(_child) or not ("json" in _child):
            continue
        _roles.append(str(_child.name) + ":" + str(_child.json.get("team_role", "无")) + ":" + str(_child.json.get("team_small_type", "无")))
        if int(_child.json.get("team_role", -1)) == _role:
            return _child
    print("INTELSHOT 场上队伍 ", _roles.size(), " 支：", _roles)
    return null


func _team_point(_code: String) -> Vector2:
    var _location_node = GlobalLocationData.get_location_node(_code)
    if _location_node != null and _location_node.has_method("get_near_entrance_position"):
        return _location_node.get_near_entrance_position(GlobalLocationData.get_location_point(_code))
    return GlobalLocationData.get_location_point(_code)


# 场上没有商队就现造一支，放在目标城门口
func _spawn_convoy() -> Node:
    var _target_code: String = ""
    for _code: String in WSLocationData.city_data.keys():
        if _code != _location_code and LocationUtils.get_location_type(_code) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _target_code = _code
            break
    if _target_code == "":
        return null
    var _city_data: Dictionary = WSLocationData.city_data[_location_code]
    var _team_json: Dictionary = TeamUtils.generate_merchant_convoy_team_json(
        TradeUtils.get_resource_json(_city_data),
        _team_point(_target_code),
        _location_code,
        _target_code,
        str(_city_data.get("name", ""))
    )
    return await _put_team_on_map(_team_json, MWTeamConstants.TEAM_ROLE_ENUM.MERCHANT_CONVOY)


# 打听行情的现场诊断：队伍 uid、来源 / 村庄、背包、货架、候选、当天状态
func _print_ask_debug(_kind: String) -> void :
    var _bag: Array = DialogueCustomUtils._econ_intel_bag_commodity_uid_list()
    var _uid: String = DialogueCustomUtils._econ_intel_ask_team_uid()
    var _code: String = ""
    var _shelf: Array = []
    if _kind == EconomyIntelConstants.ASK_KIND_CONVOY:
        _code = DialogueCustomUtils._econ_intel_convoy_origin_code()
        _shelf = _shelf_uid_list(_code)
    else:
        _code = DialogueCustomUtils._econ_intel_villager_village_code()
        _shelf = _shelf_uid_list(_code)
    var _state: Dictionary = DialogueCustomUtils._econ_intel_ask_state(_kind)
    print("INTELSHOT 诊断[", _kind, "] uid=", _uid, " 地点=", _code,
        " 背包=", _bag.size(), " 货架=", _shelf.size(),
        " 候选=", _shelf.size() * _bag.size(), " 状态=", _state.size(),
        " 物品=", str(_state.get("goods_uid", "")))


# 货架空的（刚起的测试世界就是这样）就用游戏自己的货架生成器补一份，
# 不然「货架 × 背包」的候选恒为空，打听行情只会回兜底话
func _ensure_shelf(_code: String) -> void :
    if StringUtils.is_empty(_code) or _shelf_uid_list(_code).is_empty() == false:
        return
    var _city_data: Dictionary = WSLocationData.get_city_data(_code)
    if _city_data.is_empty():
        return
    var _resource_value: int = maxi(int(_city_data.get("excess_goods", 2000)), 2000)
    var _shelf: Array = LocationUtils.generate_goods(_code, _resource_value)
    if _shelf is Array and not _shelf.is_empty():
        _city_data["goods_grocery"] = _shelf


# 某个据点货架上真有的商品（和 DialogueCustomUtils 的候选条件一致）
func _shelf_uid_list(_code: String) -> Array:
    var _result: Array = []
    var _shelf = WSLocationData.get_city_data(_code).get("goods_grocery", [])
    if not (_shelf is Array):
        return _result
    for _goods_json in _shelf:
        if not (_goods_json is Dictionary) or not (_goods_json.get("item") is Dictionary):
            continue
        var _uid: String = str(_goods_json["item"].get("uid", ""))
        if StringUtils.is_empty(_uid) or _result.has(_uid):
            continue
        if not GoodsUtils.is_commodity(_uid) or EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        _result.append(_uid)
    return _result


# 把某个据点货架上的商品各放几件进背包（已经有就不重复加）
func _add_shelf_goods(_code: String) -> void :
    var _shelf = WSLocationData.get_city_data(_code).get("goods_grocery", [])
    if not (_shelf is Array):
        return
    var _goods: Array = WSData.get_player_goods()
    var _have: Array = []
    for _bag_json in _goods:
        if (_bag_json is Dictionary) and (_bag_json.get("item") is Dictionary):
            _have.append(str(_bag_json["item"].get("uid", "")))
    for _goods_json in _shelf:
        if not (_goods_json is Dictionary) or not (_goods_json.get("item") is Dictionary):
            continue
        var _uid: String = str(_goods_json["item"].get("uid", ""))
        if StringUtils.is_empty(_uid) or _have.has(_uid):
            continue
        if not GoodsUtils.is_commodity(_uid) or EconomyPriceUtils.get_goods_base_price(_uid) <= 0:
            continue
        _goods.append({"item": {"uid": _uid}, "count": 6})
        _have.append(_uid)


# 现造一支普通村民队（不是地图上已有的修女队）。
# 第四轮：origin 必须是一个真村庄（村庄节点 + 所属城有杂货铺），
# 不然 can_ask_villager_market() 会把它挡住，「打听行情」出不来。
func _spawn_villager() -> Node:
    var _vcode: String = ""
    var _owner: String = ""
    for _code: String in WSLocationData.city_data.keys():
        var _node = GlobalLocationData.get_location_node(_code)
        if _node == null or not is_instance_valid(_node) or not (_node is MWLocationVillage):
            continue
        var _owner_code: String = str((_node as MWLocationVillage).master_location_name)
        if StringUtils.is_empty(_owner_code) or not EconomyPriceUtils.has_grocery(_owner_code):
            continue
        _ensure_shelf(_code)
        _ensure_shelf(_owner_code)
        if _shelf_uid_list(_code).is_empty() and _shelf_uid_list(_owner_code).is_empty():
            continue
        _vcode = _code
        _owner = _owner_code
        break
    if _vcode == "":
        return null
    # 本村和所属城货架上真有、背包里也有的货，才有行情可说
    _add_shelf_goods(_vcode)
    _add_shelf_goods(_owner)
    var _village_data: Dictionary = WSLocationData.city_data[_vcode]
    var _team_json: Dictionary = TeamUtils.generate_villager_team_json(
        TradeUtils.get_resource_json(_village_data),
        _team_point(_vcode),
        _vcode,
        _vcode,
        _village_data.get("ethnicity", ""),
        str(_village_data.get("name", ""))
    )
    return await _put_team_on_map(_team_json, MWTeamConstants.TEAM_ROLE_ENUM.VILLAGER)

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
        print("ECON_INTEL_SHOTS 失败：MWorldScene.tscn 加载不了")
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

    SoldierUtils.get_player_hero_json().merge({"morality_value": 0, "reputation_value": 0})
    for _code: String in WSLocationData.city_data.keys():
        if LocationUtils.get_location_type(_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY:
            continue
        if not EconomyPriceUtils.has_grocery(_code):
            continue
        # 第四轮的候选是「货架 × 背包」：货架空了就没行情可说，用游戏自己的生成器补一份
        _ensure_shelf(_code)
        if _shelf_uid_list(_code).is_empty():
            continue
        _location_code = _code
        break
    if _location_code == "":
        print("ECON_INTEL_SHOTS 失败：没找到有杂货铺和特产的城市")
        return

    WSData.system_counter = 40.0
    WSData.economy_data = {}
    GlobalTempData.set_current_location_code(_location_code)
    var _money_now: int = WSData.get_player_money()
    if _money_now < 200000:
        WSData.update_money(200000 - _money_now, false)

    # 背包里放两种本城特产和一种别处特产，三种回话才有东西可说
    var _specialty: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    var _goods: Array = []
    for _index in range(mini(_specialty.size(), 2)):
        _goods.append({"item": {"uid": str(_specialty[_index])}, "count": 12})
    if _specialty.size() > 2:
        _goods.append({"item": {"uid": str(_specialty[2])}, "count": 8})
    WSData.player_data.goods = _goods
    # 本城货架上真有的货也得在背包里：第四轮的候选是「货架 × 背包」
    _add_shelf_goods(_location_code)

func _open_market() -> void:
    var money := WSData.get_player_money()
    _check("行情入口", await _click_option("打听行情"))
    if await _click_option("换件货问问"):
        _check("切换随机货物", await _click_option("随机换一件"))
    _check("返回主菜单", await _click_option("返回"))
    _check("再次进入", await _click_option("打听行情"))
    _check("切换菜单没有扣费", WSData.get_player_money() == money)
