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

# === MOD: 右侧镜像建造按钮（与左侧建造按钮完全相同，水平镜像到右侧同等位置）===
var build_button_right_node: CommonButton = null

# === 经营支柱 M3: 布告栏入口（按钮在关闭按钮左边，点开是布告栏界面）===
var bounty_button_node: CommonButton = null
var bounty_board_interface_node: EconomyBountyBoardInterface = null

# === 经营支柱 第四轮: 匀粮按钮（只在村庄显示，摆在布告栏按钮正上方）===
var gift_button_node: CommonButton = null

# === 经营支柱 第九轮: 货铺卡 → 独立的货铺界面（挂法照布告栏界面那套）===
var shop_interface_node: EconomyShopInterface = null

# === 经营支柱 M4 行商 2.0: 车队整备按钮与面板（有马市的城市显示，摆在布告栏按钮正上方，不与村庄匀粮冲突）===
var caravan_button_node: CommonButton = null
var caravan_interface_node: EconomyCaravanInterface = null

# 信息按钮（布告栏 / 匀粮 / 行情 / 建造 / 城市信息面板）的淡入淡出 tween。
# 只留一条：收起和恢复必须成对，两条 tween 同时改同一个 alpha 会互相打架（关货铺后按钮可能又变透明）
var _info_tween: Tween = null

func _ready() -> void:
    _mod_setup_right_build_button()
    _econ_setup_market_button()
    _econ_setup_bounty_board()
    _econ_setup_gift_button()
    _econ_setup_shop_interface()
    _econ_setup_caravan_interface()


# 布告栏按钮和界面只建一次。按钮用项目已有的按钮场景，图标用已有的酒馆图标
func _econ_setup_bounty_board() -> void:
    if bounty_button_node == null:
        var _button_scene = load("res://tscn/game/interface/button/MenuButtonM.tscn")
        if _button_scene != null:
            bounty_button_node = _button_scene.instantiate() as CommonButton
            bounty_button_node.name = "BountyBoardButton"
            bounty_button_node.icon = load("res://resource/icon/locationButtonIcon/tavern_icon.png")
            bounty_button_node.content = EconomyBountyTextConstants.BTN_BOARD
            # 放在关闭按钮左边，位置见 _econ_place_bounty_button
            bounty_button_node.size = Vector2(88, 108)
            # ButtonRoot 画在城市图片（PlatformRoot）下面，按钮放在关闭按钮左边会被图片盖住，
            # 所以挂到 InfoRoot：画在图片上面、全屏界面（布告栏、行情面板）下面
            $InfoRoot.add_child(bounty_button_node)
            bounty_button_node.pressed.connect(_on_bounty_button_pressed)
            # 位置等布局算完再摆
            _econ_place_bounty_button.call_deferred()
            # 这个按钮场景默认不显示文字，这里把文字打开并摆到按钮正上方
            _econ_place_button_label(bounty_button_node)
    if bounty_board_interface_node == null:
        var _board_scene = load("res://tscn/game/interface/ws/EconomyBountyBoardInterface.tscn")
        if _board_scene != null:
            bounty_board_interface_node = _board_scene.instantiate()
            bounty_board_interface_node.hide()
            $FullScreenInterfaceRoot.add_child(bounty_board_interface_node)
            bounty_board_interface_node.close_sign.connect(_on_bounty_board_close_sign)

# 布告栏按钮摆在右下角原版按钮的上面。位置按原版按钮的实际位置算，界面布局变了也不用改数字。
# （原来摆在关闭按钮左边，正好被原版的队伍菜单按钮压住，实拍只露出「布告栏」三个字）
func _econ_place_bounty_button() -> void:
    if bounty_button_node == null or not bounty_button_node.is_inside_tree():
        return
    var _close_button: Control = $ButtonRoot / CloseButton
    var _info_root: Control = $InfoRoot
    var _anchor: Control = _close_button
    var _mworld: Node = GlobalNode.mworld_scene
    if _mworld != null:
        var _team_button: Control = _mworld.get_node_or_null(
            "CanvasLayer/ButtonRoot/RBSpace/HBoxContainer/TeamMenuButton"
        ) as Control
        if _team_button != null and _team_button.is_visible_in_tree():
            _anchor = _team_button
    var _rect: Rect2 = _anchor.get_global_rect()
    var _target: Vector2 = Vector2(_rect.position.x, _rect.position.y - bounty_button_node.size.y - 8.0)
    bounty_button_node.position = _info_root.get_global_transform().affine_inverse() * _target


func _on_bounty_button_pressed() -> void:
    if bounty_board_interface_node == null or location_code == "":
        return
    if caravan_interface_node != null:
        caravan_interface_node.hide()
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
    gift_button_node.icon = load("res://resource/icon/locationButtonIcon/grocery_icon.png")
    gift_button_node.content = EconomyDistressConstants.BTN_GIFT
    gift_button_node.size = Vector2(88, 108)
    # 和布告栏按钮同一个父节点：画在城市图片上面、全屏界面下面
    $InfoRoot.add_child(gift_button_node)
    gift_button_node.pressed.connect(_on_gift_button_pressed)
    # 默认藏着，只有据点界面开在村庄上时才显示
    gift_button_node.hide()
    _econ_place_gift_button.call_deferred()
    # 这个按钮场景默认不显示文字，这里把文字打开并摆到按钮正上方
    _econ_place_button_label(gift_button_node)


# 菜单按钮（MenuButtonM）的文字：按钮贴图从 -8 开始画，默认位置会压在贴图顶边上，
# 下半截字就看不清了。这里统一摆到按钮正上方：整行在贴图上沿之上、水平居中。
func _econ_place_button_label(_button: CommonButton) -> void :
    if _button == null or _button.name_node == null:
        return
    var _label: Label = _button.name_node
    _label.show()
    _label.position = Vector2(-8.0, -34.0)
    _label.size = Vector2(88.0, 24.0)


# 匀粮按钮摆在布告栏按钮正上方：先让布告栏按钮按原版按钮算出位置，再往上错一格
func _econ_place_gift_button() -> void:
    if gift_button_node == null or not gift_button_node.is_inside_tree():
        return
    if bounty_button_node == null:
        return
    # 布告栏按钮的位置要现算（界面布局可能变了），算完才有它上面的空位
    _econ_place_bounty_button()
    # 中间多留 30 像素：布告栏按钮的文字在它正上方（见 _econ_place_button_label），不能被匀粮按钮压住
    gift_button_node.position = bounty_button_node.position \
        - Vector2(0.0, gift_button_node.size.y + 38.0)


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


# 经营支柱 M4 行商 2.0: 车队整备按钮与面板（城市据点显示，与村庄匀粮按钮互斥同位，绝不重叠）
func _econ_setup_caravan_interface() -> void:
    if caravan_button_node == null:
        var _button_scene = load("res://tscn/game/interface/button/MenuButtonM.tscn")
        if _button_scene != null:
            caravan_button_node = _button_scene.instantiate() as CommonButton
            caravan_button_node.name = "CaravanManageButton"
            caravan_button_node.icon = load("res://resource/icon/locationButtonIcon/horse_shop_icon.png")
            caravan_button_node.content = EconomyTrade2Constants.BTN_CARAVAN
            caravan_button_node.size = Vector2(88, 108)
            $InfoRoot.add_child(caravan_button_node)
            caravan_button_node.pressed.connect(_on_caravan_button_pressed)
            caravan_button_node.hide()
            _econ_place_caravan_button.call_deferred()
            _econ_place_button_label(caravan_button_node)
    if caravan_interface_node == null:
        caravan_interface_node = EconomyCaravanInterface.new()
        caravan_interface_node.name = "EconomyCaravanInterface"
        caravan_interface_node.hide()
        $FullScreenInterfaceRoot.add_child(caravan_interface_node)
        caravan_interface_node.close_sign.connect(_on_caravan_interface_close_sign)


func _econ_place_caravan_button() -> void:
    if caravan_button_node == null or not caravan_button_node.is_inside_tree():
        return
    if bounty_button_node == null:
        return
    _econ_place_bounty_button()
    caravan_button_node.position = bounty_button_node.position \
        - Vector2(0.0, caravan_button_node.size.y + 38.0)


func _on_caravan_button_pressed() -> void:
    if caravan_interface_node == null or location_code == "":
        return
    if bounty_board_interface_node != null:
        bounty_board_interface_node.hide()
    if market_interface_node != null:
        market_interface_node.hide()
    caravan_interface_node.open(location_code)


func _on_caravan_interface_close_sign() -> void:
    pass


# 经营支柱 M2: 行情按钮（文字从常量来）和行情面板
func _econ_setup_market_button() -> void:
    CommonUtils.set_text(market_button_node.name_node, EconomyTextConstants.BTN_MARKET)
    market_button_node.name_node.visible = true
    market_button_node.name_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    market_button_node.custom_pressed.connect(_on_market_button_custom_pressed)
    market_interface_node.close_sign.connect(_on_market_interface_close_sign)


func _mod_setup_right_build_button() -> void:
    if build_button_right_node != null:
        return
    # MOD: 监狱建造按钮——复制左侧建造按钮（保留图标/文字/样式/尺寸），镜像到右侧同等位置
    # 命名为"监狱建造按钮"方便查找；功能与左侧建造按钮相同，点击均打开建造管理界面
    build_button_right_node = build_button_node.duplicate() as CommonButton
    if build_button_right_node == null:
        return
    build_button_right_node.name = "PrisonBuildButton"
    # 尝试把按钮文字改为"特殊建造"（监狱+铸钱厂入口），便于玩家区分
    if build_button_right_node.has_method("update_text"):
        build_button_right_node.update_text("特殊建造")
    elif build_button_right_node.has_node("Text"):
        CommonUtils.set_text(build_button_right_node.get_node("Text"), "特殊建造")
    # 水平镜像：翻转左右锚点与偏移，垂直位置保持不变，整体往左偏移避免脱离主UI
    var _al: float = build_button_node.anchor_left
    var _ar: float = build_button_node.anchor_right
    var _ol: float = build_button_node.offset_left
    var _or: float = build_button_node.offset_right
    var _shift_left: float = 80.0
    build_button_right_node.anchor_left = 1.0 - _ar
    build_button_right_node.anchor_right = 1.0 - _al
    build_button_right_node.offset_left = -_or - _shift_left
    build_button_right_node.offset_right = -_ol - _shift_left
    # 加入同一父节点，保证布局坐标系一致
    build_button_node.get_parent().add_child(build_button_right_node)
    # MOD: 镜像按钮连接到监狱建造处理（只显示监狱），左侧按钮保持原建造处理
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
    location_code = _location_node.get_location_code()

    # 经营支柱 M2: 有杂货铺的据点才显示行情按钮
    market_interface_node.hide()
    market_button_node.visible = EconomyPriceUtils.has_grocery(location_code)

    # 经营支柱 第四轮: 匀粮按钮只在村庄显示。init() 的入参就是当前据点
    # （MWorldScene 传的是 choose_location_node），非村庄的据点整块收起来
    if gift_button_node != null:
        gift_button_node.visible = _location_node is MWLocationVillage

    # 经营支柱 M4 行商 2.0: 车队整备按钮只在有马市的城市显示（与村庄匀粮互斥）
    if caravan_button_node != null:
        caravan_button_node.visible = EconomyTrade2Utils.has_horse_market(location_code)
    if caravan_interface_node != null:
        caravan_interface_node.hide()


    var _planform_path = LocationUtils.get_planform_node_path(_location_node.scene_file_path)
    var _node = CommonUtils.load(_planform_path)
    if _node != null:
        var _node_instance = _node.instantiate()
        platform_root_node.add_child(_node_instance)
        _node_instance.connect("enter_city_location", _on_mw_location_planform_base_enter_city_location)
        current_node = _node_instance

        _node_instance.init_button(_location_node.get_location_code())


    location_info_panel_node.init(_location_node.city_data)



    location_build_summary_list_node.hide()
    if LocationUtils.check_belongs_to_player(location_code):
        build_button_node.show()
        # MOD: 监狱建造按钮只在村庄显示
        if build_button_right_node != null:
            var _loc_type: String = LocationUtils.get_location_type(location_code)
            if _loc_type == LocationConstants.LOCATION_TYPE_ENUM.VILLAGE:
                build_button_right_node.show()
            else:
                build_button_right_node.hide()
        _refresh_location_build_summary_list()

    # 每次打开据点都重新摆一次布告栏按钮、匀粮按钮和车队按钮（布局可能因为窗口尺寸变了）
    _econ_place_bounty_button()
    _econ_place_gift_button()
    _econ_place_caravan_button()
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
    if caravan_interface_node != null:
        caravan_interface_node.hide()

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
    if caravan_interface_node != null:
        caravan_interface_node.hide()
    market_interface_node.open(location_code)


func _on_market_interface_close_sign() -> void:
    pass
