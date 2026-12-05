
@icon("../icon/sequence.png")
class_name BTSequenceComposite extends BTComposite

func tick(_actor, _blackboard: BTBlackboard):
	var _status = null

	for _child in self.get_children():
		if _child.is_disable:
			continue


		if _blackboard.current_status == RUNNING:
			if BTUtils.node_index_contain(_blackboard.current_leaf_node_index, _child.node_index):
				_status = _child.tick(_actor, _blackboard)
			else:
				continue
		else:
			_status = _child.tick(_actor, _blackboard)


		match _status:
			RUNNING:
				return RUNNING
			SUCCESS:
				continue
			FAILURE:
				return FAILURE

	return SUCCESS
