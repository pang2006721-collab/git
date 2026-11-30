shader_type canvas_item;
// 顶点透明度单独传递，避免 fragment 中已采样的原色再次染回淡蓝。
varying float opacity;
void vertex() {
    opacity = COLOR.a;
}
void fragment() {
    COLOR = vec4(vec3(1.0), texture(TEXTURE, UV).a * opacity);
}
