extends Node
# 固定场景下将冲锋分支与 cc58440 逐个候选的选择结果比较。
const UNIT = {"uid":"regular_soldier_0053","horse":{"uid":"horse_0001"},"weapon1":{"uid":"oh_lance_0016"}}
const STATUS = BSSoldierConstants.LIVING_STATUS_ENUM
var battle: Node
var frames := 0

func _ready():
    seed(20261206)
    TestTeamData.soldier_json_player_list = [{"soldier":UNIT.duplicate(true), "count":2}]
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
    var unit = battle.living_player_soldier_node_list[0]
    unit.is_charge = true
    var candidates = battle.list_search_target_soldier_node(unit.enemy_group_list)
    if candidates.size() != 16:
        get_tree().quit(3)
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 2468
    var dist: float = unit.get_attack_range()
    var failures := 0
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
        if unit._physics_shape_search(dist) != _reference(unit, candidates):
            failures += 1
    print("CHARGE_EQ trials=", trials, " failures=", failures)
    get_tree().quit(0 if failures == 0 else 1)
