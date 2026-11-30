shader_type canvas_item;
// 保留原画透明度与抗锯齿，只将可见笔画显示为白色。
void fragment() {
    COLOR = vec4(vec3(1.0), texture(TEXTURE, UV).a) * COLOR;
}
