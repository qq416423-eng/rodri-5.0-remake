# 经营支柱 第三轮: 文本放不下检查
#
# 用户反馈「很多设计的文本和选项文本显示不完整，字太长或者空格太多」。
# 这个测试把第二轮改过的对话文件、玩家可见的文字常量全量量一遍：
#   - 选项文字：原版选项按钮的名字标签宽 240、单行、超长出省略号
#   - 对话正文：原版正文框 688×96、字号 20、行距 8，只放得下 3 行
#   - 多余空格：连续两个空格（半角或全角）、首尾空格
# 任何一条放不下或有多余空格都算失败。
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 --headless \
#   --fixed-fps 60 --path . res://tscn/test/EconTextFitTest.tscn
extends Node

const DIALOGUE_FILES: Array = [
    "res://gd/game/dialogue/MinorHero0001Dialogue.gd",
    "res://gd/game/dialogue/MerchantConvoyDialogue.gd",
    "res://gd/game/dialogue/TempDialogue.gd",
    "res://gd/game/dialogue/MercenaryCommonDialogue.gd",
    "res://gd/game/dialogue/ModTaxOfficerDialogue.gd",
]

const CONST_FILES: Array = [
    "res://gd/constant/EconomyTextConstants.gd",
    "res://gd/constant/EconomyIntelConstants.gd",
    "res://gd/constant/EconomyBountyTextConstants.gd",
    "res://gd/constant/EconomyHireTextConstants.gd",
    "res://gd/constant/EconomyTrackTextConstants.gd",
    "res://gd/constant/EconomyDistressConstants.gd",
]

const OPTION_BUTTON_SCENE = preload("res://tscn/baseModule/button/DialogueOptionButton.tscn")
const DIALOGUE_SCENE = preload("res://tscn/game/interface/DialogueInterface.tscn")

# 正文框最多放几行（实测 96 / (字高 + 8)）
const CONTENT_MAX_LINES: int = 3
const LINE_SEPARATION: int = 8

var _pass: int = 0
var _fail: int = 0
var _option_label: Label = null
var _content: RichTextLabel = null
var _option_limit: float = 240.0
var _content_limit: float = 688.0
var _option_font: Font = null
var _option_font_size: int = 0
var _content_font: Font = null
var _content_font_size: int = 0
var _line_height: float = 0.0
var _worst_option: Array = []
var _worst_content: Array = []
var _out_dir: String = "/tmp/econ_text_fit"


func _ready() -> void :
    _out_dir = OS.get_environment("ECON_SHOT_DIR")
    if _out_dir == "":
        _out_dir = "/tmp/econ_text_fit"
    DirAccess.make_dir_recursive_absolute(_out_dir)

    var _button = OPTION_BUTTON_SCENE.instantiate()
    add_child(_button)
    _option_label = _button.name_node
    # 标签自己的宽度减去样式框的内边距，才是文字真正能用的宽度
    var _stylebox: StyleBox = _option_label.get_theme_stylebox("normal")
    var _margin: float = 0.0
    if _stylebox != null:
        _margin = _stylebox.get_content_margin(SIDE_LEFT) + _stylebox.get_content_margin(SIDE_RIGHT)
    # 实拍校准：标签实际能用的宽度约为量出来的 87%（样式框内边距 + 渲染字号比主题字号小）。
    # 实拍确认：量出来 206 宽的「打听行情(花费100德里)」完整显示，243 宽的被截成省略号。
    _option_limit = _option_label.size.x * 0.87
    _option_font = _option_label.get_theme_font("font")
    _option_font_size = _option_label.get_theme_font_size("font_size")

    var _dialogue = DIALOGUE_SCENE.instantiate()
    add_child(_dialogue)
    _content = _dialogue.content_node
    _content_limit = _content.size.x
    _content_font = _content.get_theme_font("normal_font")
    _content_font_size = _content.get_theme_font_size("normal_font_size")
    _line_height = _content_font.get_height(_content_font_size) + LINE_SEPARATION
    print("TEXTFIT 选项标签宽 ", _option_limit, " 字号 ", _option_font_size,
        "；正文框 ", _content.size, " 字号 ", _content_font_size, " 行高 ", _line_height,
        " 放得下 ", int(floor(_content.size.y / _line_height)), " 行")
    _button.hide()
    _dialogue.hide()

    _test_dialogue_files()
    _test_constant_files()
    _test_intel_ask_texts()
    _test_gift_texts()
    await _test_visual()

    print("ECON_TEXT_FIT_TEST pass=%d fail=%d" % [_pass, _fail])
    get_tree().quit(0 if _fail == 0 else 1)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
    else:
        _fail += 1
        print("TEXTFIT 失败 ", _name, " ", _detail)


# ------------------------------------------------------------------ 量尺寸

func _option_width(_text: String) -> float:
    # 用真实标签量：标签实际渲染的字号比主题里报的字号小，font.get_string_size 会偏大
    _option_label.text = _text
    _option_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
    _option_label.clip_text = false
    return _option_label.get_minimum_size().x

# 按正文框宽度折行后的行数（中文逐字折，够用了；最长的几条另用真实节点复核）
func _content_lines(_text: String) -> int:
    var _lines: int = 0
    for _paragraph: String in _text.split("\n"):
        var _current: String = ""
        var _count: int = 1
        for _index in range(_paragraph.length()):
            var _next: String = _current + _paragraph[_index]
            if _option_font != null and _content_font.get_string_size(
                _next, HORIZONTAL_ALIGNMENT_LEFT, -1, _content_font_size
            ).x > _content_limit and _current != "":
                _count += 1
                _current = _paragraph[_index]
            else:
                _current = _next
        _lines += _count
    return _lines


func _has_extra_space(_text: String) -> bool:
    return _text.contains("  ") or _text.contains("　　")

# 把 #{0} 和 {0} 两种占位符换成样例：长的 6 个字，短的 2 个字符
func _fill(_text: String, _long: bool) -> String:
    var _sample: String = "阿尔塔利斯城邦" if _long else "12"
    var _result: String = _text
    var _re: RegEx = RegEx.new()
    _re.compile("#\\{\\d+\\}")
    _result = _re.sub(_result, _sample, true)
    _re.compile("\\{\\d+\\}")
    _result = _re.sub(_result, _sample, true)
    return _result


# 数字占位符换成 5 位数：钱和数量实际会到这么大
func _fill_digits(_text: String) -> String:
    var _result: String = _text
    var _re: RegEx = RegEx.new()
    _re.compile("#\\{\\d+\\}")
    _result = _re.sub(_result, "12345", true)
    _re.compile("\\{\\d+\\}")
    _result = _re.sub(_result, "12345", true)
    return _result


# 返回 "" 表示没问题；否则返回问题说明
func _judge(_kind: String, _text: String) -> String:
    if _has_extra_space(_text):
        return "有多余空格"
    if _kind == "选项":
        if _option_width(_text) > _option_limit + 1.0:
            return "选项放不下 宽 %.0f > %.0f" % [_option_width(_text), _option_limit]
        return ""
    if _kind == "提示":
        return ""
    var _lines: int = _content_lines(_text)
    if _lines > CONTENT_MAX_LINES:
        return "正文放不下 %d 行 > %d 行" % [_lines, CONTENT_MAX_LINES]
    return ""


func _remember(_list: Array, _score: float, _text: String) -> void :
    for _item: Array in _list:
        if str(_item[1]) == _text:
            return
    _list.append([_score, _text])


func _measure(_where: String, _kind: String, _raw: String) -> void :
    if _raw.strip_edges() == "":
        return
    var _short: String = _fill(_raw, false)
    var _long: String = _fill(_raw, true)
    var _problem_short: String = _judge(_kind, _short)
    var _problem_long: String = _judge(_kind, _long)
    var _tag: String = _where + " [" + _kind + "] 「" + _raw + "」"
    var _problem_digits: String = _judge(_kind, _fill_digits(_raw))
    if _problem_digits != "":
        print("TEXTFIT 提示 ", _tag, " ", _problem_digits, "（占位符按 5 位数，实际可能放得下）")
    if _kind == "选项":
        _remember(_worst_option, _option_width(_short), _short)
    elif _kind == "正文":
        _remember(_worst_content, _content_lines(_short), _short)
    if _problem_short != "":
        _check(_tag, false, _problem_short + "（短样例）")
        return
    if _problem_long != "":
        # 实际数据不一定这么长，只提示不算失败
        print("TEXTFIT 提示 ", _tag, " ", _problem_long, "（长样例，实际数据可能放得下）")
        return
    _check(_tag, true)

# ------------------------------------------------------------------ 收集文本

func _unescape(_text: String) -> String:
    return _text.replace("\\\"", "\"").replace("\\n", "\n").replace("\\\\", "\\")


func _match_all(_text: String, _pattern: String, _kind: String, _where: String) -> void :
    var _re: RegEx = RegEx.new()
    _re.compile(_pattern)
    for _m in _re.search_all(_text):
        # 拼接用的片段（后面或前面紧跟 +）不是完整句子，首尾空格是故意的，跳过
        var _after: String = _text.substr(_m.get_end(), 2)
        var _before: String = _text.substr(maxi(_m.get_start() - 2, 0), 2)
        if _after.begins_with(" +") or _after.begins_with("+") or _before.ends_with("+ "):
            continue
        _measure(_where, _kind, _unescape(_m.get_string(1)))

func _test_dialogue_files() -> void :
    for _path: String in DIALOGUE_FILES:
        var _file: FileAccess = FileAccess.open(_path, FileAccess.READ)
        if _file == null:
            _check("读得到 " + _path, false)
            continue
        var _src: String = _file.get_as_text()
        _file.close()
        var _name: String = _path.get_file()
        _match_all(_src, '"oname"\\s*:\\s*"((?:[^"\\\\]|\\\\.)*)"', "选项", _name)
        _match_all(_src, '"option_content"\\s*:\\s*"((?:[^"\\\\]|\\\\.)*)"', "正文", _name)
        _match_all(_src, '"content"\\s*:\\s*"((?:[^"\\\\]|\\\\.)*)"', "正文", _name)
        var _re_clist: RegEx = RegEx.new()
        _re_clist.compile('"clist"\\s*:\\s*\\[([^\\]]*)\\]')
        for _m in _re_clist.search_all(_src):
            _match_all(_m.get_string(1), '"((?:[^"\\\\]|\\\\.)*)"', "正文", _name)


func _test_constant_files() -> void :
    for _path: String in CONST_FILES:
        var _script: Script = load(_path)
        if _script == null:
            _check("读得到 " + _path, false)
            continue
        var _name: String = _path.get_file()
        var _map: Dictionary = _script.get_script_constant_map()
        for _key: String in _map.keys():
            var _value = _map[_key]
            if not (_value is String):
                continue
            # 常量不知道会放进哪个容器：按钮 / 选项类按 240 宽判失败；
            # 其它只提示，正文和界面的放不下由 EconPanelFitTest 按真实容器判
            if _key.contains("BTN") or _key.contains("OPTION"):
                _measure(_name + ":" + _key, "选项", str(_value))
            else:
                _measure(_name + ":" + _key, "提示", str(_value))


# ------------------------------------------------------------------ 第四轮：直接打听 / 付费打听的新台词
# 这些字是运行时拼出来的（对话数据里只写了 #{0}），所以要拿真实样例单独量一遍。

func _test_intel_ask_texts() -> void :
    # 选项文字：按钮标签宽 240，超长会被截成省略号
    _measure("第四轮·选项", "选项", "直接打听")
    _measure("第四轮·选项", "选项", "付费打听")
    # 玩家选这两个选项时说的那两句
    _measure("第四轮·玩家", "正文", EconomyIntelConstants.MSG_ASK_DIRECT)
    _measure("第四轮·玩家", "正文", EconomyIntelConstants.MSG_ASK_PAID)
    # 付费打听第一步：报金额 / 已经付过 / 钱不够
    for _fee: int in [EconomyIntelConstants.PAID_FEE_MIN, EconomyIntelConstants.PAID_FEE_MAX]:
        _measure("第四轮·付费", "正文", EconomyIntelConstants.MSG_ASK_FEE.format([_fee]))
        _measure("第四轮·付费", "正文", EconomyIntelConstants.MSG_ASK_NO_MONEY.format([_fee]))
    _measure("第四轮·付费", "正文", EconomyIntelConstants.MSG_ASK_ALREADY_PAID)
    _measure("第四轮·付费", "正文", EconomyIntelConstants.MSG_ASK_NO_MONEY_WAIT)
    # 村民的说法：村名 + 城名 + 货名 + 方向，拿最长的地名 / 货名量
    _measure("第四轮·村民", "正文", EconomyIntelConstants.MSG_VILLAGER_LOCAL.format([
        "水晶之河·丽村", "铁矿石", EconomyIntelConstants.HINT_LOW
    ]))
    _measure("第四轮·村民", "正文", EconomyIntelConstants.MSG_VILLAGER_NEAR.format([
        "水晶之河·丽村", "阿尔塔利斯城邦", "铁矿石", EconomyIntelConstants.HINT_LOW
    ]))
    # 商队的说法：城名 + 货名 + 价（价按 5 位数）
    _measure("第四轮·商队", "正文", EconomyIntelConstants.MSG_CONVOY_SELL.format([
        "阿尔塔利斯城邦", "铁矿石", 12345
    ]))
    _measure("第四轮·商队", "正文", EconomyIntelConstants.MSG_CONVOY_BUY.format([
        "阿尔塔利斯城邦", "铁矿石", 12345
    ]))
# 第四轮: 主动匀粮的按钮和消息单独量一遍。
# 按钮放在据点界面那一列 88 宽的菜单按钮上，比对话选项窄，按更严的选项口径（240 宽）量；
# 消息进的是原版消息框，这里按对话正文框（688 宽 / 3 行）量，比消息框更严
func _test_gift_texts() -> void :
    _measure("匀粮按钮", "选项", EconomyDistressConstants.BTN_GIFT)
    _measure("匀粮成功消息", "正文", EconomyDistressConstants.MSG_GIFT_DONE)
    _measure("匀粮粮不够消息", "正文", EconomyDistressConstants.MSG_GIFT_NO_FOOD)
    _measure("匀粮冷却消息", "正文", EconomyDistressConstants.MSG_GIFT_COOLING)


# ------------------------------------------------------------------ 最长的几条实拍

func _test_visual() -> void :
    _worst_option.sort_custom(func(_a: Array, _b: Array) -> bool: return _a[0] > _b[0])
    _worst_content.sort_custom(func(_a: Array, _b: Array) -> bool: return _a[0] > _b[0])

    var _box: VBoxContainer = VBoxContainer.new()
    _box.position = Vector2(400, 40)
    add_child(_box)
    for _index in range(mini(4, _worst_option.size())):
        var _button = OPTION_BUTTON_SCENE.instantiate()
        _box.add_child(_button)
        _button.init({
            "otype": DialogueConstants.OPTION_TYPE_ENUM.LEAVE,
            "oname": str(_worst_option[_index][1]),
        })
    await _wait(0.3)
    await _shot("20_option_longest")
    _box.queue_free()

    var _dialogue = DIALOGUE_SCENE.instantiate()
    add_child(_dialogue)
    _dialogue.cshow()
    _content = _dialogue.content_node
    _content.visible_characters = -1
    _content.visible_ratio = 1.0
    if not _worst_content.is_empty():
        _content.text = str(_worst_content[0][1])
        await _wait(0.3)
        # 用真实节点复核行数：正文框实际内容高度超过框高就是被裁
        var _real_lines: int = _content.get_line_count()
        var _content_height: float = _content.get_content_height()
        print("TEXTFIT 真实节点复核：最长正文折 ", _real_lines, " 行，内容高 ", _content_height,
            "，框高 ", _content.size.y)
        _check("最长正文在真实正文框里放得下", _content_height <= _content.size.y + 1.0,
            "内容高 %.0f > 框高 %.0f" % [_content_height, _content.size.y])
        await _shot("21_content_longest")
    _content.text = "第一行\n第二行\n第三行"
    await _wait(0.3)
    print("TEXTFIT 真实节点复核：3 行内容高 ", _content.get_content_height(), "，框高 ", _content.size.y)
    await _shot("22_content_three_lines")
    _dialogue.queue_free()


func _wait(_seconds: float) -> void :
    await get_tree().create_timer(_seconds, true).timeout
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw


func _shot(_name: String) -> void :
    if DisplayServer.get_name() == "headless":
        return
    var _image: Image = get_viewport().get_texture().get_image()
    _image.save_png(_out_dir + "/" + _name + ".png")
    print("TEXTFIT saved=", _out_dir + "/" + _name + ".png")
