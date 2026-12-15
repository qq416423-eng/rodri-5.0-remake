# 经营支柱 M0.5: 只读数据盘点脚本的测试
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path /root/workspace/rodri-5.0-remake \
#     res://tscn/test/EconDataInventoryTest.tscn
#
# 用真实的 WSLocationData、真实的士兵表、真实的配置表，核对盘点脚本能把整张表输出出来，
# 并把整张表打印出来（表里的数字就是后面定数值用的数字）。

extends Node


var _pass: int = 0
var _fail: int = 0


func _ready() -> void :
    WSData.clear_data()
    WSLocationData.init_data()

    _test_commodities()
    _test_soldiers()
    _test_heroes()
    _test_builds()
    _test_locations()
    _test_start()
    _test_report()

    print("ECON_DATA_INVENTORY_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# 1. 商品：和 BSCommodityData 里的条数一致，每条都有名字和正数价格
func _test_commodities() -> void :
    var _rows: Array = EconomyInventoryUtils.get_commodity_rows()
    _check("商品条数 = BSCommodityData 里的条数", _rows.size() == BSCommodityData.get_data().size(), "实际 " + str(_rows.size()))

    var _all_ok: bool = true
    for _row: Dictionary in _rows:
        if str(_row["name"]).is_empty() or int(_row["price"]) <= 0 or int(_row["weight"]) < 0:
            _all_ok = false
    _check("每种商品都有名字、正数价格、非负重量", _all_ok)

    # 铁矿石：1.0 × 150 = 150，15 × 2 = 30（BSCommodityData 里的系数）
    var _first: Dictionary = _rows[0]
    _check(
        "铁矿石 价格 150 重量 30",
        str(_first["uid"]) == "commodity_0001" and int(_first["price"]) == 150 and int(_first["weight"]) == 30,
        "实际 " + str(_first)
    )
    print("  [信息] 商品 ", _rows.size(), " 种")


# 2. 士兵：和 GlobalSoldierInfo 里的条数一致，军饷和招募价格对得上公式
func _test_soldiers() -> void :
    var _rows: Array = EconomyInventoryUtils.get_soldier_rows()

    var _expected_count: int = 0
    for _uid: String in GlobalSoldierInfo.soldier_dic.keys():
        if not _uid.begins_with("test_"):
            _expected_count += 1
    _check("士兵条数 = GlobalSoldierInfo 里非 test 的条数", _rows.size() == _expected_count, "实际 " + str(_rows.size()) + " 期望 " + str(_expected_count))

    var _no_test: bool = true
    var _formula_ok: bool = true
    var _star_set: Dictionary = {}
    for _row: Dictionary in _rows:
        if str(_row["uid"]).begins_with("test_"):
            _no_test = false
        _star_set[int(_row["star"])] = true
        if not bool(_row["is_hero"]):
            # 士兵每日军饷 = 招募价格 × 0.002；每期 = int(每日 × 20)
            var _daily: float = float(_row["price"]) * BSSoldierConfig.WAGES_SOLDIER_PRICE_RATIO
            if not is_equal_approx(float(_row["wage_daily"]), _daily):
                _formula_ok = false
            if int(_row["wage_period"]) != int(_daily * TeamConfig.WAGES_INTERVAL_DAYS):
                _formula_ok = false

    _check("表里没有 test 兵种", _no_test)
    _check("每日军饷和每期军饷都和公式一致", _formula_ok)
    _check("五个星级都有", _star_set.size() == 5, "实际星级 " + str(_star_set.keys()))
    print("  [信息] 士兵 ", _rows.size(), " 种，星级 ", _star_set.keys())


# 3. 英雄：军饷 = 等级 × 0.05
func _test_heroes() -> void :
    var _rows: Array = EconomyInventoryUtils.get_hero_rows()

    var _expected_count: int = 0
    for _uid: String in GlobalSoldierInfo.hero_dic.keys():
        if not TestHeroData.TEST_HERO_LIST.has(_uid):
            _expected_count += 1
    _check("英雄条数 = GlobalSoldierInfo 里非 test 的条数", _rows.size() == _expected_count, "实际 " + str(_rows.size()) + " 期望 " + str(_expected_count))

    var _formula_ok: bool = true
    for _row: Dictionary in _rows:
        if not is_equal_approx(float(_row["wage_daily"]), float(_row["level"]) * BSSoldierConfig.WAGES_HERO_LEVEL_RATIO):
            _formula_ok = false
    _check("英雄每日军饷 = 等级 × 0.05", _formula_ok)
    print("  [信息] 英雄 ", _rows.size(), " 个")


# 4. 建筑：8 种，都有造价和工期
func _test_builds() -> void :
    var _rows: Array = EconomyInventoryUtils.get_build_rows()
    _check("建筑条数 = LocationBuildConstants 里的条数", _rows.size() == LocationBuildConstants.BUILD_CONFIG.size(), "实际 " + str(_rows.size()))

    var _all_ok: bool = true
    for _row: Dictionary in _rows:
        if int(_row["money_base"]) <= 0 or int(_row["days"]) <= 0 or str(_row["name"]).is_empty():
            _all_ok = false
    _check("每种建筑都有名字、造价和工期", _all_ok)


# 5. 据点：和 WSLocationData.city_data 里的条数一致，城市有人口和特产
func _test_locations() -> void :
    var _rows: Array = EconomyInventoryUtils.get_location_rows()
    _check("据点条数 = WSLocationData.city_data 里的条数", _rows.size() == WSLocationData.city_data.size(), "实际 " + str(_rows.size()))

    var _name_ok: bool = true
    var _city_count: int = 0
    var _city_ok: bool = true
    for _row: Dictionary in _rows:
        if str(_row["name"]) == "未知地点" or str(_row["name"]).is_empty():
            _name_ok = false
        if str(_row["type"]) == LocationConstants.LOCATION_TYPE_ENUM.CITY:
            _city_count += 1
            if int(_row["population_total"]) <= 0 or (_row["specialty_positive"] as Dictionary).is_empty():
                _city_ok = false

    _check("每个据点都有名字", _name_ok)
    _check("城市都有人口和特产", _city_count == 8 and _city_ok, "城市数 " + str(_city_count))

    # 卢西安城：人口 8100、工作年龄人口 4200（WSLocationData 里的真实数值）
    var _city: Dictionary = {}
    for _row: Dictionary in _rows:
        if str(_row["code"]) == "MWCity0002":
            _city = _row
    _check(
        "MWCity0002 人口 8100、工作年龄人口 4200",
        int(_city.get("population_total", 0)) == 8100 and int(_city.get("population_working_age", 0)) == 4200,
        "实际 " + str(_city)
    )
    # M9 之后每日收入 = round(人口 × 0.15 × (税率 ÷ 0.2) × 幸福系数 × 玩家领地系数 1.0)
    # 幸福系数：幸福度 500 时 1.0，高于 500 每 500 点 +1.0，低于 500 每 250 点 -1.0，夹在 0.1 到 2.0
    var _city_data: Dictionary = WSLocationData.city_data["MWCity0002"]
    var _happiness: float = float(CommonUtils.get_value(_city_data, "happiness_level", 500.0))
    var _happiness_span: float = 500.0 if _happiness >= 500.0 else 250.0
    var _happiness_coeff: float = clampf(1.0 + (_happiness - 500.0) / _happiness_span, 0.1, 2.0)
    var _expect_income: int = roundi(8100.0 * 0.15 * (0.2 / 0.2) * _happiness_coeff * 1.0)
    _check(
        "MWCity0002 每日收入 = round(8100 × 0.15 × 税率系数 1.0 × 幸福系数 " + str(snappedf(_happiness_coeff, 0.0001)) + ") = " + str(_expect_income),
        int(_city.get("daily_income", 0)) == _expect_income,
        "实际 " + str(_city.get("daily_income", 0))
    )
    print("  [信息] 据点 ", _rows.size(), " 个，其中城市 ", _city_count, " 个")


# 6. 开局：金币 3000、队伍 1 人、物品 2 种
func _test_start() -> void :
    var _info: Dictionary = EconomyInventoryUtils.get_start_info()
    _check("开局金币 3000", int(_info["money"]) == 3000, "实际 " + str(_info["money"]))
    _check("开局队伍 1 人", (_info["team"] as Array).size() == 1, "实际 " + str((_info["team"] as Array).size()))
    _check("开局物品 2 种", (_info["goods"] as Array).size() == 2, "实际 " + str((_info["goods"] as Array).size()))


# 7. 整张表：六个小节都在，每张表的行数和数据条数一致
func _test_report() -> void :
    var _report: String = EconomyInventoryUtils.build_report()
    print(_report)

    var _titles: Array = ["## 1. 商品", "## 2. 士兵", "## 3. 英雄", "## 4. 建筑", "## 5. 据点", "## 6. 开局"]
    for _title: String in _titles:
        _check("表里有小节 " + _title, _report.contains(_title))

    _check("商品行数对", _count(_report, "| commodity_") == EconomyInventoryUtils.get_commodity_rows().size())
    _check(
        "士兵每一行都在表里（按编号逐个核对）",
        _all_rows_listed(_section(_report, "## 2.", "## 3."), EconomyInventoryUtils.get_soldier_rows())
    )

    # 有编号同时在英雄表里时，表里要标出来
    var _has_overlap: bool = false
    for _row: Dictionary in EconomyInventoryUtils.get_soldier_rows():
        if bool(_row["is_hero"]):
            _has_overlap = true
    if _has_overlap:
        _check("同时在英雄表里的士兵编号有标记", _report.contains("（同英雄）"))
    _check("建筑行数对", _count(_report, "| BARRACKS") + _count(_report, "| WAREHOUSE") + _count(_report, "| PRISON") + _count(_report, "| MINT") == 8)
    _check("据点行数对", _count(_report, "| MW") == EconomyInventoryUtils.get_location_rows().size())
    _check("表里没有「未知地点」", not _report.contains("未知地点"))
    _check("表里有开局金币 3000", _report.contains("开局金币：3000 德里"))


func _count(_text: String, _sub: String) -> int:
    return _text.split(_sub).size() - 1


# 表里每一行都以「| 编号 |」开头：逐个编号核对，每个编号恰好出现一次
func _all_rows_listed(_report: String, _rows: Array) -> bool:
    for _row: Dictionary in _rows:
        if _count(_report, "| " + str(_row["uid"]) + " |") != 1:
            return false

    return true


# 截出两个小节标题之间的文字
func _section(_text: String, _start: String, _end: String) -> String:
    var _from: int = _text.find(_start)
    var _to: int = _text.find(_end)
    if _from < 0 or _to < 0 or _to <= _from:
        return ""

    return _text.substr(_from, _to - _from)
