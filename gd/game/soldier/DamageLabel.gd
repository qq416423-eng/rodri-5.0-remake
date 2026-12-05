extends Label

@onready var animation_player_node = $AnimationPlayer
@onready var addition_damage_label_node = $AdditionDamageLabel

# 性能优化: 伤害数字对象池(全场复用)——大战中每次命中都会instantiate+
# queue_free一个带AnimationPlayer的Label, 是可测的节点高频创建销毁开销;
# 池化后仅池空时实例化, 复用走hide/show, 显示行为与原版完全一致
# (destory由动画结束回调触发, 改为回池; 战斗结束/场景退出时清理)
# 缺陷修复: 本脚本无class_name注册, 外部点名访问其static成员会解析失败——
# 池统一寄存在CommonUtils._node_pools(键"damage_label")经中转存取

# 池化防重入: 同一数字被重复destory时只回池一次
var _pooled: bool = false

# 池化复位(样式): 暴击会改字号/颜色/描边, MISS会改颜色;
# 初始值不硬编码——场景文件(tscn)在打包资源里改不到, 改为运行时从首个
# 全新实例实测记录, 回池时按"有无覆盖"精确还原(无覆盖时移除覆盖,
# 避免把主题继承色错写成固定值)
static var _style_recorded: bool = false
static var _has_color_override: bool = false
static var _default_font_color: Color = Color.WHITE
static var _has_font_size_override: bool = false
static var _default_font_size: int = 14
static var _has_outline_override: bool = false
static var _default_outline_size: int = 0

# 池化复位(变换): 动画若只打"末帧关键帧"(无0帧), 复用会残留上一次的
# 透明度/位移——回池时按首实例实测的初始变换整体还原, 与关键帧布局无关
static var _transform_recorded: bool = false
static var _default_position: Vector2 = Vector2.ZERO
static var _default_modulate: Color = Color.WHITE
static var _default_scale: Vector2 = Vector2.ONE
static var _default_self_modulate: Color = Color.WHITE

func _record_defaults_if_needed():
    # 首个全新实例(样式/变换未被任何代码改过)进本函数时记录初始值
    if not _style_recorded:
        _style_recorded = true
        _has_color_override = self.has_theme_color_override("font_color")
        _default_font_color = self.get_theme_color("font_color")
        _has_font_size_override = self.has_theme_font_size_override("font_size")
        _default_font_size = self.get_theme_font_size("font_size")
        _has_outline_override = self.has_theme_constant_override("outline_size")
        _default_outline_size = self.get_theme_constant("outline_size")
    if not _transform_recorded:
        _transform_recorded = true
        _default_position = self.position
        _default_modulate = self.modulate
        _default_scale = self.scale
        _default_self_modulate = self.self_modulate

func init_and_start(_text, _is_crit, _addition_damage_text = null):
    _record_defaults_if_needed()
    _pooled = false
    self.show()
    _text = str(_text)
    if _is_crit:



        self.set("theme_override_colors/font_color", Color("FF4500"))
        self.set("theme_override_font_sizes/font_size", 18)
        self.set("theme_override_constants/outline_size", 4)







    if _addition_damage_text != null:
        _text += str(_addition_damage_text)


    CommonUtils.set_text(self, _text)

    if CommonUtils.is_not_null(animation_player_node):
        # 池化复位: 回池的动画停在末尾, 直接play会"续播"立即结束;
        # stop()归零位置后再play, 复用与全新实例行为完全一致
        animation_player_node.stop()
        animation_player_node.play("play")

func play_miss():
    _record_defaults_if_needed()
    _pooled = false
    self.show()
    self.text = str("MISS")

    self.set("theme_override_colors/font_color", CommonConstants.COLOR_ENUM.GRAY)

    # 池化复位: 同init_and_start, stop()归零动画位置再play
    animation_player_node.stop()
    animation_player_node.play("play")

# MOD: 回血飘字 — 绿色+N 提示吸血/嗜血回复量 (复用伤害数字对象池, 动画一致)
func play_heal(_text):
    _record_defaults_if_needed()
    _pooled = false
    self.show()
    self.text = str(_text)
    self.set("theme_override_colors/font_color", CommonConstants.COLOR_ENUM.GREEN)
    animation_player_node.stop()
    animation_player_node.play("play")

func destory():
    release_to_pool()

# 性能优化: 回池前彻底复位状态(隐藏/停动画/还原样式与变换),
# 不做remove_child——destory可能在动画回调中触发, 回调里改树有崩溃风险
# (池中节点挂在上一任士兵名下, 尸体整场保留不会中途释放; 复用时由
# CommonUtils.reparent_if_needed换挂到新士兵)
func release_to_pool():
    if _pooled:
        return
    _pooled = true
    self.hide()
    if _has_color_override:
        self.add_theme_color_override("font_color", _default_font_color)
    else:
        self.remove_theme_color_override("font_color")
    if _has_font_size_override:
        self.add_theme_font_size_override("font_size", _default_font_size)
    else:
        self.remove_theme_font_size_override("font_size")
    if _has_outline_override:
        self.add_theme_constant_override("outline_size", _default_outline_size)
    else:
        self.remove_theme_constant_override("outline_size")
    addition_damage_label_node.text = ""
    animation_player_node.stop()
    self.position = _default_position
    self.modulate = _default_modulate
    self.scale = _default_scale
    self.self_modulate = _default_self_modulate
    # 缺陷修复: 经CommonUtils中转回池(本脚本无class_name, 不能直接点名static池)
    CommonUtils.node_pool_release("damage_label", self)
