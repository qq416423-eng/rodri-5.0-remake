# CARD-A: 搬运自v60x
# 牌局单张牌视图（卡面绘制），5.0 基底无此文件，整文件从 6.0x 搬运。
extends Control

const RULES = preload("res://gd/util/CardGameRules.gd")
const FONT_BITMAP = preload("res://resource/font/VonwaonBitmap-16pxLite.ttf")

const CARD_WIDTH: float = 64.0
const CARD_HEIGHT: float = 96.0
const PIXEL: float = 2.0

const C_OUTLINE: Color = Color("2e3844")
const C_IRON_DARK: Color = Color("465c69")
const C_IRON: Color = Color("596d79")
const C_IRON_LIGHT: Color = Color("72828d")
const C_LEATHER_DARK: Color = Color("83513d")
const C_LEATHER: Color = Color("966450")
const C_LEATHER_LIGHT: Color = Color("a97a67")
const C_WOOD_DARK: Color = Color("5d4037")
const C_WOOD: Color = Color("b99068")
const C_WOOD_LIGHT: Color = Color("cda57d")
const C_PARCHMENT_LIGHT: Color = Color("e9c5a0")
const C_CARD_FACE: Color = Color("e8e0cf")
const C_GOLD: Color = Color("c9a54a")
const C_GOLD_DARK: Color = Color("96803a")
const C_RED: Color = Color("a8433a")
const C_DARK: Color = Color("3a3f45")

const SUIT_SPADE: Array = [
    "................",
    ".......##.......",
    "......####......",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    ".##############.",
    "################",
    ".##############.",
    "..############..",
    "...##########...",
    "....########....",
    ".......##.......",
    "......####......",
    ".......##.......",
]

const SUIT_HEART: Array = [
    "................",
    "................",
    "...###....###...",
    "..#####..#####..",
    ".##############.",
    "################",
    "################",
    ".##############.",
    "..############..",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    ".......##.......",
    "................",
    "................",
]

const SUIT_DIAMOND: Array = [
    "................",
    ".......##.......",
    "......####......",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    ".##############.",
    ".##############.",
    "..############..",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    ".......##.......",
    "................",
]

const SUIT_CLUB: Array = [
    "................",
    "......####......",
    ".....######.....",
    ".....######.....",
    "......####......",
    "..###......###..",
    ".#####....#####.",
    ".#####....#####.",
    ".#####....#####.",
    "..####....####..",
    "...###....###...",
    ".....######.....",
    "......####......",
    "......####......",
    ".......##.......",
    "................",
]

var rank: int = 0
var suit: int = 0
var face_up: bool = true


func _ready()-> void:
    custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
    size = Vector2(CARD_WIDTH, CARD_HEIGHT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(_rank: int, _suit: int, _face_up: bool)-> void:
    rank = _rank
    suit = _suit
    face_up = _face_up
    queue_redraw()


func _draw()-> void:
    if face_up:
        _draw_face()
    else:
        _draw_back()


func _draw_face()-> void:
    draw_rect(Rect2(0.0, 0.0, CARD_WIDTH, CARD_HEIGHT), C_CARD_FACE, true)
    _draw_outline()

    draw_rect(Rect2(8.0, 66.0, 8.0, 4.0), C_PARCHMENT_LIGHT, true)
    draw_rect(Rect2(46.0, 12.0, 6.0, 4.0), C_PARCHMENT_LIGHT, true)
    draw_rect(Rect2(56.0, 76.0, 4.0, 4.0), C_OUTLINE, true)

    var _text: String = RULES.rank_label(rank)
    var _color: Color = C_RED if RULES.is_red_suit(suit) else C_DARK
    draw_string(FONT_BITMAP, Vector2(6.0, 20.0), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _color)
    var _width: float = FONT_BITMAP.get_string_size(
        _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16
    ).x
    draw_string(
        FONT_BITMAP, Vector2(CARD_WIDTH - 6.0 - _width, CARD_HEIGHT - 8.0),
        _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, _color
    )

    _draw_suit(Vector2(CARD_WIDTH * 0.5 - 16.0, 30.0), _color)


func _draw_outline()-> void:
    draw_rect(Rect2(0.0, 0.0, CARD_WIDTH, PIXEL), C_OUTLINE, true)
    draw_rect(Rect2(0.0, CARD_HEIGHT - PIXEL, CARD_WIDTH, PIXEL), C_OUTLINE, true)
    draw_rect(Rect2(0.0, 0.0, PIXEL, CARD_HEIGHT), C_OUTLINE, true)
    draw_rect(Rect2(CARD_WIDTH - PIXEL, 0.0, PIXEL, CARD_HEIGHT), C_OUTLINE, true)


func _draw_back()-> void:
    draw_rect(Rect2(0.0, 0.0, CARD_WIDTH, CARD_HEIGHT), C_LEATHER_DARK, true)

    for _y in range(0, 24):
        for _x in range(0, 16):
            if(_x + _y) % 2 == 0:
                draw_rect(
                    Rect2(_x * 4.0, _y * 4.0, 4.0, 4.0), C_LEATHER, true
                )

    _draw_outline()

    draw_rect(Rect2(6.0, 6.0, CARD_WIDTH - 12.0, PIXEL), C_GOLD_DARK, true)
    draw_rect(Rect2(6.0, CARD_HEIGHT - 8.0, CARD_WIDTH - 12.0, PIXEL), C_GOLD_DARK, true)
    draw_rect(Rect2(6.0, 6.0, PIXEL, CARD_HEIGHT - 12.0), C_GOLD_DARK, true)
    draw_rect(Rect2(CARD_WIDTH - 8.0, 6.0, PIXEL, CARD_HEIGHT - 12.0), C_GOLD_DARK, true)

    for _index in range(0, 10):
        var _dx: float = _index * 4.0
        var _dy: float = _index * 4.0
        draw_rect(Rect2(32.0 + _dx - 2.0, 48.0 - _dy - 2.0, 4.0, 4.0), C_GOLD, true)
        draw_rect(Rect2(32.0 - _dx - 2.0, 48.0 - _dy - 2.0, 4.0, 4.0), C_GOLD, true)
        draw_rect(Rect2(32.0 + _dx - 2.0, 48.0 + _dy - 2.0, 4.0, 4.0), C_GOLD, true)
        draw_rect(Rect2(32.0 - _dx - 2.0, 48.0 + _dy - 2.0, 4.0, 4.0), C_GOLD, true)

    draw_rect(Rect2(10.0, 10.0, 6.0, 8.0), C_LEATHER_LIGHT, true)
    draw_rect(Rect2(50.0, 80.0, 4.0, 4.0), C_OUTLINE, true)


func _draw_suit(_origin: Vector2, _color: Color)-> void:
    var _bitmap: Array = _get_suit_bitmap()
    var _filled: Dictionary = {}
    for _y in range(16):
        var _row: String = _bitmap[_y]
        for _x in range(16):
            if _row[_x] == "#":
                _filled[Vector2i(_x, _y)] = true

    var _dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
    for _cell: Vector2i in _filled.keys():
        for _dir: Vector2i in _dirs:
            var _neighbor: Vector2i = _cell + _dir
            if not _filled.has(_neighbor):
                draw_rect(
                    Rect2(
                        _origin + Vector2(_neighbor.x, _neighbor.y) * PIXEL,
                        Vector2(PIXEL, PIXEL)
                    ),
                    C_OUTLINE, true
                )

    for _cell: Vector2i in _filled.keys():
        draw_rect(
            Rect2(
                _origin + Vector2(_cell.x, _cell.y) * PIXEL,
                Vector2(PIXEL, PIXEL)
            ),
            _color, true
        )

    var _highlight: Vector2i = _get_highlight_cell()
    if _filled.has(_highlight):
        draw_rect(
            Rect2(
                _origin + Vector2(_highlight.x, _highlight.y) * PIXEL,
                Vector2(PIXEL, PIXEL)
            ),
            C_PARCHMENT_LIGHT, true
        )


func _get_suit_bitmap()-> Array:
    if suit == RULES.SUIT_HEART:
        return SUIT_HEART
    if suit == RULES.SUIT_DIAMOND:
        return SUIT_DIAMOND
    if suit == RULES.SUIT_CLUB:
        return SUIT_CLUB
    return SUIT_SPADE


func _get_highlight_cell()-> Vector2i:
    if suit == RULES.SUIT_HEART:
        return Vector2i(7, 5)
    if suit == RULES.SUIT_DIAMOND:
        return Vector2i(7, 6)
    if suit == RULES.SUIT_CLUB:
        return Vector2i(7, 2)
    return Vector2i(7, 5)