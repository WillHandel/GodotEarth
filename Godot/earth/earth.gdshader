
shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform sampler2D global_albedo :
    source_color, filter_linear_mipmap, repeat_enable;

uniform sampler2D global_normal :
    hint_normal, filter_linear_mipmap, repeat_enable;

uniform bool use_normal_map = false;
uniform float normal_strength = 0.4;

uniform bool use_detail = false;

uniform sampler2D detail_albedo :
    source_color, filter_linear_mipmap, repeat_disable;

uniform vec4 detail_bbox =
    vec4(-180.0, -90.0, 180.0, 90.0);

varying vec3 local_direction;

void vertex() {
    local_direction = normalize(VERTEX);
}

void fragment() {

    vec3 n = normalize(local_direction);

    float longitude = degrees(atan(n.x, -n.z));
    float latitude = degrees(
        asin(clamp(n.y, -1.0, 1.0))
    );

    vec2 uv = vec2(
        fract((longitude + 180.0) / 360.0),
        (90.0 - latitude) / 180.0
    );

    vec3 surface_color = texture(
        global_albedo, uv
    ).rgb;

    if (use_detail) {

        vec2 detail_uv = vec2(
            (longitude - detail_bbox.x) /
            (detail_bbox.z - detail_bbox.x),

            (detail_bbox.w - latitude) /
            (detail_bbox.w - detail_bbox.y)
        );

        if (
            detail_uv.x >= 0.0 &&
            detail_uv.x <= 1.0 &&
            detail_uv.y >= 0.0 &&
            detail_uv.y <= 1.0
        ) {
            surface_color = texture(
                detail_albedo,
                clamp(detail_uv, vec2(0.001), vec2(0.999))
            ).rgb;
        }
    }

    ALBEDO = surface_color;
    ROUGHNESS = 1.0;
    METALLIC = 0.0;

    if (use_normal_map) {
        NORMAL_MAP = texture(
            global_normal, uv
        ).rgb;

        NORMAL_MAP_DEPTH = normal_strength;
    }
}
