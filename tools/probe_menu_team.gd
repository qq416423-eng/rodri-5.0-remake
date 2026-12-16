extends Node

# 单独进程中逐个强制抽取，包括与英雄同名的兵种。
func _ready():
    var all_uids := GlobalSoldierInfo.action_soldier_uid_list
    var failures := 0
    var duplicates := 0
    for uid in all_uids:
        GlobalSoldierInfo.action_soldier_uid_list = [uid]
        var team := TeamUtils.random_soldier_team(3 * SoldierUtils.get_price(uid))
        if GlobalSoldierInfo.hero_dic.has(uid):
            duplicates += 1
        if team.is_empty() or team[0].uid != uid or SoldierUtils.is_hero2(team[0]):
            failures += 1
            print("MENU_TEAM_FAIL ", uid)
    GlobalSoldierInfo.action_soldier_uid_list = all_uids
    print("MENU_TEAM count=", all_uids.size(), " duplicate_ids=", duplicates, " failures=", failures)
    get_tree().quit(0 if failures == 0 else 1)
