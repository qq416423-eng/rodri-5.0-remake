

@icon("icons/blackboard.svg")
class_name BTBlackboard extends Node

var blackboard: Dictionary = {}

var current_status = null

var current_leaf_node_index: = []
var action_status: = BTRoot.ACTION_STATUS_STOP

func get_save_data() -> Dictionary:
	return {
		"blackboard": blackboard, 


		"current_status": current_status, 

		"current_leaf_node_index": current_leaf_node_index, 
	}

func load_data(_data: Dictionary) -> void :
	blackboard = _data.blackboard
	current_status = _data.current_status
	current_leaf_node_index = _data.current_leaf_node_index

func set_value(_key, _value):
	blackboard[_key] = _value

func get_value(_key, _default = null):
	if blackboard.has(_key):
		return blackboard.get(_key)

	return _default

func set_current_status(_current_status):
	current_status = _current_status

func set_current_leaf_node_index(_current_leaf_node_index: Array):
	current_leaf_node_index = _current_leaf_node_index

func update_base(_status, _current_leaf_node_index):
	set_current_status(_status)
	set_current_leaf_node_index(_current_leaf_node_index)

func stop():
	action_status = BTRoot.ACTION_STATUS_STOP

func run():
	action_status = BTRoot.ACTION_STATUS_RUNNING

func empty_move_target_position():
	self.set_value("target_position", null)

func get_move_target_position():
	return self.get_value("target_position")

func set_move_target_position(_position: Vector2):
	set_value("target_is_location", false)
	self.set_value("target_position", _position)
















func get_debug_info():
	return get_value("debug_info")

func set_debug_info(_debug_info):
	if GameConfig.DEBUG_CONFIG_IS_AI_DEBUG:
		set_value("debug_info", _debug_info)

func location_list_append(_list: Array):
	set_value("target_is_location", true)
	if blackboard.has("location_list"):
		blackboard.location_list.append_array(_list)
	else:
		blackboard.location_list = _list

func location_list_pop_front():
	if blackboard.has("location_list"):
		return blackboard.location_list.pop_front()
	else:
		return null
