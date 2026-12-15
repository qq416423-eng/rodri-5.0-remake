# 经营支柱 M0.5: 只读数据盘点
#
# 把游戏里真实的数字读出来拼成一张表，给后面的数值设计用。
# 只读：只调用现有的读接口，不写任何游戏数据，不改任何配置。
#
# 用法（在测试场景里）：
#   print(EconomyInventoryUtils.build_report())

class_name EconomyInventoryUtils


# 物品编号换成名字：食物和商品各查一次，查不到就显示编号
static func get_item_name(_uid: String) -> String:
    var _food_data: Dictionary = BSFoodData.get_data()
    if _food_data.has(_uid):
        return str(_food_data[_uid].get("name", _uid))

    var _commodity_data: Dictionary = BSCommodityData.get_data()
    if _commodity_data.has(_uid):
        return str(_commodity_data[_uid].get("name", _uid))

    return _uid


# ------------------------------------------------------------------ 商品

# 商品：名称、价格、重量（data/bsPart/BSCommodityData.gd）
static func get_commodity_rows() -> Array:
    var _rows: Array = []
    var _data: Dictionary = BSCommodityData.get_data()
    for _uid: String in _data.keys():
        var _json: Dictionary = _data[_uid]
        _rows.append({
            "uid": _uid,
            "name": str(_json.get("name", "")),
            "price": int(_json.get("price", 0)),
            "weight": int(_json.get("weight", 0)),
        })

    return _rows


# ------------------------------------------------------------------ 士兵和英雄

# 士兵：星级、招募价格、每日军饷、每期军饷（测试用的 test_ 兵种不算）
static func get_soldier_rows() -> Array:
    var _rows: Array = []
    for _uid: String in GlobalSoldierInfo.soldier_dic.keys():
        if _uid.begins_with("test_"):
            continue

        var _json: Dictionary = GlobalSoldierInfo.soldier_dic[_uid]
        var _wage_period: int = TeamUtils.get_wages_by_simple_json_list(
            [{"uid": _uid}], TeamConfig.WAGES_INTERVAL_DAYS
        )
        _rows.append({
            "uid": _uid,
            "name": str(_json.get("name", "")),
            "star": int(_json.get("star", 0)),
            "price": SoldierUtils.get_price(_uid),
            "wage_daily": SoldierUtils.get_wages_daily(_uid),
            "wage_period": _wage_period,
            "wage_period_garrison": int(float(_wage_period) * TeamConfig.WAGES_GARRISON_FIELD),
            "is_hero": SoldierUtils.is_hero_by_uid(_uid),
        })

    _rows.sort_custom(func(_a: Dictionary, _b: Dictionary) -> bool:
        if int(_a["star"]) != int(_b["star"]):
            return int(_a["star"]) < int(_b["star"])
        return str(_a["uid"]) < str(_b["uid"])
    )
    return _rows


# 英雄：等级和军饷（测试用的 test_ 英雄不算；玩家本人不在这个表里，军饷是 0）
static func get_hero_rows() -> Array:
    var _rows: Array = []
    for _uid: String in GlobalSoldierInfo.hero_dic.keys():
        # TestHeroData 里的测试英雄不算（玩家英雄开局前也是那里的占位数据）
        if TestHeroData.TEST_HERO_LIST.has(_uid):
            continue

        var _json: Dictionary = GlobalSoldierInfo.hero_dic[_uid]
        _rows.append({
            "uid": _uid,
            "name": str(_json.get("name", "")),
            "level": int(_json.get("level", 1)),
            "wage_daily": SoldierUtils.get_wages_daily(_uid),
            "wage_period": TeamUtils.get_wages_by_simple_json_list(
                [{"uid": _uid}], TeamConfig.WAGES_INTERVAL_DAYS
            ),
        })

    return _rows


# ------------------------------------------------------------------ 建筑

# 建筑：造价、工期、升级（constant/LocationBuildConstants.gd）
static func get_build_rows() -> Array:
    var _rows: Array = []
    for _code: String in LocationBuildConstants.BUILD_CONFIG.keys():
        var _config: Dictionary = LocationBuildConstants.BUILD_CONFIG[_code]
        _rows.append({
            "code": _code,
            "name": str(_config.get("name", "")),
            "slot_type": str(_config.get("slot_type", "")),
            "money_base": int(_config.get("build_spend_money_base", 0)),
            "money_level_plus": int(_config.get("build_spend_money_level_plus", 0)),
            "days": int(_config.get("build_spend_days", 0)),
            "upgrade_days": int(_config.get("upgrade_spend_days", 0)),
            "upgrade_money_level_plus": int(_config.get("upgrade_spend_money_level_plus", 0)),
            "value_base": int(_config.get("value_base", 0)),
            "value_level_plus": int(_config.get("value_level_plus", 0)),
            "effect_description": str(_config.get("effect_description", "")),
        })

    return _rows


# ------------------------------------------------------------------ 据点

# 据点：人口、工作年龄人口、税率、特产表、每日收入（WSLocationData.city_data 的运行时真实数据）
static func get_location_rows() -> Array:
    var _rows: Array = []
    for _code: String in WSLocationData.city_data.keys():
        var _data: Dictionary = WSLocationData.city_data[_code]
        _rows.append({
            "code": _code,
            "name": WSLocationData.get_location_name(_code),
            "type": str(_data.get("type", "")),
            "country": LocationUtils.get_belong_country_by_city_data(_data),
            "population_total": int(CommonUtils.get_value(_data, "population_total", 0)),
            "population_working_age": int(CommonUtils.get_value(_data, "population_working_age", 0)),
            # 只有城市配了税率，村庄和城堡没有这个字段
            "tax_ratio": CommonUtils.get_value(_data, "tax_ratio", null),
            "daily_income": int(LocationUtils.get_pending_income_daily(_data)),
            "specialty_positive": CommonUtils.get_value(_data, "specialty_grocery_positive", {}),
            "specialty_all": CommonUtils.get_value(_data, "specialty_grocery", {}),
        })

    return _rows


# ------------------------------------------------------------------ 开局

# 开局金币、开局队伍、开局物品、出身加钱（constant/CreateCharacterConstants.gd）
static func get_start_info() -> Dictionary:
    var _team_json: Dictionary = CreateCharacterConstants.INIT_TEAM_JSON

    var _background_money_list: Array = []
    for _question: Dictionary in CreateCharacterConstants.BACKGROUND_CHOOSE_JSON:
        for _option: Dictionary in _question.get("options", []):
            var _value: Dictionary = _option.get("value", {})
            if _value.has("money"):
                _background_money_list.append({
                    "name": str(_option.get("name", "")),
                    "money": int(_value.get("money", 0)),
                })

    return {
        "money": int(_team_json.get("money", 0)),
        "morale": float(_team_json.get("morale", 0.0)),
        "team": _team_json.get("team", []),
        "goods": _team_json.get("goods", []),
        "background_money_list": _background_money_list,
    }


# ------------------------------------------------------------------ 拼表

static func build_report() -> String:
    var _out: Array = []
    _out.append("# 经营支柱 M0.5 数据盘点（只读）")
    _out.append("数字全部读自游戏当前的真实配置和运行时数据，没有估算。")
    _out.append("结算周期：" + str(TeamConfig.WAGES_INTERVAL_DAYS) + " 天（TeamConfig.WAGES_INTERVAL_DAYS）")
    _out.append("")
    _out.append(_build_commodity_section())
    _out.append("")
    _out.append(_build_soldier_section())
    _out.append("")
    _out.append(_build_hero_section())
    _out.append("")
    _out.append(_build_build_section())
    _out.append("")
    _out.append(_build_location_section())
    _out.append("")
    _out.append(_build_start_section())
    return "\n".join(PackedStringArray(_out))


static func _build_commodity_section() -> String:
    var _rows: Array = get_commodity_rows()
    var _out: Array = []
    _out.append("## 1. 商品（" + str(_rows.size()) + " 种）")
    _out.append("来源：data/bsPart/BSCommodityData.gd 的 commodity_list")
    _out.append(_range_line("价格", _rows, "price") + "；" + _range_line("重量", _rows, "weight"))
    _out.append("")

    var _table_rows: Array = []
    for _row: Dictionary in _rows:
        _table_rows.append([
            str(_row["uid"]), str(_row["name"]), str(_row["price"]), str(_row["weight"])
        ])

    _out.append(_table(["编号", "名称", "价格(德里)", "重量"], _table_rows))
    return "\n".join(PackedStringArray(_out))


static func _build_soldier_section() -> String:
    var _rows: Array = get_soldier_rows()
    var _out: Array = []
    _out.append("## 2. 士兵军饷和招募价格（" + str(_rows.size()) + " 种，按星级排）")
    _out.append("来源：GlobalSoldierInfo.soldier_dic（test_ 开头的测试兵种不算）")
    _out.append(
        "公式：每日军饷 = 招募价格 × " + str(BSSoldierConfig.WAGES_SOLDIER_PRICE_RATIO)
        + "（SoldierUtils.get_wages_daily）；每期军饷 = int(每日 × "
        + str(TeamConfig.WAGES_INTERVAL_DAYS) + ")（TeamUtils.get_wages_by_simple_json_list）；"
        + "驻军每期 = int(每期 × " + str(TeamConfig.WAGES_GARRISON_FIELD) + ")（TeamConfig.WAGES_GARRISON_FIELD）"
    )
    _out.append("")

    # 按星级汇总
    var _star_list: Array = []
    for _row: Dictionary in _rows:
        if not _star_list.has(int(_row["star"])):
            _star_list.append(int(_row["star"]))
    _star_list.sort()

    var _summary_rows: Array = []
    for _star: int in _star_list:
        var _star_rows: Array = []
        for _row: Dictionary in _rows:
            if int(_row["star"]) == _star:
                _star_rows.append(_row)
        _summary_rows.append([
            str(_star),
            str(_star_rows.size()),
            _min_max(_star_rows, "price"),
            _min_max(_star_rows, "wage_daily"),
            _min_max(_star_rows, "wage_period"),
        ])

    _out.append(_table(["星级", "兵种数", "招募价格", "每日军饷", "每期军饷"], _summary_rows))
    _out.append("")

    var _table_rows: Array = []
    for _row: Dictionary in _rows:
        _table_rows.append([
            str(_row["uid"]),
            str(_row["name"]) + ("（同英雄）" if bool(_row["is_hero"]) else ""),
            str(_row["star"]),
            str(_row["price"]),
            _amount(_row["wage_daily"]),
            str(_row["wage_period"]),
            str(_row["wage_period_garrison"]),
        ])

    _out.append(_table(["编号", "名称", "星级", "招募价格", "每日军饷", "每期军饷", "驻军每期"], _table_rows))
    # 有的编号同时在英雄表里：军饷按英雄公式算，不是按招募价格
    var _overlap_list: Array = []
    for _row: Dictionary in _rows:
        if bool(_row["is_hero"]):
            _overlap_list.append(str(_row["uid"]))
    if not _overlap_list.is_empty():
        _out.append("")
        _out.append(
            "同时在英雄表里的编号（军饷按英雄公式算，不是按招募价格）："
            + "、".join(PackedStringArray(_overlap_list))
        )

    return "\n".join(PackedStringArray(_out))


static func _build_hero_section() -> String:
    var _rows: Array = get_hero_rows()
    var _out: Array = []
    _out.append("## 3. 英雄军饷（" + str(_rows.size()) + " 个）")
    _out.append("来源：GlobalSoldierInfo.hero_dic（TestHeroData 里的测试英雄不算；玩家英雄开局前是测试占位数据，开局后由创建角色界面写入，所以不在表里）")
    _out.append(
        "公式：每日军饷 = 等级 × " + str(BSSoldierConfig.WAGES_HERO_LEVEL_RATIO)
        + "（BSSoldierConfig.WAGES_HERO_LEVEL_RATIO；英雄数据里 is_player 为真时是 0）；每期军饷 = int(每日 × "
        + str(TeamConfig.WAGES_INTERVAL_DAYS) + ")"
    )
    _out.append("")

    var _table_rows: Array = []
    for _row: Dictionary in _rows:
        _table_rows.append([
            str(_row["uid"]),
            str(_row["name"]),
            str(_row["level"]),
            _amount(_row["wage_daily"]),
            str(_row["wage_period"]),
        ])

    _out.append(_table(["编号", "名称", "等级", "每日军饷", "每期军饷"], _table_rows))
    return "\n".join(PackedStringArray(_out))


static func _build_build_section() -> String:
    var _rows: Array = get_build_rows()
    var _out: Array = []
    _out.append("## 4. 建筑造价和工期（" + str(_rows.size()) + " 种）")
    _out.append("来源：constant/LocationBuildConstants.gd 的 BUILD_CONFIG")
    _out.append("")

    var _table_rows: Array = []
    for _row: Dictionary in _rows:
        _table_rows.append([
            str(_row["code"]),
            str(_row["name"]),
            _slot_type_name(str(_row["slot_type"])),
            str(_row["money_base"]),
            str(_row["money_level_plus"]),
            str(_row["days"]),
            str(_row["upgrade_days"]),
            str(_row["upgrade_money_level_plus"]),
            str(_row["value_base"]) + " / +" + str(_row["value_level_plus"]),
            str(_row["effect_description"]),
        ])

    _out.append(_table(
        ["编号", "名称", "栏位", "造价", "每级加价", "工期(天)", "升级工期(天)", "升级每级加价", "容量 基础/每级", "效果"],
        _table_rows
    ))
    return "\n".join(PackedStringArray(_out))


static func _build_location_section() -> String:
    var _rows: Array = get_location_rows()
    var _out: Array = []
    _out.append("## 5. 据点（" + str(_rows.size()) + " 个）")
    _out.append("来源：WSLocationData.city_data（运行时真实数据）")
    _out.append(
        "每日收入 = LocationUtils.get_pending_income_daily：round(人口 × 0.15 × (税率 ÷ 0.2) × 幸福系数 × 玩家领地系数 1.0)。"
        + "税率字段只有城市配了（影响 EconomicSystem 的物资循环，不进这个收入公式）。"
        + "工作年龄人口就是 population_working_age（年轻人口）。"
    )
    _out.append("")

    var _table_rows: Array = []
    for _row: Dictionary in _rows:
        var _tax = _row["tax_ratio"]
        _table_rows.append([
            str(_row["code"]),
            str(_row["name"]),
            str(_row["type"]),
            str(_row["country"]),
            str(_row["population_total"]),
            str(_row["population_working_age"]),
            "-" if _tax == null else str(_tax),
            str(_row["daily_income"]),
            str(int(_row["daily_income"]) * TeamConfig.WAGES_INTERVAL_DAYS),
            _specialty_text(_row["specialty_all"], true),
            _specialty_text(_row["specialty_all"], false),
        ])

    _out.append(_table(
        ["编号", "名称", "类型", "国家", "人口", "工作年龄人口", "税率", "每日收入", "每期收入", "特产(产出)", "需求(缺货)"],
        _table_rows
    ))
    return "\n".join(PackedStringArray(_out))


static func _build_start_section() -> String:
    var _info: Dictionary = get_start_info()
    var _out: Array = []
    _out.append("## 6. 开局")
    _out.append("来源：constant/CreateCharacterConstants.gd")
    _out.append("")
    _out.append("- 开局金币：" + str(_info["money"]) + " 德里")
    _out.append("- 开局士气：" + str(_info["morale"]))

    var _team_parts: Array = []
    for _member: Dictionary in _info["team"]:
        _team_parts.append(str(_member.get("uid", "")))
    _out.append("- 开局队伍：" + str(_info["team"].size()) + " 人（" + "、".join(PackedStringArray(_team_parts)) + "）")

    var _goods_parts: Array = []
    for _good: Dictionary in _info["goods"]:
        var _item: Dictionary = _good.get("item", {})
        _goods_parts.append(get_item_name(str(_item.get("uid", ""))) + "×" + str(_good.get("count", 0)))
    _out.append("- 开局物品：" + ("、".join(PackedStringArray(_goods_parts)) if not _goods_parts.is_empty() else "无"))

    var _background_parts: Array = []
    for _background: Dictionary in _info["background_money_list"]:
        _background_parts.append(str(_background["name"]) + " +" + str(_background["money"]))
    _out.append(
        "- 出身加钱：" + ("、".join(PackedStringArray(_background_parts)) if not _background_parts.is_empty() else "无")
    )
    return "\n".join(PackedStringArray(_out))


# ------------------------------------------------------------------ 小工具

static func _table(_header: Array, _rows: Array) -> String:
    var _lines: Array = []
    _lines.append("| " + " | ".join(PackedStringArray(_header)) + " |")

    var _separator: Array = []
    for _i in range(_header.size()):
        _separator.append("---")
    _lines.append("| " + " | ".join(PackedStringArray(_separator)) + " |")

    for _row: Array in _rows:
        _lines.append("| " + " | ".join(PackedStringArray(_row)) + " |")

    return "\n".join(PackedStringArray(_lines))


# 特产表里正数是产出（特产），负数是需求（缺货）。只取其中一边
static func _specialty_text(_specialty: Dictionary, _positive: bool) -> String:
    var _parts: Array = []
    for _uid: String in _specialty.keys():
        var _value: int = int(_specialty[_uid])
        if _value == 0 or (_value > 0) != _positive:
            continue

        _parts.append(get_item_name(_uid) + str(absi(_value)))

    return "、".join(PackedStringArray(_parts)) if not _parts.is_empty() else "-"


static func _slot_type_name(_slot_type: String) -> String:
    if _slot_type == LocationBuildConstants.BUILD_SLOT_TYPE_ENUM.BIG_SLOT:
        return "大"
    if _slot_type == LocationBuildConstants.BUILD_SLOT_TYPE_ENUM.SMALL_SLOT:
        return "小"
    return _slot_type


# 金额：整数带千分位，小数最多留 3 位
static func _amount(_value) -> String:
    if _value is int:
        return RollingNumberLabel.format_amount(_value)
    return String.num(float(_value), 3)


static func _min_max(_rows: Array, _field: String) -> String:
    if _rows.is_empty():
        return "-"

    var _min = _rows[0][_field]
    var _max = _rows[0][_field]
    for _row: Dictionary in _rows:
        if _row[_field] < _min:
            _min = _row[_field]
        if _row[_field] > _max:
            _max = _row[_field]

    return _amount(_min) if _min == _max else _amount(_min) + " ~ " + _amount(_max)


static func _range_line(_label: String, _rows: Array, _field: String) -> String:
    return _label + "范围 " + _min_max(_rows, _field)
