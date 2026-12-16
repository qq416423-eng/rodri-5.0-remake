extends Node
# 远程冲锋应与 cc58440 的逐人搜索等价。近战改用固定战况检查实际选中的敌人。
const UNIT = {"uid":"regular_soldier_0053","horse":{"uid":"horse_0001"},"weapon1":{"uid":"oh_lance_0016"}}
const ARCHER = {"uid":"regular_soldier_0013","weapon1":{"uid":"th_bow_0001"}}
const STATUS = BSSoldierConstants.LIVING_STATUS_ENUM
var battle: BattleScene
var frames := 0
var failures := 0
var checks := 0

func _ready():
    seed(20261206)
    TestTeamData.soldier_json_player_list = [
        {"soldier":UNIT.duplicate(true), "count":1},
        {"soldier":ARCHER.duplicate(true), "count":1},
    ]
    TestTeamData.soldier_json_enemy_list = [{"soldier":UNIT.duplicate(true), "count":16}]
    TestTeamData.soldier_hero_list = []
    TestTeamData.soldier_hero_enemy_list = []
    var root = load("res://tscn/test/TestBattleScene.tscn").instantiate()
    add_child(root)
    battle = root.get_node("BattleScene")

func _reference(unit, candidates):
    var best = null
    var best_score = CommonConstants.INT_MAX
    for candidate in candidates:
        if not SoldierUtils.is_living_by_soldier_node(candidate):
            continue
        if CommonUtils.in_scope(unit, candidate, unit.get_attack_range()):
            return candidate
        var n = candidate.get("enemy_attack_intent_count")
        var score = unit._get_attack_inverse_weight(0 if n == null else n, candidate.global_position)
        if score < best_score:
            best = candidate
            best_score = score
    return best

func _process(_delta):
    frames += 1
    if not battle.is_ready:
        if frames >= 900:
            get_tree().quit(2)
        return
    set_process(false)
    var archer: BSSoldier
    var rider: BSSoldier
    for soldier: BSSoldier in battle.living_player_soldier_node_list:
        if soldier.is_use_remote_weapon():
            archer = soldier
        else:
            rider = soldier
    var candidates := battle.living_enemy_soldier_node_list
    if candidates.size() != 16 or archer == null or rider == null:
        push_error("Expected one archer, one rider and 16 enemies")
        get_tree().quit(3)
        return
    _check_archer(archer, candidates)
    _check_melee(rider, archer, candidates)
    print("MELEE_CHECK checks=", checks, " total_failures=", failures)
    get_tree().quit(0 if failures == 0 else 1)

func _check_archer(unit: BSSoldier, candidates: Array):
    unit.is_charge = true
    var rng := RandomNumberGenerator.new()
    rng.seed = 2468
    var dist: float = unit.get_attack_range()
    var trials := 1000
    for trial in trials:
        for i in candidates.size():
            var target = candidates[i]
            var delta_pos := Vector2(rng.randf_range(-1200,1200),rng.randf_range(-500,500))
            var alive := rng.randi_range(0,4) != 0
            target.enemy_attack_intent_count = rng.randi_range(0,8)
            match trial % 10:
                0:
                    alive = false
                1:
                    # 等距离、等权重，保留遍历顺序。
                    alive = true
                    delta_pos = Vector2(dist+30, 0)
                    target.enemy_attack_intent_count = 1
                2:
                    # 正好处在范围边界和刚刚进入范围。
                    alive = true
                    delta_pos = Vector2(dist - i*0.1, 0)
            target.living_status = STATUS.ACTIVE if alive else STATUS.DEATH
            target.global_position = unit.global_position + delta_pos
        if unit._physics_shape_search(0) != _reference(unit, candidates):
            failures += 1
    print("CHARGE_EQ archer trials=", trials, " failures=", failures)

func _expect(ok: bool, scenario: String):
    checks += 1
    if not ok:
        failures += 1
        push_error("Melee targeting failed: " + scenario)

func _check_melee(rider: BSSoldier, ally: BSSoldier, candidates: Array):
    # 同一帧内检查死亡、锁定人数和近距离移动，故意保留位置索引。
    var a: BSSoldier = candidates[0]
    var b: BSSoldier = candidates[1]
    var origin := Vector2(-1, -1)
    rider.global_position = origin
    rider.is_charge = true
    ally.global_position = origin + Vector2.RIGHT
    for target: BSSoldier in candidates:
        target.living_status = STATUS.DEATH
        target.enemy_attack_intent_count = 0
        target.global_position = origin + Vector2(700, 0)
    a.living_status = STATUS.ACTIVE
    b.living_status = STATUS.ACTIVE
    a.global_position = origin + Vector2(36, 0)
    b.global_position = origin + Vector2(20, 0)
    battle._enemy_grid.refresh_frame = -1
    battle.scene_mode = BattleConstants.BATTLE_SCENE_MODE_ENUM.BATTLE_MODE
    _expect(rider._physics_shape_search(0) == b, "nearer opponent across cell boundary, ignore ally")
    a.global_position = origin + Vector2(23, 0)
    for n in [1, 2]:
        a.enemy_attack_intent_count = n
        _expect(rider._physics_shape_search(0) == a, "join nearby allies: " + str(n))
    a.global_position = origin + Vector2(17, 0)
    a.enemy_attack_intent_count = 3
    _expect(rider._physics_shape_search(0) == b, "avoid becoming fourth attacker")
    a.global_position = origin + Vector2(23, 0)
    a.enemy_attack_intent_count = 0
    rider._set_attack_target(a)
    _expect(rider.search_enemy() and rider.attack_target == a, "keep close lock")
    _expect(a.enemy_attack_intent_count == 1, "no duplicate lock count")
    a.living_status = STATUS.DEATH
    _expect(rider.search_enemy() and rider.attack_target == b, "replace dead target immediately")
    _expect(a.enemy_attack_intent_count == 0 and b.enemy_attack_intent_count == 1, "transfer lock")
    b.living_status = STATUS.DEATH
    _expect(not rider.search_enemy() and rider.attack_target == null, "clear last lock")
    _expect(b.enemy_attack_intent_count == 0, "remove last attacker")

    # 刚好在攻击距离上的目标还不能打，即使有队友围攻也应让位给能打到的敌人。
    a.living_status = STATUS.ACTIVE
    b.living_status = STATUS.ACTIVE
    var reach: float = rider.get_attack_range()
    a.global_position = origin + Vector2(reach, 0)
    b.global_position = origin + Vector2(reach - 1, 0)
    a.enemy_attack_intent_count = 1
    _expect(rider._physics_shape_search(0) == b, "strict attack range")
    a.enemy_attack_intent_count = 0
    rider.is_charge = false
    a.global_position = origin + Vector2(12, 0)
    b.global_position = origin + Vector2(30, 0)
    a.collision_shape_2d_node.disabled = true
    _expect(rider._physics_shape_search(80) == b, "skip disabled body outside charge")
    a.collision_shape_2d_node.disabled = false
    var layer := a.collision_layer
    a.collision_layer = 0
    _expect(rider._physics_shape_search(80) == b, "respect collision layer outside charge")
    a.collision_layer = layer

    # 重新布置远距离战线，主动失效索引，模拟新一轮位置采样。
    rider.is_charge = true
    a.global_position = origin + Vector2(640, 0)
    b.global_position = origin + Vector2(660, 0)
    battle._enemy_grid.refresh_frame = -1
    _expect(rider._physics_shape_search(0) == a, "global fallback")
    rider._set_attack_target(b)
    _expect(rider._physics_shape_search(0) == b, "hold front target during approach")
    b.living_status = STATUS.DEATH
    _expect(rider.search_enemy() and rider.attack_target == a, "lost front target")
    rider._set_attack_target(null)

    # 反方向索敌时，玩家与友军都应出现在同一侧。
    battle.living_player_soldier_node_list.erase(ally)
    ally.bs_group = BSSoldierConstants.BS_GROUP_ENUM.TEAMMATE_GROUP
    battle.living_teammate_soldier_node_list.append(ally)
    battle._ally_grid.refresh_frame = -1
    a.is_charge = true
    a.global_position = origin + Vector2(30, 0)
    ally.global_position = origin + Vector2(14, 0)
    _expect(a._physics_shape_search(0) == ally, "enemy can engage teammate")
    ally.living_status = STATUS.DEATH
    _expect(a._physics_shape_search(0) == rider, "enemy can engage player")

    # 低帧率下的中途复查只针对近战追击，不打断骑枪、守卫和远程指令。
    a.global_position = origin + Vector2(310, 0)
    b.global_position = origin + Vector2(35, 0)
    b.living_status = STATUS.ACTIVE
    battle._enemy_grid.refresh_frame = -1
    rider._set_attack_target(a)
    rider.check_nearby_opponent()
    _expect(rider.attack_target == a, "do not interrupt lance")
    var lance := rider.get_main_weapon_json()
    rider.bs_soldier_prop.main_weapon_json = lance.duplicate(true)
    rider.bs_soldier_prop.main_weapon_json.btype = ""  # 模拟收枪后使用普通近战武器
    rider.guard_rect = Rect2(origin, Vector2(200, 100))
    rider.check_nearby_opponent()
    _expect(rider.attack_target == a, "do not redirect guards")
    rider.guard_rect = Rect2()
    rider.check_nearby_opponent()
    _expect(rider.attack_target == b, "redirect melee pursuit to nearby opponent")
    b.living_status = STATUS.DEATH
    rider._set_attack_target(a)
    rider.check_nearby_opponent()
    _expect(rider.attack_target == a, "keep pursuing if no nearby target")
    rider.bs_soldier_prop.main_weapon_json = lance

    # 两个方向都有敌人。相近时偏向敌军主力，但眼前可攻击的目标排在最前面。
    rider._set_attack_target(null)
    b.living_status = STATUS.ACTIVE
    a.global_position = origin + Vector2(-35, 0)
    b.global_position = origin + Vector2(35, 0)
    for i in range(2, candidates.size()):
        candidates[i].living_status = STATUS.ACTIVE
    battle._enemy_grid.refresh_frame = -1
    _expect(rider._physics_shape_search(0) == b, "prefer main engagement over outward pursuit")
    a.global_position = origin + Vector2(40, 0)
    b.global_position = origin + Vector2(20, 0)
    a._set_attack_target(rider)
    _expect(rider._physics_shape_search(0) == a, "answer nearby attacker")
    a.global_position = origin + Vector2(reach + 1, 0)
    a.enemy_attack_intent_count = 1
    b.global_position = origin - Vector2(reach - 1, 0)
    b.enemy_attack_intent_count = 6
    _expect(rider._physics_shape_search(0) == b, "reachable opponent outranks all bonuses")
    a._set_attack_target(null)
