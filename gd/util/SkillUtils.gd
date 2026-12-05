class_name SkillUtils


static func get_investigation_area_length(_skill_investigation) -> int:
    if GameConfig.PLAYER_UNLIMITED_VIEW:
        return 99999
    else:
        return SkillConfig.SKILL_INVESTIGATION_CONFIG.base + (_skill_investigation * SkillConfig.SKILL_INVESTIGATION_CONFIG.gain)



static func get_skill_operation_save_prob(_skill_operation: int) -> float:
    return 0.4 + SkillConfig.SKILL_OPERATION_WEIGHT_CONFIG * _skill_operation


static func get_skill_plunder_effect_ratio(_skill_plunder: int) -> float:
    return SkillConfig.SKILL_PLUNDER_EFFECT_WEIGHT_CONFIG * _skill_plunder


static func get_skill_trade_effect_ratio(_skill_trade: int) -> float:
    return SkillConfig.SKILL_TRADE_EFFECT_WEIGHT_CONFIG * _skill_trade


static func get_skill_operation_ratio(_skill_operation: int, _time_weight: int, _injured_nop: int) -> float:
    return (0.04 + _skill_operation * SkillConfig.SKILL_OPERATION_EFFECT_WEIGHT_CONFIG) * _time_weight\
/ (float(_injured_nop) / 2)


static func get_exp_by_skill_train(_skill_train: int, _nop: int) -> int:
    if _skill_train == 0 or _nop == 0:
        return 0


    var _real_pre_exp = CommonUtils.get_section_value([SkillConfig.SKILL_TRAIN_EFFECT_WEIGHT_CONFIG, 3.0], [1, 80], _nop)
    if _real_pre_exp < 3:
        _real_pre_exp = 3



    return int(SkillConfig.TRAIN_EXP_BASE_PRE + _skill_train * _real_pre_exp) * _nop


static func get_practise_exp(_origin_exp: int, _skill_battle_talent: int) -> int:
    return int(_origin_exp * (1 + _skill_battle_talent * SkillConfig.SKILL_BATTLE_TALENT_EFFECT_WEIGHT_CONFIG))


















static func get_aptitude_info(_value):
    var _name = "F"
    var _color = CommonConstants.COLOR_ENUM.SHALLOW_WHITE

    # MOD: 扩展SSS评级 — 资质≥95显示为"Φ"(红色), 观感上单字符压过S(≥80, 黄色);
    # "Φ"为希腊字母末段, 视觉上比S更高级, 且单字符宽度不会溢出标签
    if _value >= 95:
        _name = "Φ"
        _color = CommonConstants.COLOR_ENUM.RED
    elif _value >= 80:
        _name = "S"
        _color = CommonConstants.COLOR_ENUM.YELLOW
    elif _value >= 65:
        _name = "A"
        _color = CommonConstants.COLOR_ENUM.VIOLET
    elif _value >= 50:
        _name = "B"
        _color = CommonConstants.COLOR_ENUM.BLUE
    elif _value >= 35:
        _name = "C"
        _color = CommonConstants.COLOR_ENUM.WHITE
    elif _value >= 20:
        _name = "D"
        _color = CommonConstants.COLOR_ENUM.SHALLOW_WHITE

    return {
        "name": _name, 
        "color": _color
    }

static func get_skill_icon_path(_field) -> String:
    return "res://resource/icon/skillIcon/" + _field + ".png"

# 人物界面技能按钮的专用图标路径:
# 按钮槽位与书本/列表(SkillIcon)的图标构图基准不同,
# 同一技能可提供 xxx_btn.png 按钮变体贴图(不存在时回退标准图标)
static func get_skill_button_icon_path(_field) -> String:
    var _btn_path = "res://resource/icon/skillIcon/" + _field + "_btn.png"
    if FileAccess.file_exists(_btn_path + ".import"):
        return _btn_path
    return get_skill_icon_path(_field)

static func get_skill_config(_field) -> Dictionary:
    return SkillConstants.SKILL_CONFIG.get(_field)

static func get_skill_learn_plus_by_intelligence(_base_intelligence) -> float:

    return _base_intelligence * SkillConfig.INTELLIGENCE_SKILL_LEARN_SPEED_RATIO

static func get_skill_learn_plus_by_aptitude(_skill_aptitude: int):





    return max((_skill_aptitude - 20) * SkillConfig.APTITUDE_SKILL_LEARN_SPEED_RATIO, 0)

static func get_skill_upgrade_exp(_level: int) -> int:
    _level += 1
    return SkillConfig.SKILL_UPGRADE_BASE_EXP + _level * SkillConfig.SKILL_UPGRADE_LEVEL_DIF_EXP



















static func get_learn_skill_exp(_base_intelligence: int, _skill_aptitude: int) -> int:
    var _plus_ratio = get_skill_learn_plus_by_intelligence(_base_intelligence) + get_skill_learn_plus_by_aptitude(_skill_aptitude)
    var _exp = int(SkillConfig.SKILL_LEARN_BASE_EXP * (1 + _plus_ratio))
    return _exp


static func get_view_level(_target_position: Vector2) -> int:
    var _distance = CommonUtils.get_distance(WSData.get_player_team_node().global_position, _target_position)
    var _view_range = WSData.get_player_team_node().investigation_area_length


    var _level = 1
    var _ratio: float = _distance * 1.0 / _view_range
    if _ratio <= SkillConfig.VIEW_LEVEL_3_DISTANCE_RATIO:
        _level = 3
    elif _ratio < SkillConfig.VIEW_LEVEL_2_DISTANCE_RATIO:
        _level = 2

    if _level < 1:
        _level = 1
    if _level > 3:
        _level = 3
    return _level


static func get_price_ratio_by_skill_charisma(_skill_charisma: int) -> float:
    return 1.0 - _skill_charisma * SkillConfig.SKILL_CHARISMA_EFFECT_RECRUIT_PRICE_FACTOR

static func is_special_skill(_skill_name: String) -> bool:
    return _skill_name.begins_with("skill_special_")

static func get_skill_special_methodical_effect_morale(_skill_special_methodical: int) -> float:
    return _skill_special_methodical * 1.0


static func is_intelligence_skill(_skill_field: String) -> bool:
    return SkillConstants.SKILL_CONFIG.get(_skill_field).is_intelligence_related

static func get_skill_name(_skill_code: String) -> String:
    var _skill_item_json: Dictionary = SkillUtils.get_skill_config(_skill_code)
    return _skill_item_json.name
