#include <metal_stdlib>
using namespace metal;

// Matches `Uniforms` in DotEffect.swift.
struct DotUniforms {
    float4x4 unproject, toWorld, before;
    float4 column;
    float2 shift;
    float focus, defocus, motion, wind, clock, hot, exposure;
};

constexpr sampler soft(filter::linear, address::clamp_to_edge);
constexpr sampler exact(filter::nearest, address::clamp_to_edge);

// Position in front of the camera. RealityKit's depth is 1 at the near plane and 0 at the far one.
static float3 eyeAt(depth2d<float> depth, constant DotUniforms &u, float2 uv) {
    float4 p = u.unproject * float4(uv.x * 2 - 1, 1 - uv.y * 2, depth.sample(exact, uv), 1);
    return p.xyz / p.w;
}

static float lum(texture2d<float> color, float2 uv) {
    return min(dot(color.sample(soft, uv).rgb, float3(.2126, .7152, .0722)), 3.0);
}

constant float grid[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};

static float bayer(uint2 p) {
    return (grid[(p.y & 3) * 4 + (p.x & 3)] + .5) / 16;
}

kernel void reduceToDots(constant DotUniforms &u [[buffer(0)]],
                         texture2d<float> color [[texture(0)]],
                         depth2d<float> depth [[texture(1)]],
                         texture2d<float, access::write> out [[texture(2)]],
                         uint2 id [[thread_position_in_grid]]) {
    if (id.x >= out.get_width() || id.y >= out.get_height()) return;
    float2 size = float2(out.get_width(), out.get_height()), px = 1 / size, uv0 = (float2(id) + .5) * px;
    float3 c = eyeAt(depth, u, uv0);
    float3 world = (u.toWorld * float4(c, 1)).xyz;
    float4 was = u.before * float4(world, 1);
    float2 move = float2(0);
    if (was.w > 0) {
        float2 old = was.xy / was.w * float2(.5, -.5) + .5;
        move = clamp((uv0 - old) * u.motion, -.05, .05);
    }
    float near = -c.z, blur = clamp(abs(near - u.focus) / max(near, .1) * u.defocus, 0.0, 1.0);
    // The camera follows the plane, so what is beside the plane hardly smears.
    move *= mix(.15, 1.0, smoothstep(.4, 2.0, abs(near - u.focus)));

    // Moving air smears what is behind it: sideways for a gust, upwards in a column.
    // A gust and blown air leave the flight plane sharp, so that the plane and its obstacles stay readable.
    float3 eye = u.toWorld[3].xyz, ray = eye + (world - eye) * clamp(u.focus / near, 0.0, 1.0);
    float inside = u.column.w * smoothstep(u.column.y * 1.25, u.column.y * .7, abs(ray.x - u.column.x))
        * step(ray.y, u.column.z) * step(u.focus + mix(1.0, -.6, u.hot), near);
    move += float2(.05 * u.wind * step(u.focus + 1, near), 0) + float2(0, .05 * (1 - u.hot)) * inside;
    float2 shimmer = float2((sin(ray.y * 5 - u.clock * 9) + .5 * sin(ray.y * 11 - u.clock * 14)) * inside * u.hot * .0055, 0);

    float sum = 0, weight = 0;
    for (int i = 0; i < 16; i++) {
        float t = (float(i) + .5) / 16, a = float(i) * 2.39996;
        float2 disc = float2(cos(a), sin(a)) * sqrt(t);
        // Never narrower than one game pixel, so nothing thin flickers between samples.
        float2 at = uv0 + shimmer + disc * max(float2(size.y / size.x, 1) * blur * .016, px * .5) + move * (t - .5);
        float z = -eyeAt(depth, u, at).z;
        float w = z < near - .5 ? max(clamp(abs(z - u.focus) / z * u.defocus, 0.0, 1.0), .04) : 1.0;
        sum += lum(color, at) * w;
        weight += w;
    }
    float light = sum / weight * u.exposure;
    light = clamp(pow(light / (light + .42) * 1.32, .95), 0.0, 1.0);
    light = floor(light * 8 + .5) / 8;
    float on = light > bayer(id + uint2(u.shift)) ? 1 : 0;

    // Hard outline: black in light areas, white in shadow.
    float l = eyeAt(depth, u, uv0 - float2(px.x, 0)).z, r = eyeAt(depth, u, uv0 + float2(px.x, 0)).z;
    float a = eyeAt(depth, u, uv0 - float2(0, px.y)).z, b = eyeAt(depth, u, uv0 + float2(0, px.y)).z;
    float jump = max(max(l, r), max(a, b)) - c.z;
    float bend = max(abs(l + r - 2 * c.z), abs(a + b - 2 * c.z));
    // Around the flight plane the outline stays even where the air behind it is smeared.
    bool besidePlane = max(max(l, r), max(a, b)) > -(u.focus + 1);
    if (blur < .5 && (besidePlane || length(move * size) < 7) && min(jump, bend) > .03 * near)
        on = light < .3 && jump > .3 ? 0 : (light < .22 ? 1 : 0);
    out.write(float4(on, 0, 0, 1), id);
}

kernel void enlargeDots(constant float &cell [[buffer(0)]],
                        texture2d<float> dots [[texture(0)]],
                        texture2d<float, access::write> out [[texture(1)]],
                        uint2 id [[thread_position_in_grid]]) {
    if (id.x >= out.get_width() || id.y >= out.get_height()) return;
    out.write(float4(float3(dots.read(uint2(float2(id) / cell)).r), 1), id);
}
