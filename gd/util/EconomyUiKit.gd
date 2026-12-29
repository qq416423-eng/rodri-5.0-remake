class_name EconomyUiKit
extends RefCounted

# 经营支柱各界面共用的多层级原生像素外观件。
# 全部取自游戏自带的差异化底板、按钮与图标，按语义分层避免单一贴图反复套壳造成视觉疲劳。

const FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/background_0004.png")
const PAPER_TEXTURE: Texture2D = preload("res://resource/baseUI/message_frame.png")
const PARCHMENT_CARD_TEXTURE: Texture2D = preload("res://resource/baseUI/content_background.png")
const DARK_FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/message_dark_frame.png")
const GREEN_FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/message_green_frame.png")
const RED_FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/message_red_frame.png")
const SLATE_TEXTURE: Texture2D = preload("res://resource/baseUI/background_0005.png")
const DEEP_SLATE_CARD_TEXTURE: Texture2D = preload("res://resource/interface/prop_card_background.png")
const WOOD_INSET_TEXTURE: Texture2D = preload("res://resource/interface/board_background.png")
const TITLE_BAR_TEXTURE: Texture2D = preload("res://resource/baseUI/title_background_nine.png")
const DASHED_LINE_TEXTURE: Texture2D = preload("res://resource/baseUI/dashed_line.png")

const BASE_BUTTON: PackedScene = preload("res://tscn/baseModule/BaseButton02.tscn")
const CLOSE_BUTTON: PackedScene = preload("res://tscn/baseModule/BorderButtonM.tscn")

const ICON_DIR: String = "res://resource/icon/smallIcon/"
const ECONOMY_ICON_DIR: String = "res://resource/icon/economy/"

const COLOR_TEXT: Color = Color(0.93, 0.90, 0.82, 1.0)
const COLOR_DARK_TEXT: Color = Color(0.243137, 0.152941, 0.137255, 1.0)
const COLOR_LIGHT_TEXT: Color = Color(0.98, 0.95, 0.88, 1.0)
const COLOR_DIM: Color = Color(0.68, 0.66, 0.60, 1.0)
const COLOR_ACCENT: Color = Color(0.95, 0.80, 0.38, 1.0)
const COLOR_GOOD: Color = Color(0.45, 0.80, 0.42, 1.0)
const COLOR_BAD: Color = Color(0.90, 0.36, 0.30, 1.0)

# 按钮语义变体（单屏内同类贴图严格控制在 3~4 次以内）
const BTN_LEGACY: String = "legacy"
const BTN_PRIMARY: String = "primary"
const BTN_GOLD: String = "gold"
const BTN_SLATE: String = "slate"
const BTN_INDIGO: String = "indigo"
const BTN_COMPACT_SELL: String = "compact_sell"
const BTN_COMPACT_BUY: String = "compact_buy"
const BTN_DANGER: String = "danger"
const BTN_TAB_ACTIVE: String = "tab_active"
const BTN_TAB_INACTIVE: String = "tab_inactive"

const BUTTON_NORMAL: Texture2D = preload("res://resource/baseUI/button_0001.png")
const BUTTON_HOVER: Texture2D = preload("res://resource/baseUI/button_0001_f.png")
const BUTTON_PRESSED: Texture2D = preload("res://resource/baseUI/button_0001_p.png")
const BUTTON_DISABLED: Texture2D = preload("res://resource/baseUI/button_0001_d.png")
const BUTTON_TEXT_COLOR: Color = Color(0.243137, 0.152941, 0.137255, 1.0)

const PRIMARY_NORMAL: Texture2D = preload("res://resource/button/sponsor_button.png")
const PRIMARY_HOVER: Texture2D = preload("res://resource/button/sponsor_button_f.png")
const PRIMARY_PRESSED: Texture2D = preload("res://resource/button/sponsor_button_p.png")

const GOLD_NORMAL: Texture2D = preload("res://resource/button/message_close_button.png")
const GOLD_HOVER: Texture2D = preload("res://resource/button/message_close_button_f.png")
const GOLD_PRESSED: Texture2D = preload("res://resource/button/message_close_button_p.png")

const SLATE_NORMAL: Texture2D = preload("res://resource/button/prisoner_button.png")
const SLATE_PRESSED: Texture2D = preload("res://resource/button/prisoner_button_p.png")

const INDIGO_NORMAL: Texture2D = preload("res://resource/button/prisoner_button_02.png")
const INDIGO_PRESSED: Texture2D = preload("res://resource/button/prisoner_button_p_02.png")

const COMPACT_SELL_NORMAL: Texture2D = preload("res://resource/baseUI/button/common_button2.png")
const COMPACT_SELL_HOVER: Texture2D = preload("res://resource/baseUI/button/common_button2_f.png")
const COMPACT_SELL_PRESSED: Texture2D = preload("res://resource/baseUI/button/common_button2_p.png")

const COMPACT_BUY_NORMAL: Texture2D = preload("res://resource/baseUI/button/common_button3.png")
const COMPACT_BUY_HOVER: Texture2D = preload("res://resource/baseUI/button/common_button3_f.png")
const COMPACT_BUY_PRESSED: Texture2D = preload("res://resource/baseUI/button/common_button3_p.png")

const TAB_ACTIVE_LEFT: Texture2D = preload("res://resource/button/goods_category_button/common_choose_left_button.png")
const TAB_ACTIVE_MID: Texture2D = preload("res://resource/button/goods_category_button/common_choose_mid_button.png")
const TAB_ACTIVE_RIGHT: Texture2D = preload("res://resource/button/goods_category_button/common_choose_right_button.png")
const TAB_INACTIVE_LEFT: Texture2D = preload("res://resource/button/goods_category_button/common_unchoose_left_button.png")
const TAB_INACTIVE_MID: Texture2D = preload("res://resource/button/goods_category_button/common_unchoose_mid_button.png")
const TAB_INACTIVE_RIGHT: Texture2D = preload("res://resource/button/goods_category_button/common_unchoose_right_button.png")


# 棕色皮框 + 深色内底（主外窗）
static func frame_style(_content_margin: float = 24.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = FRAME_TEXTURE
    _style.set_texture_margin_all(28.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 棕皮九宫格标题条
static func title_bar_style(_content_margin_h: float = 14.0, _content_margin_v: float = 6.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = TITLE_BAR_TEXTURE
    _style.texture_margin_left = 18.0
    _style.texture_margin_right = 18.0
    _style.texture_margin_top = 8.0
    _style.texture_margin_bottom = 8.0
    _style.content_margin_left = _content_margin_h
    _style.content_margin_right = _content_margin_h
    _style.content_margin_top = _content_margin_v
    _style.content_margin_bottom = _content_margin_v
    return _style


# 米色纸条（告示、见闻条）
static func paper_style(_content_margin: float = 12.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = PAPER_TEXTURE
    _style.texture_margin_left = 28.0
    _style.texture_margin_right = 28.0
    _style.texture_margin_top = 10.0
    _style.texture_margin_bottom = 10.0
    _style.set_content_margin_all(_content_margin)
    return _style


# 暖米黄羊皮纸卡片（悬赏/收购委托卡）
static func parchment_card_style(_content_margin: float = 12.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = PARCHMENT_CARD_TEXTURE
    _style.set_texture_margin_all(18.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 深色小框（追踪面板这类贴在地图上的小窗）
static func dark_frame_style(_content_margin: float = 12.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = DARK_FRAME_TEXTURE
    _style.texture_margin_left = 40.0
    _style.texture_margin_right = 40.0
    _style.texture_margin_top = 10.0
    _style.texture_margin_bottom = 12.0
    _style.set_content_margin_all(_content_margin)
    return _style


# 翠绿状态胶囊底板
static func green_frame_style(_content_margin: float = 8.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = GREEN_FRAME_TEXTURE
    _style.texture_margin_left = 24.0
    _style.texture_margin_right = 24.0
    _style.texture_margin_top = 8.0
    _style.texture_margin_bottom = 10.0
    _style.set_content_margin_all(_content_margin)
    return _style


# 石板灰底（常规信息卡片）
static func slate_style(_content_margin: float = 10.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = SLATE_TEXTURE
    _style.set_texture_margin_all(20.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 深石板卡片底（报价卡片、商品详情）
static func deep_slate_card_style(_content_margin: float = 12.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = DEEP_SLATE_CARD_TEXTURE
    _style.set_texture_margin_all(20.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 浅木纹内嵌底板（抽屉区、数据槽、子菜单隔离框）
static func wood_inset_style(_content_margin: float = 12.0) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = WOOD_INSET_TEXTURE
    _style.set_texture_margin_all(12.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 像素虚线分隔线
static func make_divider(_height: float = 4.0) -> TextureRect:
    var _line := TextureRect.new()
    _line.texture = DASHED_LINE_TEXTURE
    _line.custom_minimum_size = Vector2(0.0, _height)
    _line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _line.stretch_mode = TextureRect.STRETCH_TILE
    _line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _line.modulate = Color(0.78, 0.67, 0.54, 0.55)
    _line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return _line


# 原生按钮（米色圆角）。点它会走游戏自己的音效和冷却
static func make_button(_text: String, _min_size: Vector2 = Vector2(72, 40)) -> Button:
    var _button: Button = BASE_BUTTON.instantiate()
    _button.text = _text
    _button.custom_minimum_size = _min_size
    _button.focus_mode = Control.FOCUS_NONE
    return _button


# 语义分层像素按钮（默认横向紧凑不拉伸，彻底杜绝 1000px 通栏巨条与单一贴图反复套壳）
static func make_variant_button(
    _text: String,
    _variant: String = BTN_PRIMARY,
    _min_size: Vector2 = Vector2(96, 40),
    _icon: Texture2D = null,
    _tab_pos: String = "mid"
) -> Button:
    var _button: Button = BASE_BUTTON.instantiate()
    _button.text = _text
    _button.custom_minimum_size = _min_size
    _button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    _button.focus_mode = Control.FOCUS_NONE
    apply_button_variant(_button, _variant, _tab_pos)
    if _icon != null:
        _button.icon = _icon
        _button.expand_icon = true
        _button.add_theme_constant_override("icon_max_width", 22)
    return _button


# 原生关闭按钮（带 X 图标）
static func make_close_button() -> CommonButton:
    var _button: CommonButton = CLOSE_BUTTON.instantiate()
    _button.name = "CloseButton"
    return _button


# 经营支柱自己的图标，没有就返回 null
static func economy_icon(_name: String) -> Texture2D:
    var _path: String = ECONOMY_ICON_DIR + _name + ".png"
    if ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


# 游戏自带的小图标
static func small_icon(_name: String) -> Texture2D:
    var _path: String = ICON_DIR + _name + ".png"
    if ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


# 优先用经营支柱自己的图标，没有就用游戏自带的小图标，都没有返回 null
static func icon(_economy_name: String, _small_name: String) -> Texture2D:
    var _texture: Texture2D = economy_icon(_economy_name)
    if _texture == null:
        _texture = small_icon(_small_name)
    return _texture


# 图标控件：按整数倍放大，像素不糊
static func make_icon(_texture: Texture2D, _size: Vector2) -> TextureRect:
    var _rect := TextureRect.new()
    _rect.texture = _texture
    _rect.custom_minimum_size = _size
    _rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return _rect


static func _make_tex_style(
    _texture: Texture2D,
    _ml: float,
    _mt: float,
    _mr: float,
    _mb: float,
    _pad_h: float = 10.0,
    _pad_v: float = 6.0,
    _tint: Color = Color.WHITE
) -> StyleBoxTexture:
    var _style := StyleBoxTexture.new()
    _style.texture = _texture
    _style.texture_margin_left = _ml
    _style.texture_margin_top = _mt
    _style.texture_margin_right = _mr
    _style.texture_margin_bottom = _mb
    _style.content_margin_left = _pad_h
    _style.content_margin_right = _pad_h
    _style.content_margin_top = _pad_v
    _style.content_margin_bottom = _pad_v
    _style.modulate_color = _tint
    return _style


static func _button_style(_texture: Texture2D) -> StyleBoxTexture:
    return _make_tex_style(_texture, 14.0, 14.0, 14.0, 16.0, 8.0, 6.0)


# 把场景里已有的普通按钮换成原生按钮的样子（向后兼容旧调用）
static func apply_button_style(_button: Button) -> void:
    apply_button_variant(_button, BTN_LEGACY)


static func apply_button_variant(_button: Button, _variant: String, _tab_pos: String = "mid") -> void:
    if _button == null:
        return
    var _normal: StyleBoxTexture
    var _hover: StyleBoxTexture
    var _pressed: StyleBoxTexture
    var _disabled: StyleBoxTexture
    var _font_color: Color = COLOR_DARK_TEXT
    var _disabled_color: Color = Color(0.55, 0.52, 0.48, 0.85)

    match _variant:
        BTN_PRIMARY:
            _normal = _make_tex_style(PRIMARY_NORMAL, 12.0, 10.0, 12.0, 12.0, 12.0, 6.0)
            _hover = _make_tex_style(PRIMARY_HOVER, 12.0, 10.0, 12.0, 12.0, 12.0, 6.0)
            _pressed = _make_tex_style(PRIMARY_PRESSED, 12.0, 10.0, 12.0, 12.0, 12.0, 6.0)
            _disabled = _make_tex_style(PRIMARY_NORMAL, 12.0, 10.0, 12.0, 12.0, 12.0, 6.0, Color(0.65, 0.65, 0.65, 0.85))
            _font_color = COLOR_LIGHT_TEXT
        BTN_GOLD:
            _normal = _make_tex_style(GOLD_NORMAL, 12.0, 8.0, 12.0, 10.0, 12.0, 6.0)
            _hover = _make_tex_style(GOLD_HOVER, 12.0, 8.0, 12.0, 10.0, 12.0, 6.0)
            _pressed = _make_tex_style(GOLD_PRESSED, 12.0, 8.0, 12.0, 10.0, 12.0, 6.0)
            _disabled = _make_tex_style(GOLD_NORMAL, 12.0, 8.0, 12.0, 10.0, 12.0, 6.0, Color(0.7, 0.7, 0.7, 0.85))
            _font_color = COLOR_DARK_TEXT
        BTN_SLATE:
            _normal = _make_tex_style(SLATE_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.96, 0.92, 0.86, 1.0))
            _hover = _make_tex_style(SLATE_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(1.08, 1.03, 0.96, 1.0))
            _pressed = _make_tex_style(SLATE_PRESSED, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.92, 0.88, 0.82, 1.0))
            _disabled = _make_tex_style(SLATE_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.62, 0.58, 0.54, 0.85))
            _font_color = COLOR_LIGHT_TEXT
        BTN_INDIGO:
            _normal = _make_tex_style(INDIGO_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.92, 0.88, 0.82, 1.0))
            _hover = _make_tex_style(INDIGO_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(1.04, 1.00, 0.94, 1.0))
            _pressed = _make_tex_style(INDIGO_PRESSED, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.86, 0.82, 0.76, 1.0))
            _disabled = _make_tex_style(INDIGO_NORMAL, 16.0, 14.0, 16.0, 16.0, 12.0, 6.0, Color(0.58, 0.55, 0.52, 0.85))
            _font_color = COLOR_LIGHT_TEXT
        BTN_COMPACT_SELL:
            _normal = _make_tex_style(COMPACT_SELL_NORMAL, 8.0, 6.0, 8.0, 8.0, 10.0, 5.0)
            _hover = _make_tex_style(COMPACT_SELL_HOVER, 8.0, 6.0, 8.0, 8.0, 10.0, 5.0)
            _pressed = _make_tex_style(COMPACT_SELL_PRESSED, 8.0, 6.0, 8.0, 8.0, 10.0, 5.0)
            _disabled = _make_tex_style(COMPACT_SELL_NORMAL, 8.0, 6.0, 8.0, 8.0, 10.0, 5.0, Color(0.68, 0.68, 0.68, 0.85))
            _font_color = COLOR_DARK_TEXT
        BTN_COMPACT_BUY:
            _normal = _make_tex_style(COMPACT_BUY_NORMAL, 7.0, 5.0, 7.0, 6.0, 10.0, 5.0, Color(0.36, 0.50, 0.34, 1.0))
            _hover = _make_tex_style(COMPACT_BUY_HOVER, 7.0, 5.0, 7.0, 6.0, 10.0, 5.0, Color(0.43, 0.58, 0.40, 1.0))
            _pressed = _make_tex_style(COMPACT_BUY_PRESSED, 7.0, 5.0, 7.0, 6.0, 10.0, 5.0, Color(0.28, 0.41, 0.27, 1.0))
            _disabled = _make_tex_style(COMPACT_BUY_NORMAL, 7.0, 5.0, 7.0, 6.0, 10.0, 5.0, Color(0.46, 0.48, 0.44, 0.85))
            _font_color = COLOR_LIGHT_TEXT
        BTN_DANGER:
            _normal = _make_tex_style(RED_FRAME_TEXTURE, 22.0, 8.0, 22.0, 10.0, 12.0, 6.0, Color(0.76, 0.56, 0.54, 1.0))
            _hover = _make_tex_style(RED_FRAME_TEXTURE, 22.0, 8.0, 22.0, 10.0, 12.0, 6.0, Color(0.88, 0.66, 0.64, 1.0))
            _pressed = _make_tex_style(RED_FRAME_TEXTURE, 22.0, 8.0, 22.0, 10.0, 12.0, 6.0, Color(0.64, 0.46, 0.44, 1.0))
            _disabled = _make_tex_style(RED_FRAME_TEXTURE, 22.0, 8.0, 22.0, 10.0, 12.0, 6.0, Color(0.52, 0.46, 0.46, 0.85))
            _font_color = COLOR_LIGHT_TEXT
        BTN_TAB_ACTIVE:
            var _tex: Texture2D = TAB_ACTIVE_LEFT if _tab_pos == "left" else (TAB_ACTIVE_RIGHT if _tab_pos == "right" else TAB_ACTIVE_MID)
            _normal = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0)
            _hover = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0, Color(1.08, 1.08, 1.1, 1.0))
            _pressed = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0, Color(0.92, 0.92, 0.95, 1.0))
            _disabled = _normal
            _font_color = COLOR_ACCENT
        BTN_TAB_INACTIVE:
            var _tex: Texture2D = TAB_INACTIVE_LEFT if _tab_pos == "left" else (TAB_INACTIVE_RIGHT if _tab_pos == "right" else TAB_INACTIVE_MID)
            _normal = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0)
            _hover = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0, Color(1.18, 1.18, 1.22, 1.0))
            _pressed = _make_tex_style(_tex, 12.0, 10.0, 12.0, 10.0, 14.0, 6.0, Color(0.90, 0.90, 0.92, 1.0))
            _disabled = _normal
            _font_color = COLOR_TEXT
        _:
            _normal = _button_style(BUTTON_NORMAL)
            _hover = _button_style(BUTTON_HOVER)
            _pressed = _button_style(BUTTON_PRESSED)
            _disabled = _button_style(BUTTON_DISABLED)
            _font_color = BUTTON_TEXT_COLOR

    _button.add_theme_stylebox_override("normal", _normal)
    _button.add_theme_stylebox_override("hover", _hover)
    _button.add_theme_stylebox_override("pressed", _pressed)
    _button.add_theme_stylebox_override("disabled", _disabled)
    _button.add_theme_stylebox_override("focus", _hover)
    for _name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
        _button.add_theme_color_override(_name, _font_color)
    _button.add_theme_color_override("font_disabled_color", _disabled_color)
    _button.focus_mode = Control.FOCUS_NONE


static func make_guide_strip(
    badge_text: String,
    title_text: String,
    hint_text: String,
    action_text: String,
    on_action: Callable,
    is_folded: bool,
    on_toggle_fold: Callable
) -> PanelContainer:
    var _wrap := PanelContainer.new()
    _wrap.name = "GuideStrip"
    _wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _wrap.add_theme_stylebox_override("panel", parchment_card_style(10.0) if not is_folded else wood_inset_style(8.0))

    var _row := HBoxContainer.new()
    _row.add_theme_constant_override("separation", 10)
    _row.alignment = BoxContainer.ALIGNMENT_CENTER
    _wrap.add_child(_row)

    var _badge := PanelContainer.new()
    _badge.add_theme_stylebox_override("panel", title_bar_style(8.0, 3.0))
    _badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var _badge_lbl := Label.new()
    _badge_lbl.text = badge_text
    _badge_lbl.add_theme_font_size_override("font_size", 13)
    _badge_lbl.add_theme_color_override("font_color", COLOR_ACCENT)
    _badge.add_child(_badge_lbl)
    _row.add_child(_badge)

    var _text_col := VBoxContainer.new()
    _text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _text_col.add_theme_constant_override("separation", 2)
    _row.add_child(_text_col)

    var _title := Label.new()
    _title.text = title_text
    _title.add_theme_font_size_override("font_size", 14)
    _title.add_theme_color_override("font_color", COLOR_DARK_TEXT if not is_folded else COLOR_LIGHT_TEXT)
    _title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text_col.add_child(_title)

    if not is_folded and not hint_text.is_empty():
        var _hint := Label.new()
        _hint.text = hint_text
        _hint.add_theme_font_size_override("font_size", 13)
        _hint.add_theme_color_override("font_color", Color(0.32, 0.24, 0.16, 1.0))
        _hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _text_col.add_child(_hint)

    if not is_folded and not action_text.is_empty() and on_action.is_valid():
        var _act := make_variant_button(action_text, BTN_GOLD, Vector2(124, 34))
        _act.add_theme_font_size_override("font_size", 13)
        _act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        _act.pressed.connect(on_action)
        _row.add_child(_act)

    if on_toggle_fold.is_valid():
        var _fold := make_variant_button("展开" if is_folded else "收起指引", BTN_SLATE, Vector2(76, 30))
        _fold.add_theme_font_size_override("font_size", 12)
        _fold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        _fold.pressed.connect(on_toggle_fold)
        _row.add_child(_fold)

    return _wrap


static func make_accordion_section(
    section_id: String,
    title_text: String,
    badge_text: String,
    subtitle_text: String,
    is_open: bool,
    on_toggle: Callable
) -> Dictionary:
    var _root := PanelContainer.new()
    _root.name = "Accordion_" + section_id
    _root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _root.add_theme_stylebox_override("panel", wood_inset_style(8.0))

    var _vbox := VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 6)
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _root.add_child(_vbox)

    var _hdr_row := HBoxContainer.new()
    _hdr_row.add_theme_constant_override("separation", 8)
    _hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.add_child(_hdr_row)

    var _arrow: String = "▼ " if is_open else "▶ "
    var _hdr_btn := make_variant_button(_arrow + title_text, BTN_SLATE, Vector2(190, 34))
    _hdr_btn.name = "AccordionToggle_" + section_id
    _hdr_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
    _hdr_btn.add_theme_font_size_override("font_size", 14)
    _hdr_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    _hdr_row.add_child(_hdr_btn)

    var _sub_lbl := Label.new()
    _sub_lbl.text = subtitle_text if is_open else badge_text
    _sub_lbl.add_theme_font_size_override("font_size", 13)
    _sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.64, 1.0))
    _sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _hdr_row.add_child(_sub_lbl)

    if not badge_text.is_empty() and is_open:
        var _badge := Label.new()
        _badge.text = badge_text
        _badge.add_theme_font_size_override("font_size", 12)
        _badge.add_theme_color_override("font_color", COLOR_ACCENT)
        _hdr_row.add_child(_badge)

    var _body := VBoxContainer.new()
    _body.name = "AccordionBody_" + section_id
    _body.add_theme_constant_override("separation", 6)
    _body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _body.visible = is_open
    _vbox.add_child(_body)

    _hdr_btn.pressed.connect(func():
        var _next := not _body.visible
        _body.visible = _next
        _hdr_btn.text = ("▼ " if _next else "▶ ") + title_text
        _sub_lbl.text = subtitle_text if _next else badge_text
        if on_toggle.is_valid():
            on_toggle.call(_next)
    )

    return {"root": _root, "header_btn": _hdr_btn, "body": _body}
