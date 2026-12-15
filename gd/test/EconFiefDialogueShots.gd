# 经营支柱 M8: 买一座村庄 的对话实拍
#
# 在真实大世界 + 真实国王对话界面上把买村全流程走一遍并截图，检查：
#   1. 国王选项里有「买一座村庄」，且在「离开」前面
#   2. 点下去之后国王真的一段段念：先说要买地、再说犯一条就收回钱不退、再念三条守则（共 5 段）
#   3. 买村列表：村名 + 价钱；钱够 / 钱不够各一张（买不起的标「钱不够」）；列表会不会太长被截成省略号
#   4. 点一座买得起的村，国王说「归你了」
#   5. 买完再对话，选项里有「村庄守则」，点开后逐条显示 没事 / 快犯了 / 违反了 和国王关系数值
#
# 跑法（软渲染，必须虚拟显示，别并发跑）：
#   ECON_SHOT_DIR=/root/workspace/design_round3/证据/m8-fief-dialogue \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 600 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path . res://tscn/test/EconFiefDialogueShots.tscn
extends Control


const HIDE_BEFORE_TREE: Array = ["MapRoot", "ObjectRoot", "ClickEffectRoot", "PlayerPathLine"]

# 买村对话文件没有 class_name，按路径 preload 才能调静态函数（和 EconFiefGrantTest 一致）
const BUY_DIALOGUE = preload("res://gd/game/dialogue/ModBuyVillageDialogue.gd")

# 见国王要声望门槛（LordConfig.MIN_REPUTATION_TO_MEET_LORD = 100），不够只出侍卫话
const REPUTATION_ENOUGH: int = 200
const MONEY_RICH: int = 200000

var _pass: int = 0
var _fail: int = 0
var _mworld: Node = null
var _out_dir: String = "/tmp/econ_fief_shots"
var _delay: float = 0.25

var _country_code: String = ""
var _king_uid: String = ""
var _king_team: Node = null
var _candidate_list: Array = []
var _price_mid: int = 0
var _village_code: String = ""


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
    if _mworld == null or _king_team == null:
        print("FIEFSHOT 失败：大地图 / 国王队没起来")
        print("FIEFSHOT_TEST pass=%d fail=%d" % [_pass, _fail + 1])
        get_tree().quit(1)
        return

    # 软渲染很慢，可以只跑一半：ECON_SHOT_ONLY=entry|poor|buy|rules
    var _only: String = OS.get_environment("ECON_SHOT_ONLY")
    if _only == "" or _only.begins_with("entry"):
        await _shot_entry_and_rules()
    if _only == "" or _only.begins_with("poor"):
        await _shot_poor_list()
    if _only == "" or _only.begins_with("buy"):
        await _shot_buy_done()
    if _only == "" or _only.begins_with("rules"):
        await _shot_village_rules()

    print("FIEFSHOT_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        print("  FAIL ", _name, " ", _detail)


func _wait(_seconds: float = -1.0) -> void :
    await get_tree().create_timer(_delay if _seconds < 0.0 else _seconds, true).timeout
    await RenderingServer.frame_post_draw


func _shot(_name: String) -> void :
    # 买村会弹「已授予领地」的重要消息框，会整块挡住对话；截之前先关掉（最多 3 层）
    for _close_index in range(3):
        var _box = GlobalMessageInterface.important_message_box_node
        if _box == null or not _box.visible:
            break
        _box.chide()
        await _frames(1)
    # 打字机没放完就截，会拍到半截台词，先把动画放完再等一帧
    var _dlg = _dialogue()
    if _dlg != null and not _dlg.is_content_show_finish:
        _dlg._confirm()
        await _frames(1)
    await _wait()
    get_viewport().get_texture().get_image().save_png(_out_dir + "/" + _name + ".png")
    print("FIEFSHOT saved=", _out_dir + "/" + _name + ".png")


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


# 选项真的在等玩家选：DialogueInterface.is_making_choice。
# 不能看选项名字非空 —— 选完一项后按钮没被销毁，名字还是上一组。
func _options_ready() -> bool:
    return bool(_dialogue().is_making_choice)


# 真截断检测：Label.text 是完整文字，界面上被截成「…」是控件宽度不够。
# 光看 text 有没有省略号会漏判（实拍 05 里「（钱不够）」就是被切掉的）。
func _truncated_option_names() -> Array:
    var _result: Array = []
    var _root: Node = _dialogue().dialogue_option_interface_node
    if _root == null:
        return _result
    for _node in _root.find_children("*", "Label", true, false):
        var _label := _node as Label
        if _label == null or not _label.is_visible_in_tree():
            continue
        var _text: String = _label.text
        if _text.strip_edges() == "":
            continue
        var _font = _label.get_theme_font("font")
        if _font == null:
            continue
        var _font_size: int = _label.get_theme_font_size("font_size")
        var _text_width: float = _font.get_string_size(
            _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size
        ).x
        if _text_width > _label.size.x + 1.0:
            _result.append("%s（文字 %.0fpx / 框 %.0fpx）" % [_text, _text_width, _label.size.x])
    return _result


# 点一个名字里含 _keyword 的选项；点不到返回 false。
# 选项按钮是 DialogueOptionButton（不是 Button），按下时发 cpressed 信号
# 点一个名字里含 _keyword 的选项；点不到返回 false。
# 选项按钮是 DialogueOptionButton（不是 Button），按下时发 cpressed 信号。
# 点完必须确认真的生效：选择锁放开（is_making_choice = false）才算点进去了。
# 按钮自带冷却（BaseTextureButton.last_pressed_time），万一被吞掉就重新找按钮再点一次。
func _click_option(_keyword: String) -> bool:
    for _attempt in range(3):
        var _button = _find_option_button(_keyword)
        if _button == null:
            return false
        _button._on_pressed()
        # 选完 _on_dialogue_option_interface_choose 是同步跑的，选择锁立刻放开；
        # 软渲染一帧很慢，多等两帧让界面刷出来再判
        for _wait_index in range(3):
            await _frames(1)
            if not _options_ready():
                return true
    return not _options_ready()


# 先找文字完全相等的，没有再退回包含匹配（免得「村庄守则」点到名字相近的另一项）
func _find_option_button(_keyword: String):
    var _root: Node = _dialogue().dialogue_option_interface_node
    if _root == null:
        return null
    var _contains = null
    for _node in _root.find_children("*", "DialogueOptionButton", true, false):
        var _button := _node as DialogueOptionButton
        if _button == null or not _button.is_visible_in_tree():
            continue
        for _label in _button.find_children("*", "Label", true, false):
            var _text: String = str((_label as Label).text)
            if _text == _keyword:
                return _button
            if _contains == null and _text.contains(_keyword):
                _contains = _button
    return _contains


# 把当前这段台词点完，直到出现选项
# 买村入口现在是 5 段 next 链，每段要两下（先放完打字机再推进），给足 40 下
func _advance_to_options(_max_clicks: int = 40) -> void :
    for _index in range(_max_clicks):
        if _options_ready():
            return
        _dialogue()._confirm()
        await _frames(1)


# 一边点一边把每段台词记下来（同时按需截图），点到出选项为止。
# 返回实际念出来的台词列表 —— 模板里写了几段，不等于界面上真念了几段。
func _advance_and_collect(_max_lines: int = 8, _shot_prefix: String = "") -> Array:
    var _lines: Array = []
    for _index in range(_max_lines):
        var _dlg = _dialogue()
        if not _dlg.is_content_show_finish:
            _dlg._confirm()
            await _frames(1)
        _dlg._confirm()
        await _frames(1)
        if _options_ready():
            break
        var _text: String = _content_text()
        # 对话已经走完时台词不再变，别把同一句记成好几段
        if not _lines.is_empty() and str(_lines[_lines.size() - 1]) == _text:
            break
        _lines.append(_text)
        print("FIEFSHOT 台词[", _lines.size(), "]=", _text)
        if _shot_prefix != "" and _lines.size() <= 2:
            await _shot("%s_%d" % [_shot_prefix, _lines.size()])
    return _lines


func _close_dialogue() -> void :
    _dialogue().chide()
    await _frames(1)


# 像原版会面那样起对话：队伍自己的模板 + 两边对话信息
func _open_king_dialogue() -> void :
    var _a_info: Dictionary = _mworld.player_team_node.get_dialogue_info()
    var _b_info: Dictionary = _king_team.get_dialogue_info()
    GlobalTempData.update_dialogue_info(_a_info, _b_info)
    var _template: Dictionary = _king_team.get_dialogue_template(_a_info, _b_info)
    _dialogue().cshow()
    _dialogue().init(_template, _a_info, _b_info)
    await _frames(1)
    await _advance_to_options()


func _set_money(_value: int) -> void :
    WSData.player_data.money = _value
    print("FIEFSHOT 钱=", WSData.get_player_money())


func _has_option(_names: Array, _keyword: String) -> bool:
    for _name: String in _names:
        if _name.contains(_keyword):
            return true
    return false


func _option_index(_names: Array, _keyword: String) -> int:
    for _index in range(_names.size()):
        if str(_names[_index]).contains(_keyword):
            return _index
    return -1


# ------------------------------------------------------------------ 1 / 2. 选项 + 国王的 5 段台词

func _shot_entry_and_rules() -> void :
    _set_money(MONEY_RICH)
    await _open_king_dialogue()
    var _names: Array = _option_names()
    print("FIEFSHOT 国王选项=", _names)
    await _shot("01_king_options")

    _check("国王选项里有「买一座村庄」", _has_option(_names, "买一座村庄"), str(_names))
    var _buy_index: int = _option_index(_names, "买一座村庄")
    var _leave_index: int = _option_index(_names, "离开")
    _check("「离开」在选项里", _leave_index >= 0, str(_names))
    _check("「买一座村庄」在「离开」前面", _buy_index >= 0 and _leave_index >= 0 and _buy_index < _leave_index,
        "买=%d 离开=%d" % [_buy_index, _leave_index])

    # 模板里国王应该念 5 段（先说要买地 → 后果 → 三条守则）
    var _entry: Dictionary = BUY_DIALOGUE.get_buy_entry_option(_country_code, _king_uid)
    var _content_count: int = 0
    if not _entry.is_empty() and _entry.has("next"):
        _content_count = (_entry.next.get("content", []) as Array).size()
    print("FIEFSHOT 买村入口模板台词段数=", _content_count)

    if not await _click_option("买一座村庄"):
        _check("点得到「买一座村庄」", false, str(_names))
        _close_dialogue()
        return
    _check("点得到「买一座村庄」", true)

    # 点下去先出玩家那句，再一段段念国王的话
    var _player_line: String = _content_text()
    print("FIEFSHOT 玩家台词=", _player_line)
    var _lines: Array = await _advance_and_collect(8, "02_king_rules")
    print("FIEFSHOT 国王实际念了 ", _lines.size(), " 段：", _lines)

    var _all_text: String = " | ".join(_lines)
    _check("先说要买地", _all_text.contains(EconomyFiefConstants.MSG_BUY_VILLAGE_ASK), _all_text)
    _check("再说犯一条就收回、钱不退", _all_text.contains(EconomyFiefConstants.MSG_RULE_INTRO), _all_text)
    _check("念了守则一", _all_text.contains(EconomyFiefConstants.RULE_TEXT_ONE), _all_text)
    _check("念了守则二", _all_text.contains(EconomyFiefConstants.RULE_TEXT_TWO), _all_text)
    _check("念了守则三", _all_text.contains(EconomyFiefConstants.RULE_TEXT_THREE), _all_text)
    _check("国王真的一段段念了 5 段", _lines.size() >= 5, "实际 %d 段（模板 %d 段）" % [_lines.size(), _content_count])

    # 3a. 钱够时的买村列表
    var _list_names: Array = _option_names()
    print("FIEFSHOT 买村列表(钱够)=", _list_names)
    await _shot("03_buy_list_rich")
    _check("买村列表列了村名", _has_option(_list_names, "德里"), str(_list_names))
    _check("买村列表不超过 %d 项（含「再看看」）" % (EconomyFiefConstants.BUY_LIST_MAX + 1),
        _list_names.size() <= EconomyFiefConstants.BUY_LIST_MAX + 1, str(_list_names.size()))
    _check("钱够时列表里没有「钱不够」", not _has_option(_list_names, "钱不够"), str(_list_names))
    var _cut_rich: Array = _truncated_option_names()
    _check("钱够时列表文字没有被截断", _cut_rich.is_empty(), str(_cut_rich))
    for _name: String in _list_names:
        print("FIEFSHOT 列表项字数 ", str(_name).length(), " : ", _name)

    _close_dialogue()


# ------------------------------------------------------------------ 3b. 钱不够的列表

func _shot_poor_list() -> void :
    # 用户要求的那一档：钱 1000，连最便宜的村都买不起
    _set_money(1000)
    await _open_king_dialogue()
    var _names: Array = _option_names()
    print("FIEFSHOT 国王选项(钱 1000)=", _names)
    # 入口的门槛是「至少买得起一座」，钱 1000 时入口按设计隐藏（_has_affordable_village）
    _check("钱 1000 时买村入口按设计隐藏（一座都买不起就不开列表）",
        not _has_option(_names, "买一座村庄"), str(_names))
    await _shot("04_king_options_poor")
    _close_dialogue()

    # 真实数据下每国候选都是同一档（露西安纳 3 座全是 34000，其余国家全是 17000），
    # 所以「有买得起的、也有买不起的」混合列表在真实候选里根本出不来，
    # 「钱不够」这个标记永远看不到。为了拍它（它是最长的选项文字，最容易顶出框），
    # 这里临时把第二座候选村的人口改成小村档，钱给到 20000：小村 17000 买得起、
    # 大村 34000 买不起，列表里既有「钱不够」也有买得起的，拍完立刻改回来。
    var _fixture_code: String = ""
    var _fixture_data: Dictionary = {}
    var _population_backup: int = 0
    var _mixed_money: int = _price_mid
    if _candidate_list.size() >= 2:
        _fixture_code = str(_candidate_list[1])
        if EconomyFiefConstants.get_buy_price(_fixture_code) > EconomyFiefConstants.BUY_PRICE_SMALL:
            _fixture_data = LocationUtils.get_location_data(_fixture_code)
            _population_backup = int(CommonUtils.get_value(_fixture_data, "population_total", 0))
            _fixture_data["population_total"] = 300
            _mixed_money = 20000
            print("FIEFSHOT 临时把 ", _fixture_code, " 人口 ", _population_backup,
                " 改成 300（只为拍「钱不够」，拍完改回）")

    _set_money(_mixed_money)
    await _open_king_dialogue()
    _names = _option_names()
    print("FIEFSHOT 国王选项(钱 %d)=" % _mixed_money, _names)
    if not _has_option(_names, "买一座村庄"):
        _check("混合档能看到买村入口", false, str(_names))
        _close_dialogue()
        return
    _check("混合档能看到买村入口", true)

    if await _click_option("买一座村庄"):
        # 入口现在是 5 段 next 链，念完才出买村列表，不能只等一次选项
        var _entry_lines: Array = await _advance_and_collect(8)
        print("FIEFSHOT 穷档国王念了 ", _entry_lines.size(), " 段")
        var _list_names: Array = _option_names()
        print("FIEFSHOT 买村列表(钱 %d)=" % _mixed_money, _list_names)
        await _shot("05_buy_list_poor")
        _check("钱不够的村标了「钱不够」", _has_option(_list_names, "钱不够"), str(_list_names))
        var _cut_poor: Array = _truncated_option_names()
        _check("钱不够时列表文字没有被截断（「（钱不够）」要看得见）", _cut_poor.is_empty(), str(_cut_poor))
        for _name: String in _list_names:
            print("FIEFSHOT 列表项字数 ", str(_name).length(), " : ", _name)
    else:
        _check("点得到「买一座村庄」（混合档）", false, str(_names))
    _close_dialogue()

    if not _fixture_data.is_empty():
        _fixture_data["population_total"] = _population_backup
        print("FIEFSHOT 已把 ", _fixture_code, " 人口改回 ", _population_backup)


# ------------------------------------------------------------------ 4. 买下一座

func _shot_buy_done() -> void :
    _set_money(MONEY_RICH)
    await _open_king_dialogue()
    var _names: Array = _option_names()
    if not _has_option(_names, "买一座村庄"):
        _check("钱够时能看到买村入口", false, str(_names))
        _close_dialogue()
        return
    _check("钱够时能看到买村入口", true)

    var _money_before: int = WSData.get_player_money()
    if not await _click_option("买一座村庄"):
        _check("点得到「买一座村庄」（买下）", false, str(_names))
        _close_dialogue()
        return
    # 入口是 5 段 next 链，念完才出买村列表
    await _advance_and_collect(8)

    # 挑一座买得起的（列表里不含「钱不够」的那项）
    var _list_names: Array = _option_names()
    var _target_name: String = ""
    for _name: String in _list_names:
        if str(_name).contains("德里") and not str(_name).contains("钱不够"):
            _target_name = str(_name)
            break
    _check("列表里有一座买得起的村", _target_name != "", str(_list_names))
    if _target_name == "":
        _close_dialogue()
        return
    print("FIEFSHOT 准备买：", _target_name)
    # 选项名是「村名 · 价钱 德里」，用村名点它
    var _village_name: String = _target_name.split(" · ")[0]
    # 买的是哪座村：按村名反查候选里的 code，封地那条断言才对得上
    for _candidate_code: String in _candidate_list:
        if LocationUtils.get_location_name_by_location_code(_candidate_code) == _village_name:
            _village_code = _candidate_code
            break
    if not await _click_option(_village_name):
        _check("点得到要买的那座村", false, _target_name)
        _close_dialogue()
        return
    _check("点得到要买的那座村", true)

    # 玩家那句 → 国王说「归你了」
    var _lines: Array = await _advance_and_collect(4)
    var _all_text: String = " | ".join(_lines)
    print("FIEFSHOT 买下后国王=", _all_text)
    # 买村顺手弹的「以王国之名，XX 现已授予您的领地」——受封消息取的是
    # GlobalTempData.player_prep_fief_code，买村这条路径没写它，看它是不是「未知地点」
    var _box = GlobalMessageInterface.important_message_box_node
    var _popup_text: String = ""
    if _box != null and _box.visible:
        _popup_text = str(_box.content_node.text)
        print("FIEFSHOT 受封消息=", _popup_text)
    # 弹窗村名取 GlobalTempData.player_prep_fief_code，买村这条路径现在会写它；写漏了这里要报 FAIL
    _check("买村的受封消息写出了村名（不是「未知地点」）", _popup_text.contains(_village_name), _popup_text)
    await _shot("06_buy_done")
    _check("国王说「归你了」", _all_text.contains("归你了"), _all_text)
    _check("买成了（钱少了）", WSData.get_player_money() < _money_before,
        "%d -> %d" % [_money_before, WSData.get_player_money()])
    _check("村进了玩家封地", SoldierUtils.get_player_fief_code_list().has(_village_code),
        str(SoldierUtils.get_player_fief_code_list()))
    _close_dialogue()


# ------------------------------------------------------------------ 5. 买完的「村庄守则」

func _shot_village_rules() -> void :
    await _open_king_dialogue()
    var _names: Array = _option_names()
    print("FIEFSHOT 买完后的国王选项=", _names)
    await _shot("07_king_options_after_buy")
    _check("买完后选项里有「村庄守则」", _has_option(_names, EconomyFiefConstants.OPTION_NAME_VILLAGE_RULES), str(_names))
    var _cut_after: Array = _truncated_option_names()
    _check("买完后的选项文字没有被截断", _cut_after.is_empty(), str(_cut_after))

    if not await _click_option(EconomyFiefConstants.OPTION_NAME_VILLAGE_RULES):
        _check("点得到「村庄守则」", false, str(_names))
        _close_dialogue()
        return
    _check("点得到「村庄守则」", true)

    var _lines: Array = await _advance_and_collect(8)
    var _all_text: String = " | ".join(_lines)
    print("FIEFSHOT 守则回话（", _lines.size(), " 段）=", _all_text)
    _check("守则回话先念开场（守则三条，犯一条就收回、钱不退）",
        _all_text.contains(EconomyFiefConstants.MSG_RULE_INTRO), _all_text)
    _check("守则回话逐段念了 5 段（开场 + 三条守则 + 国王关系）", _lines.size() >= 5,
        "实际 %d 段" % _lines.size())
    await _shot("08_village_rules")
    _check("守则回话写了「没事」", _all_text.contains(EconomyFiefConstants.RULE_STATE_TEXT_LIST[0]), _all_text)
    # 每条守则后面都要跟一个状态（没事 / 快犯了 / 违反了）。新建世界里三条都是「没事」，
    # 「快犯了」「违反了」要真去违规（退国 / 跟国王翻脸 / 村民过不下去）才出得来，一条实拍拍不全，
    # 所以这里验的是「三条守则各自都带了状态」，不是「三种状态同时出现」。
    var _rule_with_state: int = 0
    for _rule_text: String in EconomyFiefConstants.get_rule_text_list():
        for _state_text: String in EconomyFiefConstants.RULE_STATE_TEXT_LIST:
            if _all_text.contains("%s（%s）" % [_rule_text, _state_text]):
                _rule_with_state += 1
                break
    _check("三条守则各带了状态（没事 / 快犯了 / 违反了）", _rule_with_state == 3,
        "带状态 %d 条：%s" % [_rule_with_state, _all_text])
    _check("守则回话写了国王关系数值", _all_text.contains("关系"), _all_text)
    _check("三条守则逐条显示（3 条都在界面上）",
        _all_text.contains(EconomyFiefConstants.RULE_TEXT_ONE)
        and _all_text.contains(EconomyFiefConstants.RULE_TEXT_TWO)
        and _all_text.contains(EconomyFiefConstants.RULE_TEXT_THREE), _all_text)
    _close_dialogue()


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
        print("FIEFSHOT 失败：MWorldScene.tscn 加载不了")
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

    WSData.system_counter = 40.0
    WSData.economy_data = {}

    # 见国王要声望，够了才出国王本人的对话（不够只有侍卫）
    var _hero_json: Dictionary = SoldierUtils.get_player_hero_json()
    _hero_json["reputation_value"] = REPUTATION_ENOUGH
    _hero_json["fief_info"] = []
    _set_money(MONEY_RICH)

    # 挑一个国家：要能找得到国王、有可买的村，最好候选里贵的便宜的都有（才能拍「钱不够」）
    var _picked: bool = false
    for _code: String in EconomyFiefConstants.KINGDOM_CODE_LIST:
        var _king: String = GlobalCountryData.get_king_uid_by_country_code(_code)
        if StringUtils.is_empty(_king):
            continue
        var _free_list: Array = EconomyFiefConstants.get_free_village_code_list(_code, _king)
        if _free_list.is_empty():
            continue
        var _top: Array = _free_list.slice(0, EconomyFiefConstants.BUY_LIST_MAX)
        var _price_list: Array = []
        var _has_big: bool = false
        for _vcode: String in _top:
            var _price: int = EconomyFiefConstants.get_buy_price(_vcode)
            _price_list.append(_price)
            if _price > EconomyFiefConstants.BUY_PRICE_SMALL:
                _has_big = true
        print("FIEFSHOT 候选国家 ", _code, " 国王=", _king, " 候选=", _top, " 价钱=", _price_list)
        # 先要「有贵有便宜」的，没有就先用第一个能用的
        if _country_code == "":
            _country_code = _code
            _king_uid = _king
            _candidate_list = _top
        if _has_big and _price_list.min() <= EconomyFiefConstants.BUY_PRICE_SMALL:
            _country_code = _code
            _king_uid = _king
            _candidate_list = _top
            _picked = true
            break
    if _country_code == "":
        print("FIEFSHOT 失败：没有可买村的国家")
        return
    if not _picked:
        print("FIEFSHOT 注意：没有「贵的便宜的都有」的候选，钱不够那张可能拍不到")

    # 混合档的钱 = 最便宜那座的价钱（贵的就买不起了）
    _price_mid = EconomyFiefConstants.BUY_PRICE_DEFAULT
    var _min_price: int = 0
    for _vcode: String in _candidate_list:
        var _price: int = EconomyFiefConstants.get_buy_price(_vcode)
        if _min_price == 0 or _price < _min_price:
            _min_price = _price
        if _village_code == "":
            _village_code = _vcode
    if _min_price > 0:
        _price_mid = _min_price
    print("FIEFSHOT 选定国家=", _country_code, " 国王=", _king_uid, " 候选=", _candidate_list,
        " 混合档钱=", _price_mid)

    # 加入这个国家（买村只卖给本国人）
    _hero_json["belong_country"] = _country_code
    print("FIEFSHOT 玩家归属国家=", SoldierUtils.get_player_belong_country())

    var _king_city: String = EconomyFiefConstants.get_king_city_code(_king_uid, _country_code)
    if StringUtils.is_not_empty(_king_city):
        GlobalTempData.set_current_location_code(_king_city)

    # 场上找国王本人的队伍（init 会把各领主队都生成出来）
    _king_team = _find_team_by_leader(_king_uid)
    if _king_team == null:
        # 没有就走游戏自己的生成路径再造一支
        print("FIEFSHOT 场上没有国王队，按游戏路径生成：", _king_uid)
        _mworld._init_new_lord_by_hero_uid(_king_uid)
        await _frames(3)
        _king_team = _find_team_by_leader(_king_uid)
    if _king_team == null:
        print("FIEFSHOT 失败：找不到国王队 ", _king_uid)
        return
    _check("场上找到国王队", true)
    print("FIEFSHOT 国王队=", _king_team.name, " 角色=", _king_team.get_team_role(),
        " 队长=", _king_team.get_leader_uid())


# 场上找一支队长是这位国王的队（team_role = LORD）
func _find_team_by_leader(_leader_uid: String) -> Node:
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null:
        return null
    var _roles: Array = []
    for _child in _team_root.get_children():
        if not is_instance_valid(_child) or not ("json" in _child):
            continue
        var _role: int = int(_child.json.get("team_role", -1))
        var _leader: String = str(_child.json.get("leader_uid", ""))
        if _role == MWTeamConstants.TEAM_ROLE_ENUM.LORD:
            _roles.append(_leader)
            if _leader == _leader_uid:
                return _child
    print("FIEFSHOT 场上领主队队长：", _roles)
    return null
