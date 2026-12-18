class_name GameRoot2 extends Node2D

@onready var start_interface: StartInterface =$StartInterface

const BATTLE_SCENE_NODE = preload("res://tscn/game/BattleScene.tscn")

const M_WORLD_SCENE_NODE_PATH = "res://tscn/game/MWorldScene.tscn"


var is_in_battle: = false
var allow_check_world_load: = false

var is_new_game: = false


var temp_battle_id: = ""

func _ready():
    GlobalNode.game_root = self
    GlobalNode.start_interface = start_interface
    set_physics_process(false)




    if GameConfig.QUICK_ACCESS_TO_SAVE:
        start_interface.load_game_interface_node.load(0)

func _physics_process(_delta: float)-> void:
    if allow_check_world_load:
        var _status = ResourceLoader.load_threaded_get_status(M_WORLD_SCENE_NODE_PATH)
        if _status == ResourceLoader.THREAD_LOAD_LOADED:

            var _node = ResourceLoader.load_threaded_get(M_WORLD_SCENE_NODE_PATH)
            _enter_world(_node, is_new_game)
            GlobalLoadPage.load_close_ani()


func change_to_battle_scene(_battle_id):
    is_in_battle = true

    var battle_scene_instance = BATTLE_SCENE_NODE.instantiate()
    GlobalNode.battle_scene = battle_scene_instance

    _add_battle_scene()

    # CUT-REINFORCE: 增援板块已砍除，战斗场景不再挂载战场视图/增援/人头同步三个节点。
    # 补丁: 原 BattleWorldView 还负责「进入战斗时隐藏大世界并切换相机」，砍除后在此补回，否则大世界与战斗场景叠加渲染（士兵出现在大世界）。
    if GlobalNode.mworld_scene != null and is_instance_valid(GlobalNode.mworld_scene):
        GlobalNode.mworld_scene.visible = false
        GlobalNode.mworld_scene.canvas_layer_node.hide()
        GlobalNode.mworld_scene.common_camera_node.enabled = false
        # CUT-REINFORCE 补丁: 原增援节点挂「大世界时间暂停」,砍除后大世界在战斗时仍后台跑队伍AI/野兵刷新/事件(卡顿嫌疑). 补:进入战斗暂停大世界逻辑处理(不移除,返回时恢复)
        GlobalNode.mworld_scene.process_mode = Node.PROCESS_MODE_DISABLED
    battle_scene_instance.common_camera_node.enabled = true
    battle_scene_instance.common_camera_node.make_current()
    # CUT-REINFORCE 补丁: 原 BattleWorldView 还负责进入战斗时把时间复位为 1 倍速（否则大世界双击加速后进战斗会以加速态运行），砍除后在此补回
    # CUT-REINFORCE 补丁: 静音大世界环境音(原 BattleWorldView._mute_world_audio 的职责)——
    # 雨声节点在 GlobalSoundManager 子树下, 不在 mworld_scene 里, visible/process_mode 都管不到它
    _mod_mute_world_audio()
    GlobalTimeControl.time_normal()

    get_tree().paused = false


    battle_scene_instance.call_deferred("init_by_battle_id", _battle_id)

    GlobalSoundManager.change_music(GlobalSoundManager.BG_MUSIC_TYPE_ENUM.BATTLE)


func contine_mult_turn_battle_ani(_battle_id: String)-> void:
    temp_battle_id = _battle_id


    BattleSceneTransition.connect("fade_out_ani_finish_sign", _contine_mult_turn_battle)
    BattleSceneTransition.play_fade_out()

    BattleSceneTransition.init_info(_battle_id, false)
    BattleSceneTransition.connect("fade_in_ani_finish_sign", fade_in_ani_finish_follow_enter_battle)


func change_to_battle_scene_ani(_battle_id: String)-> void:
    temp_battle_id = _battle_id


    BattleSceneTransition.connect("fade_out_ani_finish_sign", fade_out_ani_finish_follow_enter_battle)
    BattleSceneTransition.play_fade_out(true)

    BattleSceneTransition.init_info(_battle_id, true)
    BattleSceneTransition.connect("fade_in_ani_finish_sign", fade_in_ani_finish_follow_enter_battle)

func fade_out_ani_finish_follow_enter_battle()-> void:
    change_to_battle_scene(temp_battle_id)
    BattleSceneTransition.disconnect("fade_out_ani_finish_sign", fade_out_ani_finish_follow_enter_battle)

func fade_in_ani_finish_follow_enter_battle()-> void:
    BattleSceneTransition.disconnect("fade_in_ani_finish_sign", fade_in_ani_finish_follow_enter_battle)
    GlobalNode.battle_scene.transition_ani_fade_in_follow()

func change_to_mworld_ani()-> void:

    BattleSceneTransition.play_fade_out(false)


func change_to_mworld():

    is_in_battle = false
    # CUT-REINFORCE: 增援板块已砍除，无需再通知战场视图做世界返回准备
    _remove_battle_scene()





    _add_mworld_scene()

    # CUT-REINFORCE 补丁: 恢复大世界显示与相机（原 BattleWorldView.prepare_for_world_return 的职责）
    GlobalNode.mworld_scene.visible = true
    GlobalNode.mworld_scene.canvas_layer_node.show()
    GlobalNode.mworld_scene.common_camera_node.enabled = true
    GlobalNode.mworld_scene.common_camera_node.make_current()
    # CUT-REINFORCE 补丁: 返回世界时恢复大世界的逻辑处理（与进入战斗时 process_mode=DISABLED 配对）
    GlobalNode.mworld_scene.process_mode = Node.PROCESS_MODE_INHERIT

    GlobalNode.mworld_scene.switch_back()

    # CUT-REINFORCE 补丁: 恢复大世界环境音(原 BattleWorldView._restore_world_audio 的职责)
    _mod_restore_world_audio()
    GlobalSoundManager.change_music(GlobalSoundManager.BG_MUSIC_TYPE_ENUM.DEFAULT)


func change_to_start_interface()-> void:
    GlobalLoadPage.load_open_ani()

    self.add_child(GlobalNode.start_interface)
    start_interface.play_recover_node_animation_part01()
    GlobalSoundManager.change_music(GlobalSoundManager.BG_MUSIC_TYPE_ENUM.DEFAULT)


var _pending_reload: Dictionary = {}


func load_recent_save() -> bool:
    # 先读完存档再开始退场，失败时保留当前世界和玩家进度。
    if not _pending_reload.is_empty():
        return true
    _pending_reload = GlobalSave.read_snapshot(GlobalSave.current_save_code)
    if _pending_reload.is_empty():
        return false
    GlobalLoadPage.load_open_ani()

    self.add_child(GlobalNode.start_interface)
    start_interface.play_recover_node_animation_part01(true)
    return true


func _contine_mult_turn_battle()-> void:
    _remove_battle_scene()

    var battle_scene_instance: BattleScene = BATTLE_SCENE_NODE.instantiate()
    GlobalNode.battle_scene = battle_scene_instance

    _add_battle_scene()

    # CUT-REINFORCE: 增援板块已砍除，连续战斗重建场景时不再挂载增援节点

    battle_scene_instance.current_battle_id = temp_battle_id
    battle_scene_instance.init_maybe_mult_turn(
        GlobalTempData.mult_battle_player_simple_json_list,
        GlobalTempData.mult_battle_enemy_simple_json_list,
        GlobalTempData.mult_battle_ally_simple_json_list,
    )


    BattleSceneTransition.disconnect("fade_out_ani_finish_sign", _contine_mult_turn_battle)

func _add_battle_scene():
    self.add_child(GlobalNode.battle_scene)

func _remove_battle_scene():

    GlobalNode.battle_scene.queue_free()
    # 显式置空，确保_process中的300帧超时能正确触发，防止状态永久卡死
    GlobalNode.battle_scene = null

func _add_mworld_scene():
    if GlobalNode.mworld_scene.get_parent() == self:
        return
    self.add_child(GlobalNode.mworld_scene)

# CUT-REINFORCE: 增援板块已砍除，原 _attach_battle_world_view / _attach_battle_headcount_sync / _attach_battle_reinforcement / _prepare_battle_world_view_return 四个函数随之移除（三份脚本已删）

func _remove_mworld_scene():
    call_deferred("remove_child", GlobalNode.mworld_scene)


func _enter_world(_node, need_save_new: bool = false)-> void:

    _repair_player_data()

    var _node_instance = _node.instantiate()
    GlobalNode.mworld_scene = _node_instance
    add_child(_node_instance)
    _node_instance.init(WSData.init_world_data)
    set_physics_process(false)
    allow_check_world_load = false


    if need_save_new:
        GlobalSave.save_new()
        GlobalSoldierInfo.handle_hero_location_data()

    start_interface.play_ani_enter_wall_part02()
    GlobalTempData.reset_mult_battle_data()


    UnitTreeConstants.handle_unit_tree_upgrade_data()


func _repair_player_data()-> void:
    var _player_hero_json: Dictionary = SoldierUtils.get_player_hero_json()

    if not _player_hero_json.has("reputation_value"):
        _player_hero_json.reputation_value = 0.0



    if not _player_hero_json.has("morality_value"):
        _player_hero_json.morality_value = 0.0


    if not _player_hero_json.has("belong_country"):
        _player_hero_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

    if _player_hero_json.belong_country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        _player_hero_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

    var _player_team_json: Dictionary = TeamUtils.get_player_team_json()
    if not _player_team_json.has("belong_country"):
        _player_team_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION

    if _player_team_json.belong_country == WSCountryData.COUNTRY_NAME_ENUM.NONE:
        _player_team_json.belong_country = WSCountryData.COUNTRY_NAME_ENUM.PLAYER_FACTION


func _remove_start_interface():

    GlobalNode.start_interface.clear_custom_battle_soldier_box_list_node()
    call_deferred("remove_child", GlobalNode.start_interface)


func _on_start_interface_allow_load_world_sign()-> void:

    get_tree().paused = false
    set_physics_process(true)
    allow_check_world_load = true

func _on_start_interface_enter_world_ani_finish_sign()-> void:
    _remove_start_interface()


func _on_start_interface_enter_save_world_sign()-> void:

    start_interface.play_ani_enter_wall_part01()

    _async_load_world()
    is_new_game = false

func _async_load_world()-> void:
    GlobalLoadPage.load_open_ani()
    ResourceLoader.load_threaded_request(M_WORLD_SCENE_NODE_PATH)



func _on_start_interface_enter_new_world_sign()-> void:


    WSLocationData.init_data()

    GlobalEventData.reset()
    GlobalNpcTeamData.reset()



    start_interface.play_ani_enter_wall_part01()

    _async_load_world()
    is_new_game = true




func _on_start_interface_recover_animation_part_01_finish_sign(_is_to_world: bool)-> void:


    remove_child(GlobalNode.mworld_scene)
    GlobalNode.mworld_scene = null

    WSLinkData.clear()
    WSData.clear_data()
    WSLocationData.clear_data()
    GlobalSoldierInfo.reset_hero_dic()
    GlobalCountryData.reset()

    if _is_to_world:

        GlobalSave.apply_snapshot(_pending_reload)
        _pending_reload = {}


        _async_load_world()
        is_new_game = false
        get_tree().paused = false
        set_physics_process(true)
        allow_check_world_load = true
    else:
        get_tree().paused = false
        start_interface.create_battle_scene()
        start_interface.play_recover_node_animation_part02()
        GlobalLoadPage.load_close_ani()
        GlobalSave.load_custom_battle_data()


# CUT-REINFORCE 补丁: 搬 v60x BattleWorldView._mute_world_audio —— 进战斗静音大世界环境音
const WORLD_AUDIO_BUS_NAME = "WorldAmbience"

func _mod_mute_world_audio() -> void :
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return
    var _rain_node: AudioStreamPlayer = GlobalSoundManager.rain_sfx_node
    if not _mworld.has_meta("battle_world_audio_state"):
        var _bus_index: int = AudioServer.get_bus_index(WORLD_AUDIO_BUS_NAME)
        var _bus_created: bool = false
        if _bus_index < 0:
            AudioServer.add_bus()
            _bus_index = AudioServer.bus_count - 1
            AudioServer.set_bus_name(_bus_index, WORLD_AUDIO_BUS_NAME)
            _bus_created = true
        AudioServer.set_bus_mute(_bus_index, true)
        _mworld.set_meta("battle_world_audio_state", {
            "bus_created": _bus_created,
            "rain_bus": str(_rain_node.bus) if _rain_node != null else "",
        })
        if _rain_node != null:
            _rain_node.bus = WORLD_AUDIO_BUS_NAME
    else:
        var _bus_index2: int = AudioServer.get_bus_index(WORLD_AUDIO_BUS_NAME)
        if _bus_index2 >= 0:
            AudioServer.set_bus_mute(_bus_index2, true)

func _mod_restore_world_audio() -> void :
    var _mworld = GlobalNode.mworld_scene
    if _mworld == null or not is_instance_valid(_mworld):
        return
    if not _mworld.has_meta("battle_world_audio_state"):
        return
    var _audio_state: Dictionary = _mworld.get_meta("battle_world_audio_state")
    var _rain_node: AudioStreamPlayer = GlobalSoundManager.rain_sfx_node
    if _rain_node != null and str(_audio_state.rain_bus) != "":
        _rain_node.bus = str(_audio_state.rain_bus)
    var _bus_index: int = AudioServer.get_bus_index(WORLD_AUDIO_BUS_NAME)
    if _bus_index >= 0 and bool(_audio_state.bus_created):
        AudioServer.remove_bus(_bus_index)
    _mworld.remove_meta("battle_world_audio_state")