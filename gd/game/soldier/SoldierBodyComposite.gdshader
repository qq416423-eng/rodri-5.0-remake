//# RND-A: 搬运自v60x（rodri-src/v60x/game/soldier/SoldierBodyComposite.gdshader），逻辑原样搬运，未改动。
//# RND-A: 盾牌层降级决策（对应 6.0x 已修的白方块问题，本次搬运一并带入）：
//#         真机上合成 shader 的第 9 个采样器（b_shield_tex）会取到默认白色，盾牌层因此画出白色方块。
//#         所以把盾牌层整体让回原版路径（只降级这一层）：采样器数量 9 → 8，BShield 由原版 Sprite2D 单独绘制。
//# 注：Godot shader 语言不支持 # 行注释（# 保留给预处理指令），故锚点写作 //# 前缀，
//#     语义与 .gd 文件里的 # RND-A: 相同，且能被 grep '# RND-A:' 检索到。
shader_type canvas_item;

// 每个士兵的合成层：Body/Hair/Armour/Helmet/Blood + 影子 + ViceWeapon/MainWeapon
// 盾牌（BShield）不在本合成里：它由原版 Sprite2D 单独绘制（见 SoldierBodyCompositeRenderer.gd 顶部说明）。
//
// 采样器数量从 9 降到 8：真机上第 9 个采样器（原本是 b_shield_tex）取不到纹理时会被按默认白色采样，
// 叠在身体下面就是白色方块。去掉盾牌采样器后，所有采样器都能在真机上正确绑定。
uniform sampler2D shadow_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D body_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D hair_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D armour_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D helmet_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D blood_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D vice_weapon_tex : source_color, filter_nearest, hint_default_transparent;
uniform sampler2D main_weapon_tex : source_color, filter_nearest, hint_default_transparent;

uniform vec4 shadow_color : source_color = vec4(1.0);
uniform vec4 body_color : source_color = vec4(1.0);
uniform vec4 hair_color : source_color = vec4(1.0);
uniform vec4 armour_color : source_color = vec4(1.0);
uniform vec4 helmet_color : source_color = vec4(1.0);
uniform vec4 blood_color : source_color = vec4(1.0);
uniform vec4 vice_weapon_color : source_color = vec4(1.0);
uniform vec4 main_weapon_color : source_color = vec4(1.0);

// 默认全部关闭：合成精灵在首次刷新前不绘制，避免"空纹理+on=1"被采样成白色
uniform float shadow_on = 0.0;
uniform float body_on = 0.0;
uniform float hair_on = 0.0;
uniform float armour_on = 0.0;
uniform float helmet_on = 0.0;
uniform float blood_on = 0.0;
uniform float vice_weapon_on = 0.0;
uniform float main_weapon_on = 0.0;

uniform vec4 body_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 shadow_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 vice_weapon_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 main_weapon_rect = vec4(0.0, 0.0, 1.0, 1.0);

uniform vec2 vice_weapon_offset = vec2(0.0);
uniform vec2 main_weapon_offset = vec2(0.0);

vec4 blend_over(vec4 _dst, vec4 _src) {
    float _out_a = _src.a + _dst.a * (1.0 - _src.a);
    vec3 _out_rgb = _src.rgb * _src.a + _dst.rgb * _dst.a * (1.0 - _src.a);
    return vec4(_out_rgb, _out_a);
}

vec4 layer_color(sampler2D _tex, vec4 _rect, vec4 _color, vec2 _local_uv, float _on, vec2 _offset) {
    if (_on < 0.5) {
        return vec4(0.0);
    }
    vec2 _uv = _local_uv - _offset;
    if (_uv.x < 0.0 || _uv.x > 1.0 || _uv.y < 0.0 || _uv.y > 1.0) {
        return vec4(0.0);
    }
    return texture(_tex, _rect.xy + _uv * _rect.zw) * _color;
}

void fragment() {
    vec4 _out = vec4(0.0);
    vec2 _local_uv = (UV - body_rect.xy) / body_rect.zw;
    _out = blend_over(_out, layer_color(shadow_tex, shadow_rect, shadow_color, _local_uv, shadow_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(body_tex, body_rect, body_color, _local_uv, body_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(hair_tex, body_rect, hair_color, _local_uv, hair_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(armour_tex, body_rect, armour_color, _local_uv, armour_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(helmet_tex, body_rect, helmet_color, _local_uv, helmet_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(blood_tex, body_rect, blood_color, _local_uv, blood_on, vec2(0.0)));
    _out = blend_over(_out, layer_color(vice_weapon_tex, vice_weapon_rect, vice_weapon_color, _local_uv, vice_weapon_on, vice_weapon_offset));
    _out = blend_over(_out, layer_color(main_weapon_tex, main_weapon_rect, main_weapon_color, _local_uv, main_weapon_on, main_weapon_offset));
    COLOR = _out;
}
