@icon("../icon/tree.png")
class_name BTRoot extends BTNode

const Blackboard = preload("./BTBlackboard.gd")

@onready var blackboard = Blackboard.new()

@export var is_run_begin = true


const ACTION_STATUS_RUNNING = 0
const ACTION_STATUS_STOP = 1

func _ready():
	init_node_index([0])

	if is_run_begin:
		blackboard.run()

	_custom_func()

func _physics_process(delta):
	if blackboard.action_status == ACTION_STATUS_STOP:
		stop()
		return

	self.get_child(0).tick(get_parent(), blackboard)
	get_parent().update_status_debug_info(blackboard.get_debug_info())

func stop():
	self.set_physics_process(false)

func run():
	self.set_physics_process(true)






func get_save_data() -> Dictionary:
	return blackboard.get_save_data()

func load_data_and_run(_data: Dictionary) -> void :
	_load_data(_data)
	blackboard.run()

func _load_data(_data: Dictionary) -> void :
	blackboard.load_data(_data)

func _custom_func():
	pass
