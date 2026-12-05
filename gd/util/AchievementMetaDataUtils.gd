class_name AchievementMetaDataUtils

# === 成就追踪数据 (存储在 WSData.achievement_meta_data 中) ===
# ach_unlocked: { "code": true } 已解锁成就
# battle_win_count: int 累计战斗胜场
# lord_kill_count: int 累计击杀领主数
# visited_cities: { "city_code": true } 已访问城市
# lu_bu_joined_country: String 曾加入的势力代码
# lu_bu_left_country: bool 是否已退出该势力

# === 原版功能: 奴隶贩子好感计数 ===

static func plus_minor_hero_0004_sell_slave_count(_plus_count: int) -> void :
    if not WSData.achievement_meta_data.has("minor_hero_0004_sell_slave_count"):
        WSData.achievement_meta_data.minor_hero_0004_sell_slave_count = 0

    WSData.achievement_meta_data.minor_hero_0004_sell_slave_count += _plus_count

static func get_minor_hero_0004_sell_slave_count() -> int:
    if not WSData.achievement_meta_data.has("minor_hero_0004_sell_slave_count"):
        return 0

    return WSData.achievement_meta_data.minor_hero_0004_sell_slave_count

# === 战斗胜场追踪 ===

static func plus_battle_win_count(_plus: int = 1) -> void:
    if not WSData.achievement_meta_data.has("battle_win_count"):
        WSData.achievement_meta_data["battle_win_count"] = 0
    WSData.achievement_meta_data["battle_win_count"] += _plus

static func get_battle_win_count() -> int:
    if not WSData.achievement_meta_data.has("battle_win_count"):
        return 0
    return int(WSData.achievement_meta_data["battle_win_count"])

# === 领主击杀追踪 ===

static func plus_lord_kill_count(_plus: int = 1) -> void:
    if not WSData.achievement_meta_data.has("lord_kill_count"):
        WSData.achievement_meta_data["lord_kill_count"] = 0
    WSData.achievement_meta_data["lord_kill_count"] += _plus

static func get_lord_kill_count() -> int:
    if not WSData.achievement_meta_data.has("lord_kill_count"):
        return 0
    return int(WSData.achievement_meta_data["lord_kill_count"])

# === 城市访问追踪 ===

static func add_visited_city(_city_code: String) -> void:
    if not WSData.achievement_meta_data.has("visited_cities"):
        WSData.achievement_meta_data["visited_cities"] = {}
    WSData.achievement_meta_data["visited_cities"][_city_code] = true

static func get_visited_city_count() -> int:
    if not WSData.achievement_meta_data.has("visited_cities"):
        return 0
    return WSData.achievement_meta_data["visited_cities"].size()

static func has_visited_any_city() -> bool:
    return get_visited_city_count() > 0

# === 吾乃吕布 追踪 ===

static func set_lu_bu_joined_country(_country_code: String) -> void:
    WSData.achievement_meta_data["lu_bu_joined_country"] = _country_code

static func get_lu_bu_joined_country() -> String:
    return WSData.achievement_meta_data.get("lu_bu_joined_country", "")

static func set_lu_bu_left_country(_left: bool) -> void:
    WSData.achievement_meta_data["lu_bu_left_country"] = _left

static func get_lu_bu_left_country() -> bool:
    return WSData.achievement_meta_data.get("lu_bu_left_country", false)
