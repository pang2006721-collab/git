shader_type canvas_item;
// 接头置于主墙前方；左端藏入墙内，填平平台自身左侧封口。
uniform float buried_pixels = 6.0;
void fragment() {
    vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
    vec2 pixel = UV * size;
    vec4 art = texture(TEXTURE, UV);
    if (pixel.x < 70.0 && pixel.y > 30.0 && pixel.y < size.y - 30.0) {
        vec4 inside = texture(TEXTURE, vec2(90.0 / size.x, UV.y));
        if (inside.a > 0.9 && inside.r > 0.3) {
            inside.rgb = mix(vec3(132.0, 43.0, 43.0) / 255.0, inside.rgb, smoothstep(6.0, 70.0, pixel.x));
            art = inside;
        }
    }
    art.a *= smoothstep(buried_pixels - 0.5, buried_pixels + 0.5, pixel.x);
    COLOR = art;
}
