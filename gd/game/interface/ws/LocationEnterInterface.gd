class_name LocationEnterInterface extends Control

@onready var platform_root_node = $PlatformRoot
@onready var location_info_panel_node: LocationInfoPanel = $InfoRoot / LocationInfoPanel
@onready var info_root_node: Control = $InfoRoot
@onready var location_build_interface_node: LocationBuildInterface = $FullScreenInterfaceRoot / LocationBuildInterface
@onready var build_button_node: CommonButton = $InfoRoot / BuildButton
@onready var location_build_summary_list_node: LocationBuildSummaryList = $InfoRoot / LocationBuildSummaryList

# 经营支柱 M2: 行情按钮和行情面板
@onready var market_button_node: CommonButton = $InfoRoot / MarketButton
@onready var market_interface_node: EconomyMarketInterface = $MarketInterface

# === MOD: 村庄特殊建造按钮===
var build_button_right_node: CommonButton = null

# === 经营支柱 M3: 布告栏入口===
var bounty_button_node: CommonButton = null
var bounty_board_interface_node: EconomyBountyBoardInterface = null

# === 经营支柱 第四轮: 匀粮按钮（只在村庄显示，摆在布告栏按钮正上方）===
var gift_button_node: CommonButton = null

# === 经营支柱 第九轮: 货铺卡 → 独立的货铺界面（挂法照布告栏界面那套）===
var shop_interface_node: EconomyShopInterface = null

# === 经营支柱 M11: 领地基础产业与劳动力调度入口（仅玩家自己的领地显示）===
var industry_button_node: CommonButton = null
var industry_interface_node: EconomyIndustryInterface = null

# 信息按钮（布告栏 / 匀粮 / 行情 / 建造 / 城市信息面板）的淡入淡出 tween。
# 只留一条：收起和恢复必须成对，两条 tween 同时改同一个 alpha 会互相打架（关货铺后按钮可能又变透明）
var _info_tween: Tween = null
# 只保留上一次的场景资源，每次进城仍重新创建控件并读取最新的据点数据。
var _last_planform: PackedScene

func _ready() -> void:
    _mod_setup_right_build_button()
    _econ_setup_market_button()
    _econ_setup_bounty_board()
    _econ_setup_gift_button()
    _econ_setup_shop_interface()
    _econ_setup_industry_interface()
    build_button_node.name_node.text = "建造"
    build_button_right_node.name_node.text = "特殊建造"
    for button in [market_button_node, bounty_button_node, gift_button_node,
            industry_button_node, build_button_node, build_button_right_node]:
        _fit_action_label(button)
    _layout_location_actions()
    resized.connect(_layout_location_actions, CONNECT_DEFERRED)
    location_build_summary_list_node.get_node("PanelContainer").resized.connect(_layout_location_actions, CONNECT_DEFERRED)


# 保留原来的木牌、按下反馈和触摸范围，名称直接排在牌内。
func _fit_action_label(button: CommonButton) -> void:
    button.icon_node.show()
    button.icon_node.position = Vector2(8, 13)
    button.icon_node.size = Vector2(72, 46)
    button.icon_node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
    button.icon_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var caption: Label = button.name_node
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caption.set_anchors_preset(Control.PRESET_TOP_LEFT)
    caption.position = Vector2(0, 56)
    caption.size = Vector2(88, 21)
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    caption.add_theme_font_size_override("font_size", 14 if button == build_button_right_node else 16)
    caption.add_theme_color_override("font_color", Color("42281b"))
    caption.show()


# 布告栏用一张带蜡封的悬赏令。和原有图标一样，每个像素占 2×2。
static func _notice_icon() -> Texture2D:
    const ROWS = [
        "       oooo       ",
        "      ohhhho      ",
        "  ooooooxxoooooo  ",
        " oHHHHHHhhHHHHHHo ",
        " ohlpppppppppplho ",
        "  ohppppppppppho  ",
        "  ohpppoxooppplo  ",
        "  ohppoxxxoppplo  ",
        "  olpppoxopppplo  ",
        "  olppoxxxoppplo  ",
        "  olpoxxxxxopplo  ",
        "  olpppppppppplo  ",
        "  olpohhohhopplo  ",
        "  olpppppppprolo  ",
        "  olphohhoprRrro  ",
        "  olppppppprrrro  ",
        " ohHHHHHHHHorrol  ",
        " olhhhhhhhororol  ",
        "  oooooooo o oo   ",
    ]
    return _pixel_icon(ROWS)


# 按行情看价格，按货铺做交易。用天平把两个入口区分开。
static func _market_icon() -> Texture2D:
    const ROWS = [
        "         oo         ",
        "        oHho        ",
        "         ox         ",
        "   ooooooHHoooooo   ",
        "  oHlllllHhlllllHo  ",
        "   oooooohhoooooo   ",
        "   o o   Hx   o o   ",
        "  o  o   Hx   o  o  ",
        "  o   o  Hx  o   o  ",
        " o    o  Hx  o    o ",
        " o     o Hx o     o ",
        "oHHHHHHHoHxoHHHHHHHo",
        " olllllo Hx olllllo ",
        "  oxxxo  Hx  oxxxo  ",
        "        oHho        ",
        "        oHho        ",
        "       oHllho       ",
        "     ooHHHhhhoo     ",
        "     oxxxxxxxxo     ",
    ]
    return _pixel_icon(ROWS)


static func _pixel_icon(rows: Array) -> Texture2D:
    var colors := {"o": Color("6a4636"), "h": Color("b48354"), "H": Color("ffe5a6"),
        "l": Color("d5a669"), "p": Color("f4d391"), "x": Color("7c5340"),
        "r": Color("af4334"), "R": Color("ea8050")}
    var canvas := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
    for y in rows.size():
        for x in rows[y].length():
            var dot: String = rows[y][x]
            if dot != " ":
                canvas.set_pixel(x, y, colors[dot])
    canvas.resize(canvas.get_width() * 2, canvas.get_height() * 2, Image.INTERPOLATE_NEAREST)
    return ImageTexture.create_from_image(canvas)


func _layout_location_actions() -> void:
    # 行情贴着特产栏，村民事务在右手边。中央留给地图，底部保留原有店铺。
    market_button_node.position = Vector2(-286, 8)
    bounty_button_node.position = Vector2(482, 58)
    gift_button_node.position = Vector2(482, -56)
    # 村庄管理从右向左排列，缺少入口时自动收拢。
    var x := 482
    for button in [build_button_right_node, build_button_node, industry_button_node]:
        if button.visible:
            button.position = Vector2(x, -310)
            x -= 98
    # 建筑数量变化时，摘要栏向左加宽，右端与管理按钮对齐。
    var summary: PanelContainer = location_build_summary_list_node.get_node("PanelContainer")
    location_build_summary_list_node.position = Vector2(602 - summary.size.x, -190)


# 布告栏按钮和界面只建一次。按钮使用项目已有的场景
func _econ_setup_bounty_board() -> void:
    if bounty_button_node == null:
        var _button_scene = load("res://tscn/game/interface/button/MenuButtonM.tscn")
        if _button_scene != null:
            bounty_button_node = _button_scene.instantiate() as CommonButton
            bounty_button_node.name = "BountyBoardButton"
            bounty_button_node.icon = _notice_icon()
            bounty_button_node.content = EconomyBountyTextConstants.BTN_BOARD
            $InfoRoot.add_child(bounty_button_node)
            bounty_button_node.pressed.connect(_on_bounty_button_pressed)
    if bounty_board_interface_node == null:
        var _board_scene = load("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
        if _board_scene != null:
            bounty_board_interface_node = _board_scene.instantiate()
            bounty_board_interface_node.hide()
            $FullScreenInterfaceRoot.add_child(bounty_board_interface_node)
            bounty_board_interface_node.close_sign.connect(_on_bounty_board_close_sign)

# 保留货铺触控测试使用的定位入口，所有按钮统一排版。
func _econ_place_bounty_button() -> void:
    _layout_location_actions()


func _on_bounty_button_pressed() -> void:
    if bounty_board_interface_node == null or location_code == "":
        return
    bounty_board_interface_node.init(location_code)
    bounty_board_interface_node.show()

func _on_bounty_board_close_sign() -> void:
    pass


# 经营支柱 第四轮: 匀粮按钮。挂法、图标来源、父节点都照布告栏按钮那套，
# 摆在布告栏按钮正上方同一列（位置见 _econ_place_gift_button）
func _econ_setup_gift_button() -> void:
    if gift_button_node != null:
        return
    var _button_scene = load("res://tscn/game/interface/button/MenuButtonM.tscn")
    if _button_scene == null:
        return
    gift_button_node = _button_scene.instantiate() as CommonButton
    gift_button_node.name = "VillageGiftButton"
    gift_button_node.icon = preload("res://resource/icon/locationButtonIcon/grocery_icon.png")
    gift_button_node.content = EconomyDistressConstants.BTN_GIFT
    # 和布告栏按钮同一个父节点：画在城市图片上面、全屏界面下面
    $InfoRoot.add_child(gift_button_node)
    gift_button_node.pressed.connect(_on_gift_button_pressed)
    # 默认藏着，只有据点界面开在村庄上时才显示
    gift_button_node.hide()


func _econ_place_gift_button() -> void:
    _layout_location_actions()


func _on_gift_button_pressed() -> void:
    if location_code == "":
        return
    EconomyDistressUtils.give_gift(location_code)


# 经营支柱 第九轮: 货铺界面只建一次，挂在 FullScreenInterfaceRoot 上（照布告栏界面那套）
func _econ_setup_shop_interface() -> void:
    if shop_interface_node != null:
        return
    var _shop_scene = load("res://tscn/game/interface/ws/EconomyShopInterface.tscn")
    if _shop_scene == null:
        return
    shop_interface_node = _shop_scene.instantiate()
    shop_interface_node.hide()
    $FullScreenInterfaceRoot.add_child(shop_interface_node)
    shop_interface_node.close_sign.connect(_on_shop_interface_close_sign)


# 货铺界面关了：把地点卡和信息按钮都恢复（开面板时 _hide_info 收走过）
func _on_shop_interface_close_sign() -> void:
    if CommonUtils.is_not_null(current_node):
        current_node.show_button()
    _show_info()


# 经营支柱 M2: 行情按钮（文字从常量来）和行情面板
func _econ_setup_market_button() -> void:
    # 行情在旧场景中使用纯文字边框，沿用同组建造按钮的三态底图。
    market_button_node.texture_normal = build_button_node.texture_normal
    market_button_node.texture_pressed = build_button_node.texture_pressed
    market_button_node.texture_hover = build_button_node.texture_hover
    market_button_node.stretch_mode = build_button_node.stretch_mode
    market_button_node.custom_minimum_size = build_button_node.custom_minimum_size
    market_button_node.size = build_button_node.size
    market_button_node.icon_node.texture = _market_icon()
    CommonUtils.set_text(market_button_node.name_node, EconomyTextConstants.BTN_MARKET)
    market_button_node.custom_pressed.connect(_on_market_button_custom_pressed)
    market_interface_node.close_sign.connect(_on_market_interface_close_sign)


func _mod_setup_right_build_button() -> void:
    if build_button_right_node != null:
        return
    # 保留独立的特殊建造回调，不复制普通建造的信号连接。
    build_button_right_node = build_button_node.duplicate(Node.DUPLICATE_USE_INSTANTIATION | Node.DUPLICATE_SCRIPTS) as CommonButton
    if build_button_right_node == null:
        return
    build_button_right_node.name = "PrisonBuildButton"
    build_button_node.get_parent().add_child(build_button_right_node)
    # 特殊建造沿用锤子，角落加原有星标，以免两个入口难以区分。
    var star := TextureRect.new()
    star.texture = preload("res://resource/icon/star_icon_14.png")
    star.mouse_filter = Control.MOUSE_FILTER_IGNORE
    star.position = Vector2(49, 31)
    build_button_right_node.icon_node.add_child(star)
    build_button_right_node.pressed.connect(_on_prison_build_button_pressed)
    build_button_right_node.hide()

var current_node: MWLocationPlanformBase
var location_code: String

signal close()
signal enter_city_location(_node)

func init(_location_node: MWLocationBase):
    # 进据点先把信息按钮恢复成不透明：上一处据点里货铺开着就离开，InfoRoot 会留下半透明的残留
    _reset_info_instant()
    build_button_node.hide()
    if build_button_right_node != null:
        build_button_right_node.hide()
    if industry_button_node != null:
        industry_button_node.hide()
    if industry_interface_node != null:
        industry_interface_node.hide()
    location_code = _location_node.get_location_code()

    # 经营支柱 M2: 有杂货铺的据点才显示行情按钮
    market_interface_node.hide()
    market_button_node.visible = EconomyPriceUtils.has_grocery(location_code)

    # 经营支柱 第四轮: 匀粮按钮只在村庄显示。init() 的入参就是当前据点
    # （MWorldScene 传的是 choose_location_node），非村庄的据点整块收起来
    if gift_button_node != null:
        gift_button_node.visible = _location_node is MWLocationVillage


    var _planform_path = LocationUtils.get_planform_node_path(_location_node.scene_file_path)
    if _last_planform == null or _last_planform.resource_path != _planform_path:
        _last_planform = CommonUtils.load(_planform_path) as PackedScene
    if _last_planform != null:
        var _node_instance = _last_planform.instantiate()
        platform_root_node.add_child(_node_instance)
        _node_instance.connect("enter_city_location", _on_mw_location_planform_base_enter_city_location)
        current_node = _node_instance
        if _location_node is MWLocationVillage:
            var background: TextureRect = current_node.get_node_or_null("BackgroundRoot/PlanformPic")
            if background != null and background.texture == null:
                # 只有缺少底图的村庄才借用现有村景。原图优先。
                var index := 1 + posmod(int(location_code.trim_prefix("MWVillage")) - 1, 20)
                background.texture = load("res://resource/mw/localtion/village/planform/village_%04d.png" % index)

        _node_instance.init_button(_location_node.get_location_code())


    location_info_panel_node.init(_location_node.city_data)



    location_build_summary_list_node.hide()
    if LocationUtils.check_belongs_to_player(location_code):
        build_button_node.show()
        if industry_button_node != null and EconomyIndustryUtils.is_player_fief(location_code):
            industry_button_node.show()
        # 特殊建造只在村庄显示
        if build_button_right_node != null:
            var _loc_type: String = LocationUtils.get_location_type(location_code)
            if _loc_type == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
                build_button_right_node.show()
            else:
                build_button_right_node.hide()
        _refresh_location_build_summary_list()

    # 每次打开据点都重新摆一次布告栏按钮和匀粮按钮（布局可能因为窗口尺寸变了）
    _layout_location_actions()


func _refresh_location_build_summary_list() -> void :
    location_build_summary_list_node.init(location_code)

func _clear_data():
    _reset_info_instant()
    current_node = null
    location_code = ""
    CommonUtils.clear_node(platform_root_node)
    location_build_summary_list_node.clear()

func chide():
    _clear_data()
    self.hide()
    location_info_panel_node.hide_emoji_tip()
    market_interface_node.hide()
    # 经营支柱 第九轮: 离开据点时货铺界面跟着收起，不留到下一个据点
    if shop_interface_node != null:
        shop_interface_node.hide()
    if industry_interface_node != null:
        industry_interface_node.hide()

func show_button() -> void :
    if self.visible:
        current_node.show_button()
        _show_info()

func _hide_info() -> void :
    if _info_tween != null and _info_tween.is_valid():
        _info_tween.kill()
    _info_tween = null
    _info_tween = get_tree().create_tween()
    _info_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _info_tween.tween_property(info_root_node, "modulate:a", 0.0, 0.2)

func _show_info() -> void :
    if _info_tween != null and _info_tween.is_valid():
        _info_tween.kill()
    _info_tween = null
    _info_tween = get_tree().create_tween()
    _info_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _info_tween.tween_property(info_root_node, "modulate:a", 1, 0.2)

# 立刻恢复成不透明（不渐变）：杀掉正在跑的 tween，防止「收起」那条在收起之后才把 alpha 落到 0
func _reset_info_instant() -> void :
    if _info_tween != null and _info_tween.is_valid():
        _info_tween.kill()
    _info_tween = null
    info_root_node.modulate.a = 1.0

func _hide_info_and_card() -> void :
    _hide_info()
    current_node.hide_button()

func _show_info_and_card() -> void :
    _show_info()
    show_button()

func _on_close_button_pressed():


    GlobalLocationData.refresh_location_tag(location_code)

    chide()
    emit_signal("close")



func _on_mw_location_planform_base_enter_city_location(_node: LocationCard):
    # 经营支柱 第九轮: 「货铺」卡开独立的货铺界面，直接返回，不发信号给 MWorldScene
    # （MWorldScene 的 match 里没有这张卡，也不能为它改）
    if _node.get_type() == LocationConstants.CITY_LOCATION_TYPE_ENUM.SHOP:
        _hide_info()
        if shop_interface_node != null and location_code != "":
            shop_interface_node.open(location_code)
        elif CommonUtils.is_not_null(current_node):
            # 界面没建起来（场景没加载成功）时不能把卡一直收着，把卡放回来
            current_node.show_button()
            _show_info()
        return

    if _node.get_type() != LocationConstants.CITY_LOCATION_TYPE_ENUM.HOTEL:
        _hide_info()

    emit_signal("enter_city_location", _node)

func _on_build_button_pressed() -> void :
    market_interface_node.hide()
    GlobalTempData.mod_prison_build_mode = false
    location_build_interface_node.show()
    location_build_interface_node.init(location_code)
    _hide_info_and_card()

# MOD: 监狱建造按钮——只显示监狱类建筑
func _on_prison_build_button_pressed() -> void :
    market_interface_node.hide()
    GlobalTempData.mod_prison_build_mode = true
    location_build_interface_node.show()
    location_build_interface_node.init(location_code)
    _hide_info_and_card()

func _on_location_build_interface_close_page_sign() -> void :
    # MOD: 关闭建造界面时清除监狱建造模式标志
    GlobalTempData.mod_prison_build_mode = false
    current_node.clear()
    current_node.init_button(location_code)
    _show_info_and_card()
    _refresh_location_build_summary_list()


# 经营支柱 M2: 打开行情面板
func _on_market_button_custom_pressed() -> void:
    market_interface_node.open(location_code)


func _on_market_interface_close_sign() -> void:
    pass


# === 经营支柱 M11: 领地产业调度按钮与全屏界面（纯代码挂接，不改原版 .tscn）===
func _econ_setup_industry_interface() -> void:
    if industry_button_node == null:
        var _button_scene = load("res://tscn/game/interface/button/MenuButtonM.tscn")
        if _button_scene != null:
            industry_button_node = _button_scene.instantiate() as CommonButton
            industry_button_node.name = "EconomyIndustryButton"
            industry_button_node.icon = preload(EconomyIndustryConstants.UI_BTN_ICON_INDUSTRY)
            industry_button_node.content = "产业"
            $InfoRoot.add_child(industry_button_node)
            industry_button_node.pressed.connect(_on_industry_button_pressed)
            industry_button_node.hide()
    if industry_interface_node == null:
        industry_interface_node = EconomyIndustryInterface.new()
        industry_interface_node.name = "EconomyIndustryInterface"
        industry_interface_node.hide()
        $FullScreenInterfaceRoot.add_child(industry_interface_node)
        industry_interface_node.close_sign.connect(_on_industry_close_sign)


func _on_industry_button_pressed() -> void:
    if industry_interface_node == null or location_code == "":
        return
    if not EconomyIndustryUtils.is_player_fief(location_code):
        return
    industry_interface_node.init(location_code)
    industry_interface_node.show()


func _on_industry_close_sign() -> void:
    pass
