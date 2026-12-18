# 只在独立测试目录写入，不碰玩家的存档和索引。
extends "res://gd/global/GlobalSave.gd"

var folder := "user://io-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var errors: Array[String] = []
var fixture := {"ws_data": {"player_data": {"money": 25}}, "location_data": {"city_data": {"v": {}}}, "hero_data": {"a": {}}}


func _report_failure(_message: String, title: String) -> void:
    errors.append(title)


func _get_save_file_path(code) -> String:
    return folder.path_join(code + ".dat")


func _save_to_file_by_path_atomic(path: String, data: Dictionary) -> bool:
    if path == SAVE_SUMMARY_DIC_FILE_PATH:
        path = folder.path_join("index.dat")
    return super._save_to_file_by_path_atomic(path, data)


func _get_save_data() -> Dictionary:
    return fixture


func _get_save_summary() -> Dictionary:
    return {"save_code": current_save_code, "save_path": _get_save_file_path(current_save_code), "save_name": "示例", "team_json": fixture.ws_data.player_data}


var failures := 0
var checks := 0


func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("[SaveIoTest] " + message)


func _ready() -> void:
    if DirAccess.make_dir_absolute(folder) != OK:
        get_tree().quit(1)
        return
    var path := folder.path_join("slot.dat")
    var first := fixture.duplicate(true)
    var next := first.duplicate(true)
    next.ws_data.player_data.money = 44
    var result := _save_to_file_by_path_atomic(path, first)
    check(result and get_data_from_file(path) == first, "首次写入后应能读回")
    # 模拟临时文件无法创建。不能回退到截断正式存档。
    check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "建立临时文件故障场景")
    result = _save_to_file_by_path_atomic(path, next)
    check(not result, "临时文件不可用应返回失败")
    check(get_data_from_file(path) == first, "失败时应保留原存档")
    DirAccess.remove_absolute(path + ".tmp")
    result = _save_to_file_by_path_atomic(path, next)
    check(result and get_data_from_file(path) == next, "故障解除后可以重试")
    check(get_data_from_file(path + ".bak") == first, "备份应是上一版")
    # 存档缺少地图、玩家或英雄时不应把当前世界清空，应回退到完整备份。
    var incomplete := FileAccess.open(path, FileAccess.WRITE)
    incomplete.store_var({"ws_data": {}})
    incomplete.close()
    check(_read_with_backup(path, true) == first, "缺少核心字段时回退到备份")
    check(_save_to_file_by_path_atomic(path, next), "从备份恢复后可继续保存")
    check(get_data_from_file(path + ".bak") == first, "损坏的主文件不能挤掉可用备份")
    var truncated := FileAccess.open(path, FileAccess.WRITE)
    truncated.store_32(80)
    truncated.store_8(0)
    truncated.close()
    check(_read_with_backup(path, true) == first, "截断记录无法读取时使用备份")
    check(_save_to_file_by_path_atomic(path + ".tmp", next), "模拟中断后的完整临时文件")
    check(_read_with_backup(path, true) == next, "优先使用完整临时文件")
    check(_save_to_file_by_path_atomic(path, first), "存在旧临时文件时可以重试")
    check(_read_with_backup(path, true) == first, "重试成功后读回正确的存档")
    check(_save_to_file_by_path_atomic(path, {}), "可写入空索引")
    check(_read_with_backup(path).is_empty(), "合法空索引不会恢复被删掉的存档")
    var old_code: String = current_save_code
    check(not cload(folder), "不存在的存档应报告读取失败")
    check(current_save_code == old_code, "读档失败不应切换存档槽")
    check(errors == ["加载失败"], "加载失败只报告一次")
    current_save_code = "example"
    var index := folder.path_join("index.dat")
    check(save(), "写入正式存档和索引")
    var original: Dictionary = save_summary_dic.example.duplicate(true)
    var map: Dictionary = fixture.location_data
    fixture.erase("location_data")
    check(not save() and read_snapshot("example") == first, "不完整的世界不能覆盖好档")
    fixture.location_data = map
    fixture.ws_data.player_data.money = 71
    check(DirAccess.make_dir_absolute(index + ".tmp") == OK, "建立索引写入故障场景")
    var messages := GlobalMessageInterface.message_list.size()
    check(not save(true, true), "索引写入失败，自动保存不能报成功")
    check(errors.back() == "保存未完成" and GlobalMessageInterface.message_list.size() == messages, "不能发成功消息")
    check(save_summary_dic.example == original and get_data_from_file(index).example == original, "失败时内存和磁盘索引保持一致")
    check(not import_save_data(original, folder), "索引不可写时导入失败")
    check(save_summary_dic.size() == 1 and original.save_code == "example", "导入失败不改变来源和列表")
    DirAccess.remove_absolute(index + ".tmp")
    check(save() and read_snapshot("example") == fixture, "重试后索引对应最新存档")
    check(import_save_data(original, folder) and import_save_data(original, folder), "同一份备份可重复导入")
    check(save_summary_dic.size() == 3 and original.save_name == "示例", "重复导入不修改来源名称")
    check(_copy_file_by_read_write(index, folder.path_join("copy.dat")), "导出索引副本")
    check(get_data_from_file(folder.path_join("copy.dat")) == save_summary_dic, "复制后索引完整")
    for file in DirAccess.get_files_at(folder):
        DirAccess.remove_absolute(folder.path_join(file))
    DirAccess.remove_absolute(folder)
    print("[SaveIoTest] PASS=%d FAIL=%d" % [checks - failures, failures])
    get_tree().quit(0 if failures == 0 else 1)
