extends "res://tools/probe_soldier.gd"
# godot --headless --fixed-fps 60 res://tools/ProbeBudget.tscn
# PROBE_TEAM=default / firearm / stress / cavalry / effects。effects 可指定 PROBE_SHOT_DIR 截图。
# 所有在树内的士兵都按实际子树递归计数，包括根、内部子节点、临时特效和尸体。
const LIMIT := 38
var _units: Array[BSSoldier] = []
var _peak := 0
var _over := 0
var _samples := 0
var _team := OS.get_environment("PROBE_TEAM")
var _hero: BSSoldier
var _spawn_count := 0
var _buff_seen := false
var _enemy: BSSoldier

func _ready() -> void:
    get_tree().node_added.connect(_added)
    if _team in ["stress", "cavalry"]:
        var group := [{"soldier": {"uid": "wild_soldier_0003"}, "count": 40}]
        if _team == "cavalry":
            group = [{"soldier": {"uid": "regular_soldier_0053", "horse": {"uid": "horse_0001"}, "weapon1": {"uid": "oh_lance_0016"}}, "count": 24}]
        TestTeamData.soldier_json_player_list = group.duplicate(true)
        TestTeamData.soldier_json_enemy_list = group.duplicate(true)
    super._ready()
    _guard.replay = PackedInt32Array([60])
    _last = 260 if _team == "effects" else 1500
    if OS.get_environment("PROBE_LAST") != "":
        _last = int(OS.get_environment("PROBE_LAST"))

func _added(node: Node) -> void:
    if node is BSSoldier:
        _units.append(node)
        _spawn_count += 1

func _process(_delta: float) -> void:
    _frame += 1
    if _frame == 30 and _team != "effects":
        _bs.get_node("CanvasLayer/BattleStartButton").pressed_sign.emit()
    if _team == "effects" and _frame >= 60:
        _effects()
    var low := 9999
    var high := 0
    var total := 0
    for s in _units:
        if not is_instance_valid(s) or not s.is_inside_tree():
            continue
        var count := _count(s)
        _samples += 1
        total += count
        low = mini(low, count)
        high = maxi(high, count)
        if count > LIMIT:
            _over += 1
        if count > _peak:
            _peak = count
            print("BUDGET peak=", count, " frame=", _frame, " unit=", s.name)
            if count > LIMIT and OS.get_environment("PROBE_DUMP") != "":
                var lines := []
                _dump(s, 0, lines)
                print("\n".join(lines))
    if _frame in [60, 300, 900, _last]:
        print("BUDGET frame=", _frame, " min=", low, " max=", high, " total=", total)
    if _frame >= _last:
        var ok := _spawn_count >= 2 and _samples > 0 and _over == 0
        if _team == "effects":
            ok = ok and _buff_seen and is_instance_valid(_hero) and _hero.soldier_buff_manager_node.buff_node_dic.is_empty()
        print("BUDGET_RESULT team=", _team, " soldiers=", _spawn_count, " samples=", _samples, " peak=", _peak, " over=", _over, " ok=", ok)
        get_tree().quit(0 if ok else 1)

func _effects() -> void:
    if _frame == 60:
        _hero = _bs.living_player_soldier_node_list[0]
        assert(_hero.bs_soldier_avatar_tag_instance != null)
        _hero.choose()
        _hero.enter_shoal()
        _hero.bs_soldier_avatar_tag_instance.update_progress(100, 57)
        _hero.add_chat("战斗测试")
        _hero.soldier_buff_manager_node.add_buff(SoldierBuffConstants.BUFF_TYPE_ENUM.PLUS_ATK, {"time_left_seconds": 1.0})
        _hero._show_damage_label(123, true)
        _hero._show_damage_label_miss()
        _hero.focus_effect()
        _buff_seen = not _hero.soldier_buff_manager_node.buff_node_dic.is_empty()
    if _frame == 110:
        _hero.exit_shoal()
        _hero.prepare_action = BSSoldierConstants.PREPARE_ACTION_ENUM.PICK_L_SHIELD
        _hero.start_wait_effect()
    if _frame == 190:
        for soldier in _bs.living_enemy_soldier_node_list:
            if soldier.bs_soldier_avatar_tag_instance != null:
                _enemy = soldier
                break
        assert(_enemy != null)
        _enemy.add_chat("战斗测试")
        _enemy._show_damage_label(42, false, 7)
        _enemy.show_stun_effect()
    if _frame == 220:
        _enemy.hide_stun_effect()
        _enemy.add_chat("撤退")
    var unit := _hero if _frame < 190 else _enemy
    _bs.common_camera_node.position = unit.global_position + Vector2(0, -42)
    _bs.common_camera_node.zoom = Vector2(3, 3)
    var folder := OS.get_environment("PROBE_SHOT_DIR")
    if folder != "" and (_frame in [129, 185, 210, 241] or (_frame >= 61 and _frame <= 110)):
        var img := get_viewport().get_texture().get_image()
        if img.save_png(folder.path_join("effect_%d.png" % _frame)) != OK:
            get_tree().quit(1)
