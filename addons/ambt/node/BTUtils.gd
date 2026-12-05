class_name BTUtils

static func node_index_contain(_list_whole: Array, _list: Array):
	for _index in range(_list.size()):
		if _list_whole[_index] == _list[_index]:
			pass
		else:
			return false

	return true
