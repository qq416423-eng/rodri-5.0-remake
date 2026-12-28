extends Node


const SAVE_SUMMARY_DIC_FILE_PATH = "user://save/save_summary.dat"

const SAVE_PLAYER_CONFIG_FILE_PATH = "user://save/save_player_config.dat"

const CUSTOM_BATTLE_DATA_FILE_PATH = "user://save/custom_data.dat"


static var EXPORT_PATH_PREFIX: = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)

const EXPORT_SAVE_DATA_DIR_NAME: = "Rodri"


var current_save_code: = ""


var save_summary_dic = {}
# 从备份恢复后，下一次保存不能把已知损坏的主文件轮转成备份。
var _recovered_paths := {}

func _report_failure(message: String, title: String) -> void:
    OS.alert(message, title)


func _ready() -> void :

    init_save_summary_dic()

    reload_player_config()

func save_new() -> void :
    current_save_code = SystemUtils.generate_save_code()


    save()


func save(_send_message: = false, is_auto_save_message: = false) -> bool:

    # 性能(第十轮): 先把排队待建的队伍建完再存档，避免存档少队伍
    TeamUtils.flush_queued_teams()

    # MOD修复：主存档也用原子写入，防止闪退导致存档损坏
    if current_save_code.is_empty():
        _report_failure("未选择存档，请先建立新存档。", "保存失败")
        return false
    var _save_data: Dictionary = _get_save_data()
    if not _is_world_save(_save_data):
        _report_failure("当前世界数据不完整，已保留原存档。", "保存失败")
        return false
    var _file_path: String = _get_save_file_path(current_save_code)
    if not _save_to_file_by_path_atomic(_file_path, _save_data):
        _report_failure("无法写入存档，请检查剩余空间后重试。", "保存失败")
        return false

    var previous = save_summary_dic.get(current_save_code)
    var summary: Dictionary = previous.duplicate() if previous is Dictionary else {}
    summary.merge(_get_save_summary().duplicate(true), true)
    if not _commit_summary(current_save_code, summary):
        _report_failure("存档已写入，但存档列表更新失败。请在退出前重新保存。", "保存未完成")
        return false

    if _send_message:
        if is_auto_save_message:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.AUTO_SAVE_GAME_SUCCESS)
        else:
            GlobalMessageInterface.add_message(MessageConstants.MESSAGE_ENUM.SAVE_GAME_SUCCESS)

    return true


# 生成独立存档条目。玩家继续留在当前世界，随时可从存档列表打开副本。
func save_economy_successor(state: Dictionary) -> Dictionary:
    const Finance = preload("res://gd/util/EconomyStage6StateFinanceWarUtils.gd")
    if not is_instance_valid(GlobalNode.mworld_scene) or Finance.evaluate_voluntary_retirement_paths(state).available_endings.is_empty():
        return {"ok": false, "message": "还没有可以记录的经营谢幕。"}
    var hero_id := CreateCharacterConstants.PLAYER_HERO_CODE
    var old_hero := SoldierUtils.get_player_hero_json()
    if not old_hero.get("fief_info", []).is_empty() or SoldierUtils.get_player_belong_country() != WSCountryData.COUNTRY_NAME_ENUM.NONE:
        return {"ok": false, "message": "请先卸任并交还封地，再另存接续。"}
    if not state.get("partnership", {}).get("active", {}).is_empty() or not EconomyConsignUtils.get_consignment_list().is_empty():
        return {"ok": false, "message": "请先结清在途商路和托货，再另存接续。"}

    if not state.get("player_loans", []).is_empty():
        return {"ok": false, "message": "请先结清商队欠款，再另存接续。"}
    var stage5 := EconomyStage5IndustryProjectsUtils.get_stage5_readonly(state)
    for node: Dictionary in state.get("nodes", {}).values():
        var mint: Dictionary = node.get("mint", {})
        if mint.has("until") or int(mint.get("due", 0)) > 0:
            return {"ok": false, "message": "请先结清铸钱厂周转金，再另存接续。"}
    for venture: Dictionary in stage5.get("village_ventures", {}).values():
        if int(venture.get("player_guarantee_escrow", 0)) > 0:
            return {"ok": false, "message": "请先收回村庄担保款，再另存接续。"}
    for job: Dictionary in EconomyStage4MercenaryUtils.get_stage4_readonly(state).get("escorts", {}).values():
        if job.get("escort_party") == "player" and not job.get("settled", false):
            return {"ok": false, "message": "请先结清护运委托，再另存接续。"}
    for loan: Dictionary in stage5.get("loans", {}).values():
        if int(loan.get("remaining", 0)) > 0 and "player" in [loan.get("lender_id"), loan.get("borrower_id")]:
            return {"ok": false, "message": "请先结清经营借款，再另存接续。"}
    TeamUtils.flush_queued_teams()
    var snapshot := _get_save_data().duplicate(true)
    if not _is_world_save(snapshot):
        return {"ok": false, "message": "当前世界数据不完整。"}
    var world: Dictionary = snapshot.ws_data
    world.player_data["name"] = old_hero.get("name", "前代旅人")
    var copy := Finance.build_legacy_successor_world_copy(world.player_data, world.economy_data)
    var new_hero := CreateCharacterConstants.INIT_CHARACTER_INFO.duplicate(true)
    new_hero.uid = hero_id
    new_hero.name = copy.player_data.name
    var new_team := CreateCharacterConstants.INIT_TEAM_JSON.duplicate(true)
    new_team.position = world.player_data.get("position", new_team.position)
    new_team.money = copy.player_data.money
    new_team.goods = copy.player_data.goods
    world.player_data = new_team
    world.economy_data = copy.economy_data
    for key in [EconomyBountyConstants.KEY_BOUNTIES, EconomyTrackConstants.KEY_TARGETS, EconomyJoinConstants.KEY_JOIN_QUEST,
        EconomyOrderConstants.KEY_ORDERS, EconomyOrderConstants.KEY_LICENSE, EconomyOrderConstants.KEY_TRIP_COUNT,
        EconomyOrderConstants.KEY_STATS, EconomyTrade2Constants.FIELD_V3_STATE]:
        world.economy_data.erase(key)
    for city: Dictionary in snapshot.location_data.city_data.values():
        city["player_relation_value"] = 0
    snapshot.hero_data[hero_id] = new_hero
    for key in ["battle_data", "busy_hero_uid_list", "hero_relation_value_data", "player_robber_faction_code",
        "robber_relation_data", "mod_duel_host_data", "mod_crossbow_quest_data", "unit_tree_unlock_data", "unpaid_wages"]:
        world.erase(key)
    world["last_wage_date_counter"] = world.system_counter
    for team_id in world.other_team_data.keys():
        if not str(world.other_team_data[team_id].get("appointed_leader_uid", "")).is_empty():
            world.other_team_data.erase(team_id)
    for map in [snapshot.world_data, world.world_data]:
        for key in map.keys():
            if str(key).begins_with("mod_lumber_mill_") or str(key).begins_with("mod_mine_") or key in ["mod_facility_auto", "mod_mint_loc_data", "mint_contract"]:
                map.erase(key)

    var code := SystemUtils.generate_save_code()
    var path := _get_save_file_path(code)
    while save_summary_dic.has(code) or FileAccess.file_exists(path):
        code = SystemUtils.generate_save_code()
        path = _get_save_file_path(code)
    if not _save_to_file_by_path_atomic(path, snapshot):
        return {"ok": false, "message": "接续档写入失败，请检查剩余空间。"}
    if not _commit_summary(code, {"save_code": code, "save_path": path, "update_time": CommonUtils.get_system_timestamp(),
        "team_json": new_team, "player_hero_json": new_hero, "system_counter": world.system_counter}):
        DirAccess.remove_absolute(path)
        return {"ok": false, "message": "接续档未加入存档列表，请重试。"}
    return {"ok": true, "save_code": code, "message": "已另存「后来人」。可从存档列表打开，当前游戏继续。"}


func reload() -> bool:
    return cload(current_save_code)


func cload(_save_code: String) -> bool:
    var snapshot := read_snapshot(_save_code)
    if snapshot.is_empty():
        return false
    current_save_code = _save_code
    apply_snapshot(snapshot)
    return true


func read_snapshot(code: String) -> Dictionary:
    var path := _get_save_path(code)
    if not path.is_empty():
        var snapshot := _read_with_backup(path, true)
        if not snapshot.is_empty():
            return snapshot
    _report_failure("找不到可用的存档或备份，已取消读取。", "加载失败")
    return {}


func reload_player_config() -> void :
    var _config_data := _read_with_backup(SAVE_PLAYER_CONFIG_FILE_PATH)
    if not _config_data.is_empty():
        GlobalPlayerConfig.reload(_config_data)

    GlobalMessageInterface.show_or_hide_fps(GlobalPlayerConfig.is_show_fps)

func save_player_config() -> void :
    # MOD修复：改用原子写入
    _save_to_file_by_path_atomic(SAVE_PLAYER_CONFIG_FILE_PATH, GlobalPlayerConfig.get_save_data())

func save_custom_battle_data(
    _left_simple_json_list: Array, 
    _right_simple_json_list: Array, 
    _map_key: String, 
    _weather_key: String
) -> void :
    # MOD修复：改用原子写入
    _save_to_file_by_path_atomic(
        CUSTOM_BATTLE_DATA_FILE_PATH, 
        {
            "left_simple_json_list": _left_simple_json_list, 
            "right_simple_json_list": _right_simple_json_list, 

            "formation_config": WSData.formation_config, 
            "group_icon_config": WSData.group_icon_config, 
            "map_key": _map_key, 
            "weather_key": _weather_key, 
        }
    )

func load_custom_battle_data() -> void :
    var _data := _read_with_backup(CUSTOM_BATTLE_DATA_FILE_PATH)
    WSData.custom_battle_left_simple_json_list = CommonUtils.get_value(_data, "left_simple_json_list", [])
    WSData.custom_battle_right_simple_json_list = CommonUtils.get_value(_data, "right_simple_json_list", [])
    WSData.formation_config = CommonUtils.get_value(_data, "formation_config", {})
    WSData.group_icon_config = CommonUtils.get_value(_data, "group_icon_config", WSData.INIT_GROUP_ICON_CONFIG.duplicate(true))
    WSData.custom_battle_map_key = CommonUtils.get_value(_data, "map_key", "random")
    WSData.custom_battle_weather_key = CommonUtils.get_value(_data, "weather_key", "random")

func _get_save_path(_save_code: String) -> String:
    # MOD修复：save_code不存在时返回空字符串，而不是崩溃
    var _summary = save_summary_dic.get(_save_code)
    if not _summary is Dictionary or not _summary.get("save_path") is String:
        return ""
    return _summary.save_path


func _is_world_save(data: Dictionary) -> bool:
    # 地图、玩家和英雄是读档必需的数据。缺少可选的经营字段仍按旧档兼容处理。
    if not data.get("ws_data") is Dictionary or not data.get("location_data") is Dictionary:
        return false
    if not data.ws_data.get("player_data") is Dictionary or data.ws_data.player_data.is_empty():
        return false
    if not data.location_data.get("city_data") is Dictionary or data.location_data.city_data.is_empty():
        return false
    if not data.get("hero_data") is Dictionary:
        return false
    for key in ["event_data", "special_npc_team_data", "country_data"]:
        if data.has(key) and not data[key] is Dictionary:
            return false
    return true


func _read_with_backup(path: String, world: bool = false) -> Dictionary:
    for suffix in ["", ".tmp", ".bak"]:
        var data = _read_record(path + suffix)
        if not data is Dictionary or (world and not _is_world_save(data)):
            continue
        if suffix != "":
            _recovered_paths[path] = suffix
        else:
            _recovered_paths.erase(path)
        return data
    return {}


func apply_snapshot(_save_data: Dictionary) -> void:
    _mod_save_log("load_save: ws_data load START")
    WSData.load_save_data(CommonUtils.get_value(_save_data, "ws_data", {}))
    _mod_save_log("load_save: ws_data done, teams=" + str(WSData.other_team_data.size()))

    _mod_save_log("load_save: location_data load START")
    WSLocationData.load_save_data(CommonUtils.get_value(_save_data, "location_data", {}))
    _mod_save_log("load_save: location_data done, cities=" + str(WSLocationData.city_data.size()))

    _mod_save_log("load_save: hero_data load START")
    GlobalSoldierInfo.load_hero_data(CommonUtils.get_value(_save_data, "hero_data", {}))
    _mod_save_log("load_save: hero_data done, heroes=" + str(GlobalSoldierInfo.hero_dic.size()))

    _mod_save_log("load_save: init_owner_uid START")
    WSLocationData.init_owner_uid()
    _mod_save_log("load_save: init_owner_uid done")

    _mod_save_log("load_save: event_data load START")
    GlobalEventData.load_save_data(CommonUtils.get_value(_save_data, "event_data", {}))
    _mod_save_log("load_save: event_data done")

    _mod_save_log("load_save: npc_team_data load START")
    GlobalNpcTeamData.load_save_data(CommonUtils.get_value(_save_data, "special_npc_team_data", {}))
    _mod_save_log("load_save: npc_team_data done")

    _mod_save_log("load_save: country_data load START")
    GlobalCountryData.load_save_data(CommonUtils.get_value(_save_data, "country_data", {}))
    _mod_save_log("load_save: country_data done, ALL COMPLETE")

static var _mod_save_log_file: FileAccess = null
static func _mod_save_log(_msg: String) -> void:
    if _mod_save_log_file == null:
        _mod_save_log_file = FileAccess.open("user://mod_crash_log.txt", FileAccess.WRITE)
        if _mod_save_log_file == null:
            return
    _mod_save_log_file.store_line(str(Time.get_ticks_msec()) + " " + _msg)
    _mod_save_log_file.flush()
    print("[SaveMod] " + _msg)


func init_save_summary_dic() -> void:
    save_summary_dic = _read_with_backup(SAVE_SUMMARY_DIC_FILE_PATH)


func save_save_summary_dic() -> bool:
    return _save_to_file_by_path_atomic(SAVE_SUMMARY_DIC_FILE_PATH, save_summary_dic)


func _commit_summary(code: String, summary: Dictionary) -> bool:
    var updated: Dictionary = save_summary_dic.duplicate()
    updated[code] = summary
    if not _save_to_file_by_path_atomic(SAVE_SUMMARY_DIC_FILE_PATH, updated):
        return false
    save_summary_dic = updated
    return true


# 空字典是删除最后一条存档后的合法索引，与读取失败区分开。
func _read_record(path: String) -> Variant:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null or not _complete_record(file):
        return null
    file.seek(0)
    return file.get_var()


func get_data_from_file(path: String) -> Dictionary:
    var data = _read_record(path)
    return data if data is Dictionary else {}


func delete(_save_code: String) -> void :
    if not save_summary_dic.has(_save_code):
        printerr("_save_code not exist, _save_code = ", _save_code)
        return


    var _save_path := _get_save_path(_save_code)
    var updated: Dictionary = save_summary_dic.duplicate()
    updated.erase(_save_code)
    if not _save_to_file_by_path_atomic(SAVE_SUMMARY_DIC_FILE_PATH, updated):
        _report_failure("无法更新存档列表，已取消删除。", "删除失败")
        return
    save_summary_dic = updated
    _recovered_paths.erase(_save_path)
    if not _save_path.is_empty():
        if FileAccess.file_exists(_save_path):
            DirAccess.remove_absolute(_save_path)
        # MOD修复：同时清理备份文件
        if FileAccess.file_exists(_save_path + ".tmp"):
            DirAccess.remove_absolute(_save_path + ".tmp")
        if FileAccess.file_exists(_save_path + ".new.tmp"):
            DirAccess.remove_absolute(_save_path + ".new.tmp")
        if FileAccess.file_exists(_save_path + ".bak"):
            DirAccess.remove_absolute(_save_path + ".bak")



func list_export_save_data_dir() -> Array:
    var _result: Array[Dictionary] = []


    var _downloads_path = EXPORT_PATH_PREFIX

    if _downloads_path.is_empty():

        return _result


    var _rodri_path = _downloads_path.path_join("Rodri")


    var _rodri_dir = DirAccess.open(_rodri_path)
    if _rodri_dir == null:

        return _result


    var _folders: Array = _rodri_dir.get_directories()


    _folders.sort_custom( func(a: String, b: String) -> bool:
        return a > b
    )



    for _folder: String in _folders:
        _result.append(
            {
                "name": _folder, 
                "path": _rodri_path.path_join(_folder), 
            }
        )


    return _result



func export_save_data() -> String:
    if save_summary_dic.is_empty():
        _report_failure("没有找到存档文件", "导出失败")
        return ""
    var save_dir = "user://save/"
    if not DirAccess.dir_exists_absolute(save_dir):
        _report_failure("存档文件夹不存在, 无法导出!", "错误")
        return ""


    var downloads_path: = EXPORT_PATH_PREFIX
    if downloads_path.is_empty():
        _report_failure("无法获取 Download 目录", "错误")
        return ""


    var rodri_path = downloads_path.path_join(EXPORT_SAVE_DATA_DIR_NAME)
    var rodri_dir = DirAccess.open(downloads_path)
    # MOD修复：DirAccess.open可能返回null，检查后才使用
    if rodri_dir == null:
        _report_failure("无法访问下载目录", "错误")
        return ""
    if not rodri_dir.dir_exists(EXPORT_SAVE_DATA_DIR_NAME):
        if rodri_dir.make_dir(EXPORT_SAVE_DATA_DIR_NAME) != OK:
            _report_failure("无法创建 " + EXPORT_SAVE_DATA_DIR_NAME + " 文件夹", "错误")
            return ""


    var timestamp = Time.get_datetime_string_from_system(false, true).replace(":", "").replace(" ", "_")
    var random_num = str(randi() % 900000 + 100000)
    var folder_name = timestamp + "_" + random_num
    var target_folder = rodri_path.path_join(folder_name)

    var target_dir = DirAccess.open(rodri_path)
    # MOD修复：DirAccess.open可能返回null
    if target_dir == null:
        _report_failure("无法访问导出目录", "错误")
        return ""
    if target_dir.make_dir(folder_name) != OK:
        _report_failure("无法创建导出文件夹", "错误")
        return ""


    # 先复制列表中的存档，最后发布索引，避免把部分导出误报为成功。
    for entry in save_summary_dic.values():
        var filename := str(entry.get("save_path", "")).get_file()
        var path: String = save_dir.path_join(filename)
        if filename.is_empty() or _read_with_backup(path, true).is_empty():
            _report_failure("找不到完整的存档：" + filename, "导出失败")
            return ""
        var source: String = path + _recovered_paths.get(path, "")
        if not _copy_file_by_read_write(source, target_folder.path_join(filename)):
            _report_failure("复制失败：" + filename, "导出失败")
            return ""
    for path in [SAVE_PLAYER_CONFIG_FILE_PATH, CUSTOM_BATTLE_DATA_FILE_PATH, SAVE_SUMMARY_DIC_FILE_PATH]:
        var source: String = path + _recovered_paths.get(path, "")
        if path != SAVE_SUMMARY_DIC_FILE_PATH and not FileAccess.file_exists(source):
            continue
        if not _copy_file_by_read_write(source, target_folder.path_join(path.get_file())):
            _report_failure("复制失败：" + path.get_file(), "导出失败")
            return ""
    return folder_name


func import_save_data(source: Dictionary, folder: String) -> bool:
    # 不改动导出列表中的原条目，失败后可重试，也可以再次导入同一份备份。
    var filename := str(source.get("save_path", "")).get_file()
    if filename.is_empty():
        _report_failure("存档列表中没有文件名。", "导入失败")
        return false
    var data := get_data_from_file(folder.path_join(filename))
    if not _is_world_save(data):
        _report_failure("没有找到完整的存档数据。", "导入失败")
        return false
    var code := SystemUtils.generate_import_save_code()
    if save_summary_dic.has(code) or FileAccess.file_exists(_get_save_file_path(code)):
        _report_failure("新存档编号已存在，请重试。", "导入失败")
        return false
    var summary := source.duplicate()
    summary.save_code = code
    summary.save_path = _get_save_file_path(code)
    summary.save_name = SystemUtils.get_save_name(summary) + " (导入)"
    if not _save_to_file_by_path_atomic(summary.save_path, data):
        _report_failure("存档写入失败，请检查剩余空间。", "导入失败")
        return false
    if not _commit_summary(code, summary):
        DirAccess.remove_absolute(summary.save_path)
        _report_failure("无法更新存档列表，请重试。", "导入失败")
        return false
    GlobalMessageInterface.add_save_data_import_success(SystemUtils.get_save_name(summary))
    return true


func _get_save_summary() -> Dictionary:
    return {
        "save_code": current_save_code, 
        "save_path": _get_save_file_path(current_save_code), 
        "update_time": CommonUtils.get_system_timestamp(), 
        "team_json": WSData.get_player_data(), 
        "player_hero_json": SoldierUtils.get_json_by_uid(CreateCharacterConstants.PLAYER_HERO_CODE), 
        "system_counter": WSData.system_counter, 
    }

# store_var 的前四字节记录序列化长度。关闭后重新读长度，检查短写。
func _complete_record(file: FileAccess) -> bool:
    var length := file.get_length()
    return length > 4 and file.get_32() == length - 4


func _save_to_file_by_path_atomic(path: String, data: Dictionary) -> bool:
    var tmp := path + ".tmp"
    var bak := path + ".bak"
    # 上次中断可能只剩 .tmp 可恢复，在新文件写完整前保留它。
    var stage := path + ".new.tmp" if FileAccess.file_exists(tmp) else tmp
    var file := _get_file_access_write(stage)
    if file == null:
        return false
    file.store_var(data)
    file.flush()
    var error := file.get_error()
    file.close()
    var check := FileAccess.open(stage, FileAccess.READ)
    var complete := error == OK and check != null and _complete_record(check)
    if check != null:
        check.close()
    if not complete or (stage != tmp and DirAccess.rename_absolute(stage, tmp) != OK):
        DirAccess.remove_absolute(stage)
        return false

    # 同目录重命名失败时绝不回退到截断主文件的复制操作。
    var rotate := FileAccess.file_exists(path) and not _recovered_paths.has(path)
    if rotate and DirAccess.rename_absolute(path, bak) != OK:
        DirAccess.remove_absolute(tmp)
        return false
    if DirAccess.rename_absolute(tmp, path) != OK:
        if rotate:
            DirAccess.rename_absolute(bak, path)
        return false
    _recovered_paths.erase(path)
    return true


func _get_save_file_path(_code) -> String:
    return "user://save/" + _code + ".dat"

func _get_file_access_write(_path: String) -> FileAccess:
    # MOD修复：始终确保目录存在，原来跳过了user://save/的创建
    # 全新安装或清除应用数据后user://save/可能不存在，导致所有写入静默失败
    var _dir := _path.get_base_dir()
    if not DirAccess.dir_exists_absolute(_dir) and DirAccess.make_dir_recursive_absolute(_dir) != OK:
        return null
    return FileAccess.open(_path, FileAccess.WRITE)


func _copy_file_by_read_write(_source_path: String, _target_path: String) -> bool:
    var source := FileAccess.open(_source_path, FileAccess.READ)
    if source == null:
        return false
    var size := source.get_length()
    source.close()
    if DirAccess.copy_absolute(_source_path, _target_path) != OK:
        return false
    var copy := FileAccess.open(_target_path, FileAccess.READ)
    return copy != null and copy.get_length() == size


func _get_save_data() -> Dictionary:
    return {


        "hero_data": GlobalSoldierInfo.hero_dic, 
        "world_data": _get_world_data(), 
        "ws_data": WSData.get_save_data(), 
        "location_data": WSLocationData.get_save_data(), 
        "event_data": GlobalEventData.get_save_data(), 
        "special_npc_team_data": GlobalNpcTeamData.get_save_data(), 
        "country_data": GlobalCountryData.get_save_data()
    }


func _get_world_data() -> Dictionary:
    # MOD修复：mworld_scene可能为null（如主菜单时调用save）
    if GlobalNode.mworld_scene == null:
        return {}
    return GlobalNode.mworld_scene.get_save_data()
