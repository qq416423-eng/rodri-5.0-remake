class_name ImportantMessageData

const MESSAGE_TYPE_ENUM = {
    JOIN_KINGDOM = "JOIN_KINGDOM",
    GET_FIEF = "GET_FIEF",
    COUNTRY_CHANGE_TO_PEACE = "COUNTRY_CHANGE_TO_PEACE",
    COUNTRY_CHANGE_TO_WAR = "COUNTRY_CHANGE_TO_WAR",
}

const MESSAGE_DATA = {

    MESSAGE_TYPE_ENUM.JOIN_KINGDOM: {
        "str_from_func": [
            {
                "func_name": "get_player_country_name",
            },
            {
                "func_name": "get_player_country_rel_elite_unit_tree_name",
            }
        ],
        "content": "您现在是 [#{0}] 王国的一位贵族. 您可以设置属于自己的旗帜, 以彰显您的身份与荣耀 (在队伍信息界面可以设置旗帜), 同时解锁了兵种树 - [#{1}].",
        "icon": MESSAGE_ICON_PATH_DATA.FLAG,
        "options": [
            OPTION_CONFIRM,
        ]
    },
    MESSAGE_TYPE_ENUM.GET_FIEF: {
        "str_from_func": [
            {
                "func_name": "get_player_prep_fief_name",
            }
        ],
        "content": "以王国之名，[#{0}] 现已授予为您的领地.",
        "icon": MESSAGE_ICON_PATH_DATA.GET_FIEF,
        "options": [
            OPTION_CONFIRM,
        ]
    },
    MESSAGE_TYPE_ENUM.COUNTRY_CHANGE_TO_PEACE: {
        "replace_str_from_params": true,
        "content": "[#{0}] 与 [#{1}] 达成停战协议",
        "icon": MESSAGE_ICON_PATH_DATA.PEACE,
        "options": [
            OPTION_CONFIRM,
        ]
    },
    MESSAGE_TYPE_ENUM.COUNTRY_CHANGE_TO_WAR: {
        "replace_str_from_params": true,
        "content": "[#{0}] 向 [#{1}] 宣战",
        "icon": MESSAGE_ICON_PATH_DATA.BATTLE,
        "options": [
            OPTION_CONFIRM,
        ]
    }
}

const MESSAGE_ICON_PATH_DATA = {

    FLAG = "res://resource/icon/messageIcon/message_icon_flag.png",

    GET_FIEF = "res://resource/icon/messageIcon/message_icon_get_fief.png",
    PEACE = "res://resource/icon/locationButtonIcon/release_icon.png",
    BATTLE = "res://resource/icon/messageIcon/message_icon_battle.png"
}

const OPTION_CONFIRM = {
    "name": "确定"
}
