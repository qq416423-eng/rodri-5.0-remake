@icon("../icon/category_bt.svg")
class_name BTNode extends Node

const SUCCESS = 0
const FAILURE = 1
const RUNNING = 2



var node_index: = []
var pre_status: = FAILURE

var is_disable: = false

func tick(_actor, _blackboard):
	pass

func set_node_index(_node_index):
	node_index = _node_index

func init_node_index(_node_index):

	node_index = _node_index.duplicate(true)
	for _index in range(self.get_children().size()):
		var _child = self.get_children()[_index]
		if not _child is BTNode:
			return

		var _temp_node_index = _node_index.duplicate(true)
		_temp_node_index.append(_index)
		_child.init_node_index(_temp_node_index)

func return_status(_status: int, _blackboard: BTBlackboard, _debug_info = null):
	if _debug_info != null:
		_blackboard.set_debug_info(_debug_info)

	_blackboard.update_base(_status, node_index)
	return _status

func save_and_return_status(_status: int, _blackboard: BTBlackboard, _debug_info = null):
	pre_status = _status
	return return_status(_status, _blackboard, _debug_info)
