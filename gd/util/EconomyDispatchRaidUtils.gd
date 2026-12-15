# 经营支柱 M7 第 4 步: 清剿用的弱匪队伍
#
# 定稿 design_round5/M7-方案-定稿.md §2.4 / §4 / §10.6：
#   - 弱匪是图上真实的 6 人强盗队，借 M3（悬赏）的建队与取点，不另造一套：
#       落点 EconomyBountyUtils.get_near_location_position()（村周围 300~700 像素的可走点）
#       建队 EconomyBountyUtils._build_gang_team_json()（role=ROBBER、不带首领英雄、人数精确）
#   - 只造队、撤队、找队；战斗规则一个字不改，胜场由 EconomyDispatchUtils 每天读一次
#   - 不新建界面、不加 Timer、不加自动加载、不改 time_scale
#
# 定稿 §10.6 的坑：MWTeamRobber 被删时 _custom_handle_delete() 会调
# WSData.get_wild_generate_area_node(json.generate_origin)，刷怪区名为空或节点不在就崩。
# 所以建队前必须先确认刷怪区名有效且拿得到节点，拿不到就拒绝建队（返回 ok=false）。
#
# 被 EconomyDispatchUtils 用 load(RAID_UTILS_PATH) + get_script_method_list() + callv() 调，
# 所以这里的函数一律是 static func，参数和返回结构照任务书第 4 步。
class_name EconomyDispatchRaidUtils


# 匪队队伍代码前缀：econ_dispatch_gang_<差事 id>
# 不在 NpcTeamConfig.VILLAIN_BOSS_CONFIG 里，节点类是普通 MWTeamRobber（和 M3 悬赏队同一套写法）
const SPAWN_CODE_PREFIX: String = "econ_dispatch_gang_"

# 建队用的模板队伍代码（队名、兵种权重、小类型都从这里来）
const TEMPLATE_TEAM_CODE: String = NpcTeamConstants.NPC_TEAM_CODE.ROBBER_LEADER


# 清剿能不能开：要有大世界，且至少有一个能用的刷怪区
# （没有刷怪区的话匪队建不出来，也删不掉，等于这个玩法不成立）
static func is_available() -> bool:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return false
    return _has_wild_area()


static func _has_wild_area() -> bool:
    for _name: String in WSData.wild_area_node_info.keys():
        if WSData.get_wild_generate_area_node(_name) != null:
            return true
    return false


# 在村周围刷一伙 6 人弱匪。返回 {"ok", "team_uid", "position", "reason"}
static func spawn_gang(_dispatch_id: String, _location_code: String) -> Dictionary:
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return _fail("no_world")
    if _location_code == "":
        return _fail("no_location")

    var _position: Vector2 = EconomyBountyUtils.get_near_location_position(_mworld, _location_code)
    if _position == Vector2.ZERO:
        return _fail("no_position")

    # 刷怪区：MWTeamRobber 删队时要靠它回收能量，名字空 / 节点不在都会崩
    var _area_name: String = EconomyBountyUtils._get_nearest_wild_area_name(_position)
    if _area_name == "":
        return _fail("no_wild_area")
    if WSData.get_wild_generate_area_node(_area_name) == null:
        return _fail("no_wild_area")

    var _spawn_code: String = SPAWN_CODE_PREFIX + _dispatch_id
    var _team_json: Dictionary = EconomyBountyUtils._build_gang_team_json(
        TEMPLATE_TEAM_CODE,
        EconomyDispatchConstants.GANG_COUNT,
        _position,
        _spawn_code
    )
    if _team_json.is_empty():
        return _fail("build_failed")

    # _build_gang_team_json 按 spawn 代码查队名，查不到会退化成代码本身，这里改回模板那伙强盗的名字
    _team_json["team_name"] = NpcTeamConfig.get_npc_team_name_by_code(TEMPLATE_TEAM_CODE)
    _team_json["generate_origin"] = _area_name

    _mworld.create_team(_team_json)

    var _team_uid: String = str(_team_json.get("uid", ""))
    if _team_uid == "":
        return _fail("no_uid")
    return {"ok": true, "team_uid": _team_uid, "position": _position, "reason": ""}


# 按 uid 找匪队节点；不在（被撤 / 读档丢了 / 已删）返回 null
static func find_gang(_gang_team_uid: String) -> MWTeam:
    if _gang_team_uid == "":
        return null
    var _node = WSData.get_team_node(_gang_team_uid)
    if _node == null or not is_instance_valid(_node):
        return null
    if _node.is_queued_for_deletion():
        return null
    return _node


# 撤掉匪队（走原版删队流程，不直接 queue_free）
static func remove_gang(_gang_team_uid: String) -> void:
    var _node: MWTeam = find_gang(_gang_team_uid)
    if _node == null:
        return
    _node.change_status_to_delete()


static func _fail(_reason: String) -> Dictionary:
    return {"ok": false, "team_uid": "", "position": Vector2.ZERO, "reason": _reason}
