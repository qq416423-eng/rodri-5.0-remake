# CARD-A: 搬运自v60x
# 酒馆牌局界面（21点 / 高牌 / 扎金花），5.0 基底无此文件，整文件从 6.0x 搬运。
# 依赖 res://gd/util/CardGameRules.gd、HighCardRules.gd、ZhaJinHuaRules.gd 与 CardView.gd，均已在工作树。
extends Control

signal close_page_sign

const RULES = preload("res://gd/util/CardGameRules.gd")
const HIGH_CARD_RULES = preload("res://gd/util/HighCardRules.gd")
const ZHA_RULES = preload("res://gd/util/ZhaJinHuaRules.gd")
const CARD_VIEW = preload("res://gd/game/interface/CardView.gd")
const BUTTON_SCENE = preload("res://tscn/baseModule/button/StartInterfaceButton.tscn")

const BET_AMOUNTS: Array = [50, 100, 200, 500, 1200]

const MODE_BLACKJACK: String = "blackjack"
const MODE_HIGH_CARD: String = "high_card"
const MODE_ZHA_JIN_HUA: String = "zha_jin_hua"

const C_OUTLINE: Color = Color("2e3844")
const C_IRON_DARK: Color = Color("465c69")
const C_IRON: Color = Color("596d79")
const C_IRON_LIGHT: Color = Color("72828d")
const C_LEATHER_DARK: Color = Color("83513d")
const C_LEATHER: Color = Color("966450")
const C_LEATHER_LIGHT: Color = Color("a97a67")
const C_WOOD_DARK: Color = Color("5d4037")
const C_WOOD: Color = Color("b99068")
const C_WOOD_LIGHT: Color = Color("cda57d")
const C_PARCHMENT_LIGHT: Color = Color("e9c5a0")
const C_CARD_FACE: Color = Color("e8e0cf")
const C_GOLD: Color = Color("c9a54a")
const C_GOLD_DARK: Color = Color("96803a")
const C_RED: Color = Color("a8433a")
const C_DARK: Color = Color("3a3f45")

enum FLOW {
    BETTING,
    PLAYER_TURN,
    DEALER_TURN,
    SETTLED,
}

var _flow: int = FLOW.BETTING
var _mode: String = MODE_BLACKJACK
var _bet: int = 0
var _deck: Array = []
var _player_cards: Array = []
var _dealer_cards: Array = []
var _dealer_hole_hidden: bool = true
var _player_revealed: bool = false
var _zha_raise_paid: bool = false
var _action_locked: bool = false
var _round_serial: int = 0

var _dealer_timer: Timer

var _title_label: Label
var _money_label: Label
var _dealer_status_label: Label
var _player_status_label: Label
var _result_label: Label
var _hint_label: Label
var _close_button: CommonButton
var _hit_button: CommonButton
var _stand_button: CommonButton
var _again_button: CommonButton
var _reveal_button: CommonButton
var _look_button: CommonButton
var _zha_reveal_button: CommonButton
var _raise_button: CommonButton
var _fold_button: CommonButton
var _bet_buttons: Array = []
var _button_skins: Dictionary = {}
var _gray_texture: ImageTexture = null
var _dealer_card_nodes: Array = []
var _player_card_nodes: Array = []
var _dealer_cards_root: Control
var _player_cards_root: Control
var _bet_row: HBoxContainer
var _action_row: HBoxContainer
var _high_row: HBoxContainer
var _zha_row: HBoxContainer
var _again_row: HBoxContainer


func _ready()-> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dealer_timer = Timer.new()
    _dealer_timer.one_shot = true
    _dealer_timer.timeout.connect(_on_dealer_timer_timeout)
    add_child(_dealer_timer)
    _build_ui()
    resized.connect(_on_resized)
    hide()


func show_interface(_mode_param: String = MODE_BLACKJACK)-> void:
    _mode = _mode_param
    if _mode == MODE_HIGH_CARD:
        _hint_label.text = "A 最大 · 点数相同平局退本金"
    elif _mode == MODE_ZHA_JIN_HUA:
        _hint_label.text = "豹子 > 同花顺 > 金花 > 顺子 > 对子 > 单牌 · A23 与 QKA 都算顺子"
    else:
        _hint_label.text = "A 可算 1 或 11 · 庄家不足 17 点必须要牌"
    _round_serial += 1
    _dealer_timer.stop()
    _clear_table()
    _flow = FLOW.BETTING
    _bet = 0
    _action_locked = false
    _dealer_hole_hidden = true
    _player_revealed = false
    _zha_raise_paid = false
    _bet_row.show()
    _action_row.hide()
    _high_row.hide()
    _zha_row.hide()
    _again_row.hide()
    _refresh_money()
    _update_status()
    _set_result("押一注，开始牌局。", C_PARCHMENT_LIGHT)
    _update_bet_buttons()
    show()


func _build_ui()-> void:
    var _background: ColorRect = _add_color_rect(
        self, Rect2(0.0, 0.0, 0.0, 0.0), C_IRON_DARK
    )
    _background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _build_top_bar()
    _build_dealer_area()
    _build_table_band()
    _build_player_area()


func _build_top_bar()-> void:
    var _bar: ColorRect = _add_color_rect(
        self, Rect2(0.0, 0.0, 0.0, 56.0), C_WOOD_DARK
    )
    _bar.anchor_right = 1.0
    _bar.offset_bottom = 56.0

    var _bar_line: ColorRect = ColorRect.new()
    _bar_line.color = C_OUTLINE
    _bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bar.add_child(_bar_line)
    _bar_line.anchor_right = 1.0
    _bar_line.offset_top = 52.0
    _bar_line.offset_bottom = 56.0

    _title_label = _add_label(_bar, "酒馆牌局", 16, C_PARCHMENT_LIGHT)
    _title_label.offset_left = 24.0
    _title_label.offset_top = 8.0
    _title_label.offset_right = 320.0
    _title_label.offset_bottom = 48.0
    _title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

    _money_label = _add_label(_bar, "携带: 0 德里", 16, C_GOLD)
    _money_label.anchor_left = 1.0
    _money_label.anchor_right = 1.0
    _money_label.offset_left = -780.0
    _money_label.offset_right = -300.0
    _money_label.offset_top = 8.0
    _money_label.offset_bottom = 48.0
    _money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

    _close_button = _make_button("关闭")
    _bar.add_child(_close_button)
    _close_button.anchor_left = 1.0
    _close_button.anchor_right = 1.0
    _close_button.offset_left = -280.0
    _close_button.offset_right = -24.0
    _close_button.offset_top = 0.0
    _close_button.offset_bottom = 56.0
    _close_button.pressed.connect(_on_close_pressed)


func _build_dealer_area()-> void:
    var _nameplate: Control = _make_nameplate("赌狗", "庄家", Vector2(200.0, 64.0))
    add_child(_nameplate)
    _nameplate.offset_left = 40.0
    _nameplate.offset_top = 72.0
    _nameplate.offset_right = 240.0
    _nameplate.offset_bottom = 136.0

    _dealer_cards_root = Control.new()
    _dealer_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_dealer_cards_root)
    _dealer_cards_root.anchor_right = 1.0
    _dealer_cards_root.offset_top = 62.0
    _dealer_cards_root.offset_bottom = 182.0

    _dealer_status_label = _add_label(self, "赌狗", 12, C_PARCHMENT_LIGHT)
    _dealer_status_label.anchor_right = 1.0
    _dealer_status_label.offset_top = 186.0
    _dealer_status_label.offset_bottom = 214.0
    _dealer_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_table_band()-> void:
    var _band: ColorRect = _add_color_rect(self, Rect2(0.0, 0.0, 0.0, 96.0), C_WOOD)
    _band.anchor_right = 1.0
    _band.anchor_top = 0.5
    _band.anchor_bottom = 0.5
    _band.offset_top = -116.0
    _band.offset_bottom = -20.0

    var _plank_top: ColorRect = ColorRect.new()
    _plank_top.color = C_WOOD_DARK
    _plank_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_plank_top)
    _plank_top.anchor_right = 1.0
    _plank_top.offset_top = 32.0
    _plank_top.offset_bottom = 34.0

    var _plank_bottom: ColorRect = ColorRect.new()
    _plank_bottom.color = C_WOOD_DARK
    _plank_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_plank_bottom)
    _plank_bottom.anchor_right = 1.0
    _plank_bottom.offset_top = 64.0
    _plank_bottom.offset_bottom = 66.0

    var _seam_a: ColorRect = ColorRect.new()
    _seam_a.color = C_OUTLINE
    _seam_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_seam_a)
    _seam_a.offset_left = 236.0
    _seam_a.offset_right = 238.0
    _seam_a.offset_top = 0.0
    _seam_a.offset_bottom = 96.0

    var _seam_b: ColorRect = ColorRect.new()
    _seam_b.color = C_OUTLINE
    _seam_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_seam_b)
    _seam_b.anchor_left = 0.5
    _seam_b.anchor_right = 0.5
    _seam_b.offset_left = -1.0
    _seam_b.offset_right = 1.0
    _seam_b.offset_top = 0.0
    _seam_b.offset_bottom = 96.0

    var _seam_c: ColorRect = ColorRect.new()
    _seam_c.color = C_OUTLINE
    _seam_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_seam_c)
    _seam_c.anchor_left = 1.0
    _seam_c.anchor_right = 1.0
    _seam_c.offset_left = -238.0
    _seam_c.offset_right = -236.0
    _seam_c.offset_top = 0.0
    _seam_c.offset_bottom = 96.0

    _add_iron_corner(_band, Vector2(10.0, 10.0))

    var _result_panel: Control = Control.new()
    _result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _band.add_child(_result_panel)
    _result_panel.anchor_left = 0.5
    _result_panel.anchor_right = 0.5
    _result_panel.offset_left = -360.0
    _result_panel.offset_right = 360.0
    _result_panel.offset_top = 16.0
    _result_panel.offset_bottom = 80.0

    var _result_base: ColorRect = _add_color_rect(
        _result_panel, Rect2(0.0, 0.0, 720.0, 64.0), C_PARCHMENT_LIGHT
    )
    _result_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _add_border_rails(_result_panel, Vector2(720.0, 64.0), C_OUTLINE, 2.0)
    _add_color_rect(_result_panel, Rect2(8.0, 52.0, 10.0, 4.0), C_WOOD_LIGHT)
    _add_color_rect(_result_panel, Rect2(692.0, 10.0, 18.0, 6.0), C_WOOD_LIGHT)

    _result_label = _add_label(_result_panel, "", 16, C_OUTLINE)
    _result_label.anchor_right = 1.0
    _result_label.anchor_bottom = 1.0
    _result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_player_area()-> void:
    var _nameplate: Control = _make_nameplate("你", "闲家", Vector2(200.0, 64.0))
    add_child(_nameplate)
    _nameplate.anchor_top = 1.0
    _nameplate.anchor_bottom = 1.0
    _nameplate.offset_left = 40.0
    _nameplate.offset_right = 240.0
    _nameplate.offset_top = -304.0
    _nameplate.offset_bottom = -240.0

    _player_cards_root = Control.new()
    _player_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_player_cards_root)
    _player_cards_root.anchor_right = 1.0
    _player_cards_root.anchor_top = 1.0
    _player_cards_root.anchor_bottom = 1.0
    _player_cards_root.offset_top = -304.0
    _player_cards_root.offset_bottom = -184.0

    _player_status_label = _add_label(self, "你", 12, C_PARCHMENT_LIGHT)
    _player_status_label.anchor_right = 1.0
    _player_status_label.anchor_top = 1.0
    _player_status_label.anchor_bottom = 1.0
    _player_status_label.offset_top = -184.0
    _player_status_label.offset_bottom = -158.0
    _player_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    _bet_row = HBoxContainer.new()
    _bet_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _bet_row.add_theme_constant_override("separation", 12)
    add_child(_bet_row)
    _bet_row.anchor_right = 1.0
    _bet_row.anchor_top = 1.0
    _bet_row.anchor_bottom = 1.0
    _bet_row.offset_top = -140.0
    _bet_row.offset_bottom = -84.0
    for _index in range(BET_AMOUNTS.size()):
        var _button: CommonButton = _make_button("押 %d" % int(BET_AMOUNTS[_index]))
        _bet_row.add_child(_button)
        _bet_buttons.append(_button)
        _button.pressed.connect(_on_bet_pressed.bind(_index))

    _action_row = HBoxContainer.new()
    _action_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _action_row.add_theme_constant_override("separation", 24)
    add_child(_action_row)
    _action_row.anchor_right = 1.0
    _action_row.anchor_top = 1.0
    _action_row.anchor_bottom = 1.0
    _action_row.offset_top = -140.0
    _action_row.offset_bottom = -84.0
    _hit_button = _make_button("要牌")
    _action_row.add_child(_hit_button)
    _hit_button.pressed.connect(_on_hit_pressed)
    _stand_button = _make_button("停牌")
    _action_row.add_child(_stand_button)
    _stand_button.pressed.connect(_on_stand_pressed)
    _action_row.hide()

    _high_row = HBoxContainer.new()
    _high_row.alignment = BoxContainer.ALIGNMENT_CENTER
    add_child(_high_row)
    _high_row.anchor_right = 1.0
    _high_row.anchor_top = 1.0
    _high_row.anchor_bottom = 1.0
    _high_row.offset_top = -140.0
    _high_row.offset_bottom = -84.0
    _reveal_button = _make_button("开牌")
    _high_row.add_child(_reveal_button)
    _reveal_button.pressed.connect(_on_reveal_pressed)
    _high_row.hide()

    _zha_row = HBoxContainer.new()
    _zha_row.alignment = BoxContainer.ALIGNMENT_CENTER
    _zha_row.add_theme_constant_override("separation", 12)
    add_child(_zha_row)
    _zha_row.anchor_right = 1.0
    _zha_row.anchor_top = 1.0
    _zha_row.anchor_bottom = 1.0
    _zha_row.offset_top = -140.0
    _zha_row.offset_bottom = -84.0
    _look_button = _make_button("看牌")
    _zha_row.add_child(_look_button)
    _look_button.pressed.connect(_on_look_pressed)
    _zha_reveal_button = _make_button("开牌")
    _zha_row.add_child(_zha_reveal_button)
    _zha_reveal_button.pressed.connect(_on_zha_reveal_pressed)
    _raise_button = _make_button("加注")
    _zha_row.add_child(_raise_button)
    _raise_button.pressed.connect(_on_raise_pressed)
    _raise_button.hide()
    _fold_button = _make_button("弃牌")
    _zha_row.add_child(_fold_button)
    _fold_button.pressed.connect(_on_fold_pressed)
    _zha_row.hide()

    _again_row = HBoxContainer.new()
    _again_row.alignment = BoxContainer.ALIGNMENT_CENTER
    add_child(_again_row)
    _again_row.anchor_right = 1.0
    _again_row.anchor_top = 1.0
    _again_row.anchor_bottom = 1.0
    _again_row.offset_top = -140.0
    _again_row.offset_bottom = -84.0
    _again_button = _make_button("再来一局")
    _again_row.add_child(_again_button)
    _again_button.pressed.connect(_on_again_pressed)
    _again_row.hide()

    _hint_label = _add_label(
        self, "A 可算 1 或 11 · 庄家不足 17 点必须要牌", 12, C_IRON_LIGHT
    )
    _hint_label.anchor_right = 1.0
    _hint_label.anchor_top = 1.0
    _hint_label.anchor_bottom = 1.0
    _hint_label.offset_top = -40.0
    _hint_label.offset_bottom = -14.0
    _hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_nameplate(_name: String, _tag: String, _plate_size: Vector2)-> Control:
    var _root: Control = Control.new()
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.custom_minimum_size = _plate_size
    var _base: ColorRect = _add_color_rect(
        _root, Rect2(0.0, 0.0, _plate_size.x, _plate_size.y), C_PARCHMENT_LIGHT
    )
    _base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _add_border_rails(_root, _plate_size, C_OUTLINE, 2.0)
    _add_color_rect(_root, Rect2(6.0, _plate_size.y - 10.0, 10.0, 4.0), C_WOOD_LIGHT)
    _add_color_rect(
        _root, Rect2(_plate_size.x - 18.0, 6.0, 12.0, 4.0), C_WOOD_LIGHT
    )

    var _name_label: Label = _add_label(_root, _name, 16, C_OUTLINE)
    _name_label.offset_left = 8.0
    _name_label.offset_top = 8.0
    _name_label.offset_right = _plate_size.x - 8.0
    _name_label.offset_bottom = 48.0
    _name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    var _tag_label: Label = _add_label(_root, _tag, 12, C_LEATHER_DARK)
    _tag_label.anchor_right = 1.0
    _tag_label.anchor_bottom = 1.0
    _tag_label.offset_left = -60.0
    _tag_label.offset_top = -24.0
    _tag_label.offset_right = -8.0
    _tag_label.offset_bottom = -4.0
    _tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    return _root


func _add_iron_corner(_parent: Control, _position: Vector2)-> void:
    _add_color_rect(_parent, Rect2(_position.x, _position.y, 32.0, 32.0), C_OUTLINE)
    _add_color_rect(
        _parent, Rect2(_position.x + 2.0, _position.y + 2.0, 28.0, 28.0), C_IRON
    )
    _add_color_rect(
        _parent, Rect2(_position.x + 2.0, _position.y + 2.0, 28.0, 4.0), C_IRON_LIGHT
    )
    _add_color_rect(
        _parent, Rect2(_position.x + 2.0, _position.y + 2.0, 4.0, 28.0), C_IRON_LIGHT
    )
    _add_color_rect(
        _parent, Rect2(_position.x + 12.0, _position.y + 12.0, 8.0, 8.0), C_DARK
    )


func _add_border_rails(
    _parent: Control, _size: Vector2, _color: Color, _thickness: float
)-> void:
    _add_color_rect(_parent, Rect2(0.0, 0.0, _size.x, _thickness), _color)
    _add_color_rect(
        _parent, Rect2(0.0, _size.y - _thickness, _size.x, _thickness), _color
    )
    _add_color_rect(_parent, Rect2(0.0, 0.0, _thickness, _size.y), _color)
    _add_color_rect(
        _parent, Rect2(_size.x - _thickness, 0.0, _thickness, _size.y), _color
    )


func _add_color_rect(
    _parent: Control, _rect: Rect2, _color: Color
)-> ColorRect:
    var _node: ColorRect = ColorRect.new()
    _node.color = _color
    _node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _parent.add_child(_node)
    _node.position = _rect.position
    _node.size = _rect.size
    return _node


func _add_label(
    _parent: Control, _text: String, _font_size: int, _color: Color
)-> Label:
    var _label: Label = Label.new()
    _label.text = _text
    _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _label.add_theme_font_size_override("font_size", _font_size)
    _label.add_theme_color_override("font_color", _color)
    _label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _parent.add_child(_label)
    return _label


func _make_button(_content: String)-> CommonButton:
    var _button: CommonButton = BUTTON_SCENE.instantiate()
    _button.content = _content
    _button.custom_minimum_size = Vector2(256.0, 56.0)
    _button.size = Vector2(256.0, 56.0)
    var _name_node: Label = _button.get_node("Name")
    _name_node.add_theme_font_size_override("font_size", 16)
    _button_skins[_button] = {
        "normal": _button.texture_normal,
        "pressed": _button.texture_pressed,
        "hover": _button.texture_hover,
        "disabled": _button.texture_disabled,
    }
    return _button


func _apply_skin(_button: CommonButton, _disabled: bool)-> void:
    if not _button_skins.has(_button):
        return
    var _skin: Dictionary = _button_skins[_button]
    var _name_node: Label = _button.get_node("Name")
    if _disabled:
        var _gray: ImageTexture = _get_gray_texture()
        _button.texture_normal = _gray
        _button.texture_pressed = _gray
        _button.texture_hover = _gray
        _button.texture_disabled = _gray
        _name_node.add_theme_color_override("font_color", C_IRON_LIGHT)
    else:
        _button.texture_normal = _skin.normal
        _button.texture_pressed = _skin.pressed
        _button.texture_hover = _skin.hover
        _button.texture_disabled = _skin.disabled
        _name_node.add_theme_color_override("font_color", Color.WHITE)


func _get_gray_texture()-> ImageTexture:
    if _gray_texture != null:
        return _gray_texture
    var _image: Image = Image.create(256, 56, false, Image.FORMAT_RGBA8)
    _image.fill(C_DARK)
    _image.fill_rect(Rect2i(0, 0, 256, 4), C_OUTLINE)
    _image.fill_rect(Rect2i(0, 52, 256, 4), C_OUTLINE)
    _image.fill_rect(Rect2i(0, 0, 4, 56), C_OUTLINE)
    _image.fill_rect(Rect2i(252, 0, 4, 56), C_OUTLINE)
    _image.fill_rect(Rect2i(4, 4, 248, 4), C_IRON_DARK)
    _image.fill_rect(Rect2i(4, 4, 4, 48), C_IRON_DARK)
    _image.fill_rect(Rect2i(4, 48, 248, 4), C_OUTLINE)
    _image.fill_rect(Rect2i(248, 4, 4, 48), C_OUTLINE)
    for _y in range(12, 44, 8):
        for _x in range(12, 244, 8):
            if((_x + _y) / 8) % 2 == 0:
                _image.fill_rect(Rect2i(_x, _y, 2, 2), C_IRON_DARK)
    _gray_texture = ImageTexture.create_from_image(_image)
    return _gray_texture


func _on_bet_pressed(_index: int)-> void:
    if _flow != FLOW.BETTING:
        return
    var _amount: int = int(BET_AMOUNTS[_index])
    if WSData.get_player_money() < _amount:
        _set_result("德里不足 %d，押不了这一档。" % _amount, C_RED)
        return
    if not WSData.update_money(- _amount, true):
        _set_result("德里不足 %d，押不了这一档。" % _amount, C_RED)
        _update_bet_buttons()
        return
    _bet = _amount
    _refresh_money()
    if _mode == MODE_HIGH_CARD:
        _start_high_card_round()
    elif _mode == MODE_ZHA_JIN_HUA:
        _start_zha_jin_hua_round()
    else:
        _start_round()


func _start_round()-> void:
    _round_serial += 1
    _deck = RULES.shuffle_deck(RULES.build_deck())
    _player_cards.clear()
    _dealer_cards.clear()
    _dealer_hole_hidden = true
    _action_locked = false
    _player_cards.append(_deck.pop_back())
    _dealer_cards.append(_deck.pop_back())
    _player_cards.append(_deck.pop_back())
    _dealer_cards.append(_deck.pop_back())
    _render_player_cards()
    _render_dealer_cards()
    _bet_row.hide()
    _again_row.hide()
    _flow = FLOW.PLAYER_TURN
    _action_row.show()
    _update_action_buttons()
    _update_status()
    _refresh_money()
    var _value: int = RULES.hand_value(_player_cards)
    if _value > 21:
        _set_result("爆牌！", C_RED)
        _settle()
        return
    if _value == 21:
        _set_result("二十一点，自动停牌。", C_GOLD)
        _start_dealer_turn()
        return
    _set_result("要牌还是停牌？", C_PARCHMENT_LIGHT)


func _start_high_card_round()-> void:
    _round_serial += 1
    _deck = RULES.shuffle_deck(RULES.build_deck())
    _player_cards.clear()
    _dealer_cards.clear()
    _player_cards.append(_deck.pop_back())
    _dealer_cards.append(_deck.pop_back())
    _dealer_hole_hidden = true
    _player_revealed = false
    _action_locked = false
    _render_player_cards()
    _render_dealer_cards()
    _bet_row.hide()
    _again_row.hide()
    _high_row.show()
    _flow = FLOW.PLAYER_TURN
    _update_reveal_button()
    _update_status()
    _refresh_money()
    _set_result("点开牌，比点数。", C_PARCHMENT_LIGHT)


func _on_reveal_pressed()-> void:
    if _mode != MODE_HIGH_CARD:
        return
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    _action_locked = true
    _player_revealed = true
    _dealer_hole_hidden = false
    _render_player_cards()
    _render_dealer_cards()
    _update_status()
    _settle_high_card()


func _settle_high_card()-> void:
    _flow = FLOW.SETTLED
    _action_locked = true
    _high_row.hide()
    var _player_rank: int = int(_player_cards[0]["rank"])
    var _dealer_rank: int = int(_dealer_cards[0]["rank"])
    var _result: String = HIGH_CARD_RULES.outcome(_player_rank, _dealer_rank)
    var _bet_amount: int = _bet
    _bet = 0
    var _player_label: String = HIGH_CARD_RULES.rank_label(_player_rank)
    var _dealer_label: String = HIGH_CARD_RULES.rank_label(_dealer_rank)
    if _result == HIGH_CARD_RULES.OUTCOME_WIN:
        WSData.update_money(_bet_amount * 2, true)
        _set_result(
            "你 %s 对赌狗 %s，你赢 %d 德里。" % [_player_label, _dealer_label, _bet_amount],
            C_OUTLINE
        )
    elif _result == HIGH_CARD_RULES.OUTCOME_PUSH:
        WSData.update_money(_bet_amount, true)
        _set_result("都是 %s，平局退本金。" % _player_label, C_WOOD_DARK)
    else:
        _set_result(
            "你 %s 对赌狗 %s，输了 %d 德里。" % [_player_label, _dealer_label, _bet_amount],
            C_RED
        )
    _refresh_money()
    _again_row.show()


func _start_zha_jin_hua_round()-> void:
    _round_serial += 1
    _deck = RULES.shuffle_deck(RULES.build_deck())
    _player_cards.clear()
    _dealer_cards.clear()
    for _index in range(3):
        _player_cards.append(_deck.pop_back())
        _dealer_cards.append(_deck.pop_back())
    _dealer_hole_hidden = true
    _player_revealed = false
    _zha_raise_paid = false
    _action_locked = false
    _render_player_cards()
    _render_dealer_cards()
    _bet_row.hide()
    _again_row.hide()
    _zha_row.show()
    _look_button.show()
    _zha_reveal_button.show()
    _raise_button.hide()
    _fold_button.show()
    _flow = FLOW.PLAYER_TURN
    _update_zha_buttons()
    _update_status()
    _refresh_money()
    _set_result("闷牌，看牌或直接开牌。", C_PARCHMENT_LIGHT)


func _on_look_pressed()-> void:
    if _mode != MODE_ZHA_JIN_HUA:
        return
    if _flow != FLOW.PLAYER_TURN or _action_locked or _player_revealed:
        return
    _player_revealed = true
    _render_player_cards()
    _update_status()
    _look_button.hide()
    _raise_button.show()
    _update_zha_buttons()
    _set_result("看过牌了：可以开牌、加注或弃牌。", C_PARCHMENT_LIGHT)


func _on_zha_reveal_pressed()-> void:
    if _mode != MODE_ZHA_JIN_HUA:
        return
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    _action_locked = true
    _reveal_zha_hands()


func _on_raise_pressed()-> void:
    if _mode != MODE_ZHA_JIN_HUA:
        return
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    if not _player_revealed or _zha_raise_paid:
        return
    if WSData.get_player_money() < _bet:
        _set_result("德里不够加注。", C_RED)
        return
    if not WSData.update_money(- _bet, true):
        _set_result("德里不够加注。", C_RED)
        return
    _zha_raise_paid = true
    _action_locked = true
    _refresh_money()
    _reveal_zha_hands()


func _on_fold_pressed()-> void:
    if _mode != MODE_ZHA_JIN_HUA:
        return
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    _flow = FLOW.SETTLED
    _action_locked = true
    var _lost_amount: int = _bet
    _bet = 0
    _zha_row.hide()
    _update_status()
    _set_result("弃牌，%d 德里归赌狗。" % _lost_amount, C_RED)
    _refresh_money()
    _again_row.show()


func _reveal_zha_hands()-> void:
    _dealer_hole_hidden = false
    _player_revealed = true
    _render_player_cards()
    _render_dealer_cards()
    _update_status()
    _settle_zha_jin_hua()


func _settle_zha_jin_hua()-> void:
    _flow = FLOW.SETTLED
    _action_locked = true
    _zha_row.hide()
    var _total_bet: int = _bet
    if _zha_raise_paid:
        _total_bet = _bet * 2
    _bet = 0
    var _player_hand: Dictionary = ZHA_RULES.evaluate(_player_cards)
    var _dealer_hand: Dictionary = ZHA_RULES.evaluate(_dealer_cards)
    var _result: String = ZHA_RULES.compare(_player_hand, _dealer_hand)
    var _player_name: String = str(_player_hand.get("name", ""))
    var _dealer_name: String = str(_dealer_hand.get("name", ""))
    if _result == ZHA_RULES.OUTCOME_WIN:
        WSData.update_money(_total_bet * 2, true)
        _set_result(
            "你：%s · 赌狗：%s —— 你赢 %d 德里。" % [_player_name, _dealer_name, _total_bet],
            C_OUTLINE
        )
    elif _result == ZHA_RULES.OUTCOME_PUSH:
        WSData.update_money(_total_bet, true)
        _set_result(
            "你：%s · 赌狗：%s —— 平局，退回 %d 德里。" % [_player_name, _dealer_name, _total_bet],
            C_WOOD_DARK
        )
    else:
        _set_result(
            "你：%s · 赌狗：%s —— 你输 %d 德里。" % [_player_name, _dealer_name, _total_bet],
            C_RED
        )
    _refresh_money()
    _again_row.show()


func _update_reveal_button()-> void:
    var _can_reveal: bool = _flow == FLOW.PLAYER_TURN and not _action_locked
    _reveal_button.disabled = not _can_reveal
    _apply_skin(_reveal_button, not _can_reveal)


func _update_zha_buttons()-> void:
    var _can_act: bool = _flow == FLOW.PLAYER_TURN and not _action_locked
    _look_button.disabled = not _can_act or _player_revealed
    _apply_skin(_look_button, _look_button.disabled)
    _zha_reveal_button.disabled = not _can_act
    _apply_skin(_zha_reveal_button, not _can_act)
    var _can_raise: bool = _can_act and _player_revealed and not _zha_raise_paid \
    and WSData.get_player_money() >= _bet
    _raise_button.disabled = not _can_raise
    _apply_skin(_raise_button, not _can_raise)
    _fold_button.disabled = not _can_act
    _apply_skin(_fold_button, not _can_act)


func _on_hit_pressed()-> void:
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    _action_locked = true
    _update_action_buttons()
    var _serial: int = _round_serial
    _player_cards.append(_deck.pop_back())
    _render_player_cards()
    _update_status()
    var _value: int = RULES.hand_value(_player_cards)
    if _value > 21:
        _set_result("爆牌！", C_RED)
        await get_tree().create_timer(0.25).timeout
        if _serial != _round_serial or not visible:
            return
        _settle()
        return
    if _value == 21:
        _set_result("二十一点，自动停牌。", C_GOLD)
        await get_tree().create_timer(0.25).timeout
        if _serial != _round_serial or not visible:
            return
        _start_dealer_turn()
        return
    _set_result("要牌还是停牌？", C_PARCHMENT_LIGHT)
    await get_tree().create_timer(0.18).timeout
    if _serial != _round_serial or not visible or _flow != FLOW.PLAYER_TURN:
        return
    _action_locked = false
    _update_action_buttons()


func _on_stand_pressed()-> void:
    if _flow != FLOW.PLAYER_TURN or _action_locked:
        return
    _start_dealer_turn()


func _start_dealer_turn()-> void:
    if _flow == FLOW.SETTLED:
        return
    _flow = FLOW.DEALER_TURN
    _dealer_hole_hidden = false
    _action_locked = true
    _render_dealer_cards()
    _update_status()
    _update_action_buttons()
    _set_result("赌狗翻开暗牌……", C_PARCHMENT_LIGHT)
    _dealer_timer.start(0.35)


func _on_dealer_timer_timeout()-> void:
    if _flow != FLOW.DEALER_TURN or not visible:
        return
    if RULES.dealer_should_hit(_dealer_cards):
        _dealer_cards.append(_deck.pop_back())
        _render_dealer_cards()
        _update_status()
        _dealer_timer.start(0.35)
        return
    _settle()


func _settle()-> void:
    _flow = FLOW.SETTLED
    _action_locked = true
    _dealer_timer.stop()
    _dealer_hole_hidden = false
    _render_dealer_cards()
    _update_status()
    var _player_value: int = RULES.hand_value(_player_cards)
    var _dealer_value: int = RULES.hand_value(_dealer_cards)
    var _result: String = RULES.outcome(_player_value, _dealer_value)
    var _bet_amount: int = _bet
    _bet = 0
    if _result == RULES.OUTCOME_PLAYER_BUST:
        _set_result("爆牌 %d 点，输了 %d 德里。" % [_player_value, _bet_amount], C_RED)
    elif _result == RULES.OUTCOME_DEALER_BUST:
        WSData.update_money(_bet_amount * 2, true)
        _set_result("赌狗爆牌！你赢 %d 德里。" % _bet_amount, C_OUTLINE)
    elif _result == RULES.OUTCOME_WIN:
        WSData.update_money(_bet_amount * 2, true)
        _set_result("你赢了！净赚 %d 德里。" % _bet_amount, C_OUTLINE)
    elif _result == RULES.OUTCOME_PUSH:
        WSData.update_money(_bet_amount, true)
        _set_result("平局，退回本金。", C_WOOD_DARK)
    else:
        _set_result("你输了，%d 德里归赌狗。" % _bet_amount, C_RED)
    _refresh_money()
    _action_row.hide()
    _bet_row.hide()
    _again_row.show()


func _on_again_pressed()-> void:
    if _flow != FLOW.SETTLED:
        return
    _round_serial += 1
    _clear_table()
    _flow = FLOW.BETTING
    _bet = 0
    _action_locked = false
    _dealer_hole_hidden = true
    _player_revealed = false
    _zha_raise_paid = false
    _again_row.hide()
    _action_row.hide()
    _high_row.hide()
    _zha_row.hide()
    _bet_row.show()
    _refresh_money()
    _update_status()
    _set_result("押一注，开始新一局。", C_PARCHMENT_LIGHT)
    _update_bet_buttons()


func _on_close_pressed()-> void:
    _round_serial += 1
    _dealer_timer.stop()
    if _mode == MODE_HIGH_CARD:
        if _flow == FLOW.PLAYER_TURN and _bet > 0:
            WSData.update_money(_bet, true)
        _bet = 0
    elif _mode == MODE_ZHA_JIN_HUA:
        if _flow == FLOW.PLAYER_TURN and _bet > 0:
            var _total_bet: int = _bet
            if _zha_raise_paid:
                _total_bet = _bet * 2
            WSData.update_money(_total_bet, true)
        _bet = 0
    else:
        # CARD-A: 关界面不退款，防刷钱（原版 PLAYER_TURN 与 DEALER_TURN 都全额退）
        # 21点开局即 PLAYER_TURN 且玩家两张+庄家明牌已渲染, 炸金花 _on_look_pressed 也不改 _flow,
        # 所以 PLAYER_TURN 阶段信息已暴露——牌差关界面保本、牌好继续, 期望值恒为正。
        # 改为：PLAYER_TURN 也不再退款(下注即已扣款, 关界面视为弃注)。
        _bet = 0
    _flow = FLOW.SETTLED
    _action_locked = true
    hide()
    close_page_sign.emit()


func _update_bet_buttons()-> void:
    var _money: int = WSData.get_player_money()
    var _enabled_count: int = 0
    for _index in range(_bet_buttons.size()):
        var _button: CommonButton = _bet_buttons[_index]
        var _enabled: bool = _money >= int(BET_AMOUNTS[_index])
        _button.disabled = not _enabled
        _apply_skin(_button, not _enabled)
        if _enabled:
            _enabled_count += 1
    if _bet_row.visible and _enabled_count == 0:
        _set_result("德里不足 50，押不了注。", C_RED)


func _update_action_buttons()-> void:
    var _can_act: bool = _flow == FLOW.PLAYER_TURN and not _action_locked
    _hit_button.disabled = not _can_act
    _stand_button.disabled = not _can_act
    _apply_skin(_hit_button, not _can_act)
    _apply_skin(_stand_button, not _can_act)


func _update_status()-> void:
    if _mode == MODE_HIGH_CARD:
        _update_high_card_status()
        return
    if _mode == MODE_ZHA_JIN_HUA:
        _update_zha_status()
        return
    var _player_value: int = RULES.hand_value(_player_cards)
    var _dealer_value: int = RULES.hand_value(_dealer_cards)
    if _player_cards.is_empty():
        _player_status_label.text = "你"
    else:
        _player_status_label.text = "你 · %d 点" % _player_value

    if _dealer_cards.is_empty():
        _dealer_status_label.text = "赌狗"
    elif _dealer_hole_hidden:
        var _shown: Array = [_dealer_cards[0]]
        _dealer_status_label.text = "赌狗 · 明牌 %d 点" % RULES.hand_value(_shown)
    elif _dealer_value > 21:
        _dealer_status_label.text = "赌狗 · 爆牌（%d 点）" % _dealer_value
    else:
        _dealer_status_label.text = "赌狗 · %d 点" % _dealer_value


func _update_high_card_status()-> void:
    if _player_cards.is_empty():
        _player_status_label.text = "你"
    elif _player_revealed:
        _player_status_label.text = "你 · " + HIGH_CARD_RULES.rank_label(
            int(_player_cards[0]["rank"])
        )
    else:
        _player_status_label.text = "你 · 盖牌"

    if _dealer_cards.is_empty():
        _dealer_status_label.text = "赌狗"
    elif _dealer_hole_hidden:
        _dealer_status_label.text = "赌狗 · 盖牌"
    else:
        _dealer_status_label.text = "赌狗 · " + HIGH_CARD_RULES.rank_label(
            int(_dealer_cards[0]["rank"])
        )


func _update_zha_status()-> void:
    if _player_cards.is_empty():
        _player_status_label.text = "你"
    elif _player_revealed:
        _player_status_label.text = "你 · " + str(
            ZHA_RULES.evaluate(_player_cards).get("name", "")
        )
    else:
        _player_status_label.text = "你 · 闷牌"

    if _dealer_cards.is_empty():
        _dealer_status_label.text = "赌狗"
    elif _dealer_hole_hidden:
        _dealer_status_label.text = "赌狗 · 3 张盖牌"
    else:
        _dealer_status_label.text = "赌狗 · " + str(
            ZHA_RULES.evaluate(_dealer_cards).get("name", "")
        )


func _set_result(_text: String, _color: Color)-> void:
    _result_label.text = _text
    _result_label.add_theme_color_override("font_color", _color)


func _refresh_money()-> void:
    _money_label.text = "携带: %d 德里" % WSData.get_player_money()


func _clear_table()-> void:
    for _node: Control in _player_card_nodes:
        _node.queue_free()
    _player_card_nodes.clear()
    for _node: Control in _dealer_card_nodes:
        _node.queue_free()
    _dealer_card_nodes.clear()
    _player_cards.clear()
    _dealer_cards.clear()
    _deck.clear()


func _render_player_cards()-> void:
    if _mode == MODE_BLACKJACK:
        _rebuild_cards(_player_cards_root, _player_card_nodes, _player_cards, -1)
        return
    _rebuild_cards(
        _player_cards_root, _player_card_nodes, _player_cards,
        -1, not _player_revealed
    )


func _render_dealer_cards()-> void:
    if _mode == MODE_BLACKJACK:
        var _hidden_index: int = 1 if _dealer_hole_hidden else -1
        _rebuild_cards(_dealer_cards_root, _dealer_card_nodes, _dealer_cards, _hidden_index)
        return
    _rebuild_cards(
        _dealer_cards_root, _dealer_card_nodes, _dealer_cards,
        -1, _dealer_hole_hidden
    )


func _rebuild_cards(
    _root: Control, _nodes: Array, _cards: Array, _hidden_index: int,
    _hide_all: bool = false
)-> void:
    for _node: Control in _nodes:
        _node.queue_free()
    _nodes.clear()
    for _index in range(_cards.size()):
        var _view = CARD_VIEW.new()
        _root.add_child(_view)
        _view.setup(
            int(_cards[_index]["rank"]), int(_cards[_index]["suit"]),
            not _hide_all and _index != _hidden_index
        )
        _nodes.append(_view)
    _layout_cards(_root, _nodes)


func _layout_cards(_root: Control, _nodes: Array)-> void:
    if _nodes.is_empty():
        return
    var _total: float = _nodes.size() * 64.0 +(_nodes.size() - 1) * 8.0
    var _start: float =(_root.size.x - _total) * 0.5
    for _index in range(_nodes.size()):
        _nodes[_index].position = Vector2(_start + _index * 72.0, 0.0)


func _on_resized()-> void:
    _layout_cards(_dealer_cards_root, _dealer_card_nodes)
    _layout_cards(_player_cards_root, _player_card_nodes)