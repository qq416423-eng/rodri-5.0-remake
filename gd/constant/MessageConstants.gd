class_name MessageConstants


enum MESSAGE_TYPE_ENUM{
    SUCCESS, 
    WARN, 
    COMMON
}














const MESSAGE_ENUM = {

    SAVE_SUCCESS = {
        "content": "保存成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    REVOCATION_SUCCESS = {
        "content": "撤销成功", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    INSUFFICIENT_FUNDS = {
        "content": "您的德里不足", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    INSUFFICIENT_GOODS = {
        "content": "您的物品不足", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    GIFT_FAILED = {
        "content": "赠送失败", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    GIFT_EQUIPMENT_TO_LORD_SUCCESS = {
        "content": "赠送装备成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    GIFT_MONEY_SUCCESS = {
        "content": "赠送金钱成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    GIFT_EQUIPMENT_TO_VILLAGER_SUCCESS = {
        "content": "赠送装备成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    SOLDIER_UPGRADE_SUCCESS = {
        "content": "您已升级 {0} 个士兵, 共花费 {1} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    ACQUIRE_EXP = {
        "content": "部队获得 {0} 经验值", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    ACQUIRE_EXP_BATTLE_TRAIN = {
        "content": "战斗结束, 部队获得 {0} 经验值", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    ACQUIRE_EXP_DAILY_TRAIN = {
        "content": "部队每日训练获得 {0} 经验值", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    ACQUIRE_EXP_EXTRA_TRAIN = {
        "content": "部队训练结束, 获得 {0} 经验值", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    HERO_UPGRADE_SUCCESS = {
        "content": "{0} 已提升等级, 当前等级为 {1}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    TEAM_SKILL_OPERATION_WORK = {
        "content": "团队手术技能等级: {0}, 挽救了 {2} 名士兵的生命", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    PRACTISE_UPGRADE_MESSAGE = {
        "content": "英雄: {0}\n{1}熟练度由 {2} 提升至 {3}", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    SKILL_UPGRADE_MESSAGE = {
        "content": "英雄: {0}\n{1}等级由 {2} 升级为 {3}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    FOOD_DEPLETION_MESSAGE = {
        "content": "领主大人, 食物已耗尽, 请尽快补充食物!", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    SOLDIER_FLEE_MESSAGE = {
        "content": "士气太低, {0} 个 [{1}] 逃跑了!", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    CC_NAME_FORMATTING_NON_COMPLIANT = {
        "content": "请输入主角名字", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    SAVE_GAME_SUCCESS = {
        "content": "游戏保存成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    AUTO_SAVE_GAME_SUCCESS = {
        "content": "游戏自动保存成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    SHOP_NO_BALANCE = {
        "content": "商店已没有余额", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    PLUS_MONEY = {
        "content": "德里数 {0}", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    HERO_JOIN_TEAM = {
        "content": "英雄 [{0}] 加入队伍", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    DELETE_GOODS_FAILED_NEED_LOAD_GAME = {
        "content": "删除失败, 请先读取存档", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    DELETE_GOODS_SUCCESS = {
        "content": "删除成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    CAPTURE_MESSAGE = {
        "content": "扣押了 {0}", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    SURRENDER_MESSAGE = {
        "content": "招降了 {0}", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    NEW_SURRENDER = {
        "content": "领主大人, 有新的愿意招降的俘虏", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    SPLIT_GROUP_MESSAGE = {
        "content": "分堆成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    DISCHARGE_SOLDIER_SUCCESS = {
        "content": "{0} 个 {1} 已被解雇", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    DEPLOY_NEED_WITHIN_THE_RANGE = {
        "content": "请在虚线框范围内部署部队", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    TEAM_SORT_SAVE_SUCCESS = {
        "content": "士兵排序保存成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    DESTORY_BUILD_SUCCESS = {
        "content": "拆除设施成功, 回收了 {0} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    BUILD_UPGRADE_CONFIRM = {
        "content": "设施[{0}]升级中, 德里数 {1}", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    BUILD_FINISH = {
        "content": "[{0}][{1}]建造完成", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    BUILD_UPGRADE_FINISH = {
        "content": "[{0}][{1}]升级完成", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    BUILD_CANCEL_UPGRADE_SUCCESS = {
        "content": "已取消升级设施, 回收了 {0} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    SAVE_BARRACKS_TEAM_INFO_SUCCESS = {
        "content": "驻军信息保存成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    VILLAIN_BOSS_APPEAR = {
        "content": "有消息称 {0} 的队伍在罗德里大陆出现", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    OVER_GOODS_COUNT_LIMIT = {
        "content": "存放失败, 已超出仓库容量上限", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    HIRE_SUCCESS_MESSAGE = {
        "content": "{0} 加入了队伍", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    LOST_ONE_GOODS = {
        "content": "失去了一个物品 ({0})", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    ADD_ONE_GOODS = {
        "content": "获得了一个物品 ({0})", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    HERO_CANT_BE_RESPECED = {
        "content": "此英雄不支持洗点", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    NO_FORGOTTEN_WATER = {
        "content": "背包里没有遗忘之水", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    NEED_SELECT_HERO = {
        "content": "请先选择英雄", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    HERO_RESPECED_SUCCESS = {
        "content": "重置属性点成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    CLEAR_SUCCESS = {
        "content": "清除成功", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    RANDOM_ENEMY_TEAM_SUCCESS = {
        "content": "已随机敌人兵种配置", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    PLUS_REPUTATION_VALUE = {
        "content": "获得 {0} 点声望, 当前声望为 {1}", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    EXCEEDED_TROOP_LIMIT = {
        "content": "已超过部队人数上限", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    # 经营支柱 M6: 临时雇佣兵
    # 经营支柱 2a: 临时雇佣兵（短雇并进原版野生雇佣兵对话）
    TEMP_HIRE_SIGNED = {
        "content": "短雇了 {0} 名{1}：定钱 {2} 德里，每 20 天 {3} 德里，{4} 天后到期", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    TEMP_HIRE_EXPIRE_WARNING = {
        "content": "临时兵「{0}」还有 {1} 天到期，佣兵队长会来找您说话", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    TEMP_HIRE_EXPIRED = {
        "content": "临时兵「{0}」租期已到，{1} 人离队", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    TEMP_HIRE_DISMISS = {
        "content": "放走了 {1} 名临时兵「{0}」", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    TEMP_HIRE_RENEWED = {
        "content": "临时兵「{0}」续了 {1} 天，每 20 天租金 {2} 德里", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 
    TEMP_HIRE_BUYOUT = {
        "content": "买断了 {1} 名{0}，花了 {2} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    TEMP_HIRE_BET_REFUND = {
        "content": "「{0}」打赢 3 场，退定钱 {1} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    GARRISON_LIMIT_EXCEEDED = {
        "content": "驻军点人数已达到上限, 转移士兵失败", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    JOIN_KINGDOM = {
        "content": "您已正式加入 {0}, 成为其贵族阶层的一员", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    LEAVE_COUNTRY = {
        "content": "您已不再是 {0} 的贵族", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    GET_FIEF = {
        "content": "获封领地: {0}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    RETURN_FIEF = {
        "content": "已归还所有领地", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    CAPTURE_VILLAGE = {
        "content": "攻占领地: {0}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    # 守则收回: 和玩家自己攻占的「攻占领地」分开，颜色更醒目
    KING_TAKE_BACK_VILLAGE = {
        "content": "国王收回了 {0}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    UNLOCK_UNIT_TREE = {
        "content": "已解锁兵种树: {0}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    LOCK_UNIT_TREE = {
        "content": "兵种树被锁定: {0}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    PAY_WAGES = {
        "content": "已支付军饷 {0} 德里, 剩余 {1} 德里{2}", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    SETTLEMENT_INCOME = {
        "content": "已结算税收: 德里数 +{0}", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 


    # 经营支柱: 发饷前现金不够的预警
    WAGE_WARNING = {
        "content": "{0} 天后发军饷, 预计 {1} 德里, 现有 {2} 德里, 还差 {3} 德里", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    # 经营支柱 M2: 一趟跑商赚了多少 / 亏了多少
    TRIP_PROFIT = {
        "content": "这一趟赚了 {0} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    TRIP_LOSS = {
        "content": "这一趟亏了 {0} 德里", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    # 经营支柱 M3: 悬赏榜
    BOUNTY_ACCEPTED = {
        "content": "已接下悬赏：击败{0}", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    BOUNTY_COMPLETED = {
        "content": "悬赏完成：击败{0}，赏金 {1} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    BOUNTY_EXPIRED = {
        "content": "悬赏过期：{0} 的悬赏作废", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    BOUNTY_TARGET_GONE = {
        "content": "悬赏作废：{0} 已经离开", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    BOUNTY_REJECT_FULL = {
        "content": "手头已有 {0} 条悬赏，先打完再来", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    BOUNTY_REJECT_ALREADY = {
        "content": "已经有这支队伍的悬赏在进行中", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    BOUNTY_REJECT_SPAWN = {
        "content": "目标队伍暂时找不到落脚点，过几天再来看看", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    # 经营支柱 M4: 行商订单
    ORDER_ACCEPTED = {
        "content": "已接单：把 {0} 件{1}运到{2}，押金 {3} 德里", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    ORDER_PROGRESS = {
        "content": "已卖 {0}/{1} 件{2}", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    ORDER_COMPLETED = {
        "content": "订单完成！赏金 {0} 德里，押金 {1} 德里退回", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    ORDER_EXPIRED = {
        "content": "订单过期：{0} 件{1}没送到{2}，押金 {3} 德里不退", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    ORDER_ABANDONED = {
        "content": "已放弃订单：{0} 件{1}没送到{2}，押金 {3} 德里不退", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    ORDER_ARRIVED = {
        "content": "到{0}了：卖 {1} 件{2}，赏金 {3} 德里", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    # 接满时不能再接（订单自己的话，不借悬赏的「手头已有 N 条悬赏」）
    ORDER_REJECT_FULL = {
        "content": "手头已有 {0} 张订单，送完再来", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    # 经营支柱 M4 第 4 步: 急单出现。用词沿用原版：德里、布告栏
    # {0}=缺货城 {1}=由头（办节庆/闹饥荒/打仗） {2}=货名
    ORDER_URGENT = {
        "content": "{0}在{1}，急需{2}", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    # 经营支柱 M4 第 4 步: 急单卡挂在哪座城。急单卡挂在货源城的布告栏上，缺货城是另一座城，
    # 只说「某城急需」会让人跑错城，所以出单之后再补这一句。用词沿用原版：布告栏
    # {0}=挂单的城（货源城）
    ORDER_URGENT_BOARD = {
        "content": "急单挂在{0}布告栏", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    PLAYER_LOCATION_RELATION_VALUE_INCREASE = {
        "content": "与地点[{0}]关系 +{1} ({2} → {3})", 

        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    PLAYER_LOCATION_RELATION_VALUE_DECREASE = {
        "content": "与地点[{0}]关系 {1} ({2} → {3})", 

        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    PLAYER_NPC_RELATION_VALUE_INCREASE = {
        "content": "与[{0}]关系 +{1} ({2} → {3})", 

        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    PLAYER_NPC_RELATION_VALUE_DECREASE = {
        "content": "与[{0}]关系 {1} ({2} → {3})", 

        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    PLAYER_NPC_MORALITY_VALUE_INCREASE = {
        "content": "荣誉值 +{0} ({1} → {2})", 

        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.COMMON, 
    }, 

    PLAYER_NPC_MORALITY_VALUE_DECREASE = {
        "content": "荣誉值 {0} ({1} → {2})", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    PLAYER_BECOME_HOSTILE_TO_COUNTRY = {
        "content": "你已成为 [{0}] 的公敌", 
        "color": MESSAGE_COLOR_ENUM.DANGER, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    LOW_MORALE_CANNOT_TRAIN = {
        "content": "士兵士气低下, 无法训练", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 

    CAPTURE_HERO = {
        "content": "[{0}] 已被我军俘虏", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 

    HERO_FLEE = {
        "content": "[{0}] 成功逃脱", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    CAPTURED_HERO_RELEASED = {
        "content": "[{0}] 已被释放", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    CAPTURED_HERO_FLEE = {
        "content": "俘虏 [{0}] 已逃跑", 
        "color": MESSAGE_COLOR_ENUM.IMPORTANT, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    CAPTURED_SOLDIER_FLEE = {
        "content": "{0} 个俘虏(士兵)已逃跑", 
        "color": MESSAGE_COLOR_ENUM.COMMON, 
        "type": MESSAGE_TYPE_ENUM.WARN, 
    }, 
    SAVE_DATA_IMPORT_SUCCESS = {
        "content": "存档导入成功: [{0}]", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    SAVE_DATA_EXPORT_SUCCESS = {
        "content": "存档导出成功: [{0}]", 
        "color": MESSAGE_COLOR_ENUM.SUCCESS, 
        "type": MESSAGE_TYPE_ENUM.SUCCESS, 
    }, 
    RENAME_SAVE_NAME_SUCCESS = {
        "content": "已修改存档名为 [{0}]",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },

    COUNTRY_PEACE = {
        "content": "[{0}] 与 [{1}] 达成停战协议",
        "color": MESSAGE_COLOR_ENUM.IMPORTANT,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    COUNTRY_WAR = {
        "content": "[{0}] 向 [{1}] 宣战",
        "color": MESSAGE_COLOR_ENUM.IMPORTANT,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },

    # === 批次3b 新增 ===
    # 商队寄售结算：{0}=件数 {1}=货名 {2}=城名 {3}=卖了多少 {4}=商队抽走多少
    CONSIGN_SETTLE = {
        "content": "{0} 件{1}运到{2}，卖了 {3} 德里，商队抽走 {4}",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # 商队被打掉、托的货丢了：{0}=件数 {1}=货名 {2}=城名
    CONSIGN_LOST = {
        "content": "托商队捎的 {0} 件{1}丢了：商队半路被打掉，没运到{2}",
        "color": MESSAGE_COLOR_ENUM.DANGER,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },

    # === 第五轮 M7 派遣新增（定稿 §3 那张表，一字不差）===
    # {0}=队长名 {1}=押运 / 守店 / 清剿
    DISPATCH_START = {
        "content": "{0} 的分队出发{1}了",
        "color": MESSAGE_COLOR_ENUM.COMMON,
        "type": MESSAGE_TYPE_ENUM.COMMON,
    },
    # {0}=城名 {1}=领到多少德里
    DISPATCH_ESCORT_DONE = {
        "content": "押运到{0}，领到 {1} 德里",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # {0}=城名
    DISPATCH_ESCORT_FAIL = {
        "content": "期限到，货没押到{0}",
        "color": MESSAGE_COLOR_ENUM.DANGER,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },
    # {0}=守了几天 {1}=领到多少德里
    DISPATCH_GUARD_DONE = {
        "content": "守店 {0} 天，领到 {1} 德里",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # {0}=城名
    DISPATCH_GUARD_FAIL = {
        "content": "守店没到{0}，没领到钱",
        "color": MESSAGE_COLOR_ENUM.DANGER,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },
    # {0}=这一场领到多少德里
    DISPATCH_CLEAR_WIN = {
        "content": "清剿打赢一场，领到 {0} 德里",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    DISPATCH_CLEAR_FAIL = {
        "content": "清剿期限到，没打赢",
        "color": MESSAGE_COLOR_ENUM.DANGER,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },
    # {0}=队长名
    DISPATCH_ENDED = {
        "content": "{0} 的差事到此为止",
        "color": MESSAGE_COLOR_ENUM.COMMON,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },
    # {0}=队长名
    DISPATCH_LOST = {
        "content": "{0} 的分队不见了，去找墨言寻人",
        "color": MESSAGE_COLOR_ENUM.DANGER,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },
    # {0}=本周期上限多少德里
    DISPATCH_CAP = {
        "content": "这周期派遣收入已到上限 {0} 德里",
        "color": MESSAGE_COLOR_ENUM.IMPORTANT,
        "type": MESSAGE_TYPE_ENUM.WARN,
    },

    # === M4 行商 2.0（v2）新增 ===
    # {0}=额外加成金额 {1}=加成来源（如「熟客 / 3连赚 / 重装大宗」）
    TRADE2_TRIP_BONUS = {
        "content": "行商加成 +{0} 德里（{1}）",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # {0}=城名 {1}=新档位名（熟客 / 贵宾）
    TRADE2_REP_TIER_UP = {
        "content": "你在{0}的商誉升为「{1}」！",
        "color": MESSAGE_COLOR_ENUM.IMPORTANT,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # {0}=城名 {1}=风口主题 {2}=热门货名列表
    TRADE2_BOOM_NEW = {
        "content": "商路风口：{0}正逢「{1}」，跨城卖出{2}额外 +20% 净利",
        "color": MESSAGE_COLOR_ENUM.IMPORTANT,
        "type": MESSAGE_TYPE_ENUM.COMMON,
    },
    # {0}=省下的情报费
    TRADE2_INTEL_DISCOUNT = {
        "content": "凭本城商誉优惠，退回情报费 {0} 德里",
        "color": MESSAGE_COLOR_ENUM.SUCCESS,
        "type": MESSAGE_TYPE_ENUM.SUCCESS,
    },
    # {0}=车队档位名 {1}=本周期扣除的维护费
    TRADE2_UPKEEP = {
        "content": "车队维护：{0}本周期保养花费 {1} 德里",
        "color": MESSAGE_COLOR_ENUM.COMMON,
        "type": MESSAGE_TYPE_ENUM.COMMON,
    },
}



const MESSAGE_COLOR_ENUM = {
    DANGER = CommonConstants.COLOR_ENUM.RED, 
    SUCCESS = CommonConstants.COLOR_ENUM.GREEN, 
    COMMON = CommonConstants.COLOR_ENUM.WHITE, 
    IMPORTANT = CommonConstants.COLOR_ENUM.VIOLET, 
}


# 板上已经有这条悬赏、原版首领自己先刷出来了（accept_bounty 返回 already_on_map）
const BOUNTY_REJECT_ON_MAP = {
    "content": "这伙强盗已经自己出现在附近，先去会会他们",
    "color": MESSAGE_COLOR_ENUM.DANGER,
    "type": MESSAGE_TYPE_ENUM.WARN,
}
