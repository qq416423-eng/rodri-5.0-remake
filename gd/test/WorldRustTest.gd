extends Node

func _ready() -> void:
    var native = GlobalLocationData.world_math
    if native == null:
        push_error("world Rust extension missing")
        get_tree().quit(1)
        return
    var points := PackedVector2Array([Vector2(4, 3), Vector2(-4, 3), Vector2(10, 10), Vector2(6, 6)])
    assert(native.world_nearest(points, Vector2.ZERO, 26.0) == 0)
    assert(native.world_nearest(points, Vector2.ZERO, 25.0) == -1)
    var codes := []
    var expected := []
    for i in 160:
        var unit := Node2D.new()
        add_child(unit)
        unit.position = Vector2(i * 50, 0)
        WSData.team_node_info[i] = unit
        if i <= 10:
            expected.append(unit)
        if i < 39:
            codes.append(str(i))
            GlobalLocationData.city_node_dic[str(i)] = unit
    assert(GlobalLocationData.nearby_teams(Vector2.ZERO, 250000.0) == expected)
    var origin = get_child(0)
    var baseline := []
    var reference := EconomyMarketBgUtils.build_initial_state()
    GlobalLocationData.world_math = null
    for day in 120:
        EconomyMarketBgUtils.step_days(reference, 1)
        baseline.append(reference.duplicate(true))
    for engine in [null, native, native, null]:
        GlobalLocationData.world_math = engine
        var t := Time.get_ticks_usec()
        var total := 0
        for k in 2000:
            for unit in GlobalLocationData.nearby_teams(Vector2.ZERO, 250000.0):
                if CommonUtils.get_distance_square(origin, unit) <= 250000:
                    total += 1
        assert(total == 22000)
        var scan := Time.get_ticks_usec() - t
        t = Time.get_ticks_usec()
        for k in 5000:
            var code := GlobalLocationData.get_nearest_location_code_by_location_code_list(Vector2(50 * (k % 39), 0), codes)
            assert(code == str(k % 39))
        var pick := Time.get_ticks_usec() - t
        var state := EconomyMarketBgUtils.build_initial_state()
        t = Time.get_ticks_usec()
        for day in 120:
            EconomyMarketBgUtils.step_days(state, 1)
            assert(state == baseline[day])
        print("BENCH native=", engine != null, " scan=",scan," nearest=",pick," days=",Time.get_ticks_usec()-t)
    GlobalLocationData._reset_route()
    WSData.team_node_info.clear()
    GlobalLocationData.city_node_dic.clear()
    GlobalLocationData.world_math = native
    print("RESULT world 120 days passed")
    get_tree().quit()
