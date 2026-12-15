# 经营支柱 M4 第 5 步: 大地图上的行商执照旗子
#
# 玩家队伍头上挂一面小旗，一眼看出现在的行商执照档位：
#   行脚商（没执照）→ 不显示；小商人 → banner_24_02.png（绿旗）；商队主 → banner_24_03.png（金旗）。
# 旗子每帧跟着玩家队伍走，挂在队伍名字那一行上方：
#   队伍名字行（MWTeam.tscn 的 InfoRoot/TopInfoRoot）在队伍上方 16~36 像素，
#   头像框（Shape/AvatarFrame）在队伍上方 −16~16 像素。
#   旗子 22×24，中心挂 (0, −56) → 占队伍上方 44~68 像素，和名字行留 8 像素空隙，
#   不压头像也不压名字（实拍见 design_round4/证据/m4-flag）。
# 数据只读 EconomyOrderUtils.get_license_tier()；不新建 Timer、不写存档、不加自动加载。
class_name EconomyCaravanFlag extends Sprite2D

# 小商人 / 商队主各一面旗（游戏自带的小旗图，不新增美术）
const TEXTURE_SMALL = preload("res://resource/icon/smallIcon/banner_24_02.png")
const TEXTURE_CARAVAN = preload("res://resource/icon/smallIcon/banner_24_03.png")

# 相对玩家队伍的挂点：见文件头。改这个数要重新实拍。
const OFFSET: Vector2 = Vector2(0, -56)

var _tier: int = -1
var _shown: bool = false


func _ready() -> void :
    texture = TEXTURE_SMALL
    hide()


func _process(_delta: float) -> void :
    update_flag()


# 每帧按「执照档位 + 玩家队伍在哪」重算一次：没执照、队伍不在图上就收起来
func update_flag() -> void :
    var _tier_now: int = EconomyOrderUtils.get_license_tier()
    var _team_node: MWTeam = WSData.get_player_team_node()
    var _should_show: bool = _tier_now > EconomyOrderConstants.LICENSE_FOOT \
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
        texture = get_texture_for_tier(_tier_now)
    global_position = _team_node.global_position + OFFSET
    if not _shown:
        _shown = true
        show()


# 档位 → 旗子图。没执照返回 null（不挂旗）
static func get_texture_for_tier(_tier: int) -> Texture2D:
    if _tier >= EconomyOrderConstants.LICENSE_CARAVAN:
        return TEXTURE_CARAVAN
    if _tier >= EconomyOrderConstants.LICENSE_SMALL:
        return TEXTURE_SMALL
    return null


# 旗子在世界坐标里占的矩形（给测试量「有没有压住头像和名字」用）
func get_world_rect() -> Rect2:
    var _rect: Rect2 = get_rect()
    return Rect2(global_position + _rect.position * scale, _rect.size * scale)
