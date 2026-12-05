class_name MWTeamStatusIcon extends TextureRect

const IDLE_ICON = preload("res://resource/icon/smallIcon/idle_icon_24.png")
const BATTLE_ICON = preload("res://resource/icon/smallIcon/battle_icon_24.png")
const MOVE_ICON = preload("res://resource/icon/smallIcon/move_icon_24.png")
const TRAIN_ICON = preload("res://resource/icon/smallIcon/train_icon_24.png")

func update_icon(_status_icon_type_enum):
    var _texture;
    match _status_icon_type_enum:
        MWTeamConstants.STATUS_ICON_TYPE_ENUM.REST:
            self.show()
            _texture = IDLE_ICON
        MWTeamConstants.STATUS_ICON_TYPE_ENUM.BATTLE:
            self.show()
            _texture = BATTLE_ICON
        MWTeamConstants.STATUS_ICON_TYPE_ENUM.MOVE:
            self.hide()

        MWTeamConstants.STATUS_ICON_TYPE_ENUM.NONE:
            self.hide()
        MWTeamConstants.STATUS_ICON_TYPE_ENUM.TRAIN:
            self.show()
            _texture = TRAIN_ICON

    CommonUtils.update_texture3(self, _texture)
