# 块 2a 实拍：把演出摆到四个关键画面存成 PNG。
# 跑法（软渲染）：
#   ECON_SHOT_DIR=<目录> LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe xvfb-run -a \
#     -s "-screen 0 1408x704x24" /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --audio-driver Dummy --fixed-fps 60 --path . res://tscn/test/EconShopOpenShots.tscn
extends Control

const SHOT_DIR_KEY: String = "ECON_SHOT_DIR"
const TEX_CONFUSED: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_confused.png")
const TEX_ANGRY: Texture2D = preload("res://resource/icon/economy/shop_v2/emote_angry.png")

var _scene: EconomyShopOpenScene = null
var _dir: String = ""
var _shot: int = 0


func _ready() -> void:
    _dir = OS.get_environment(SHOT_DIR_KEY)
    if _dir.is_empty():
        print("SHOT SKIP: no %s" % SHOT_DIR_KEY)
        get_tree().quit(0)
        return
    DirAccess.make_dir_recursive_absolute(_dir)
    _scene = load("res://tscn/game/interface/ws/EconomyShopOpenScene.tscn").instantiate() as EconomyShopOpenScene
    _scene.position = Vector2(404.0, 172.0)
    _scene.size = EconomyShopOpenScene.AREA_SIZE
    add_child(_scene)
    _run()


func _run() -> void:
    var _entries: Array = []
    var _uids: Array = ["commodity_0001", "commodity_0005", "commodity_0009", "commodity_0016",
        "commodity_0022", "commodity_0027", "commodity_0002", "commodity_0010"]
    for _i: int in range(_uids.size()):
        _entries.append({"day": 1 + _i, "goods_uid": _uids[_i], "unit_price": 120 + _i * 35})
    var _view: Dictionary = {"available": true, "goods_uid": "commodity_0001", "chance": 0.65}
    var _offer: Dictionary = {
        "available": true,
        "goods": [{"goods_uid": "commodity_0005", "count": 2, "unit_price": 130, "profit": 42}],
        "total_profit": 84,
        "reason": "",
    }

    # 1) 顾客进来、货正飞过柜台，数字还没演到真值
    _scene.play(_entries, 10000)
    _scene.advance(0.7)
    await _capture("01-顾客与飞货")

    # 2) 金币飞进钱箱、数字滚一笔
    _scene.advance(0.25)
    await _capture("02-金币进箱")

    # 2) 包圆卡：开张就弹，答完之前不放第一位顾客进来
    _scene.play(_entries, 10000)
    _scene.show_caravan_offer(_offer, {"commodity_0005": "羊毛"})
    _scene.advance(0.2)
    await _capture("03-包圆卡")

    # 3) 押价窗：演到一半冻住，金圈套住这位、按钮写着百分比和货名
    _scene.play(_entries, 10000)
    _scene.advance(1.1)
    _scene.open_haggle(_view, "羊毛", 2.0)
    _scene.advance(0.1)
    await _capture("04-押价窗")

    # 4) 演完：数字等于真值、绿字留着
    _scene.play(_entries, 10000)
    # advance() 单次最多推 4 秒（240 个子步的保护），要分多次推
    for _i: int in range(14):
        _scene.advance(1.0)
    _scene.show_result("多赚 42", true)
    await _capture("05-演完")

    # ---- 守店演出（第十五轮）
    _scene.stop()

    # 6/7) 货架一档 / 三档
    _scene.set_shelf_level(0)
    await _capture("06-货架一档")
    _scene.set_shelf_level(2)
    _scene.advance(0.4)
    await _capture("07-货架三档")

    # 8) 掌柜出现
    _scene.set_clerk_level(1)
    _scene.advance(0.4)
    await _capture("08-掌柜")

    # 9) 守店第 1 天：气泡 + 进度条
    _scene.start_keep(2, 10000)
    _scene.push_keep_day(1, _keep_slots([0, 4, 9], 180))
    _scene.advance(1.4)
    await _capture("09-守店第1天")

    # 10) 守店第 2 天：进度条走了一截，客人顶着气泡
    var _t: float = 0.0
    while _t < 60.0 and _scene.get_keep_day() < 2:
        _scene.advance(0.05)
        _t += 0.05
    _scene.push_keep_day(2, _keep_slots([1, 6], 240))
    _scene.advance(4.2)
    await _wait_bubble(3.0)
    await _capture("10-守店第2天")

    # 11) 没货客：困惑脸
    _scene.stop_keep()
    _scene.start_keep(1, 20000)
    _scene.push_keep_day(1, _keep_slots([], 0))
    await _wait_emote(TEX_CONFUSED, 8.0)
    await _capture("11-没货客困惑")

    # 12) 嫌贵客：生气脸 + 气泡
    await _wait_emote(TEX_ANGRY, 8.0)
    await _capture("12-嫌贵客生气")

    print("SHOT DONE count=%d dir=%s" % [_shot, _dir])
    get_tree().quit(0)


## 15 个位次：_real_at 里的位次是真成交，其余是凑数客（偶数位没货、奇数位嫌贵）
func _keep_slots(_real_at: Array, _price: int) -> Array:
    var _list: Array = []
    for _i: int in range(15):
        if _real_at.has(_i):
            _list.append({"real": true, "goods_uid": "commodity_0001", "unit_price": _price})
        else:
            _list.append({"real": false, "kind": "none" if _i % 2 == 0 else "price",
                "goods_uid": "commodity_0005"})
    return _list


func _any_bubble() -> bool:
    for _child: Node in _scene.get_node("Stage/Props").get_children():
        if _child.name.begins_with("Customer") and (_child.get_node("Bubble") as Control).visible:
            return true
    return false


func _wait_bubble(_max_seconds: float) -> void:
    var _t: float = 0.0
    while _t < _max_seconds and not _any_bubble():
        _scene.advance(0.05)
        _t += 0.05


func _wait_emote(_tex: Texture2D, _max_seconds: float) -> void:
    var _t: float = 0.0
    while _t < _max_seconds:
        for _child: Node in _scene.get_node("Stage/Props").get_children():
            if not _child.name.begins_with("Customer"):
                continue
            var _e: TextureRect = _child.get_node("Emote")
            if _e.visible and _e.texture == _tex:
                return
        _scene.advance(0.05)
        _t += 0.05


func _capture(_name: String) -> void:
    await RenderingServer.frame_post_draw
    var _img: Image = get_viewport().get_texture().get_image()
    var _path: String = "%s/%s.png" % [_dir, _name]
    var _err: int = _img.save_png(_path)
    _shot += 1
    print("SHOT %s err=%d size=%dx%d" % [_path, _err, _img.get_width(), _img.get_height()])
