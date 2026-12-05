class_name FPSRoot extends Label

@onready var fps_value_node: Label = $FPSValue

var counter = 0

# RND-C: 接线-合成渲染开关状态文本（同 v60x）
var _composite_state_text: = ""

# RND-C: 接线-点击面板切换合成渲染开关（同 v60x）
func _ready()-> void:

    mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(_event: InputEvent)-> void:
    if _event is InputEventMouseButton and _event.pressed and _event.button_index == MOUSE_BUTTON_LEFT:
        _toggle_composite_renderer()
        _event.accept_event()

# RND-C: 接线-切换 SoldierBodyCompositeRenderer 运行时开关
func _toggle_composite_renderer()-> void:
    if GlobalNode.battle_scene == null or not is_instance_valid(GlobalNode.battle_scene):
        return
    var _renderer = GlobalNode.battle_scene.get_node_or_null("SoldierBodyCompositeRenderer")
    if _renderer == null:
        return
    var _next: bool = not(_renderer.is_runtime_enabled())
    _renderer.set_runtime_enabled(_next)
    _composite_state_text = "合成: " +("开" if _next else "关(原版)")
    _refresh_fps()
func show_or_hide(_is_show: bool):
    if _is_show:
        self.show()
        set_physics_process(true)
    else:
        self.hide()
        set_physics_process(false)

func _physics_process(_delta: float) -> void :
    counter += 1
    if counter >= 30:
        _refresh_fps()
        counter = 0

# 性能调试面板: 除FPS外追加DrawCalls/对象数/逻辑与物理耗时, 用于验证战斗优化效果
func _refresh_fps() -> void :
    var fps = Engine.get_frames_per_second()
    var draw_calls = RenderingServer.get_rendering_info(
        RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
    )
    var object_count = Performance.get_monitor(
        Performance.OBJECT_COUNT
    )
    var process_time = Performance.get_monitor(
        Performance.TIME_PROCESS
    ) * 1000.0
    var physics_time = Performance.get_monitor(
        Performance.TIME_PHYSICS_PROCESS
    ) * 1000.0
    var text = "FPS: %d\nDrawCalls: %d\nObjects: %d\nProcess: %.2f ms\nPhysics: %.2f ms" % [
        fps,
        draw_calls,
        object_count,
        process_time,
        physics_time
    ]
    # RND-C: 接线-面板末尾追加合成渲染开关状态（同 v60x）
    if StringUtils.is_not_empty(_composite_state_text):
        text += "\n" + _composite_state_text
    CommonUtils.set_text(fps_value_node, text)
