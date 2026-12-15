class_name BSSoldierAvatarTag extends Node2D

@onready var base_texture_progress_node: TextureProgressBar = $BaseTextureProgress
@onready var base_texture_progress_shadow_node: TextureProgressBar = $BaseTextureProgressShadow

# 保留原生径向进度条。背景和头像各图层只提交绘制命令，不再实例化整套头像场景。
const BACKGROUND = preload("res://resource/bs/ui/soldier/soldier_avatar_tag_shadow.png")
const PORTRAIT_REGION := Rect2(34, 58, 28, 28)
class PortraitLayer:
    var texture: Texture2D
    var self_modulate := Color.WHITE

var _portrait: Array[PortraitLayer] = []
var _frame: Texture2D
const MW_TEAM_AVATAR_FRAME_ENEMY = preload("res://resource/mw/mwTeam/mw_team_avatar_frame_enemy.png")
const MW_TEAM_AVATAR_FRAME_MY_TEAM = preload("res://resource/mw/mwTeam/mw_team_avatar_frame_my_team.png")
const MW_TEAM_AVATAR_FRAME_TEAMMATE = preload("res://resource/mw/mwTeam/mw_team_avatar_frame_teammate.png")

var ratio = 100.0

var ratio_bak = 100.0

func _physics_process(_delta):
    if ratio_bak >= ratio:
        ratio_bak -= 0.25
        base_texture_progress_shadow_node.value = ratio_bak

func _draw() -> void:
    draw_texture_rect(BACKGROUND, Rect2(-22, -22, 44, 44), false)

func _ready() -> void:
    base_texture_progress_node.draw.connect(_draw_portrait)

func _draw_portrait() -> void:
    var bar := base_texture_progress_node
    if _frame != null:
        bar.draw_texture_rect(_frame, Rect2(6, 4, 28, 30), false)
    for layer in _portrait:
        if layer.texture != null:
            bar.draw_texture_rect_region(layer.texture, Rect2(6, 6, 28, 28), PORTRAIT_REGION, layer.self_modulate)

func init(_node: BSSoldier):
    var prop := _node.bs_soldier_prop
    _portrait.clear()
    var parts := [prop.body_json, prop.hair_json, prop.armour_json]
    if GlobalPlayerConfig.is_show_hero_helmet_in_battle_scene or not SoldierUtils.is_hero_by_soldier_prop(prop):
        parts.append(prop.helmet_json)
    for part in parts:
        var layer := PortraitLayer.new()
        CommonUtils.update_texture(layer, part)
        _portrait.append(layer)
    match _node.bs_group:
        BSSoldierConstants.BS_GROUP_ENUM.PLAYER_GROUP:
            _frame = MW_TEAM_AVATAR_FRAME_MY_TEAM
        BSSoldierConstants.BS_GROUP_ENUM.TEAMMATE_GROUP:
            _frame = MW_TEAM_AVATAR_FRAME_TEAMMATE
        BSSoldierConstants.BS_GROUP_ENUM.ENEMY_GROUP:
            _frame = MW_TEAM_AVATAR_FRAME_ENEMY
    base_texture_progress_node.queue_redraw()
    update_progress(_node.bs_soldier_prop.hp_max, _node.hp)

func update_progress(_max, _value):
    var _ratio = 0
    if _value <= 0:
        _ratio = 0

    _ratio = _value * 100.0 / _max
    if _ratio == ratio:
        return

    ratio = _ratio
    _update_progress()

func disappear():
    var fade := create_tween()
    fade.tween_property(self, "modulate:a", 0.0, 1.0)
    fade.tween_callback(_stop)

func _stop():
    set_physics_process(false)

func _update_progress():
    base_texture_progress_node.value = ratio
