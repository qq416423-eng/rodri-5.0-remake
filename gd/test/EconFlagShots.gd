# 经营支柱 M4 第 5 步: 地图上的执照旗子实拍（没有执照 / 小商人 / 商队主）
#
# 拍五张：都是大地图上的玩家队伍，看旗子有没有压住队伍头像和名字
#   50_flag_none          行脚商（没执照）：不挂旗
#   51_flag_small         小商人：banner_24_02.png（绿旗）
#   52_flag_caravan       商队主：banner_24_03.png（金旗）
#   53_flag_small_zoom    小商人放大 2 倍
#   54_flag_caravan_zoom  商队主放大 2 倍
#
# 用法：
#   ECON_SHOT_DIR=/root/workspace/design_round4/证据/m4-flag \
#   LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe GODOT_SILENCE_ROOT_WARNING=1 \
#   timeout 420 xvfb-run -a -s "-screen 0 1408x704x24" \
#   /opt/godot/Godot_v4.3-stable_linux.arm64 --audio-driver Dummy --fixed-fps 60 \
#   --path <项目目录> res://tscn/test/EconFlagShots.tscn
extends Control

# 进树之前先藏地图底图：软件渲染下整张大地图每帧太慢（和 EconWorldShots 同一招）。
# 队伍、据点、旗子都在 ObjectRoot 下，留着才能看「旗子有没有压住头像和名字」。
const HIDE_BEFORE_TREE: Array = ["MapRoot", "ClickEffectRoot", "PlayerPathLine"]

var _mworld: Node = null
var _out_dir: String = "/tmp/m4_flag_shots"
var _delay: float = 0.5


func _ready() -> void :
    get_window().size = Vector2i(1408, 704)

    var _env_dir: String = OS.get_environment("ECON_SHOT_DIR")
    if _env_dir != "":
        _out_dir = _env_dir
    DirAccess.make_dir_recursive_absolute(_out_dir)
    var _env_delay: float = float(OS.get_environment("ECON_SHOT_DELAY"))
    if _env_delay > 0.0:
        _delay = _env_delay

    await _setup_world()
    if _mworld == null:
        print("ECON_FLAG_SHOT 失败：大地图没起来")
        get_tree().quit(1)
        return

    await _shot_state("50_flag_none", EconomyOrderConstants.LICENSE_FOOT, 1.0)
    await _shot_state("51_flag_small", EconomyOrderConstants.LICENSE_SMALL, 1.0)
    await _shot_state("52_flag_caravan", EconomyOrderConstants.LICENSE_CARAVAN, 1.0)
    await _shot_state("53_flag_small_zoom", EconomyOrderConstants.LICENSE_SMALL, 2.0)
    await _shot_state("54_flag_caravan_zoom", EconomyOrderConstants.LICENSE_CARAVAN, 2.0)

    print("ECON_FLAG_SHOT done dir=", _out_dir)
    get_tree().quit(0)


func _shot(_name: String) -> void:
    await get_tree().create_timer(_delay, true).timeout
    await RenderingServer.frame_post_draw
    var _image: Image = get_viewport().get_texture().get_image()
    var _path: String = _out_dir + "/" + _name + ".png"
    _image.save_png(_path)
    print("ECON_FLAG_SHOT saved=", _path, " size=", _image.get_size())


# 一个执照档位拍一张（_zoom 为 1 时是正常镜头，2 时放大看细节）
func _shot_state(_name: String, _tier: int, _zoom: float) -> void:
    EconomyOrderUtils.get_license()["tier"] = _tier
    EconomyOrderUtils.get_license()["bought_day"] = EconomyOrderUtils.get_today()
    var _flag: EconomyCaravanFlag = _mworld._econ_track_marker_root_node.get_flag()
    if _flag == null:
        print("ECON_FLAG_SHOT 失败：标记总管里没有旗子")
        return
    _flag.update_flag()
    _focus_camera_on_team(_zoom)
    await get_tree().process_frame
    await get_tree().process_frame
    _flag.update_flag()
    _report_geometry(_name, _flag)
    await _shot(_name)


# 把旗子、队伍名字行、头像框三个矩形量出来，看有没有叠在一起
func _report_geometry(_tag: String, _flag: EconomyCaravanFlag) -> void:
    var _team: MWTeam = WSData.get_player_team_node()
    if _team == null:
        print("ECON_FLAG_SHOT ", _tag, " 玩家队伍不在")
        return
    var _name_row: Control = _team.get_node_or_null("InfoRoot/TopInfoRoot")
    var _avatar: Control = _team.get_node_or_null("Shape/AvatarFrame")
    var _name_label: Label = _team.get_node_or_null("InfoRoot/TopInfoRoot/Name")
    var _flag_rect: Rect2 = _flag.get_world_rect()
    var _line: String = "ECON_FLAG_SHOT " + _tag \
        + " 旗子显示=" + str(_flag.visible) \
        + " 贴图=" + str(_flag.texture.resource_path if _flag.texture != null else "null") \
        + " 队伍=" + str(_team.global_position) \
        + " 队伍在树上可见=" + str(_team.is_visible_in_tree()) \
        + " 旗子矩形=" + str(_flag_rect)
    if _name_label != null:
        _line += " 队伍名字=\"" + str(_name_label.text) + "\""
    print(_line)
    if _name_row != null:
        var _name_rect: Rect2 = _name_row.get_global_rect()
        print("ECON_FLAG_SHOT ", _tag, " 名字行矩形=", _name_rect,
            " 与旗子相交=", _flag_rect.intersects(_name_rect),
            " 旗子下沿到名字行上沿=", _name_rect.position.y - _flag_rect.end.y)
    if _avatar != null:
        var _avatar_rect: Rect2 = _avatar.get_global_rect()
        print("ECON_FLAG_SHOT ", _tag, " 头像框矩形=", _avatar_rect,
            " 与旗子相交=", _flag_rect.intersects(_avatar_rect),
            " 旗子下沿到头像上沿=", _avatar_rect.position.y - _flag_rect.end.y)


# 相机平时跟着玩家队伍走。这里关掉跟随、直接把镜头摆在队伍上方一点，
# 让队伍偏屏幕下方，队伍头上的旗子才在画面里
func _focus_camera_on_team(_zoom: float) -> void:
    var _camera: Node2D = _mworld.get_node_or_null("CommonCamera")
    var _team: MWTeam = WSData.get_player_team_node()
    if _camera == null or _team == null:
        print("ECON_FLAG_SHOT 跳过相机：没找到 CommonCamera 或玩家队伍")
        return
    var _point: Vector2 = _team.global_position + Vector2(0, -20)
    _camera.set("is_trace", false)
    _camera.set("trace_node", null)
    _camera.global_position = _point
    _camera.set("target_global_position", _point)
    # 缩放要用相机自己的接口：它每帧会把 zoom 拉回 target_zoom_x，直接改 zoom 会被抹掉
    if _camera.has_method("update_zoom_immediately"):
        _camera.call("update_zoom_immediately", Vector2(_zoom, _zoom))
    else:
        _camera.set("zoom", Vector2(_zoom, _zoom))


# ------------------------------------------------------------------ 搭世界

func _setup_world() -> void:
    WSData.clear_data()
    WSLocationData.init_data()
    GlobalEventData.reset()
    GlobalNpcTeamData.reset()

    var _character: Dictionary = CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    _character["name"] = "罗德里"
    WSData.init_player(_character)

    var _scene_res = load("res://tscn/game/MWorldScene.tscn")
    if _scene_res == null:
        print("ECON_FLAG_SHOT 失败：MWorldScene.tscn 加载不了")
        return
    _mworld = _scene_res.instantiate()
    for _node_name: String in HIDE_BEFORE_TREE:
        var _node: Node = _mworld.get_node_or_null(_node_name)
        if _node != null and _node is CanvasItem:
            _node.visible = false
    GlobalNode.mworld_scene = _mworld
    add_child(_mworld)
    _mworld.init({})
    await get_tree().process_frame
    await get_tree().process_frame
    # 世界起来时是暂停状态（会盖一层「暂停中」）。先 run() 收干净，再只停时钟
    _mworld.run()
    _mworld.mw_clock_and_day_light_controller_node.stop()
    if _mworld.tip_node != null and is_instance_valid(_mworld.tip_node):
        _mworld.tip_node.hide()

    WSData.system_counter = 7.0
    WSData.last_wage_date_counter = 0.0
    WSData.unpaid_wages = 0
    WSData.economy_data = {}
    var _money_now: int = WSData.get_player_money()
    if _money_now < 200000:
        WSData.update_money(200000 - _money_now, false)

    # 队伍要有兵、有名字，头像和名字才画得出来
    for _index in range(5):
        WSData.player_data.team.append({
            "uid": "regular_soldier_0039",
            "htype": BSSoldierConstants.H_TYPE_ENUM.SOLDIER,
            "living_status": BSSoldierConstants.LIVING_STATUS_ENUM.ACTIVE,
        })
    WSData.refresh_wages()
    var _team: MWTeam = WSData.get_player_team_node()
    if _team != null:
        _team.refresh_team_info(true)
        # 截图世界里队伍可能还挂着「在据点里」的状态（原版这时队伍是藏着的），
        # 这里只把队伍放回大地图上看旗子
        _team.show()
    _hide_other_teams(_team)
    await get_tree().process_frame
    await get_tree().process_frame
    print("ECON_FLAG_SHOT 世界就绪 队伍=", _team.global_position if _team != null else "null",
        " 可见=", _team.is_visible_in_tree() if _team != null else "null")


# 只留玩家队伍，别的队伍会挡视线
func _hide_other_teams(_player_team: MWTeam) -> void:
    var _team_root: Node = _mworld.team_root_node
    if _team_root == null:
        return
    var _hidden: int = 0
    for _child in _team_root.get_children():
        if not (_child is CanvasItem) or _child == _player_team:
            continue
        _child.visible = false
        _hidden += 1
    print("ECON_FLAG_SHOT 藏起别的队伍 ", _hidden, " 支")
