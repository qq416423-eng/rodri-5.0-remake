# 经营支柱 3a-2: 情报册 + 城头价牌 自动测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> \
#     res://tscn/test/EconIntelBookTest.tscn
#
# 测什么：
#   1. 三态新鲜度（10 天内正常 / 11~20 天变灰加「约」/ 超 20 天「???（旧消息）」）
#   2. 「手里的货」只列背包里的货，没打听到销路写「还没打听到销路」
#   3. 「去哪进货」的 KIND_BUY / KIND_DIR 写法、排序、同城同货只写一行
#   4. 价牌三条条件（知道行情 + 有货 + 卖价高于买入均价）与「每城只挂最赚的一种」
#   5. 两个界面的结构：底板是原版贴图、调试按钮已经删掉、价牌有底板
#
# EconomyIntelUtils 的函数体由另一个代理实现，这里不依赖它：情报条目直接喂给
# EconomyMarketInterface 的 static 纯函数和 refresh_with_intel()，价牌的均价也直接传进去。
extends Node

const PANEL_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyMarketInterface.tscn")
const ROW_SCENE: PackedScene = preload("res://tscn/game/interface/ws/EconomyMarketRow.tscn")
const SIGN_SCENE: PackedScene = preload("res://tscn/game/map/EconomyPriceSign.tscn")

const LOCATION_A: String = "MWCity0001"
const LOCATION_B: String = "MWCity0002"

var _pass: int = 0
var _fail: int = 0
var _location_code: String = ""
var _goods_uid_list: Array = []
var _goods_a: String = ""
var _goods_b: String = ""


func _ready() -> void :
    _setup()
    _test_freshness_three_states()
    _test_carried_only_from_bag()
    _test_where_to_buy_rules()
    _test_price_sign_conditions()
    _test_price_sign_per_city_best()
    _test_interface_structure()
    _test_price_sign_board()
    print("ECON_INTEL_BOOK_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# 容器里真正还在的孩子（界面重建时旧行是排队删除的，同一帧里还挂着）
func _live_children(_node: Node) -> Array:
    var _result: Array = []
    for _child in _node.get_children():
        if _child.is_queued_for_deletion():
            continue
        _result.append(_child)
    return _result


func _setup() -> void :
    WSData.clear_data()
    WSLocationData.init_data()
    WSData.player_data = {
        "money": 10000,
        "team": [],
        "goods": [],
        "morale": 60.0,
    }
    WSData.system_counter = 30.0
    WSData.economy_data = {}
    # 让每个据点的货架按真实规则刷出来（价牌算卖价要用）
    for _code: String in WSLocationData.city_data.keys():
        LocationUtils.handle_refresh_goods_and_money(WSLocationData.city_data[_code])

    for _code: String in WSLocationData.city_data.keys():
        if _location_code == "" and EconomyPriceUtils.has_grocery(_code):
            _location_code = _code
    _check("找到一个有杂货铺的据点", _location_code != "", "实际 " + _location_code)

    for _uid: String in GlobalBsPart.bs_part_dic.keys():
        if not GoodsUtils.is_commodity(_uid):
            continue
        _goods_uid_list.append(_uid)
        if _goods_a == "":
            _goods_a = _uid
        elif _goods_b == "":
            _goods_b = _uid
    _check("商品表里有货", _goods_uid_list.size() >= 2, "实际 " + str(_goods_uid_list.size()))


# ------------------------------------------------------------------ 1. 三态新鲜度

func _test_freshness_three_states() -> void :
    var _today: int = 30
    # 边界：距今正好 10 天还算新鲜，正好 20 天还算旧消息的前一档
    _check("当天听到 = 新鲜", EconomyMarketInterface.get_freshness(30, _today) == EconomyMarketInterface.FRESH_NORMAL)
    _check("距今 10 天 = 新鲜（边界）",
        EconomyMarketInterface.get_freshness(20, _today) == EconomyMarketInterface.FRESH_NORMAL)
    _check("距今 11 天 = 变灰",
        EconomyMarketInterface.get_freshness(19, _today) == EconomyMarketInterface.FRESH_STALE)
    _check("距今 20 天 = 变灰（边界）",
        EconomyMarketInterface.get_freshness(10, _today) == EconomyMarketInterface.FRESH_STALE)
    _check("距今 21 天 = 旧消息",
        EconomyMarketInterface.get_freshness(9, _today) == EconomyMarketInterface.FRESH_OLD)
    _check("第 0 天听的、今天第 30 天 = 旧消息",
        EconomyMarketInterface.get_freshness(0, _today) == EconomyMarketInterface.FRESH_OLD)
    # 存档时间比今天还晚（坏数据）不能崩，按新鲜算
    _check("日期在未来的坏数据按新鲜算",
        EconomyMarketInterface.get_freshness(40, _today) == EconomyMarketInterface.FRESH_NORMAL)

    # 价的三态写法
    _check("新鲜：原样写价", EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_NORMAL) == "120 德里",
        "实际 " + EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_NORMAL))
    _check("变灰：价前加「约」",
        EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_STALE) == "约 120 德里",
        "实际 " + EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_STALE))
    _check("旧消息：价变成「???（旧消息）」",
        EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_OLD) == "???（旧消息）",
        "实际 " + EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_OLD))

    # 行颜色的三态：新鲜是白的，后两档都变灰，旧消息最暗
    var _fresh_color: Color = EconomyMarketInterface.get_row_modulate(EconomyMarketInterface.FRESH_NORMAL)
    var _stale_color: Color = EconomyMarketInterface.get_row_modulate(EconomyMarketInterface.FRESH_STALE)
    var _old_color: Color = EconomyMarketInterface.get_row_modulate(EconomyMarketInterface.FRESH_OLD)
    _check("新鲜的行是白的", _fresh_color == Color(1, 1, 1, 1), "实际 " + str(_fresh_color))
    _check("变灰的行是灰的", _stale_color.r < _fresh_color.r and _stale_color.r > _old_color.r,
        "实际 " + str(_stale_color))
    _check("旧消息的行更暗", _old_color.r < _stale_color.r, "实际 " + str(_old_color))

    # 超 20 天不删条目：城名和货名还在，只有价没了
    var _old_entry: Dictionary = _make_entry(
        EconomyIntelUtils.KIND_BUY, _location_code, _goods_a, 80, "", 0
    )
    var _line: String = EconomyMarketInterface.build_buy_line(_old_entry, _today)
    _check("旧消息的行还留着城名", _line.contains(WSLocationData.get_location_name(_location_code)), "实际 " + _line)
    _check("旧消息的行还留着货名", _line.contains(EconomyPriceUtils.get_goods_name(_goods_a)), "实际 " + _line)
    _check("旧消息的行价变成「???（旧消息）」", _line.contains(EconomyTextConstants.INTEL_PRICE_OLD), "实际 " + _line)


func _make_entry(_kind: String, _location_code: String, _goods_uid: String, _price: int, _hint: String, _day: int) -> Dictionary:
    return {
        EconomyMarketInterface.INTEL_FIELD_KIND: _kind,
        EconomyMarketInterface.INTEL_FIELD_LOCATION: _location_code,
        EconomyMarketInterface.INTEL_FIELD_GOODS: _goods_uid,
        EconomyMarketInterface.INTEL_FIELD_PRICE: _price,
        EconomyMarketInterface.INTEL_FIELD_HINT: _hint,
        EconomyMarketInterface.INTEL_FIELD_DAY: _day,
    }


# ------------------------------------------------------------------ 2. 手里的货只列背包里的货

func _test_carried_only_from_bag() -> void :
    var _today: int = 30
    var _intel: Array = [
        _make_entry(EconomyIntelUtils.KIND_SELL, LOCATION_A, _goods_a, 120, "", 29),
        # b 有销路，但背包里没有 b：不该出现
        _make_entry(EconomyIntelUtils.KIND_SELL, LOCATION_B, _goods_b, 999, "", 29),
        # 不是销路的条目不该混进「手里的货」
        _make_entry(EconomyIntelUtils.KIND_BUY, LOCATION_B, _goods_a, 10, "", 29),
    ]

    WSData.player_data.goods = [{"item": {"uid": _goods_a}, "count": 2}]
    var _carried: Array = EconomyMarketInterface.get_carried_uid_list()
    _check("背包里只有 a", _carried.size() == 1 and str(_carried[0]) == _goods_a, "实际 " + str(_carried))

    var _sell_list_a: Array = EconomyMarketInterface.get_sell_entry_list(_intel, _goods_a)
    _check("a 的销路只有 KIND_SELL 那条", _sell_list_a.size() == 1, "实际 " + str(_sell_list_a.size()))
    _check("b 的销路不会算到 a 头上",
        int(EconomyMarketInterface.pick_best_sell_entry(_sell_list_a).get(EconomyMarketInterface.INTEL_FIELD_PRICE, 0)) == 120)

    var _panel: EconomyMarketInterface = PANEL_SCENE.instantiate()
    add_child(_panel)
    _panel.refresh_with_intel(_intel)
    var _rows: Array = _live_children(_panel.carried_list_node)
    _check("面板「手里的货」只有背包里的货那么一行", _rows.size() == 1, "实际 " + str(_rows.size()))
    if _rows.size() == 1:
        var _row: EconomyMarketRow = _rows[0]
        _check("那一行写的是 a 的销路",
            _row.text_node.text == StringUtils.replace(EconomyTextConstants.INTEL_CARRIED_SELL, [
                WSLocationData.get_location_name(LOCATION_A),
                EconomyMarketInterface.format_price(120, EconomyMarketInterface.FRESH_NORMAL),
            ]),
            "实际 " + _row.text_node.text)
        _check("那一行带着「听于第 29 天」",
            _row.day_node.text == StringUtils.replace(EconomyTextConstants.INTEL_DAY, [29]),
            "实际 " + _row.day_node.text)

    # 三态在面板上真的显示出来了：变灰那档加「约」，旧消息那档只剩城名货名
    var _stale_intel: Array = [_make_entry(EconomyIntelUtils.KIND_SELL, LOCATION_A, _goods_a, 120, "", 19)]
    _panel.refresh_with_intel(_stale_intel)
    _rows = _live_children(_panel.carried_list_node)
    if _rows.size() == 1:
        _check("变灰的行价前有「约」", str(_rows[0].text_node.text).contains("约 120 德里"), "实际 " + str(_rows[0].text_node.text))
        _check("变灰的行整行变灰", _rows[0].modulate == EconomyMarketInterface.COLOR_STALE, "实际 " + str(_rows[0].modulate))

    var _old_intel: Array = [_make_entry(EconomyIntelUtils.KIND_SELL, LOCATION_A, _goods_a, 120, "", 5)]
    _panel.refresh_with_intel(_old_intel)
    _rows = _live_children(_panel.carried_list_node)
    if _rows.size() == 1:
        _check("旧消息的行价是「???（旧消息）」",
            str(_rows[0].text_node.text).contains(EconomyTextConstants.INTEL_PRICE_OLD), "实际 " + str(_rows[0].text_node.text))
        _check("旧消息的行还写着城名",
            str(_rows[0].text_node.text).contains(WSLocationData.get_location_name(LOCATION_A)), "实际 " + str(_rows[0].text_node.text))
        _check("旧消息的行还带着日期", StringUtils.is_not_empty(_rows[0].day_node.text), "实际 " + _rows[0].day_node.text)

    # 背包里有货但没打听到销路
    _panel.refresh_with_intel([])
    _rows = _live_children(_panel.carried_list_node)
    if _rows.size() == 1:
        _check("没打听到销路时写「还没打听到销路」",
            str(_rows[0].text_node.text) == EconomyTextConstants.INTEL_CARRIED_NO_ROUTE, "实际 " + str(_rows[0].text_node.text))
        _check("没打听到销路时不写日期", StringUtils.is_empty(_rows[0].day_node.text), "实际 " + _rows[0].day_node.text)

    # 背包空：一句空话
    WSData.player_data.goods = []
    _panel.refresh_with_intel(_intel)
    _rows = _live_children(_panel.carried_list_node)
    _check("背包空时只写一句空话", _rows.size() == 1, "实际 " + str(_rows.size()))
    if _rows.size() == 1:
        _check("空话是「背包里没有货」", str(_rows[0].get("text")) == EconomyTextConstants.INTEL_EMPTY_CARRIED,
            "实际 " + str(_rows[0].get("text")))

    _panel.queue_free()


# ------------------------------------------------------------------ 3. 去哪进货

func _test_where_to_buy_rules() -> void :
    var _today: int = 30
    var _intel: Array = [
        _make_entry(EconomyIntelUtils.KIND_BUY, LOCATION_A, _goods_a, 60, "", 29),
        _make_entry(EconomyIntelUtils.KIND_BUY, LOCATION_B, _goods_a, 40, "", 29),
        _make_entry(EconomyIntelUtils.KIND_DIR, LOCATION_A, _goods_b, -1, EconomyTextConstants.INTEL_DIR_HIGH, 29),
        # 同城同货既有价又有方向：只留带价的那条
        _make_entry(EconomyIntelUtils.KIND_DIR, LOCATION_B, _goods_a, -1, EconomyTextConstants.INTEL_DIR_LOW, 29),
        # 销路条目不该出现在「去哪进货」里
        _make_entry(EconomyIntelUtils.KIND_SELL, LOCATION_A, _goods_b, 500, "", 29),
    ]

    var _list: Array = EconomyMarketInterface.get_buy_entry_list(_intel)
    _check("去哪进货 = 2 条带价的 + 1 条方向", _list.size() == 3, "实际 " + str(_list.size()))
    if _list.size() == 3:
        _check("便宜的排前面（40 在 60 前）",
            int(_list[0].get(EconomyMarketInterface.INTEL_FIELD_PRICE, 0)) == 40
            and int(_list[1].get(EconomyMarketInterface.INTEL_FIELD_PRICE, 0)) == 60,
            "实际 " + str(_list[0].get(EconomyMarketInterface.INTEL_FIELD_PRICE, 0)))
        _check("方向条目排在带价的后面",
            str(_list[2].get(EconomyMarketInterface.INTEL_FIELD_KIND, "")) == EconomyIntelUtils.KIND_DIR)
        _check("同城同货的方向被带价的那条吃掉",
            str(_list[0].get(EconomyMarketInterface.INTEL_FIELD_LOCATION, "")) == LOCATION_B
            and int(_list[0].get(EconomyMarketInterface.INTEL_FIELD_PRICE, 0)) == 40)

    # 写法
    var _buy_line: String = EconomyMarketInterface.build_buy_line(_intel[0], _today)
    _check("带价的写法是「某城 某货 买 N 德里」",
        _buy_line == StringUtils.replace(EconomyTextConstants.INTEL_BUY_LINE, [
            WSLocationData.get_location_name(LOCATION_A),
            EconomyPriceUtils.get_goods_name(_goods_a),
            EconomyMarketInterface.format_price(60, EconomyMarketInterface.FRESH_NORMAL),
        ]),
        "实际 " + _buy_line)

    var _dir_line: String = EconomyMarketInterface.build_buy_line(_intel[2], _today)
    _check("村民只给方向：没有数字",
        _dir_line == StringUtils.replace(EconomyTextConstants.INTEL_DIR_LINE, [
            WSLocationData.get_location_name(LOCATION_A),
            EconomyPriceUtils.get_goods_name(_goods_b),
            EconomyTextConstants.INTEL_DIR_HIGH,
        ]),
        "实际 " + _dir_line)
    _check("方向里没有「德里」", not _dir_line.contains("德里"), "实际 " + _dir_line)

    # 方向条目的三态：变灰那档不加「约」，旧的那档换成旧消息
    var _stale_dir: Dictionary = _make_entry(
        EconomyIntelUtils.KIND_DIR, LOCATION_A, _goods_b, -1, EconomyTextConstants.INTEL_DIR_HIGH, 19
    )
    _check("变灰的方向条目还是写「贵」",
        EconomyMarketInterface.build_buy_line(_stale_dir, _today).ends_with(EconomyTextConstants.INTEL_DIR_HIGH),
        "实际 " + EconomyMarketInterface.build_buy_line(_stale_dir, _today))
    var _old_dir: Dictionary = _make_entry(
        EconomyIntelUtils.KIND_DIR, LOCATION_A, _goods_b, -1, EconomyTextConstants.INTEL_DIR_HIGH, 5
    )
    _check("旧的方向条目变成旧消息",
        EconomyMarketInterface.build_buy_line(_old_dir, _today).contains(EconomyTextConstants.INTEL_PRICE_OLD),
        "实际 " + EconomyMarketInterface.build_buy_line(_old_dir, _today))

    # 面板那一块的行数
    var _panel: EconomyMarketInterface = PANEL_SCENE.instantiate()
    add_child(_panel)
    _panel.refresh_with_intel(_intel)
    var _rows: Array = _live_children(_panel.buy_list_node)
    _check("面板「去哪进货」行数对", _rows.size() == 3, "实际 " + str(_rows.size()))

    _panel.refresh_with_intel([])
    _rows = _live_children(_panel.buy_list_node)
    _check("什么都不知道时只写一句空话", _rows.size() == 1, "实际 " + str(_rows.size()))
    if _rows.size() == 1:
        _check("空话是「还没打听到哪里进货」", str(_rows[0].get("text")) == EconomyTextConstants.INTEL_EMPTY_WHERE,
            "实际 " + str(_rows[0].get("text")))
    _panel.queue_free()


# ------------------------------------------------------------------ 4. 价牌三条条件

func _test_price_sign_conditions() -> void :
    if _location_code == "" or _goods_a == "":
        _check("价牌测试的据点/货", false)
        return
    var _sell_price: int = EconomyPriceUtils.get_sell_unit_price(
        _goods_a, EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_a, 0)
    )
    _check("卖价用原版计价算得出来（> 0）", _sell_price > 0, "实际 " + str(_sell_price))

    var _carried: Dictionary = {_goods_a: 3}

    # ② 背包里有货 + ③ 卖价 > 买入均价 → 挂
    var _info: Dictionary = EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, {_goods_a: _sell_price - 1})
    _check("卖价高于买入均价时挂牌", not _info.is_empty(), "实际 " + str(_info))
    _check("牌上写的价和原版计价一致", int(_info.get("sell_price", -1)) == _sell_price,
        "牌 " + str(_info.get("sell_price", -1)) + " 应 " + str(_sell_price))
    _check("牌上记着买入均价", int(_info.get("avg_cost", -1)) == _sell_price - 1)
    _check("牌上记着每件赚多少", int(_info.get("profit", -1)) == 1)

    # ③ 卖价 == 买入均价（不赚）→ 不挂
    _check("卖价等于买入均价（不赚不亏）不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, {_goods_a: _sell_price}).is_empty())

    # ③ 卖价 < 买入均价（亏钱）→ 不挂
    _check("卖价低于买入均价（会亏钱）不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, {_goods_a: _sell_price + 1}).is_empty())

    # 没买过的货（开局口粮、战利品）没有买入均价：不挂，否则 47 座城全挂满
    _check("没买过（均价 0）的货不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, {}).is_empty())
    _check("均价记成 0 的货也不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, {_goods_a: 0}).is_empty())

    # ② 背包里没有这种货 → 不挂
    _check("背包里没有这种货就不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, {}, {_goods_a: 0}).is_empty())

    # ① 不知道这座城的行情 → 不挂（get_sign_info 先问 EconomyIntelUtils）
    if EconomyIntelUtils.is_market_known(_location_code):
        print("  [价牌] EconomyIntelUtils.is_market_known() 已经实现，跳过「不知道行情」这一条")
    else:
        _check("不知道这座城的行情就不挂",
            EconomyPriceSignRoot.get_sign_info(_location_code, _carried).is_empty(),
            "实际 " + str(EconomyPriceSignRoot.get_sign_info(_location_code, _carried)))


# ------------------------------------------------------------------ 5. 每城只挂最赚的一种

func _test_price_sign_per_city_best() -> void :
    if _location_code == "" or _goods_uid_list.size() < 2:
        _check("每城最赚的测试数据", false)
        return

    var _sell_a: int = EconomyPriceUtils.get_sell_unit_price(
        _goods_a, EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_a, 0)
    )
    var _sell_b: int = EconomyPriceUtils.get_sell_unit_price(
        _goods_b, EconomyPriceUtils.get_location_price_ratio(_location_code, _goods_b, 0)
    )
    _check("两种货都算得出卖价", _sell_a > 0 and _sell_b > 0, str(_sell_a) + " / " + str(_sell_b))

    # 让 b 每件多赚一些：a 赚 5，b 赚 10
    var _avg_cost: Dictionary = {_goods_a: _sell_a - 5, _goods_b: _sell_b - 10}
    var _carried: Dictionary = {_goods_a: 3, _goods_b: 3}
    var _info: Dictionary = EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, _avg_cost)
    _check("两种都能赚时只挂一块牌", not _info.is_empty(), "实际 " + str(_info))
    _check("挂的是赚得多的那种货", str(_info.get("goods_uid", "")) == _goods_b,
        "实际 " + str(_info.get("goods_uid", "")) + " 期望 " + _goods_b)
    _check("每件赚的钱是差得最多的那个", int(_info.get("profit", -1)) == 10,
        "实际 " + str(_info.get("profit", -1)))

    # 只有一种能赚：挂能赚的那种
    var _avg_one_profitable: Dictionary = {_goods_a: _sell_a + 100, _goods_b: _sell_b - 10}
    var _info2: Dictionary = EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, _avg_one_profitable)
    _check("亏钱的那种不挂，挂能赚的那种", str(_info2.get("goods_uid", "")) == _goods_b,
        "实际 " + str(_info2.get("goods_uid", "")))

    # 两种都亏：一块都不挂
    var _avg_all_loss: Dictionary = {_goods_a: _sell_a + 100, _goods_b: _sell_b + 100}
    _check("两种都亏钱时一块牌都不挂",
        EconomyPriceSignRoot.pick_sign_goods(_location_code, _carried, _avg_all_loss).is_empty())


# ------------------------------------------------------------------ 6. 界面结构

func _test_interface_structure() -> void :
    var _panel: EconomyMarketInterface = PANEL_SCENE.instantiate()
    add_child(_panel)
    _check("情报册标题是「情报册」", _panel.title_node.text == EconomyTextConstants.TITLE_INTEL_BOOK,
        "实际 " + _panel.title_node.text)
    _check("两块标题是「手里的货」「去哪进货」",
        _panel.carried_title_node.text == EconomyTextConstants.TITLE_INTEL_CARRIED
        and _panel.buy_title_node.text == EconomyTextConstants.TITLE_INTEL_WHERE_BUY)

    var _panel_style = _panel.get_node("Panel").get_theme_stylebox("panel")
    _check("底板是原版背景贴图（不是纯色块）", _panel_style is StyleBoxTexture, "实际 " + str(_panel_style))
    if _panel_style is StyleBoxTexture:
        _check("底板贴图是 background_0004.png",
            str((_panel_style as StyleBoxTexture).texture.resource_path).contains("background_0004"),
            "实际 " + str((_panel_style as StyleBoxTexture).texture.resource_path))

    # 调试按钮全没了
    _check("面板里没有「涨」「跌」按钮",
        _panel.find_child("UpButton", true, false) == null and _panel.find_child("DownButton", true, false) == null)
    _check("面板里没有「清空」按钮", _panel.find_child("ClearButton", true, false) == null)
    _check("面板里没有临时行情调试条", _panel.find_child("ModifierInfo", true, false) == null)

    # 一行只有图标 + 一句话 + 日期
    var _row: EconomyMarketRow = ROW_SCENE.instantiate()
    add_child(_row)
    _check("情报行只有 3 个控件", _row.get_child_count() == 3, "实际 " + str(_row.get_child_count()))
    _check("情报行没有调试按钮",
        _row.find_child("UpButton", true, false) == null and _row.find_child("DownButton", true, false) == null)
    _panel.queue_free()
    _row.queue_free()


# ------------------------------------------------------------------ 7. 价牌的底板

func _test_price_sign_board() -> void :
    var _sign: EconomyPriceSign = SIGN_SCENE.instantiate()
    add_child(_sign)
    var _board: PanelContainer = _sign.get_node_or_null("Board")
    _check("价牌有底板", _board != null)
    if _board == null:
        _sign.queue_free()
        return

    var _style = _board.get_theme_stylebox("panel")
    _check("价牌底板是贴图（不是纯色块）", _style is StyleBoxTexture, "实际 " + str(_style))
    if _style is StyleBoxTexture:
        _check("价牌底板贴图在", (_style as StyleBoxTexture).texture != null)

    # 文字压在地图上：底板要跟着内容长大，并居中在城头点上方
    _sign.price_node.text = "1234"
    _sign._fit_board()
    _check("底板按内容撑开（宽度 > 0）", _board.size.x > 0.0 and _board.size.y > 0.0,
        "实际 " + str(_board.size))
    _check("底板以城头点为中心",
        _board.position.is_equal_approx(- _board.size * 0.5), "实际 " + str(_board.position))

    # 箭头和图标都在底板里面（不再直接压地图）
    _check("货图标在底板里", _sign.icon_node.get_parent() == _board.get_node("Row"))
    _check("箭头在底板里", _sign.arrow_node.get_parent() == _board.get_node("Row"))
    _sign.queue_free()
