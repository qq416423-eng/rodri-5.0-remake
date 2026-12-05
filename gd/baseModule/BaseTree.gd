# FIX-A: 去重 — 保留 baseModule/object/BaseTree.gd 的 class_name，本文件去掉重名并保留 extends
# FIX-A: 去重结束
extends Node2D

@onready var body_node = $Body
@onready var flyer_adhering_node = preload("res://tscn/game/soldier/FlyerAdhering.tscn")
@onready var flyer_root_node = $FlyerRoot

var count = 0
var is_transparency = false

func _on_cover_box_body_entered(_body):
    count += 1
    _handle_transparency()

func _on_cover_box_body_exited(_body):
    count -= 1
    if count < 0:
        count = 0

    _handle_transparency()

func _handle_transparency():
    var _is_transparency = false
    if count > 0:
        _is_transparency = true

    if is_transparency != _is_transparency:
        is_transparency = _is_transparency
        if is_transparency:
            body_node.modulate.a = 0.5
        else:
            body_node.modulate.a = 1


func _on_arrow_check_box_area_entered(_area):

    if not CommonUtils.prob_true(BattleSceneConfig.FLYER_BLOCKED_PROB):
        return


    var _flyer_node: Flyer = _area.owner
    _flyer_node.stop()
    # 性能优化: 插箭特效从对象池复用(不再instantiate/queue_free)
    var _flyer_adhering_instance: FlyerAdhering = FlyerAdhering.get_from_pool(flyer_adhering_node)
    CommonUtils.reparent_if_needed(_flyer_adhering_instance, flyer_root_node)
    _flyer_adhering_instance.init(_flyer_node)
    _flyer_node.destory()
