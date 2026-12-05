class_name BSHorseData extends BSBaseData


const SPEED_FACTOR: = 150

const SPEED_STEPPE: = 160

const CAMEL_SPEED_FACTOR: = 125



const AHP_FACTOR: = 400




const MARKA_AHP_FACTOR: = 300




const CAMEL_AHP_FACTOR: = 500


const STABILITY_FACTOR: = 50

const CAMEL_STABILITY_FACTOR: = 60

const PRICE_FACTOR = 1000
const PRICE_FACTOR_4 = 1800
const PRICE_FACTOR_5 = 3000

const CAMEL_PRICE_FACTOR = 1500
const CAMEL_PRICE_FACTOR_4 = 2500
const CAMEL_PRICE_FACTOR_5 = 5000

const CAMEL_DESERT_RESISTANCE = 60

const horse_list = {
    "horse_0001": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 

        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0002": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0002.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.93, 0.85, 0.7, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0003": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0003.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.58, 0.55, 0.45, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0004": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0004.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.57, 0.39, 0.26, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0005": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0005.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.64, 0.49, 0.38, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0006": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0006.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.72, 0.6, 0.51, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SAINA, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0007": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0007.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.86, 0.77, 0.6, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0008": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0008.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.72, 0.7, 0.7, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0009": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0009.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.64, 0.62, 0.62, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0010": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0010.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.62, 0.55, 0.55, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0011": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0011.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.47, 0.42, 0.42, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0012": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0012.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.45, 0.45, 0.45, 1.0), 
        "star": 3, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0013": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0013.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.36, 0.36, 0.36, 1.0), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "horse_0014": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0001.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0014.png", 
        "name": "罗德里战马", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "color": Color(0.78, 0.32, 0.24, 1.0), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "horse_0015": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0015.png", 
        "name": "罗德里战马(全白)", 
        "speed": int(1.0 * SPEED_FACTOR), 

        "ahp": int(1.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.ROAO, 
        }, 
    }, 
    "horse_0016": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("E3D9B6"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0017": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0017.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("C2B280"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0018": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0018.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("C19A6B"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0019": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0019.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("D2B48C"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0020": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0020.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("8B4513"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0021": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0021.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("B38B6D"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0022": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0022.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("F5F5DC"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0023": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0023.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("483C32"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0024": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0024.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("EFDECD"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0025": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0016.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0025.png", 
        "name": "战斗骆驼", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(1.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "price": int(1.0 * CAMEL_PRICE_FACTOR), 

        "color": Color("A99A86"), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 3, 

        "desert_resistance": 60, 
        "panic_buff_camel_melee_attack": true, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.SHALUK, 
        }, 
    }, 
    "horse_0026": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0026.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "star": 3, 
        "color": Color("FFFFFF"), 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0027": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0027.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("A0522D"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0028": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0028.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("808080"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0029": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0029.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("C2B280"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0030": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0030.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("C19A6B"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0031": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0031.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("F4A460"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0032": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0032.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("FFFDD0"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0033": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0017.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0033.png", 
        "name": "马尔克战马", 
        "speed": int(SPEED_STEPPE), 

        "ahp": MARKA_AHP_FACTOR, 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR), 

        "color": Color("A8A8A0"), 
        "star": 3, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "location_refresh_config": {

            "ethnicity": WSCountryData.ETHNICITY_ENUM.MARKA, 
        }, 
    }, 
    "horse_0034": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0034.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0034.png", 
        "name": "白鬓", 
        "speed": int(SPEED_STEPPE), 

        "ahp": int(2.0 * MARKA_AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.2 * PRICE_FACTOR_4), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0035": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0035.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0035.png", 
        "name": "赤蹄雪风", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(2.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "panic_buff_camel_melee_attack": true, 
        "price": int(1.0 * CAMEL_PRICE_FACTOR_5), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 5, 

        "desert_resistance": 60, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
    }, 
    "horse_0036": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0036.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0036.png", 
        "name": "黑骏马", 
        "speed": int(SPEED_FACTOR), 

        "ahp": int(2.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0037": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0037.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0037.png", 
        "name": "罗西南特", 
        "speed": int(SPEED_FACTOR), 

        "ahp": int(2.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0038": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0038.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0038.png", 
        "name": "星骏", 
        "speed": int(SPEED_FACTOR), 

        "ahp": int(2.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0039": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0039.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0039.png", 
        "name": "月澜", 
        "speed": int(SPEED_FACTOR), 

        "ahp": int(2.0 * AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0040": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0040.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0040.png", 
        "name": "铁鬃", 
        "speed": int(SPEED_STEPPE), 

        "ahp": int(2.0 * MARKA_AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0041": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0041.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0041.png", 
        "name": "苍原之影", 
        "speed": int(SPEED_STEPPE), 

        "ahp": int(2.0 * MARKA_AHP_FACTOR), 

        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0042": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0042.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0042.png", 
        "name": "沙海的咆哮", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(2.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "panic_buff_camel_melee_attack": true, 
        "price": int(1.0 * CAMEL_PRICE_FACTOR_5), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 5, 

        "desert_resistance": 60, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
    }, 
    "horse_0043": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0043.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0043.png", 
        "name": "沙铁", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(2.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "panic_buff_camel_melee_attack": true, 
        "price": int(1.0 * CAMEL_PRICE_FACTOR_5), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 5, 

        "desert_resistance": 60, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
    }, 
    "horse_0044": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0044.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0044.png", 
        "name": "铁律磐石", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 

        "ahp": int(2.0 * CAMEL_AHP_FACTOR), 

        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "panic_buff_camel_melee_attack": true, 
        "price": int(1.0 * CAMEL_PRICE_FACTOR_5), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 5, 

        "desert_resistance": 60, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
    }, 
    "horse_0045": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0045.png", 
        "cover_path": "res://resource/bs/soldierPart/horse/cover/horse_0045.png", 
        "name": "蔷薇", 
        "speed": int(SPEED_FACTOR), 
        "ahp": int(2.0 * AHP_FACTOR), 
        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "remark": "露西安纳皇家马场培育出的绝世孤品. 它拥有完美的骨骼比例与通体雪白的皮毛, 其鬃毛更呈现出近乎奇迹的粉色. 在战场上, 它那优雅的飞驰身姿犹如一朵在血腥中绽放的逆反蔷薇."
    }, 
    "horse_0046": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0046.png", 
        "name": "黑山羊", 
        "speed": int(SPEED_FACTOR), 
        "ahp": int(2.0 * AHP_FACTOR), 
        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
        "remark": "平原上流传着一个传说: 当黑夜降临, 塞瑞雅女王的阴影里会走出一只长着双角的黑山羊巨兽. 这只巨兽身上的伪装并非为了取悦神明, 而是为了向王国的敌人降下最深沉的恐惧."
    }, 
    "horse_0047": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0047.png", 
        "name": "雕羽", 
        "speed": int(SPEED_STEPPE), 
        "ahp": int(2.0 * MARKA_AHP_FACTOR), 
        "stability": int(1.0 * STABILITY_FACTOR), 
        "panic_buff_melee_attack_on_infantry": true, 
        "price": int(1.0 * PRICE_FACTOR_5), 
        "star": 5, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.HORSE, 
    }, 
    "horse_0048": {

        "t_path": "res://resource/bs/soldierPart/horse/horse_0048.png", 
        "name": "冥蝎", 
        "speed": int(1.0 * CAMEL_SPEED_FACTOR), 
        "ahp": int(2.0 * CAMEL_AHP_FACTOR), 
        "stability": int(1.0 * CAMEL_STABILITY_FACTOR), 
        "panic_buff_camel_melee_attack": true, 
        "price": int(1.0 * CAMEL_PRICE_FACTOR_5), 
        "character_y_plus": 4, 
        "horse_animation_speed": 1.8, 
        "star": 5, 
        "desert_resistance": 60, 
        "mount_type": GoodsConstants.MOUNT_TYPE_ENUM.CAMEL, 
        "lance_forbid": true, 
    }, 
}

static func get_shop_type_enum() -> String:
    return ShopConstants.SHOP_TYPE_ENUM.HORSE_MARKET

static func get_data() -> Dictionary:
    return horse_list

static func get_uid_list() -> Array:
    return get_data().keys()
