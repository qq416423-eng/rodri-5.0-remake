# 经营支柱 M4 行商 2.0（v3）：大地图车队可视化跟随图标
#
# 使用队伍信息中的载具总载重切换外观。
#   0 = 不显示；1~239 = 驮驴；240~549 = 货车；550~999 = 双车；1000+ = 大车队。
# 买卖和读档由原版队伍刷新更新载重，徽章每帧仅跟随位置。
# 挂点 OFFSET = Vector2(-28, 22)，远离顶部头像框与执照旗子 (0, -56)。
class_name EconomyCaravanBadge
extends Sprite2D

const OFFSET: Vector2 = Vector2(-28.0, 22.0)

var _tier: int = -1
var _capacity: int = -1


func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    scale = Vector2(0.75, 0.75)
    hide()


func _process(_delta: float) -> void:
    update_badge()


func update_badge() -> void:
    var _team_node: MWTeam = WSData.get_player_team_node()
    if not is_instance_valid(_team_node) or _team_node.team_info == null or not _team_node.is_visible_in_tree():
        hide()
        return

    var _new_capacity: int = _team_node.team_info.carrying_capacity
    if _new_capacity != _capacity:
        _capacity = _new_capacity
        var _new_tier: int = EconomyTrade2Utils.get_carriage_tier_for_capacity(_capacity)
        if _new_tier != _tier:
            _tier = _new_tier
            texture = get_texture_for_level(_tier)
    visible = texture != null
    if not visible:
        return
    global_position = _team_node.global_position + OFFSET


static func get_texture_for_level(_tier_val: int) -> Texture2D:
    if _tier_val <= 0:
        return null
    var _path: String = EconomyTrade2Utils.get_carriage_badge_icon_path(_tier_val)
    if not StringUtils.is_empty(_path) and ResourceLoader.exists(_path):
        return load(_path) as Texture2D
    return null


func get_world_rect() -> Rect2:
    var _rect: Rect2 = get_rect()
    return Rect2(global_position + _rect.position * scale, _rect.size * scale)
