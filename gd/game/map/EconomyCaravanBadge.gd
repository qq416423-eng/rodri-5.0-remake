# 经营支柱 M4 行商 2.0（v3）：大地图车队可视化跟随图标
#
# 直接按玩家背包里「真实马市载具（驮驴/马车/篷布商车/双辕重车）的总载重」实时切换外观：
#   0 = 不显示；1~239 = 驮驴；240~549 = 货车；550~999 = 双车；1000+ = 大车队。
# 买马车立刻变大，卖马车立刻变小，与原版马市 100% 同步。
# 挂点 OFFSET = Vector2(-28, 22)，远离顶部头像框与执照旗子 (0, -56)。
class_name EconomyCaravanBadge
extends Sprite2D

const OFFSET: Vector2 = Vector2(-28.0, 22.0)

var _tier: int = -1
var _shown: bool = false


func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    scale = Vector2(0.75, 0.75)
    hide()


func _process(_delta: float) -> void:
    update_badge()


func update_badge() -> void:
    var _tier_now: int = EconomyTrade2Utils.get_player_carriage_tier()
    var _team_node: MWTeam = WSData.get_player_team_node()
    var _should_show: bool = _tier_now > 0 \
        and _team_node != null and is_instance_valid(_team_node) \
        and _team_node.is_visible_in_tree()

    if not _should_show:
        _tier = _tier_now
        if _shown:
            _shown = false
            hide()
        return

    if _tier_now != _tier:
        _tier = _tier_now
        texture = get_texture_for_level(_tier_now)
    global_position = _team_node.global_position + OFFSET
    if not _shown:
        _shown = true
        show()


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
