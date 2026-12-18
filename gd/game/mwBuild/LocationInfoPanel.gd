class_name LocationInfoPanel extends Control

@onready var population_total_node = $InfoRoot / InfoBox / PopulationTotal
@onready var population_working_age_node = $InfoRoot / InfoBox / PopulationWorkingAge
@onready var consumption_goods_node = $InfoRoot / InfoBox / ConsumptionGoods
@onready var excess_goods_node = $InfoRoot / InfoBox / ExcessGoods
@onready var development_level_node = $InfoRoot / InfoBox / DevelopmentLevel
@onready var happiness_level_node = $InfoRoot / InfoBox / HappinessLevel
@onready var hygiene_level_node = $InfoRoot / InfoBox / HygieneLevel

@onready var title_node = $InfoRoot / Title
@onready var info_box_node: VBoxContainer = $InfoRoot / InfoBox
@onready var location_description_node: Label = $InfoRoot / LocationDescription
@onready var ruler_node: LevelImageBox = $InfoRoot / InfoBox / Ruler
@onready var kingdom_node: LevelImageBox = $InfoRoot / InfoBox / Kingdom
@onready var banner_background_node: TextureRect = $BannerBackground
@onready var lord_banner_node: LordBanner = $BannerBackground / LordBanner
@onready var background_02_node: TextureRect = $Background02
@onready var relation_emoji_node: RelationEmoji = $RelationEmoji

# 经营支柱 M2: 本地特产一行
@onready var specialty_line_node: Label = $InfoRoot / SpecialtyLine




func init_old(_location_info: Dictionary, is_open_economic_system: bool) -> void :

    CommonUtils.set_text(title_node, _location_info.name)

    if is_open_economic_system:
        info_box_node.show()
        location_description_node.hide()
        population_total_node.update_level(_location_info.population_total / 200)
        population_working_age_node.update_level(_location_info.population_working_age / 200)
        consumption_goods_node.update_level(_location_info.consumption_goods / 100)
        excess_goods_node.update_level(_location_info.excess_goods / 100)
        development_level_node.update_level(_location_info.development_level / 100)
        happiness_level_node.update_level(_location_info.happiness_level / 200)
        hygiene_level_node.update_level(_location_info.hygiene_level / 200)
    else:
        info_box_node.hide()
        location_description_node.show()
        CommonUtils.set_text(
            location_description_node, 
            CommonUtils.get_value(_location_info, "description", "")
        )


    if _location_info.has("owner_uid") and StringUtils.is_not_empty(_location_info.owner_uid):
        var _owner_nickname: String = SoldierUtils.get_nickname_by_hero_uid(_location_info.owner_uid)
        ruler_node.update_remark(_owner_nickname)
        banner_background_node.show()
        lord_banner_node.init_by_hero_uid(_location_info.owner_uid)
    else:
        ruler_node.update_remark("无")
        banner_background_node.hide()


    if _location_info.has("belong_country"):
        var _country_name: String = CountryUtils.get_country_name_by_country_code(_location_info.belong_country)
        kingdom_node.update_remark(_country_name)


    match _location_info.type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background_03.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background_03.png")
            relation_emoji_node.show()
        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background_02.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background_02.png")
            relation_emoji_node.hide()
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE, LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background.png")
            relation_emoji_node.show()

    if relation_emoji_node.visible:
        relation_emoji_node.init(
            LocationUtils.get_player_relation_value_int(_location_info.location_code)
        )


func init(_location_info: Dictionary) -> void :
    CommonUtils.set_text(title_node, _location_info.name)
    _refresh_specialty_line(_location_info.location_code)

    population_total_node.show()
    population_working_age_node.show()
    consumption_goods_node.show()
    excess_goods_node.show()




    match _location_info.type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY, LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            info_box_node.show()
            location_description_node.hide()
            population_total_node.update_level(_location_info.population_total / 200)
            population_working_age_node.update_level(_location_info.population_working_age / 200)
            consumption_goods_node.update_level(_location_info.consumption_goods / 100)
            excess_goods_node.update_level(_location_info.excess_goods / 100)



        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            info_box_node.show()
            location_description_node.hide()
            population_total_node.hide()
            population_working_age_node.hide()
            consumption_goods_node.hide()
            excess_goods_node.hide()
            development_level_node.hide()
            happiness_level_node.hide()
            hygiene_level_node.hide()
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
            info_box_node.hide()
            location_description_node.show()
            CommonUtils.set_text(
                location_description_node, 
                CommonUtils.get_value(_location_info, "description", "")
            )


    if _location_info.has("owner_uid") and StringUtils.is_not_empty(_location_info.owner_uid):
        var _owner_nickname: String = SoldierUtils.get_nickname_by_hero_uid(_location_info.owner_uid)
        ruler_node.update_remark(_owner_nickname)
        banner_background_node.show()
        lord_banner_node.init_by_hero_uid(_location_info.owner_uid)
    else:
        ruler_node.update_remark("无")
        banner_background_node.hide()


    if _location_info.has("belong_country"):
        var _country_name: String = CountryUtils.get_country_name_by_country_code(_location_info.belong_country)
        kingdom_node.update_remark(_country_name)


    match _location_info.type:
        LocationConstants.LOCATION_TYPE_ENUM.CITY:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background_03.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background_03.png")
            relation_emoji_node.show()
        LocationConstants.LOCATION_TYPE_ENUM.CASTLE:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background_04.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background_02.png")
            relation_emoji_node.hide()
        LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background.png")
            relation_emoji_node.show()
        LocationConstants.LOCATION_TYPE_ENUM.SPECIAL_LOCATION:
            CommonUtils.update_texture2(background_02_node, "res://resource/background/location_info_panel_background.png")
            CommonUtils.update_texture2(banner_background_node, "res://resource/background/location_info_panel_banner_background.png")
            relation_emoji_node.hide()

    if relation_emoji_node.visible:
        relation_emoji_node.init(
            LocationUtils.get_player_relation_value_int(_location_info.location_code)
        )

func hide_emoji_tip() -> void :
    relation_emoji_node.hide_tip()


# 经营支柱 M4 v3: 城镇商贸身份条（直接读原版城镇关系，无独立商誉）
var merchant_rep_line_node: Label = null
var _trade_note: NinePatchRect


func _ready() -> void:
    # 和城镇信息栏共用一块纸色底，特产、行商身份不再各自浮一块黑底。
    _trade_note = NinePatchRect.new()
    _trade_note.name = "TradeNote"
    _trade_note.texture = preload("res://resource/baseUI/message_frame.png")
    _trade_note.patch_margin_left = 8
    _trade_note.patch_margin_right = 8
    _trade_note.patch_margin_top = 8
    _trade_note.patch_margin_bottom = 8
    _trade_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _trade_note.hide()
    $InfoRoot.add_child(_trade_note)
    $InfoRoot.move_child(_trade_note, specialty_line_node.get_index())
    specialty_line_node.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
    specialty_line_node.add_theme_color_override("font_color", Color("462b1b"))
    specialty_line_node.add_theme_font_size_override("font_size", 16)
    specialty_line_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    specialty_line_node.offset_left = -18
    specialty_line_node.offset_right = 310
    specialty_line_node.offset_top = 267
    specialty_line_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _fit_trade_note() -> void:
    _trade_note.visible = specialty_line_node.visible
    if not _trade_note.visible:
        return
    var y := specialty_line_node.offset_top
    specialty_line_node.offset_bottom = y + maxf(40, specialty_line_node.get_combined_minimum_size().y)
    var bottom := specialty_line_node.offset_bottom
    if merchant_rep_line_node.visible:
        merchant_rep_line_node.offset_top = bottom + 4
        bottom += 4 + maxf(26, merchant_rep_line_node.get_combined_minimum_size().y)
        merchant_rep_line_node.offset_bottom = bottom
    _trade_note.position = Vector2(-34, y - 12)
    _trade_note.size = Vector2(360, bottom - y + 24)


func _ensure_merchant_rep_line() -> Label:
    if merchant_rep_line_node != null and is_instance_valid(merchant_rep_line_node):
        return merchant_rep_line_node
    var _lbl: Label = Label.new()
    _lbl.name = "MerchantRepLine"
    _lbl.layout_mode = 0
    _lbl.offset_left = -18
    _lbl.offset_right = 310
    _lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _lbl.add_theme_font_size_override("font_size", 14)
    $InfoRoot.add_child(_lbl)
    merchant_rep_line_node = _lbl
    return _lbl


func _refresh_merchant_rep_line(_location_code: String) -> void :
    var _lbl: Label = _ensure_merchant_rep_line()
    if LocationUtils.get_location_type(_location_code) != LocationConstants.LOCATION_TYPE_ENUM.CITY \
            or not EconomyPriceUtils.has_grocery(_location_code):
        _lbl.hide()
        _fit_trade_note()
        return

    var _rel: int = EconomyTrade2Utils.get_city_relation(_location_code)
    var _tier: Dictionary = EconomyTrade2Utils.get_city_rep_tier_info(_location_code)
    var _tier_id: int = int(_tier.get("tier", EconomyTrade2Constants.REP_TIER_STRANGER))
    var _name: String = str(_tier.get("name", "陌生人"))
    var _perk: String = str(_tier.get("benefit", ""))
    _lbl.text = "行商[%s·关系%d] %s" % [_name, _rel, _perk]
    var _col: Color = Color("553421")
    match _tier_id:
        EconomyTrade2Constants.REP_TIER_HOSTILE:
            _col = Color("8b261a")
        EconomyTrade2Constants.REP_TIER_REGULAR:
            _col = Color("28541e")
        EconomyTrade2Constants.REP_TIER_VIP:
            _col = Color("743914")
    _lbl.add_theme_color_override("font_color", _col)
    _lbl.show()
    _fit_trade_note()


# 经营支柱 M2: 本地特产（便宜）一行。只有有杂货铺的据点才显示。
func _refresh_specialty_line(_location_code: String) -> void :
    if not EconomyPriceUtils.has_grocery(_location_code):
        specialty_line_node.hide()
        _refresh_merchant_rep_line(_location_code)
        return

    specialty_line_node.show()
    var _uid_list: Array = EconomyPriceUtils.get_local_specialty_uid_list(_location_code)
    if _uid_list.is_empty():
        CommonUtils.set_text(specialty_line_node, EconomyTextConstants.LOCATION_SPECIALTY_NONE)
        _refresh_merchant_rep_line(_location_code)
        return

    # 名字最多列 4 个，后面写「等 N 种」
    var _name_list: PackedStringArray = []
    for _index in range(mini(_uid_list.size(), 4)):
        _name_list.append(EconomyPriceUtils.get_goods_name(_uid_list[_index]))
    var _names: String = "、".join(_name_list)
    if _uid_list.size() > 4:
        _names += EconomyTextConstants.LOCATION_SPECIALTY_MORE
    CommonUtils.set_text(
        specialty_line_node,
        StringUtils.replace(EconomyTextConstants.LOCATION_SPECIALTY_LINE, [_names, _uid_list.size()])
    )
    _refresh_merchant_rep_line(_location_code)
