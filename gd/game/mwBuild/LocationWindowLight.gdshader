shader_type canvas_item;

void fragment() {
    vec4 albedo = texture(TEXTURE, UV);
    albedo.rgb *= vec3(1.0, 1.0, 0.0); // 设置发光颜色
    COLOR = albedo;
}