# 经营支柱 M3 前置: 地图目标标记
#
# 把一条追踪目标标在大地图上：目标据点就标在据点上，目标队伍就跟着队伍走。
# 标记上写着「做什么」和「大概几天能到」（直线距离估算，不走寻路）。
# 数据全部来自 util/EconomyTrackUtils.gd，这里只负责显示。
class_name EconomyTrackMarker extends Node2D
# 标记图标用游戏自带的「危险」图标（黄底红叹号）。它本身带颜色，不再按类型染色，
# 目标是什么由上面的文字说明。原来的纯色菱形和纯色圆点都太像占位块。
const ICON_MARKER = preload("res://resource/icon/smallIcon/danger_icon_20.png")
# 订单标记换成那件货自己的图标（和城头价牌、杂货铺货架同一张图）
const ICON_ORDER_FALLBACK = preload("res://resource/icon/smallIcon/danger_icon_20.png")
# 兜底图标（20 像素）放大 1.6 倍 = 32，和缩过的货物图标一样高，不压住城头上的价牌
const FALLBACK_ICON_SCALE: float = 1.6


@onready var icon_node: Sprite2D = $Icon
@onready var label_node: Label = $Label

var _target_id: String = ""
var _team_node: MWTeam = null
var _last_text: String = ""


func _ready() -> void :
    hide()


# 绑定一条目标。之后每帧自己跟着目标刷新位置
func setup(_target: Dictionary) -> void :
    _target_id = str(_target.get(EconomyTrackConstants.FIELD_ID, ""))
    _team_node = null
    _apply_icon(_target)
    update_marker()


func _process(_delta: float) -> void :
    update_marker()


# ------------------------------------------------------------------ 刷新

func update_marker() -> void :
    var _target: Dictionary = EconomyTrackUtils.get_target(_target_id)
    if _target.is_empty():
        hide()
        return
    if str(_target.get(EconomyTrackConstants.FIELD_STATUS, "")) != EconomyTrackConstants.STATUS_ACTIVE:
        hide()
        return

    var _position: Vector2 = get_target_position(_target)
    if _position == EconomyTrackConstants.NO_POSITION:
        hide()
        return

    global_position = _position + Vector2(0, -_get_offset_y(_target))
    var _text: String = EconomyTrackTextConstants.MARKER_FORMAT.format([
        str(_target.get(EconomyTrackConstants.FIELD_TITLE, "")),
        EconomyTrackUtils.get_eta_text(EconomyTrackUtils.get_player_position(), _position),
    ])
    if _text != _last_text:
        _last_text = _text
        label_node.text = _text
    show()


# 目标在地图上的位置。找不到时返回 NO_POSITION
func get_target_position(_target: Dictionary) -> Vector2:
    var _location_code: String = str(_target.get(EconomyTrackConstants.FIELD_LOCATION_CODE, ""))
    if _location_code != "":
        var _point: Vector2 = GlobalLocationData.get_location_point(_location_code)
        if _point == Vector2.ZERO:
            return EconomyTrackConstants.NO_POSITION
        return _point

    var _team_code: String = str(_target.get(EconomyTrackConstants.FIELD_TEAM_CODE, ""))
    if _team_code != "":
        var _node: MWTeam = _find_team_node(_team_code)
        if _node == null:
            return EconomyTrackConstants.NO_POSITION
        return _node.global_position

    return EconomyTrackConstants.NO_POSITION


# 标记挂多高：订单比追踪标记高（价牌在 160，订单在 200），不和城名牌、价牌叠在一起
func _get_offset_y(_target: Dictionary) -> float:
    if str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) == EconomyTrackConstants.TYPE_ORDER:
        return EconomyOrderConstants.MARKER_OFFSET_Y
    return EconomyConfig.TRACK_MARKER_OFFSET_Y


# 订单标记用那件货自己的图标（64 的图缩到 32）；其他类型继续用「危险」图标
func _apply_icon(_target: Dictionary) -> void:
    icon_node.scale = Vector2(2, 2)
    if str(_target.get(EconomyTrackConstants.FIELD_TYPE, "")) != EconomyTrackConstants.TYPE_ORDER:
        icon_node.texture = ICON_MARKER
        return

    var _order: Dictionary = EconomyOrderUtils.get_order_by_track_id(_target_id)
    var _path: String = EconomyPriceUtils.get_goods_cover_path(
        str(_order.get(EconomyOrderConstants.FIELD_GOODS_UID, ""))
    )
    if _path == "" or not ResourceLoader.exists(_path):
        # 兜底图是 20 的「危险」图标：放大 1.6 倍也是 32，和货物图标一样高，不压价牌
        icon_node.texture = ICON_ORDER_FALLBACK
        icon_node.scale = Vector2(FALLBACK_ICON_SCALE, FALLBACK_ICON_SCALE)
        return
    icon_node.texture = load(_path)
    icon_node.scale = Vector2(EconomyOrderConstants.MARKER_ICON_SCALE, EconomyOrderConstants.MARKER_ICON_SCALE)

# 找场上那支目标队伍。队伍会移动也会被删掉，所以每帧重新确认一次
func _find_team_node(_team_code: String) -> MWTeam:
    if _team_node != null and is_instance_valid(_team_node):
        return _team_node
    _team_node = null
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return null
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null or not is_instance_valid(_team_root):
        return null
    for _child in _team_root.get_children():
        if _child is MWTeam and is_instance_valid(_child) and _child.get_npc_team_code() == _team_code:
            _team_node = _child
            return _team_node
    return null




func get_label_text() -> String:
    return str(label_node.text)
