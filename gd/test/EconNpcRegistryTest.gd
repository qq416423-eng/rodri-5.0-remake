# 经营支柱 M8: MOD NPC 登记表实测
#
# 核对（对应 M8定稿-任务线扩展.md 第 2.5 节的测试点）：
#   1. validate() 返回空
#   2. 注册表每条 uid 都在 hero_dic 里，name / gender 与注册表一致
#   3. 每个 NPC 都有立绘（注册表 portrait 和 HeroDefaultData 里的是同一个值）
#   4. 原有 NPC 数据不变（注册表只管自己那几条）
#   5. 两个崩点逐条断言：DialogueUtils.get_dialogue_info 取名字不崩、
#      mod_ 队长的对话脚本拿得到（MWTeamVillager.get_dialogue_template 那条路）
#   6. 老存档读档后重盖定义字段：存档里的旧名字盖不掉注册表，等级照旧
#
# 跑法：
#   GODOT_SILENCE_ROOT_WARNING=1 /opt/godot/Godot_v4.3-stable_linux.arm64 \
#     --headless --fixed-fps 60 --path <项目目录> res://tscn/test/EconNpcRegistryTest.tscn
extends Node

# 注册表以外、必须有完整英雄数据的 NPC（不能进注册表）
const FULL_HERO_UID_LIST: Array = [
    "mod_slave_duel_host",
    "imperial_union_commander",
    "minor_hero_0013",
    "mod_hero_0003",
]

# 原有 NPC 的立绘 / 对话：注册表合并之后必须一字不差
const ORIGINAL_EXPECT: Dictionary = {
    "village_guard": {"dialogue_gd": "VillageGuardDialogue", "whole_pic": "res://resource/portrait/unknow_male.png"},
    "mod_slave_duel_host": {
        "dialogue_gd": "ModSlaveDuelHostDialogue",
        "whole_pic": "res://resource/portrait/mod_slave_duel_host.png",
    },
    "minor_hero_0013": {
        "dialogue_gd": "MinorHero0013Dialogue",
        "whole_pic": "res://resource/portrait/minor_hero_0013.png",
    },
    "imperial_union_commander": {
        "dialogue_gd": "ImperialUnionDialogue",
        "whole_pic": "res://resource/portrait/imperial_union_commander.png",
    },
    "tavern_card_player": {
        "dialogue_gd": "TavernCardPlayerDialogue",
        "whole_pic": "res://resource/portrait/tavern_card_player.png",
    },
    "mod_tax_officer": {
        "dialogue_gd": "ModTaxOfficerDialogue",
        "whole_pic": "res://resource/portrait/unknow_male.png",
    },
}

var _pass: int = 0
var _fail: int = 0


func _ready() -> void :
    # 据点数据先初始化：下面读档会走 handle_hero_location_data（没有据点数据会在 place_hero_randomly 报错）
    WSLocationData.init_data()
    GlobalSoldierInfo.reset_hero_dic()

    _test_validate()
    _test_hero_dic()
    _test_portrait()
    _test_original_untouched()
    _test_crash_points()
    _test_reload_overwrite()

    print("ECON_NPC_REGISTRY_TEST pass=", _pass, " fail=", _fail)
    get_tree().quit(1 if _fail > 0 else 0)


func _check(_name: String, _ok: bool, _detail: String = "") -> void :
    if _ok:
        _pass += 1
        print("  PASS ", _name)
    else:
        _fail += 1
        printerr("  FAIL ", _name, " ", _detail)


# 1. 自检不报错
func _test_validate() -> void :
    var _error_list: Array = ModNpcRegistry.validate()
    _check("validate() 没有报错", _error_list.is_empty(), str(_error_list))
    var _npc_list: Array = ModNpcRegistry.get_npc_list()
    _check("注册表里有 8 条 NPC", _npc_list.size() == 8, "实际 " + str(_npc_list.size()))
    _check("使者也在注册表里", ModNpcRegistry.has_npc(EconomyJoinConstants.ENVOY_HERO_UID))
    _check("查不到的 uid 返回空", ModNpcRegistry.get_npc("no_such_npc").is_empty())
    _check("查不到的 uid has_npc 为假", not ModNpcRegistry.has_npc("no_such_npc"))

    # 有完整英雄数据的不能进注册表（否则会被当最小英雄盖掉）
    for _uid: String in FULL_HERO_UID_LIST:
        _check(_uid + " 不在注册表里（它有完整英雄数据）", not ModNpcRegistry.has_npc(_uid))


# 2. 每条 uid 都在 hero_dic 里，name / gender 对得上
func _test_hero_dic() -> void :
    for _npc: Dictionary in ModNpcRegistry.get_npc_list():
        var _uid: String = str(_npc.get("uid", ""))
        var _hero: Dictionary = GlobalSoldierInfo.hero_dic.get(_uid, {})
        _check(_uid + " 在 hero_dic 里", not _hero.is_empty())
        if _hero.is_empty():
            continue
        _check(_uid + " 名字对得上", str(_hero.get("name", "")) == str(_npc.get("name", "")),
            str(_hero.get("name", "")) + " vs " + str(_npc.get("name", "")))
        _check(_uid + " 性别对得上",
            int(CommonUtils.get_value(_hero, "gender", -1)) == int(_npc.get("gender", -2)),
            str(_hero.get("gender", "")) + " vs " + str(_npc.get("gender", "")))
        _check(_uid + " 有等级字段（当英雄用，不是小兵）", _hero.has("level"))


# 3. 每个 NPC 都有立绘，且和 HeroDefaultData 里的是同一个值
func _test_portrait() -> void :
    for _npc: Dictionary in ModNpcRegistry.get_npc_list():
        var _uid: String = str(_npc.get("uid", ""))
        var _portrait: String = str(_npc.get("portrait", ""))
        _check(_uid + " 有立绘", _portrait != "")
        if _portrait == "":
            continue
        _check(_uid + " 的立绘文件存在", ResourceLoader.exists(_portrait), _portrait)
        var _config: Dictionary = HeroDefaultData.hero_default_data.get(_uid, {})
        _check(_uid + " 立绘进了 HeroDefaultData", str(_config.get("whole_pic", "")) == _portrait,
            str(_config.get("whole_pic", "")) + " vs " + _portrait)
        _check(_uid + " 立绘标了 use_whole", bool(_config.get("use_whole", false)))


# 4. 原有 NPC 数据不变
func _test_original_untouched() -> void :
    for _uid: String in ORIGINAL_EXPECT.keys():
        var _expect: Dictionary = ORIGINAL_EXPECT[_uid]
        var _config: Dictionary = HeroDefaultData.hero_default_data.get(_uid, {})
        _check(_uid + " 还在 HeroDefaultData 里", not _config.is_empty())
        _check(_uid + " 对话脚本没被改", str(_config.get("dialogue_gd", "")) == str(_expect.dialogue_gd),
            str(_config.get("dialogue_gd", "")) + " vs " + str(_expect.dialogue_gd))
        _check(_uid + " 立绘没被改", str(_config.get("whole_pic", "")) == str(_expect.whole_pic),
            str(_config.get("whole_pic", "")) + " vs " + str(_expect.whole_pic))
    # 玩家英雄那条也在
    var _player: Dictionary = HeroDefaultData.hero_default_data.get(
        CreateCharacterConstants.PLAYER_HERO_CODE, {}
    )
    _check("玩家英雄的对话脚本没被改",
        str(_player.get("dialogue_gd", "")) == "PlayerHeroDialogue", str(_player.get("dialogue_gd", "")))


# 5. 两个崩点逐条断言
func _test_crash_points() -> void :
    for _npc: Dictionary in ModNpcRegistry.get_npc_list():
        var _uid: String = str(_npc.get("uid", ""))
        var _name: String = str(_npc.get("name", ""))

        # 崩点一：DialogueUtils.get_dialogue_info 里 _hero_json.name 没有兜底
        var _info: Dictionary = DialogueUtils.get_dialogue_info(_uid)
        _check(_uid + " 取对话信息不崩", _info is Dictionary)
        _check(_uid + " 取到名字（名字没兜底的崩点）", str(_info.get("leader_name", "")) == _name,
            str(_info.get("leader_name", "")) + " vs " + _name)
        _check(_uid + " 取到性别", int(_info.get("leader_gender", -1)) >= 0)

        # 崩点二：mod_ 队长的对话脚本拿不到 → load_gd("") 返回 null → 解引用崩
        var _dialogue_path: String = DialogueUtils.get_dialogue_path_by_hero_uid(_uid)
        if str(_npc.get("dialogue_mode", "")) == ModNpcRegistry.DIALOGUE_MODE_FILE:
            _check(_uid + " 对话脚本路径非空（对话脚本崩点）", _dialogue_path != "", _uid)
            var _dialogue: BaseDialogue = DialogueUtils.get_dialogue_gd_by_hero_uid(_uid)
            _check(_uid + " 对话脚本能加载", _dialogue != null, _dialogue_path)
        else:
            # 内嵌对话的（铁匠、军需）：MWorldScene 自己拼模板，这里给空是正常的
            _check(_uid + " 是内嵌对话（不走外部脚本）", _dialogue_path == "", _dialogue_path)


# 6. 老存档读档后重盖定义字段
func _test_reload_overwrite() -> void :
    var _uid: String = EconomyJoinConstants.ENVOY_HERO_UID
    var _name: String = str(ModNpcRegistry.get_npc(_uid).get("name", ""))

    # 直接测 apply_to_hero_dic 的重盖：旧名字被盖回，等级照旧
    var _dic: Dictionary = {_uid: {"uid": _uid, "name": "旧名字", "gender": BSSoldierConstants.GENDER_ENUM.MALE, "level": 7}}
    ModNpcRegistry.apply_to_hero_dic(_dic, true)
    _check("读档重盖：旧名字被注册表盖回", str(_dic[_uid].get("name", "")) == _name, str(_dic[_uid].get("name", "")))
    _check("读档重盖：等级不动", int(_dic[_uid].get("level", 0)) == 7)
    # 不重盖时不动（启动那次只补缺的）
    var _dic2: Dictionary = {_uid: {"uid": _uid, "name": "旧名字"}}
    ModNpcRegistry.apply_to_hero_dic(_dic2)
    _check("启动那次不重盖已有条目", str(_dic2[_uid].get("name", "")) == "旧名字")

    # 走真实读档：存档里的旧名字不能盖掉注册表
    var _save: Dictionary = {_uid: {"uid": _uid, "name": "旧名字", "level": 9}}
    GlobalSoldierInfo.load_hero_data(_save)
    var _hero: Dictionary = GlobalSoldierInfo.hero_dic.get(_uid, {})
    _check("读档后 hero_dic 里还有注册表的 uid", not _hero.is_empty())
    _check("读档后名字是注册表的", str(_hero.get("name", "")) == _name, str(_hero.get("name", "")))
    _check("读档后等级是存档的", int(_hero.get("level", 0)) == 9, str(_hero.get("level", "")))
    _check("读档后自检还是不报错", ModNpcRegistry.validate().is_empty(), str(ModNpcRegistry.validate()))
