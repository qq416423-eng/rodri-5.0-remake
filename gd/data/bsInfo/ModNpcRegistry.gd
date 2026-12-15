# 经营支柱 M8: MOD NPC 登记表
#
# 只收「没有完整英雄数据」的 NPC（铁匠×3、军需、赌物人、赌狗、税务官、国王使者）。
# 有完整英雄数据的（斗奴主、不笑、昙、帝国联盟统帅、奴隶王…）不进这张表，照旧由各自的 HeroData 出。
#
# 为什么要有这张表：mod NPC 现在要登记三处，漏一处就崩
#   1. 英雄名单  GlobalSoldierInfo.reset_hero_dic() → apply_to_hero_dic()
#   2. 读档重盖  GlobalSoldierInfo.load_hero_data() → apply_to_hero_dic(hero_dic, true)
#   3. 对话脚本  HeroDefaultData.get_dialogue_gd_path()（先查注册表再查原字典）
#   立绘走 HeroDefaultData.hero_default_data（HeroPortrait 只认这个名字），由
#   apply_to_hero_default_data() 在启动时并进去。
#
# 两个已知崩点（登记同源之后不会再出现）：
#   - DialogueUtils.get_dialogue_info() 里 _hero_json.name 没有兜底，uid 不在 hero_dic 就崩
#   - MWTeamVillager.get_dialogue_template() 的 mod_ 分支拿不到 dialogue_gd，
#     CommonUtils.load_gd("") 返回 null，解引用崩
class_name ModNpcRegistry


# 对话从哪来：外部 .gd 文件 / 内嵌在 MWorldScene 里（铁匠、军需那几条）
const DIALOGUE_MODE_FILE: String = "file"
const DIALOGUE_MODE_INLINE: String = "inline"

const DIALOGUE_MODE_LIST: Array = [DIALOGUE_MODE_FILE, DIALOGUE_MODE_INLINE]

# 注册表。uid / name / gender / dialogue_mode 必填；
# dialogue_mode = "file" 时 dialogue_gd 必填，"inline" 时不填；portrait 可选（空 = 按性别兜底）
const NPC_LIST: Array = [
    {
        "uid": "mod_blacksmith_armour",
        "name": "盔甲铁匠",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_INLINE,
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    {
        "uid": "mod_blacksmith_weapon",
        "name": "武器铁匠",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_INLINE,
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    {
        "uid": "mod_blacksmith_harmour",
        "name": "马铠铁匠",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_INLINE,
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    {
        "uid": "mod_quartermaster",
        "name": "军需人员",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_INLINE,
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    {
        "uid": "mod_appraiser",
        "name": "赌物人",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_FILE,
        "dialogue_gd": "ModAppraiserDialogue",
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    {
        "uid": "tavern_card_player",
        "name": "赌狗",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_FILE,
        "dialogue_gd": "TavernCardPlayerDialogue",
        "portrait": "res://resource/portrait/tavern_card_player.png",
    },
    {
        "uid": "mod_tax_officer",
        "name": "税务官",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_FILE,
        "dialogue_gd": "ModTaxOfficerDialogue",
        "portrait": "res://resource/portrait/unknow_male.png",
    },
    # 经营支柱 M8: 国王使者 — 打掉任务线悬赏之后上门请玩家去见国王
    {
        "uid": "mod_king_envoy",
        "name": "国王使者",
        "gender": BSSoldierConstants.GENDER_ENUM.MALE,
        "dialogue_mode": DIALOGUE_MODE_FILE,
        "dialogue_gd": "ModKingEnvoyDialogue",
        "portrait": "res://resource/portrait/unknow_male.png",
    },
]


# ------------------------------------------------------------------ 查表

static func get_npc_list() -> Array:
    return NPC_LIST.duplicate(true)


static func has_npc(_uid: String) -> bool:
    for _npc: Dictionary in NPC_LIST:
        if str(_npc.get("uid", "")) == _uid:
            return true
    return false


static func get_npc(_uid: String) -> Dictionary:
    for _npc: Dictionary in NPC_LIST:
        if str(_npc.get("uid", "")) == _uid:
            return _npc.duplicate(true)
    return {}


# ------------------------------------------------------------------ 写进英雄名单

# 进 hero_dic 的最小英雄数据：name / gender 是对话和头像要的，等级那几个字段照原样给 0
static func build_hero_json(_uid: String) -> Dictionary:
    var _npc: Dictionary = get_npc(_uid)
    if _npc.is_empty():
        return {}
    return {
        "uid": _uid,
        "name": str(_npc.get("name", "")),
        "gender": int(_npc.get("gender", BSSoldierConstants.GENDER_ENUM.MALE)),
        "level": 1,
        "exp": 0,
        "attr_point": 0,
    }


# 把注册表里的 NPC 补进 hero_dic。
# _overwrite_definition = true 时连定义字段一起重盖（读档后用：存档里的旧名字不能盖掉注册表），
# 等级、经验、装备这些存档字段不动
static func apply_to_hero_dic(_hero_dic: Dictionary, _overwrite_definition: bool = false) -> void:
    for _npc: Dictionary in NPC_LIST:
        var _uid: String = str(_npc.get("uid", ""))
        if _uid == "":
            continue
        if not _hero_dic.has(_uid):
            _hero_dic[_uid] = build_hero_json(_uid)
            continue
        if not _overwrite_definition:
            continue
        if not (_hero_dic.get(_uid) is Dictionary):
            _hero_dic[_uid] = build_hero_json(_uid)
            continue
        var _entry: Dictionary = _hero_dic[_uid]
        _entry["uid"] = _uid
        _entry["name"] = str(_npc.get("name", ""))
        _entry["gender"] = int(_npc.get("gender", BSSoldierConstants.GENDER_ENUM.MALE))


# 把立绘和对话脚本并进 HeroDefaultData.hero_default_data。
# 立绘只能写在这里：HeroPortrait 在禁改目录，只认 HeroDefaultData.hero_default_data 这个名字
static func apply_to_hero_default_data(_data: Dictionary) -> void:
    for _npc: Dictionary in NPC_LIST:
        var _uid: String = str(_npc.get("uid", ""))
        if _uid == "":
            continue
        var _entry: Dictionary = {}
        if _data.get(_uid) is Dictionary:
            _entry = _data[_uid]
        var _portrait: String = str(_npc.get("portrait", ""))
        if _portrait != "":
            _entry["use_whole"] = true
            _entry["whole_pic"] = _portrait
        if str(_npc.get("dialogue_mode", "")) == DIALOGUE_MODE_FILE:
            _entry["dialogue_gd"] = str(_npc.get("dialogue_gd", ""))
        _data[_uid] = _entry


# ------------------------------------------------------------------ 自检

# 返回错误串列表，空 = 没问题。漏登记、写错文件名、立绘丢了都在这里报，不会静默
static func validate() -> Array:
    var _error_list: Array = []
    var _seen: Dictionary = {}
    for _npc: Dictionary in NPC_LIST:
        var _uid: String = str(_npc.get("uid", ""))
        if _uid == "":
            _error_list.append("有一条 NPC 没有 uid")
            continue
        if _seen.has(_uid):
            _error_list.append("uid 重复: " + _uid)
            continue
        _seen[_uid] = true

        if str(_npc.get("name", "")) == "":
            _error_list.append(_uid + " 没有 name（对话里会取到空名字）")
        if not _npc.has("gender"):
            _error_list.append(_uid + " 没有 gender（头像兜底要用）")

        var _mode: String = str(_npc.get("dialogue_mode", ""))
        if not DIALOGUE_MODE_LIST.has(_mode):
            _error_list.append(_uid + " 的 dialogue_mode 不认识: " + _mode)
        elif _mode == DIALOGUE_MODE_FILE:
            var _dialogue_gd: String = str(_npc.get("dialogue_gd", ""))
            if _dialogue_gd == "":
                _error_list.append(_uid + " 走外部对话但没写 dialogue_gd（会崩在 load_gd 上）")
            else:
                var _path: String = DialogueUtils.get_dialogue_path(_dialogue_gd)
                if not _is_base_dialogue_script(_path):
                    _error_list.append(_uid + " 的对话脚本不存在或不是 BaseDialogue: " + _path)

        var _portrait: String = str(_npc.get("portrait", ""))
        if _portrait != "" and not ResourceLoader.exists(_portrait):
            _error_list.append(_uid + " 的立绘不存在: " + _portrait)

        # 注册表要和英雄名单对上：漏写进 hero_dic 的，对话里取名字会崩
        if not GlobalSoldierInfo.hero_dic.is_empty() and not GlobalSoldierInfo.hero_dic.has(_uid):
            _error_list.append(_uid + " 没进 hero_dic（名字没兜底，会崩）")

    return _error_list


# 这个路径上的脚本是不是 BaseDialogue 的子类（不实例化，免得带出别的副作用）
static func _is_base_dialogue_script(_path: String) -> bool:
    if _path == "" or not ResourceLoader.exists(_path):
        return false
    var _script: Script = load(_path)
    if _script == null:
        return false
    var _base: Script = _script.get_base_script()
    while _base != null:
        if str(_base.resource_path) == DialogueUtils.get_dialogue_path("BaseDialogue"):
            return true
        _base = _base.get_base_script()
    return false
