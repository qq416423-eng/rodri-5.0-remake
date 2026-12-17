# 经营支柱 M4 行商 2.0：大地图车队可视化跟随图标
#
# 车队 0 级（背包）不显示；1~4 级（驮驴 / 木货车 / 双车 / 护卫车队）在玩家队伍脚下偏左跟随，
# 肉眼一眼就能看出车队越做越大。
# 挂点 OFFSET = Vector2(-28, 22)，远离顶部头像框(-16..16)和执照旗子(0, -56)，绝不重叠。
# 不新建 Timer、不写存档、不改 MWTeam.gd。
class_name EconomyCaravanBadge
extends Sprite2D

const OFFSET: Vector2 = Vector2(-28.0, 22.0)

var _level: int = -1
var _shown: bool = false


func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    scale = Vector2(0.75, 0.75)
    hide()


func _process(_delta: float) -> void:
    update_badge()


func update_badge() -> void:
    var _lv_now: int = EconomyTrade2Utils.get_caravan_level()
    var _team_node: MWTeam = WSData.get_player_team_node()
    var _should_show: bool = _lv_now > 0 \
        and _team_node != null and is_instance_valid(_team_node) \
        and _team_node.is_visible_in_tree()

    if not _should_show:
        _level = _lv_now
        if _shown:
            _shown = false
            hide()
        return

    if _lv_now != _level:
        _level = _lv_now
        texture = get_texture_for_level(_lv_now)
    global_position = _team_node.global_position + OFFSET
    if not _shown:
        _shown = true
        show()


static func get_texture_for_level(_level: int) -> Texture2D:
    if _level <= 0:
        return null
    var _info: Dictionary = EconomyTrade2Utils.get_caravan_tier_info(_level)
    var _path: String = str(_info.get("icon", ""))
    if not StringUtils.is_empty(_path) and ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


func get_world_rect() -> Rect2:
    var _rect: Rect2 = get_rect()
    return Rect2(global_position + _rect.position * scale, _rect.size * scale)
