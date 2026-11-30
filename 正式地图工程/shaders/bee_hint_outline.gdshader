shader_type canvas_item;
uniform float outline_pixels = 2.0;
uniform vec4 outline_color : source_color = vec4(0.12, 0.18, 0.025, 1.0);
uniform vec4 art_uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
varying vec4 vertex_tint;
void vertex() {
    vertex_tint = COLOR;
    VERTEX += sign(VERTEX) * outline_pixels;
}
float inside_art(vec2 uv) {
    if (any(lessThan(uv, art_uv_rect.xy)) || any(greaterThan(uv, art_uv_rect.xy + art_uv_rect.zw))) return 0.0;
    return 1.0;
}
void fragment() {
    vec2 local_uv = (UV - art_uv_rect.xy) / art_uv_rect.zw;
    vec2 uv = art_uv_rect.xy + ((local_uv - vec2(0.5)) * (vec2(1.0) + TEXTURE_PIXEL_SIZE / art_uv_rect.zw * outline_pixels * 2.0) + vec2(0.5)) * art_uv_rect.zw;
    vec4 ink = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
    ink.a *= inside_art(uv);
    float edge = ink.a;
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 0.7853981634;
        vec2 offset = vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE * outline_pixels;
        vec2 nearby = uv + offset;
        edge = max(edge, texture(TEXTURE, clamp(nearby, vec2(0.0), vec2(1.0))).a * inside_art(nearby));
    }
    vec3 rgb = mix(outline_color.rgb, ink.rgb, ink.a / max(edge, 0.0001));
    COLOR = vec4(rgb, edge) * vertex_tint;
}
