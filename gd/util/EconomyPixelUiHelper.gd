# 经营支柱原生像素 UI 精雕辅助库
# 统一提供：原生像素进度条、按钮按下回弹手感、飘字、高光闪动与原版音效
class_name EconomyPixelUiHelper extends RefCounted

const FLOAT_TEXT_SCENE: PackedScene = preload("res://tscn/game/interface/ws/FloatingText.tscn")
const FONT_THEME: Theme = preload("res://tres/fontTheme/font_2.tres")
const FRAME_RED_TEX: Texture2D = preload("res://resource/baseUI/message_red_frame.png")
const LEVEL_BAR_BG_TEX: Texture2D = preload("res://resource/interface/level_bar_background.png")
const LEVEL_BAR_FILL_TEX: Texture2D = preload("res://resource/interface/level_bar.png")


static func show_action_result(_layer: Control, _button: Button, _ok: bool, _message: String, _has_money_effect: bool) -> void:
    if _ok:
        play_sfx(SoundConstants.SFX_NAME.COIN_0001 if _has_money_effect else SoundConstants.SFX_NAME.BUTTON_CLICK_0002_SWITCH)
        punch(_button, 1.12, 0.16)
    pop_float(_layer, _button, _message, 1 if _ok else -1, Vector2(0, -20))


static func make_label(_text: String, _size: int = 16, _color: Color = EconomyUiKit.COLOR_TEXT, _shadow: bool = true) -> Label:
    var _lbl: Label = Label.new()
    _lbl.text = _text
    _lbl.theme = FONT_THEME
    _lbl.add_theme_font_size_override("font_size", _size)
    _lbl.add_theme_color_override("font_color", _color)
    if _shadow:
        _lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
        _lbl.add_theme_constant_override("shadow_offset_x", 1)
        _lbl.add_theme_constant_override("shadow_offset_y", 1)
    return _lbl


static func make_native_btn(
    _text: String,
    _min_size: Vector2 = Vector2(80, 40),
    _font_size: int = 16,
    _variant: String = EconomyUiKit.BTN_LEGACY
) -> Button:
    var _btn: Button = Button.new()
    _btn.text = _text
    _btn.custom_minimum_size = _min_size
    _btn.theme = FONT_THEME
    _btn.add_theme_font_size_override("font_size", _font_size)
    EconomyUiKit.apply_button_variant(_btn, _variant)
    wire_button_juice(_btn)
    return _btn


static func wire_button_juice(_btn: Button) -> void:
    if _btn == null or not is_instance_valid(_btn):
        return
    if _btn.has_meta("_econ_juice_wired"):
        return
    _btn.set_meta("_econ_juice_wired", true)
    _btn.button_down.connect(func():
        if not is_instance_valid(_btn) or not _btn.is_inside_tree() or _btn.disabled:
            return
        _btn.pivot_offset = _btn.size * 0.5
        var _tw: Tween = _btn.create_tween()
        _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tw.tween_property(_btn, "scale", Vector2(0.93, 0.93), 0.05)
    )
    _btn.button_up.connect(func():
        if not is_instance_valid(_btn) or not _btn.is_inside_tree():
            return
        _btn.pivot_offset = _btn.size * 0.5
        var _tw: Tween = _btn.create_tween()
        _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        _tw.tween_property(_btn, "scale", Vector2(1.06, 1.06), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        _tw.tween_property(_btn, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    )


static func play_sfx(_sfx_name: SoundConstants.SFX_NAME) -> void:
    if GlobalSoundManager != null and GlobalSoundManager.has_method("play_sfx"):
        GlobalSoundManager.play_sfx(_sfx_name)


static func play_leather_close() -> void:
    if GlobalSoundManager != null and GlobalSoundManager.has_method("play_leather_click_sfx"):
        GlobalSoundManager.play_leather_click_sfx()


static func punch(_ctrl: Control, _peak: float = 1.16, _dur: float = 0.18) -> void:
    if _ctrl == null or not is_instance_valid(_ctrl) or not _ctrl.is_inside_tree():
        return
    _ctrl.pivot_offset = _ctrl.size * 0.5
    var _tw: Tween = _ctrl.create_tween()
    _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tw.tween_property(_ctrl, "scale", Vector2(_peak, _peak), _dur * 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    _tw.tween_property(_ctrl, "scale", Vector2.ONE, _dur * 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func flash(_ctrl: Control, _col: Color) -> void:
    if _ctrl == null or not is_instance_valid(_ctrl) or not _ctrl.is_inside_tree():
        return
    var _tw: Tween = _ctrl.create_tween()
    _tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    _tw.tween_property(_ctrl, "modulate", _col, 0.08)
    _tw.tween_property(_ctrl, "modulate", Color.WHITE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func pop_float(_fx_layer: Control, _anchor: Control, _text: String, _trend: int = 1, _offset: Vector2 = Vector2(0, -18)) -> void:
    if _fx_layer == null or not is_instance_valid(_fx_layer) or _anchor == null or not is_instance_valid(_anchor):
        return
    var _ft: FloatingText = FLOAT_TEXT_SCENE.instantiate() as FloatingText
    if _ft == null:
        return
    var _rect: Rect2 = _anchor.get_global_rect()
    var _pos: Vector2 = _rect.position + _rect.size * 0.5 + _offset
    _ft.pop(_fx_layer, _pos, _text, _trend)


static func red_frame_style(_margin: float = 8.0) -> StyleBoxTexture:
    var _st: StyleBoxTexture = StyleBoxTexture.new()
    _st.texture = FRAME_RED_TEX
    _st.texture_margin_left = 24.0
    _st.texture_margin_right = 24.0
    _st.texture_margin_top = 8.0
    _st.texture_margin_bottom = 10.0
    _st.set_content_margin_all(_margin)
    return _st


# 原生像素石板槽进度条（彻底淘汰 StyleBoxFlat，复用 level_bar_background.png + level_bar.png）
static func make_beveled_bar(_ratio: float, _fill_color: Color, _height: float = 16.0) -> Dictionary:
    var _wrap: PanelContainer = PanelContainer.new()
    _wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _wrap.custom_minimum_size = Vector2(0, maxf(16.0, _height))
    var _bg: StyleBoxTexture = StyleBoxTexture.new()
    _bg.texture = LEVEL_BAR_BG_TEX
    _bg.texture_margin_left = 12.0
    _bg.texture_margin_right = 12.0
    _bg.texture_margin_top = 6.0
    _bg.texture_margin_bottom = 6.0
    _bg.content_margin_left = 4.0
    _bg.content_margin_right = 4.0
    _bg.content_margin_top = 3.0
    _bg.content_margin_bottom = 3.0
    _wrap.add_theme_stylebox_override("panel", _bg)

    var _track: Control = Control.new()
    _track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _track.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _track.clip_contents = true
    _wrap.add_child(_track)

    var _fill: ColorRect = ColorRect.new()
    _fill.anchor_left = 0.0
    _fill.anchor_top = 0.0
    _fill.anchor_bottom = 1.0
    _fill.anchor_right = clampf(_ratio, 0.0, 1.0)
    _fill.color = _fill_color
    _fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _track.add_child(_fill)

    var _fill_tex: NinePatchRect = NinePatchRect.new()
    _fill_tex.texture = LEVEL_BAR_FILL_TEX
    _fill_tex.patch_margin_left = 4
    _fill_tex.patch_margin_right = 4
    _fill_tex.patch_margin_top = 2
    _fill_tex.patch_margin_bottom = 2
    _fill_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
    _fill_tex.self_modulate = Color(1.0, 1.0, 1.0, 0.42)
    _fill_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _fill_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _fill.add_child(_fill_tex)

    # 25% / 50% / 75% 像素刻度线
    for _t in [0.25, 0.50, 0.75]:
        var _tick: ColorRect = ColorRect.new()
        _tick.anchor_left = _t
        _tick.anchor_right = _t
        _tick.anchor_top = 0.0
        _tick.anchor_bottom = 1.0
        _tick.offset_left = -1.0
        _tick.offset_right = 0.0
        _tick.color = Color(0.0, 0.0, 0.0, 0.28)
        _tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _track.add_child(_tick)

    return {"wrap": _wrap, "fill": _fill}


static func color_by_name(_name: String) -> Color:
    match _name:
        "green":
            return EconomyUiKit.COLOR_GOOD
        "yellow", "gold":
            return EconomyUiKit.COLOR_ACCENT
        "red":
            return EconomyUiKit.COLOR_BAD
        "blue":
            return Color(0.45, 0.74, 0.96, 1.0)
        "dim":
            return EconomyUiKit.COLOR_DIM
        _:
            return EconomyUiKit.COLOR_TEXT


static func bar_color(_ratio: float, _bad_high: bool) -> Color:
    var _r: float = clampf(_ratio, 0.0, 1.0)
    if _bad_high:
        if _r >= 0.70:
            return EconomyUiKit.COLOR_BAD
        if _r >= 0.40:
            return EconomyUiKit.COLOR_ACCENT
        return EconomyUiKit.COLOR_GOOD
    if _r <= 0.25:
        return EconomyUiKit.COLOR_BAD
    if _r <= 0.55:
        return EconomyUiKit.COLOR_ACCENT
    return EconomyUiKit.COLOR_GOOD


# 产量、维修和售价提示在两个设施界面保持一致。
static func facility_hint(auto: Dictionary, mine: bool) -> String:
    var mode: String = auto.get("mode", EconomyFacilityAutoUtils.MODE_MANUAL)
    if mode == EconomyFacilityAutoUtils.MODE_FOREMAN:
        var limit := EconomyFacilityAutoUtils.FOREMAN_MINE_SELL_THRESHOLD if mine else EconomyFacilityAutoUtils.FOREMAN_LUMBER_SELL_THRESHOLD
        return "工头已上任%d天。维修贵5%%，库存满%d件就按七折全卖，急收时八折。赶工由你决定。" % [auto.get("foreman_days", 0), limit]
    if mode == EconomyFacilityAutoUtils.MODE_FULL:
        var limit := EconomyFacilityAutoUtils.FULL_MINE_SELL_THRESHOLD if mine else EconomyFacilityAutoUtils.FULL_LUMBER_SELL_THRESHOLD
        return "自动维修，遇到机会会花钱赶工。库存满%d件就全卖，另扣货款的10%%。点「手动」接管。" % limit
    if auto.get("reserve_auto_repair", false):
        return "工具或支撑木不足20、积水达到75或即将淹井时，自动花钱维护，比手动贵15%。" if mine else "工具耐久不足20时，自动花钱补满，比手动贵15%。"
    return "先安排工人和粮食，再检查工具。手动维护最省钱，开启自动维护要多花15%。"


# 长警告和详情只滚动左栏，保留右边的操作按钮和顶部关闭键。
static func facility_scroll(parent: PanelContainer, content: VBoxContainer) -> ScrollContainer:
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.scroll_deadzone = 10
    parent.add_child(scroll)
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.add_child(content)
    return scroll
