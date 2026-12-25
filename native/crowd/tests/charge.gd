extends SceneTree
# Run separately from the game, with the production GDExtension loaded.
class Unit extends Node2D:
    var living_status := 1
    var enemy_attack_intent_count := 0

func reference(units: Array, origin: Vector2, reach_sq: float, line: Vector2) -> int:
    var best := -1
    var minimum := INF
    for i in units.size():
        var unit: Unit = units[i]
        if unit.living_status != 1:
            continue
        var pos := unit.global_position
        var d2 := origin.distance_squared_to(pos)
        if d2 < reach_sq:
            return i
        var score := int(sqrt(d2)) + maxi(0, unit.enemy_attack_intent_count - 2) * 250
        score += clampi(int(-(pos - origin).dot(line)), 0, 220)
        if score < minimum:
            minimum = score
            best = i
    return best

func _init():
    seed(20261206)
    var roster = ClassDB.instantiate(&"ChargeRoster")
    var units := []
    var errors := 0
    for i in 64:
        units.append(Unit.new())
    if not roster.rebuild(units):
        quit(1)
        return
    for tick in 2048:
        if tick % 64 == 0:
            units.reverse()
            errors += int(not roster.rebuild(units))
        for unit in units:
            unit.living_status = 0 if tick % 16 == 0 else randi_range(0,1)
            unit.enemy_attack_intent_count = randi_range(0,6)
            unit.position = Vector2(randf_range(-500,500),randf_range(-500,500))
        var origin := Vector2(randf_range(-400,400),randf_range(-400,400))
        var line := origin.normalized() if tick % 2 else Vector2.ZERO
        if tick % 16 == 1:
            origin = Vector2.ZERO
            for i in 2:
                units[i].position = Vector2(70,0)
                units[i].living_status = 1
                units[i].enemy_attack_intent_count = 0
        var actual: int = roster.choose(origin, 4900.0, line, 1)
        errors += int(actual != reference(units, origin, 4900.0, line))
    units.pop_front().free()
    errors += int(roster.choose(Vector2.ZERO, 0.0, Vector2.ZERO, 1) != -2)
    for unit in units:
        unit.free()
    print("ROSTER comparisons=2048 stale=1 errors=", errors)
    quit(int(errors != 0))
