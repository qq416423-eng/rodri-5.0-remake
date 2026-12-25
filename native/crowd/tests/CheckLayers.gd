extends SceneTree
var errors := 0
var checks := 0

func _initialize():
    var probe = ClassDB.instantiate(&"RodriLayerProbe")
    var sprites: Array[Sprite2D] = []
    var textures: Array[Texture2D] = [null, GradientTexture1D.new(), GradientTexture1D.new()]
    var prev := []
    seed(73119)
    for i in 8:
        sprites.append(Sprite2D.new())
        probe.watch(i,sprites[i])
        sprites[i].texture_changed.connect(probe.invalidate.bind(i))
        prev.append(null)
    for step in 4096:
        var idx := randi_range(0,7)
        var sprite := sprites[idx]
        match randi_range(0,10):
            0: sprite.texture = textures[randi_range(0,2)]
            1: sprite.modulate = Color(randf(), randf(), randf(), randf())
            2: sprite.self_modulate = Color(randf(), 0, 1)
            3: sprite.hframes = randi_range(1,9)
            4: sprite.vframes = randi_range(1,9)
            5: sprite.visible = not sprite.visible
            6: sprite.position = Vector2(step, 5)
            7: sprite.frame = randi_range(0, sprite.hframes * sprite.vframes - 1)
            8: sprite.flip_h = not sprite.flip_h
            9: sprite.offset = Vector2(2,step)
            10: sprite.modulate = Color.WHITE
        var expected := 0
        for i in 8:
            var sp := sprites[i]
            var now = [sp.texture,sp.hframes,sp.vframes,sp.modulate,sp.self_modulate]
            if prev[i] != now:
                expected |= (1 << i)
            prev[i] = now
        verify(probe.changed(),expected)
    for i in 8:
        sprites[i].free()
        verify(probe.changed(),1 << i)
        verify(probe.changed(),0)
    print("PROBE checks=",checks," errors=",errors)
    quit(1 if errors else 0)

func verify(actual: int, expected: int):
    checks += 1
    if actual != expected:
        if errors < 4: print("MISS ",actual," expected ",expected)
        errors += 1
