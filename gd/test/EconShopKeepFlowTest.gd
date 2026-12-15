extends Node
# 第十五轮返工 · 铺面契约（任务书 4.3）：开张中每 2 秒要一位、push_slot 真结算、
# 暂停时不放人、没掌柜点气泡才卖、4 秒不点客人走、done 收场。
# 回归的是「面板按场计时喂位次」这条链路（旧的守店天数那套已经删掉）。

var _scene: Control = null
var _pass: int = 0
var _fail: int = 0
var _slot_count: int = 0
var _sale_index: int = -1
var _sale_uid: String = ""
var _played: Array = []
var _served: Array = []
var _finished: int = 0


func _check(_name: String, _ok: bool, _detail: String = "") -> void:
	if _ok:
		_pass += 1
		print("PASS ", _name)
	else:
		_fail += 1
		print("FAIL ", _name, " ", _detail)


func _on_slot() -> void:
	_slot_count += 1


func _on_sale_started(_index: int, _goods_uid: String) -> void:
	_sale_index = _index
	_sale_uid = _goods_uid


func _on_sale_played(_index: int, _unit_price: int) -> void:
	_played.append(_unit_price)


func _on_serve_requested(_index: int, _goods_uid: String) -> void:
	_served.append(_goods_uid)


func _on_finished() -> void:
	_finished += 1


func _wait(_seconds: float) -> void:
	var _left: float = _seconds
	while _left > 0.0:
		await get_tree().process_frame
		_left -= 1.0 / 60.0


# 找站在柜台、还没结算的那位（返回池子下标）
func _find_waiting() -> int:
	for _i in range(_scene._customer_state.size()):
		var _state: Dictionary = _scene._customer_state[_i]
		if not bool(_state.active):
			continue
		if int(_state.get("stage", -1)) != _scene.CUST_CLICK:
			continue
		return _i
	return -1


func _ready() -> void:
	_scene = load("res://tscn/game/interface/ws/EconomyShopOpenScene.tscn").instantiate()
	add_child(_scene)
	_scene.slot_needed.connect(_on_slot)
	_scene.sale_started.connect(_on_sale_started)
	_scene.sale_played.connect(_on_sale_played)
	_scene.serve_requested.connect(_on_serve_requested)
	_scene.show_finished.connect(_on_finished)

	_scene.start_open(1000)
	_check("开张后 is_open", _scene.is_open())
	_check("开张后钱箱落真值", int(_scene.get_cash_shown()) == 1000,
		str(_scene.get_cash_shown()))
	_check("开张后铺面在跑 _process", _scene.is_processing())

	# 每 2 秒要一位
	await _wait(2.2)
	print("  2.2 秒后要了 ", _slot_count, " 位")
	_check("每 2 秒要一位", _slot_count >= 1, str(_slot_count))

	# 推一位真客：顾客走到柜台发 sale_started，结算后落箱发 sale_played
	_scene.push_slot({"kind": "real", "goods_uid": "commodity_0001", "unit_price": 120})
	var _frames: int = 0
	while _sale_index < 0 and _frames < 180:
		await get_tree().process_frame
		_frames += 1
	print("  顾客走到柜台用了 ", _frames, " 帧；index=", _sale_index, " uid=", _sale_uid)
	_check("顾客走到柜台发 sale_started", _sale_index >= 0, str(_sale_index))
	_check("sale_started 带的是这件货", _sale_uid == "commodity_0001", _sale_uid)
	_scene.confirm_sale(_sale_index, 120)
	# 金币落箱要等货飞完（GOODS_FLY + COIN_FLY + 错开）
	await _wait(1.2)
	_check("结算成功落箱发 sale_played", _played.has(120), str(_played))
	# 钱箱数字由面板收到 sale_played 之后调 cash_delta（契约 4.4），铺面自己不重复加
	_check("铺面自己不动钱箱数字", int(_scene.get_cash_target()) == 1000,
		str(_scene.get_cash_target()))
	_scene.cash_delta(120)
	_check("面板调 cash_delta 之后钱箱数字加上这一笔",
		int(_scene.get_cash_target()) == 1120, str(_scene.get_cash_target()))

	# 暂停：不再要位，也不放人进来
	_scene.set_paused(true)
	var _slots_before: int = _slot_count
	await _wait(2.5)
	_check("暂停时不再要位", _slot_count == _slots_before,
		str(_slot_count) + " vs " + str(_slots_before))
	_scene.set_paused(false)
	await _wait(0.2)

	# 没掌柜：点气泡才卖
	_scene.set_self_sell(true)
	_sale_index = -1
	_scene.push_slot({"kind": "real", "goods_uid": "commodity_0005", "unit_price": 90})
	await _wait(0.9)
	var _waiting: int = _find_waiting()
	_check("没掌柜时客人站在柜台等", _waiting >= 0, str(_waiting))
	if _waiting >= 0:
		var _served_before: int = _served.size()
		_scene._click_bubble(_waiting)
		_check("点气泡发 serve_requested", _served.size() == _served_before + 1, str(_served))
		_scene.confirm_sale(int(_scene._customer_state[_waiting].index), 90)
		await _wait(1.2)
		_check("自己卖也能落箱", _played.has(90), str(_played))

	# 4 秒不点客人自己走
	_scene.push_slot({"kind": "real", "goods_uid": "commodity_0005", "unit_price": 90})
	await _wait(0.9)
	var _leaving: int = _find_waiting()
	_check("第二位客人也站到柜台", _leaving >= 0, str(_leaving))
	var _served_2: int = _served.size()
	await _wait(4.2)
	_check("4 秒不点客人自己走", _find_waiting() < 0, str(_find_waiting()))
	_check("4 秒不点不会自己卖", _served.size() == _served_2, str(_served.size()))

	# done：收场
	_scene.push_slot({"kind": "done"})
	_check("done 收场发 show_finished", _finished == 1, str(_finished))
	_check("收场后 is_open 为假", not _scene.is_open())
	_check("收场后不再跑 _process", not _scene.is_processing())
	_check("同屏顾客 ≤ 6", _scene._customer_state.size() <= 6, str(_scene._customer_state.size()))

	# 手动 stop_open 也干净
	_scene.start_open(500)
	_check("再开一场能开", _scene.is_open())
	_scene.stop_open()
	_check("stop_open 后 is_open 为假", not _scene.is_open())
	_check("stop_open 后不再跑 _process", not _scene.is_processing())

	print("ECON_SHOP_KEEP_FLOW_TEST pass=", _pass, " fail=", _fail)
	get_tree().quit(1 if _fail > 0 else 0)
