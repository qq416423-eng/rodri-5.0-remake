# MOD: 密林地图工厂 — 森林地形的战斗统一使用"树几乎铺满"的密林战场
# 用法: MapUtils.get_map_info() 对 FOREST 地形返回本工厂实例(替代原版森林0001/0002随机二选一),
#       BattleScene 调用 instantiate() 得到地图节点; 接口与原版场景实例完全一致
#       (terrain_type / update_weather() / get_max_xy() 均由底图原样提供)
# 原理: 以原版森林01场景为底(地面/雨雾/天气/树林减速块区等原版逻辑与贴图全部保留),
#       再程序化散布数百棵树+灌木铺满全图(6000x3600), 视觉上几乎全是树
# 布局: 用内置LCG固定种子散布, 每场战斗的树摆放完全一致(真"统一", 且不污染全局RNG)
# 注意: 不用 class_name(游戏导出版的全局类缓存不含新脚本), 由 MapUtils 按路径 load() 加载
extends RefCounted

# 底图: 原版森林场景 (加载失败时 push_error 并返回 null, 让问题显式暴露)
const MOD_DENSE_FOREST_BASE_SCENE: String = "res://tscn/game/map/bMap/BMapForest0001.tscn"

# 树木贴图 (走 .import → .ctex 原版链路; 任一缺失则跳过铺树, 保留原版森林图不炸游戏)
const MOD_DENSE_TREE_TEX_PATHS: Array = [
	"res://resource/map/mod/tree_dense_0001.png",
	"res://resource/map/mod/tree_dense_0002.png",
]
const MOD_DENSE_BUSH_TEX_PATH: String = "res://resource/map/mod/bush_dense_0001.png"

# 散布参数: 全幅 6000x3600 (战斗区最大值; 小规模战斗取其中的随机子区域)
const MOD_DENSE_MAP_W: float = 6000.0
const MOD_DENSE_MAP_H: float = 3600.0
const MOD_DENSE_TREE_COUNT: int = 360        # 树: 树冠互相衔接成林海
const MOD_DENSE_BUSH_COUNT: int = 280        # 灌木: 林下植被层
const MOD_DENSE_LCG_SEED: int = 20260827     # 固定种子 → 每场战斗布局一致

# 简易LCG随机数(固定种子, 不动游戏全局RNG)
var _mod_lcg_state: int = 0

func _mod_lcg_next() -> int:
	_mod_lcg_state = (_mod_lcg_state * 1103515245 + 12345) % 2147483648
	return _mod_lcg_state

func _mod_lcg_randf() -> float:
	return float(_mod_lcg_next()) / 2147483648.0

# 供 BattleScene 调用 (与 PackedScene.instantiate() 同名同用途)
func instantiate() -> Control:
	var _scene: PackedScene = load(MOD_DENSE_FOREST_BASE_SCENE)
	if _scene == null:
		push_error("[MOD] 密林地图: 底图加载失败 " + MOD_DENSE_FOREST_BASE_SCENE)
		return null
	var _base: Control = _scene.instantiate()
	if _base == null or not (_base is Control):
		push_error("[MOD] 密林地图: 底图实例化异常")
		return null
	_mod_lcg_state = MOD_DENSE_LCG_SEED
	_scatter_forest(_base)
	return _base

# 铺树: 灌木先(林下层) → 树按 y 升序加入(南边的树画在上层, 有前后层次)
# 全部为纯演出节点: 不参与碰撞/减速/AI(树林减速块区由底图原版 TerrainAreaForest 提供)
func _scatter_forest(_base: Control) -> void:
	var _tree_tex_list: Array = []
	for _path in MOD_DENSE_TREE_TEX_PATHS:
		var _tex = load(_path)
		if _tex == null:
			push_warning("[MOD] 密林地图: 树贴图缺失 " + _path)
			return
		_tree_tex_list.append(_tex)
	var _bush_tex = load(MOD_DENSE_BUSH_TEX_PATH)
	if _bush_tex == null:
		push_warning("[MOD] 密林地图: 灌木贴图缺失 " + MOD_DENSE_BUSH_TEX_PATH)
		return

	# 灌木层 (小, 半藏在林间草地上)
	for _i in range(MOD_DENSE_BUSH_COUNT):
		var _sp: Sprite2D = Sprite2D.new()
		_sp.texture = _bush_tex
		_sp.position = Vector2(_mod_lcg_randf() * MOD_DENSE_MAP_W, _mod_lcg_randf() * MOD_DENSE_MAP_H)
		var _s: float = 0.50 + _mod_lcg_randf() * 0.45
		_sp.scale = Vector2(_s, _s)
		_sp.flip_h = _mod_lcg_randf() < 0.5
		_sp.z_index = 0
		_sp.modulate = _mod_leaf_tint(0.80)
		_base.add_child(_sp)

	# 树层 (按 y 排序后加入)
	var _tree_pos_list: Array = []
	for _i in range(MOD_DENSE_TREE_COUNT):
		_tree_pos_list.append(
			Vector2(_mod_lcg_randf() * MOD_DENSE_MAP_W, _mod_lcg_randf() * MOD_DENSE_MAP_H)
		)
	_tree_pos_list.sort_custom(func(a, b): return a.y < b.y)
	for _pos in _tree_pos_list:
		var _tex = _tree_tex_list[_mod_lcg_next() % _tree_tex_list.size()]
		var _sp: Sprite2D = Sprite2D.new()
		_sp.texture = _tex
		_sp.position = _pos
		var _s: float = 0.62 + _mod_lcg_randf() * 0.55
		_sp.scale = Vector2(_s, _s)
		_sp.flip_h = _mod_lcg_randf() < 0.5
		_sp.z_index = 0
		_sp.modulate = _mod_leaf_tint(0.88)
		_base.add_child(_sp)

# 色调微差: 亮度随机 + 绿通道略提, 林海有层次不呆板
func _mod_leaf_tint(_dark: float) -> Color:
	var _v: float = _dark + _mod_lcg_randf() * (1.0 - _dark)
	return Color(_v, _v * (1.0 + _mod_lcg_randf() * 0.06), _v * (0.94 + _mod_lcg_randf() * 0.05), 1.0)
