# 经营支柱 第四轮: 主动匀粮
#
# 规则：
#   - 玩家走进任何村庄，据点界面上出现「匀粮」按钮；点了才扣粮，不点什么都不会发生
#   - 没有随机、没有倒计时、没有断粮、没有关系惩罚
#   - 粮是玩家的背包食物（food_stock_value 由背包里可食用食物的消耗点数派生），
#     所以「扣 N 份粮」= 从背包食物里扣掉 N × 100 点消耗，不碰 WSData 的字段
#   - 冷却记录放在 WSData.economy_data["village_gift"]（村庄代码 → 上次匀粮的天），
#     随存档整体存取；老存档没有这个键时当空字典
#   - 计时只用 WSData.system_counter，不新建 Timer
#   - 这个功能不涉及钱：不扣钱、不给钱、不记账、不播金币音效
class_name EconomyDistressUtils


# ------------------------------------------------------------------ 读写存档里的数据

# 全部匀粮记录（村庄代码 → 上次匀粮的天）。没有就建一个空字典，返回的是存档里的那份
static func get_gift_dict() -> Dictionary:
	var _data: Dictionary = EconomyUtils.get_economy_data()
	if not (_data.get(EconomyDistressConstants.KEY_VILLAGE_GIFT) is Dictionary):
		_data[EconomyDistressConstants.KEY_VILLAGE_GIFT] = {}
	return _data[EconomyDistressConstants.KEY_VILLAGE_GIFT]


# 上次给这个村匀粮是哪天。没匀过（或存档里是坏数据）返回 -1
static func get_last_gift_day(_village_code: String) -> int:
	var _value = get_gift_dict().get(_village_code)
	if _value is int or _value is float:
		return int(_value)
	if _value is String:
		var _text: String = str(_value)
		if _text.is_valid_int():
			return int(_text)
	return -1


# 同一个村 10 天内已经匀过 → 还在冷却
static func is_gift_cooling(_village_code: String) -> bool:
	var _last_day: int = get_last_gift_day(_village_code)
	if _last_day < 0:
		return false
	return int(WSData.get_system_counter()) - _last_day < EconomyDistressConstants.GIFT_COOLDOWN_DAYS


# ------------------------------------------------------------------ 匀粮

# 现在能不能给这个村匀粮。返回 {"ok": 能不能, "reason": "ok" / "not_enough_food" / "cooling"}
# 先看冷却再看粮：刚匀过的村先说「刚匀过粮」，不让玩家以为再找点粮就能匀
static func can_give_gift(_village_code: String) -> Dictionary:
	if _village_code == "":
		return {"ok": false, "reason": ""}
	if is_gift_cooling(_village_code):
		return {"ok": false, "reason": EconomyDistressConstants.REASON_COOLING}
	if get_player_food_points() < get_gift_food_points():
		return {"ok": false, "reason": EconomyDistressConstants.REASON_NOT_ENOUGH_FOOD}
	return {"ok": true, "reason": EconomyDistressConstants.REASON_OK}


# 匀粮：扣玩家 5 份粮、该村余粮 +100、所属城 / 堡关系 +1，并记下今天。
# 返回 {"ok": 成功没成功, "reason": "ok" / "not_enough_food" / "cooling"}
static func give_gift(_village_code: String) -> Dictionary:
	var _can: Dictionary = can_give_gift(_village_code)
	if not bool(_can.get("ok", false)):
		_notify_gift_refused(_village_code, str(_can.get("reason", "")))
		return _can

	var _units: int = EconomyDistressConstants.GIFT_FOOD_UNITS
	if not take_player_food(_units):
		# 理论上走不到（can_give_gift 刚核过），真到了这里也不能报成功
		_notify_gift_refused(_village_code, EconomyDistressConstants.REASON_NOT_ENOUGH_FOOD)
		return {"ok": false, "reason": EconomyDistressConstants.REASON_NOT_ENOUGH_FOOD}

	# 这个村的余粮多 100（和原版一样走 city_data.excess_goods）
	var _city_data: Dictionary = LocationUtils.get_location_data(_village_code)
	if not _city_data.is_empty():
		_city_data["excess_goods"] = float(_city_data.get("excess_goods", 0.0)) \
			+ float(EconomyDistressConstants.GIFT_EXCESS_GOODS)

	# 所属城 / 堡的地点关系 +1（村庄挂在城 / 堡下面，见 MWLocationVillage.master_location_name）
	var _owner_code: String = get_owner_location_code(_village_code)
	if _owner_code != "":
		LocationUtils.plus_player_relation_value(_owner_code, EconomyDistressConstants.GIFT_RELATION_DELTA)

	# 记下今天，同一个村 10 天内不再匀
	get_gift_dict()[_village_code] = int(WSData.get_system_counter())

	GlobalMessageInterface.add_message(_make_message(
		EconomyDistressConstants.MSG_GIFT_DONE.format([
			_units, get_village_name(_village_code),
		]),
		CommonConstants.COLOR_ENUM.GREEN,
		MessageConstants.MESSAGE_TYPE_ENUM.SUCCESS
	))
	return {"ok": true, "reason": EconomyDistressConstants.REASON_OK}


# 匀一次要扣多少点消耗（5 份 × 100 点）
static func get_gift_food_points() -> int:
	return EconomyDistressConstants.GIFT_FOOD_UNITS * EconomyDistressConstants.FOOD_POINTS_PER_UNIT


static func get_village_name(_village_code: String) -> String:
	return LocationUtils.get_location_name_by_location_code(_village_code)


# 村庄所属的城 / 堡。拿不到就返回空串，关系不加
static func get_owner_location_code(_village_code: String) -> String:
	if _village_code == "":
		return ""
	var _node = GlobalLocationData.get_location_node(_village_code)
	if _node != null and is_instance_valid(_node) and _node is MWLocationVillage:
		return str(_node.master_location_name)
	return ""


# ------------------------------------------------------------------ 玩家的粮

# 玩家背包里现在有多少份粮（可食用食物的消耗点数 ÷ 100）
static func get_player_food_units() -> int:
	return get_player_food_points() / EconomyDistressConstants.FOOD_POINTS_PER_UNIT


static func get_player_food_points() -> int:
	var _total: int = 0
	for _entry: Dictionary in _get_player_food_entry_list():
		_total += _get_entry_points(_entry)
	return _total


# 从玩家背包扣掉 _units 份粮。粮不够时什么都不动，返回 false
static func take_player_food(_units: int) -> bool:
	if _units <= 0:
		return true
	var _need_points: int = _units * EconomyDistressConstants.FOOD_POINTS_PER_UNIT
	if get_player_food_points() < _need_points:
		return false

	var _goods: Array = WSData.get_player_goods()
	# 老存档里的食物可能没有 detail：先走原版的补齐（FoodUtils.replace_food_detail_data），
	# 不然下面的扣减循环会整条跳过，判「粮够」却一份没扣。
	FoodUtils.replace_food_detail_data(_goods)
	# 补齐后再核一次，判「粮够」和扣减用的完全是同一份数据
	if get_player_food_points() < _need_points:
		return false
	var _remaining: int = _need_points
	for _entry: Dictionary in _get_player_food_entry_list():
		if _remaining <= 0:
			break
		if not (_entry.get("detail") is Array):
			continue
		var _detail_list: Array = _entry["detail"]
		for _index in range(_detail_list.size() - 1, -1, -1):
			if _remaining <= 0:
				break
			var _detail = _detail_list[_index]
			if not (_detail is Dictionary):
				continue
			var _points: int = int(_detail.get("consumption", 0))
			if _points > _remaining:
				_detail["consumption"] = _points - _remaining
				_remaining = 0
			else:
				_remaining -= _points
				_detail_list.remove_at(_index)
				_entry["count"] = int(_entry.get("count", 0)) - 1

	WSData.save_my_goods(GoodsUtils.organize_goods(_goods))
	_refresh_player_team_food()
	return true


# ------------------------------------------------------------------ 内部

# 匀不了时的提示：只说话，不扣任何东西
static func _notify_gift_refused(_village_code: String, _reason: String) -> void :
	if _reason == EconomyDistressConstants.REASON_NOT_ENOUGH_FOOD:
		GlobalMessageInterface.add_message(_make_message(
			EconomyDistressConstants.MSG_GIFT_NO_FOOD.format([EconomyDistressConstants.GIFT_FOOD_UNITS]),
			CommonConstants.COLOR_ENUM.RED,
			MessageConstants.MESSAGE_TYPE_ENUM.WARN
		))
		return
	if _reason == EconomyDistressConstants.REASON_COOLING:
		GlobalMessageInterface.add_message(_make_message(
			EconomyDistressConstants.MSG_GIFT_COOLING.format([get_village_name(_village_code)]),
			CommonConstants.COLOR_ENUM.WHITE,
			MessageConstants.MESSAGE_TYPE_ENUM.COMMON
		))


# 玩家背包里可食用的食物条目（原版的过滤规则：food 类型 + edible）
static func _get_player_food_entry_list() -> Array:
	var _info: Dictionary = FoodUtils.get_food_list_info(WSData.get_player_goods())
	return _info.get("collect", [])


static func _get_entry_points(_entry: Dictionary) -> int:
	var _detail_list = _entry.get("detail")
	if _detail_list is Array:
		var _total: int = 0
		for _detail in _detail_list:
			if _detail is Dictionary:
				_total += int(_detail.get("consumption", 0))
		return _total
	# 还没有 detail 的老数据：按「每份的消耗 × 份数」算
	var _json: Dictionary = GoodsUtils.get_json_by_simple_json(_entry.get("item", {}))
	return int(_json.get("consumption_total", 0)) * int(_entry.get("count", 0))


# 扣完粮要让玩家队伍的食物数字立刻变（左下角显示的就是它）
static func _refresh_player_team_food() -> void :
	var _node = WSData.get_player_team_node()
	if _node != null and is_instance_valid(_node) and _node.team_info != null:
		_node.team_info.refresh_morale()


static func _make_message(_content: String, _color, _type) -> Dictionary:
	return {
		"content": _content,
		"color": _color,
		"type": _type,
	}
