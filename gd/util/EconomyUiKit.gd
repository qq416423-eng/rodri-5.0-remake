class_name EconomyUiKit
extends RefCounted

# 经营支柱各界面共用的外观件。全部取自游戏自带的底板、按钮和图标，
# 不自己画样式，这样新界面和原生界面是同一套画风。

const FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/background_0004.png")
const PAPER_TEXTURE: Texture2D = preload("res://resource/baseUI/message_frame.png")
const DARK_FRAME_TEXTURE: Texture2D = preload("res://resource/baseUI/message_dark_frame.png")
const SLATE_TEXTURE: Texture2D = preload("res://resource/baseUI/background_0005.png")
const BASE_BUTTON: PackedScene = preload("res://tscn/baseModule/BaseButton02.tscn")
const CLOSE_BUTTON: PackedScene = preload("res://tscn/baseModule/BorderButtonM.tscn")

const ICON_DIR: String = "res://resource/icon/smallIcon/"
const ECONOMY_ICON_DIR: String = "res://resource/icon/economy/"

const COLOR_TEXT: Color = Color(0.93, 0.90, 0.82, 1.0)
const COLOR_DIM: Color = Color(0.68, 0.66, 0.60, 1.0)
const COLOR_ACCENT: Color = Color(0.95, 0.80, 0.38, 1.0)
const COLOR_GOOD: Color = Color(0.45, 0.80, 0.42, 1.0)
const COLOR_BAD: Color = Color(0.90, 0.36, 0.30, 1.0)


# 棕色皮框 + 深色内底（账本用的那种）
static func frame_style() -> StyleBoxTexture:
    var _style: = StyleBoxTexture.new()
    _style.texture = FRAME_TEXTURE
    _style.set_texture_margin_all(28.0)
    _style.set_content_margin_all(30.0)
    return _style


# 米色纸条（告示、备注）
static func paper_style() -> StyleBoxTexture:
    var _style: = StyleBoxTexture.new()
    _style.texture = PAPER_TEXTURE
    _style.texture_margin_left = 28.0
    _style.texture_margin_right = 28.0
    _style.texture_margin_top = 10.0
    _style.texture_margin_bottom = 10.0
    _style.set_content_margin_all(12.0)
    return _style


# 深色小框（追踪面板这类贴在地图上的小窗）
static func dark_frame_style() -> StyleBoxTexture:
    var _style: = StyleBoxTexture.new()
    _style.texture = DARK_FRAME_TEXTURE
    _style.texture_margin_left = 40.0
    _style.texture_margin_right = 40.0
    _style.texture_margin_top = 10.0
    _style.texture_margin_bottom = 12.0
    _style.set_content_margin_all(12.0)
    return _style


# 石板灰底（卡片、行）
static func slate_style(_content_margin: float = 10.0) -> StyleBoxTexture:
    var _style: = StyleBoxTexture.new()
    _style.texture = SLATE_TEXTURE
    _style.set_texture_margin_all(20.0)
    _style.set_content_margin_all(_content_margin)
    return _style


# 原生按钮（米色圆角）。点它会走游戏自己的音效和冷却
static func make_button(_text: String, _min_size: Vector2 = Vector2(72, 40)) -> Button:
    var _button: Button = BASE_BUTTON.instantiate()
    _button.text = _text
    _button.custom_minimum_size = _min_size
    _button.focus_mode = Control.FOCUS_NONE
    return _button


# 原生关闭按钮（带 X 图标）
static func make_close_button() -> CommonButton:
    var _button: CommonButton = CLOSE_BUTTON.instantiate()
    _button.name = "CloseButton"
    return _button


# 经营支柱自己的图标（从网上找来的素材放这里），没有就返回 null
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
    var _rect: = TextureRect.new()
    _rect.texture = _texture
    _rect.custom_minimum_size = _size
    _rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return _rect


const BUTTON_NORMAL: Texture2D = preload("res://resource/baseUI/button_0001.png")
const BUTTON_HOVER: Texture2D = preload("res://resource/baseUI/button_0001_f.png")
const BUTTON_PRESSED: Texture2D = preload("res://resource/baseUI/button_0001_p.png")
const BUTTON_DISABLED: Texture2D = preload("res://resource/baseUI/button_0001_d.png")
const BUTTON_TEXT_COLOR: Color = Color(0.243137, 0.152941, 0.137255, 1.0)


static func _button_style(_texture: Texture2D) -> StyleBoxTexture:
    var _style: = StyleBoxTexture.new()
    _style.texture = _texture
    _style.texture_margin_left = 14.0
    _style.texture_margin_top = 14.0
    _style.texture_margin_right = 14.0
    _style.texture_margin_bottom = 16.0
    _style.set_content_margin_all(6.0)
    return _style


# 把场景里已有的普通按钮换成原生按钮的样子
static func apply_button_style(_button: Button) -> void:
    if _button == null:
        return
    _button.add_theme_stylebox_override("normal", _button_style(BUTTON_NORMAL))
    _button.add_theme_stylebox_override("hover", _button_style(BUTTON_HOVER))
    _button.add_theme_stylebox_override("pressed", _button_style(BUTTON_PRESSED))
    _button.add_theme_stylebox_override("disabled", _button_style(BUTTON_DISABLED))
    _button.add_theme_stylebox_override("focus", _button_style(BUTTON_HOVER))
    for _name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
        _button.add_theme_color_override(_name, BUTTON_TEXT_COLOR)
    _button.focus_mode = Control.FOCUS_NONE
