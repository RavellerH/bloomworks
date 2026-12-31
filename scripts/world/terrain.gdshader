shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, skip_vertex_transform;

/* Terrain3D's own generated shader (MIT, see addons/terrain_3d/LICENSE.txt) with the material part
 * rewritten for this island: our textures have flat normals and one roughness, and none is turned,
 * scaled or detiled per cell. So each texture under a pixel is read once instead of once for every
 * corner of its cell, and no normal texture is read at all. The picture is the same. vertex() and
 * the terrain normals are untouched. After updating Terrain3D, generate the shader again
 * (Terrain3DMaterial.shader_override_enabled) and carry fragment() over.
 */

// Defined Constants
#define COLOR_MAP_DEF vec4(1.0, 1.0, 1.0, 0.5)
#define DIV_255 0.003921568627450 // 1. / 255.
#define DIV_1024 0.0009765625 // 1. / 1024.
#define TAU_16TH -0.392699081698724 // -TAU / 16.

// Inline Functions
#define DECODE_BLEND(control) float(control >>14u & 0xFFu) * DIV_255
#define DECODE_AUTO(control) bool(control & 0x1u)
#define DECODE_BASE(control) int(control >>27u & 0x1Fu)
#define DECODE_OVER(control) int(control >>22u & 0x1Fu)
#define DECODE_ANGLE(control) float(control >>10u & 0xFu) * TAU_16TH
// This math recreates the scale value directly rather than using an 8 float const array.
#define DECODE_SCALE(control) (0.9 - float(((control >>7u & 0x7u) + 3u) % 8u + 1u) * 0.1)
#define DECODE_HOLE(control) bool(control >>2u & 0x1u)

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    #define fma(a, b, c) ((a) * (b) + (c))
    #define dFdxCoarse(a) dFdx(a)
    #define dFdyCoarse(a) dFdy(a)
#endif

// Private uniforms
group_uniforms private;
uniform vec3 _target_pos = vec3(0.f);
uniform float _mesh_size = 48.f;
uniform float _subdiv = 1.f;
uniform float _tessellation_level = 0.f;
uniform uint _background_mode = 1u; // NONE = 0, FLAT = 1, NOISE = 2
uniform uint _mouse_layer = 0x80000000u; // Layer 32
uniform float _vertex_spacing = 1.0;
uniform float _vertex_density = 1.0; // = 1./_vertex_spacing
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625; // = 1./region_size
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform vec2 _region_locations[1024];
#define MAX_REGIONS 1024

uniform float _texture_normal_depth_array[32];
uniform float _texture_ao_strength_array[32];
uniform float _texture_ao_affect_array[32];
uniform float _texture_roughness_mod_array[32];
uniform float _texture_uv_scale_array[32];
uniform vec2 _texture_detile_array[32];
uniform vec4 _texture_color_array[32];
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _control_maps : repeat_disable;
#define FILTER_LINEAR
#define FILTER_METHOD filter_linear_mipmap_anisotropic

uniform highp sampler2DArray _color_maps : source_color, FILTER_METHOD, repeat_disable;
uniform highp sampler2DArray _texture_array_albedo : source_color, filter_linear_mipmap, repeat_enable;   // soft pictures: ground_map brings what is sharp
uniform highp sampler2DArray _texture_array_normal : hint_normal, FILTER_METHOD, repeat_enable;
uniform vec3 _light_direction = vec3(0., 0., 0);
uniform vec3 _light_color : source_color = vec3(1.0, 1.0, .735);
group_uniforms;

// Public uniforms
group_uniforms general_uniforms;
uniform bool flat_terrain_normals = false;
uniform float distant_normal_scale : hint_range(1.0, 10.0, 0.1) = 2.0;
uniform float blend_sharpness : hint_range(0, 1) = 0.5;
group_uniforms;

#define AUTO_SHADER
group_uniforms auto_shader;
uniform float auto_slope : hint_range(0, 10) = 1.0;
uniform float auto_height_reduction : hint_range(0, 1) = 0.1;
uniform int auto_base_texture : hint_range(0, 31) = 0;
uniform int auto_overlay_texture : hint_range(0, 31) = 1;
group_uniforms;


group_uniforms mipmaps;
uniform float bias_distance : hint_range(0.0, 16384.0, 0.1) = 512.0;
uniform float mipmap_bias : hint_range(0.5, 1.5, 0.01) = 1.0;
uniform float depth_blur : hint_range(0.0, 35.0, 0.1) = 0.0;
group_uniforms;


// Varyings & Types

varying vec3 v_vertex;
varying float v_vertex_xz_dist;
varying vec3 v_camera_pos;
varying float v_wide;   // how the growth thins and thickens over a whole meadow
uniform sampler2D ground_map : hint_default_white, filter_linear_mipmap, repeat_enable;   // tools/make_ground.py

////////////////////////
// Vertex
////////////////////////

// Takes in world space XZ (UV) coordinates
// Returns ivec3 with:
// XY: (0 to _region_size - 1) coordinates within a region
// Z: layer index used for texturearrays, -1 if not in a region
ivec3 get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * _region_texel_size)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	// Real regions limited by max_regions
	int is_region = bounds * int(raw_index >= 0) * int(raw_index < MAX_REGIONS);
	// Editor dummies are negative; keep them != -1 so the shader still sees a region
	int is_dummy = bounds * int(map_val < 0);
	int layer_index = is_region * raw_index
	               + is_dummy * (map_val - 1)
	               - (1 - is_region - is_dummy);
	return ivec3(ivec2(mod(r_uv, _region_size)), layer_index);
}

// Takes in descaled (world_space / region_size) world to region space XZ (UV2) coordinates, returns vec3 with:
// XY: (0. to 1.) coordinates within a region
// Z: layer index used for texturearrays, -1 if not in a region
vec3 get_index_uv(const vec2 uv2) {
	ivec2 pos = ivec2(floor(uv2)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int map_val = _region_map[pos.y * _region_map_size + pos.x];
	int raw_index = map_val - 1;
	int is_region = bounds * int(raw_index >= 0) * int(raw_index < MAX_REGIONS);
	int is_dummy = bounds * int(map_val < 0);
	int layer_index = is_region * raw_index
	               + is_dummy * (map_val - 1)
	               - (1 - is_region - is_dummy);
	return vec3(uv2 - _region_locations[layer_index], float(layer_index));
}

float interpolated_height(vec2 pos) {
	const vec2 offsets = vec2(0, 1);
	vec2 index_id = floor(pos);
	ivec3 index[4];
	index[0] = get_index_coord(index_id + offsets.xy);
	index[1] = get_index_coord(index_id + offsets.yy);
	index[2] = get_index_coord(index_id + offsets.yx);
	index[3] = get_index_coord(index_id + offsets.xx);
	float h0 = texelFetch(_height_maps, index[0], 0).r;
	float h1 = texelFetch(_height_maps, index[1], 0).r;
	float h2 = texelFetch(_height_maps, index[2], 0).r;
	float h3 = texelFetch(_height_maps, index[3], 0).r;
	vec2 f = fract(pos);
	vec2 i = 1.0 - f;
	vec4 w = vec4(i.x * f.y, f.x * f.y, f.x * i.y, i.x * i.y);
	float h = h0 * w[0] + h1 * w[1] + h2 * w[2] + h3 * w[3];
	return h;
}

// Takes in world space XZ (UV) and returns if the coordinate should be part of the NONE background.
bool is_none_bg(const vec2 uv) {
	ivec4 regions = ivec4(
		get_index_coord(uv - vec2(0.5, 0.0)).z,
		get_index_coord(uv - vec2(0.0, 0.5)).z,
		get_index_coord(uv + vec2(1.0, 0.0)).z,
		get_index_coord(uv + vec2(0.0, 1.0)).z);
	return any(equal(regions, ivec4(-1)));
}


void vertex() {
	// Save Camera Position to varying for access in later functions
	v_camera_pos = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;

	// Get vertex of flat plane in world coordinates and set world UV
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// Distance from target node to vertex on a flat plane
	v_vertex_xz_dist = length(v_vertex.xz - _target_pos.xz);

	// Geomorph vertex across clipmap LODs, set end and start for linear height interpolate
	float scale = MODEL_MATRIX[0][0];
	float inv_scale = 1.0 / scale;
	float max_xz = max(abs(v_vertex.x - _target_pos.x), abs(v_vertex.z - _target_pos.z));
	float vertex_lerp = smoothstep(0.0, 1.0, (max_xz * inv_scale - _mesh_size - 4.0) / (_mesh_size - 4.0));
	vec2 vertex_fract = fract(VERTEX.xz * 0.5) * 2.0;
	// For LOD0 morph from a regular grid to an alternating grid to align with LOD1+
	vec2 shift = (scale < _vertex_spacing / _subdiv + 1e-6) ? // LOD0 or not
		// Shift from regular to symmetric
		mix(vertex_fract, vec2(vertex_fract.x, -vertex_fract.y),
			round(fract(round(mod(v_vertex.z * inv_scale, 4.0)) *
			round(mod(v_vertex.x * inv_scale, 4.0)) * 0.25))) :
		// Symmetric shift
		vertex_fract * round((fract(v_vertex.xz * 0.25 * inv_scale) - 0.5) * 4.0);
	vec2 start_pos = v_vertex.xz * _vertex_density;
	vec2 end_pos = (v_vertex.xz - shift * scale) * _vertex_density;
	v_vertex.xz -= shift * scale * vertex_lerp;

	// UV coordinates in region space. 0-1 covers 1 region, 1-2 is the next region, etc.
	UV = v_vertex.xz * _vertex_density;

	// UV coordinates in region space + texel offset. Values are 0 to 1 within regions
	UV2 = fma(UV, vec2(_region_texel_size), vec2(0.5 * _region_texel_size));

	// Discard vertices for Holes. 1 lookup
	ivec3 v_region = get_index_coord(start_pos);
	uint control = floatBitsToUint(texelFetch(_control_maps, v_region, 0)).r;
	bool hole = DECODE_HOLE(control);

	vec3 displacement = vec3(0.);
	// Show holes to all cameras except mouse camera (on exactly 1 layer)
	if ( !(CAMERA_VISIBLE_LAYERS == _mouse_layer) && (hole
		|| (_background_mode == 0u && is_none_bg(UV))
		)){
		v_vertex.x = 0. / 0.;
	} else {
		// Set final vertex height.
		float h;
		// This branch is static for each of the clipmap segments
		// Interpolated reads only occur where sub-texel values are required.
		if (scale < _vertex_spacing) {
			h = interpolated_height(UV);
		} else {
			ivec3 coord_a = get_index_coord(start_pos);
			ivec3 coord_b = get_index_coord(end_pos);
			h = mix(texelFetch(_height_maps, coord_a, 0).r, texelFetch(_height_maps, coord_b, 0).r, vertex_lerp);
		}

		v_vertex.y = h;
	}
	v_wide = textureLod(ground_map, v_vertex.xz * 0.0071 + 0.37, 3.0).a - 0.5;

	// Convert model space to view space w/ skip_vertex_transform render mode
	// Include displacement without modifying v_vertex.
	VERTEX = (VIEW_MATRIX * vec4(v_vertex + displacement, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}

////////////////////////
// Fragment
////////////////////////

// The textures this pixel has read so far; a cell seldom mixes more than two or three.
#define SLOTS 4
#include "res://scripts/world/rock.gdshaderinc"
// Which grounds (Biomes.Tex) are turf, earth and wind-blown, a bit for each; the others are stone.
#define TURF 0xB02
#define EARTH 0xE4
#define BLOWN 0x18

// gv: where on the texture this pixel is, from above, or on a steep place from the side that it faces.
vec4 ground_texture(const int id, const vec2 gv, const vec4 dd, inout ivec4 ids, inout vec4 seen[SLOTS]) {
	int slot = 0;
	for (; slot < SLOTS; slot++) {
		if (ids[slot] == id) {
			return seen[slot];
		}
		if (ids[slot] < 0) {
			break;
		}
	}
	float id_scale = _texture_uv_scale_array[id] * DECODE_SCALE(0u);   // the scale of an unscaled cell
	vec4 alb = textureGrad(_texture_array_albedo, vec3(gv * id_scale - 0.5, float(id)), dd.xy * id_scale, dd.zw * id_scale);
	alb.rgb *= _texture_color_array[id].rgb * (id == 2 ? vec3(0.71, 0.72, 0.75) : vec3(1.0));   // trodden soil is darker than sand
	if (slot < SLOTS) {
		ids[slot] = id;
		seen[slot] = alb;
	}
	return alb;
}

void accumulate_material(const vec2 gv, const vec4 dd, const float up, const float weight, const float blend, const vec2 texture_weight,
		const ivec2 texture_id, inout ivec4 ids, inout vec4 seen[SLOTS], inout vec4 total) {
	float sharpness = mix(5., fma(60., blend_sharpness, 4.), smoothstep(0.55, 0.9, up));   // on a steep place a sharp edge follows the cells, like teeth
	float lean = 1.;
	if (blend < 1.0 || texture_id[1] == texture_id[0]) {
		vec4 alb = ground_texture(texture_id[0], gv, dd, ids, seen);
		total += vec4(alb.rgb, 1.0) * (exp2(sharpness * log2(weight + texture_weight[0] + alb.a)) * weight);
		lean = up;
	}
	if (blend > 0.0 && texture_id[1] != texture_id[0]) {
		vec4 alb = ground_texture(texture_id[1], gv, dd, ids, seen);
		total += vec4(alb.rgb, 1.0) * (exp2(sharpness * log2(weight + texture_weight[1] + alb.a * clamp(lean, 0., 1.))) * weight);
	}
}

// Height from a provided index avoids repeating the region map lookup.
// index_id & offset are still required for the world-background blend path.
float get_height(const ivec3 index, const vec2 index_id, const vec2 offset) {
	float height = texelFetch(_height_maps, index, 0).r;
	return height;
}

float get_height(const vec2 index_id, const vec2 offset) {
	return get_height(get_index_coord(index_id + offset), index_id, offset);
}


global uniform float noon;   // how much the sun is up there (day_night.gd)
global uniform float wet;   // rain on the ground (weather_view.gd)

float wet_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 4096) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}

float wet_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wet_hash(i), wet_hash(i + vec2(1, 0)), f.x), mix(wet_hash(i + vec2(0, 1)), wet_hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// Recover UVs
	vec2 uv = UV;
	vec2 uv2 = UV2;

	// Lookup offsets, ID and blend weight
	vec3 region_uv = get_index_uv(uv2);
	const vec3 offsets = vec3(0, 1, 2);
	vec2 index_id = floor(uv);
	vec2 weight = min(fract(uv), 1.0 - 1e-7);
	vec2 invert = 1.0 - weight;
	vec4 weights = vec4(
		invert.x * weight.y, // 0
		weight.x * weight.y, // 1
		weight.x * invert.y, // 2
		invert.x * invert.y  // 3
	);

	ivec3 index[4];
	// Control map lookups
	// Fast path: when the (0,0) corner is at least two texels inside a region
	// every sample needed for this cell (offsets 0..2) shares the same
	// layer and needs only integer arithmetic; no region map lookup or mod.
	// Slow path: Borders, missing regions, editor dummies and negative coordinates
	// stay on the original slow per-lookup path.
	index[3] = get_index_coord(index_id + offsets.xx); // (0,0)
	bool idx_fast = index[3].z >= 0 && max(index[3].x, index[3].y) < int(_region_size) - 2;
	if (idx_fast) {
		index[0] = index[3] + ivec3(0, 1, 0); // (0,1)
		index[1] = index[3] + ivec3(1, 1, 0); // (1,1)
		index[2] = index[3] + ivec3(1, 0, 0); // (1,0)
	} else {
		index[0] = get_index_coord(index_id + offsets.xy);
		index[1] = get_index_coord(index_id + offsets.yy);
		index[2] = get_index_coord(index_id + offsets.yx);
	}

	vec3 base_ddx = dFdxCoarse(v_vertex);
	vec3 base_ddy = dFdyCoarse(v_vertex);
	// Calculate the effective mipmap for regionspace, and when less than 0,
	// skip all extra lookups required for bilinear blend.
	float region_mip = log2(max(length(base_ddx.xz), length(base_ddy.xz)) * _vertex_density);
	bool bilerp = region_mip < 4.0 && any(greaterThan(ivec4(index[0].z, index[1].z, index[2].z, index[3].z), ivec4(-1)));

	// Terrain normals
	vec3 index_normal[4];
	float h[4];
	// Allows for additional derivatives, eg world background, brush previews etc
	float u = 0.0;
	float v = 0.0;


	h[3] = get_height(index[3], index_id, offsets.xx); // (0,0)
	h[2] = get_height(index[2], index_id, offsets.yx); // (1,0)
	h[0] = get_height(index[0], index_id, offsets.xy); // (0,1)
	index_normal[3] = normalize(vec3(h[3] - h[2] + u, _vertex_spacing, h[3] - h[0] + v));

	// Set flat world normal - overwritten if bilerp is true
	vec3 w_normal = index_normal[3];

	// Adjust derivatives for mipmap bias and depth blur effect
	float bias = mix(mipmap_bias,
		depth_blur + 1.,
		smoothstep(0.0, 1.0, (v_vertex_xz_dist - bias_distance) * DIV_1024));
	base_ddx *= bias;
	base_ddy *= bias;

	// The island has no colour map, so its default stands in for one.
	const vec4 color_map = COLOR_MAP_DEF;

	// Branching smooth normals
	if (bilerp) {
		// 5 lookups
		// Fetch the additional required height values for smooth normals
		// Fast path: the four additional locations are simple offsets of index[3];
		// Slow path: fall back to full region lookup
		h[1] = get_height(index[1], index_id, offsets.yy); // (1,1)

		ivec3 i4, i5, i6, i7;
		if (idx_fast) {
			i4 = index[3] + ivec3(1, 2, 0); // (1,2)
			i5 = index[3] + ivec3(2, 1, 0); // (2,1)
			i6 = index[3] + ivec3(2, 0, 0); // (2,0)
			i7 = index[3] + ivec3(0, 2, 0); // (0,2)
		} else {
			i4 = get_index_coord(index_id + offsets.yz);
			i5 = get_index_coord(index_id + offsets.zy);
			i6 = get_index_coord(index_id + offsets.zx);
			i7 = get_index_coord(index_id + offsets.xz);
		}

		float h_4 = get_height(i4, index_id, offsets.yz);
		float h_5 = get_height(i5, index_id, offsets.zy);
		float h_6 = get_height(i6, index_id, offsets.zx);
		float h_7 = get_height(i7, index_id, offsets.xz);

		// Calculate the normal for the remaining index ids.
		index_normal[0] = normalize(vec3(h[0] - h[1] + u, _vertex_spacing, h[0] - h_7 + v));
		index_normal[1] = normalize(vec3(h[1] - h_5 + u, _vertex_spacing, h[1] - h_4 + v));
		index_normal[2] = normalize(vec3(h[2] - h_6 + u, _vertex_spacing, h[2] - h[1] + v));

		// Set interpolated world normal
		w_normal =
			index_normal[0] * weights[0] +
			index_normal[1] * weights[1] +
			index_normal[2] * weights[2] +
			index_normal[3] * weights[3] ;
	}

	vec3 w_tangent = normalize(cross(w_normal, vec3(0.0, 0.0, 1.0)));
	vec3 w_binormal = normalize(cross(w_normal, w_tangent));
	mat3 TNB = mat3(w_tangent, w_normal, w_binormal);

	// Apply terrain normals
	if (flat_terrain_normals) {
		NORMAL = normalize(cross(dFdyCoarse(VERTEX), dFdxCoarse(VERTEX)));
		TANGENT = normalize(cross(NORMAL, VIEW_MATRIX[2].xyz));
		BINORMAL = normalize(cross(NORMAL, TANGENT));
	} else {
		NORMAL = mat3(VIEW_MATRIX) * w_normal;
		TANGENT = mat3(VIEW_MATRIX) * w_tangent;
		BINORMAL = mat3(VIEW_MATRIX) * w_binormal;
	}

	// Get index control data
	// 1 - 4 lookups
	uvec4 control = uvec4(floatBitsToUint(texelFetch(_control_maps, index[3], 0).r));
	if (bilerp) {
		control = uvec4(
		floatBitsToUint(texelFetch(_control_maps, index[0], 0).r),
		floatBitsToUint(texelFetch(_control_maps, index[1], 0).r),
		floatBitsToUint(texelFetch(_control_maps, index[2], 0).r),
		control[3]);
	}

	{
		// Auto blend calculation
		float auto_blend = clamp(fma(auto_slope * 2.0, (w_normal.y - 1.0), 1.0)
			- auto_height_reduction * 0.01 * v_vertex.y, 0.0, 1.0);
		// Enable Autoshader if outside regions or painted in regions, otherwise manual painted
		uvec4 is_auto = (control & uvec4(0x1u)) |
			uvec4(lessThan(ivec4(index[0].z, index[1].z, index[2].z, index[3].z), ivec4(0)));
		uint u_auto =
			((uint(auto_base_texture) & 0x1Fu) << 27u) |
			((uint(auto_overlay_texture) & 0x1Fu) << 22u) |
			((uint(fma(auto_blend, 255.0 , 0.5)) & 0xFFu) << 14u);
		control = control * (1u - is_auto) + u_auto * is_auto;
	}


	// Texture weights
	// Vectorised Deocode of all texture IDs, then swizzle to per index mapping.
	// Passed to accumulate_material to avoid repeated decoding.
	ivec4 t_id[2] = {ivec4(control >> uvec4(27u) & uvec4(0x1Fu)),
		ivec4(control >> uvec4(22u) & uvec4(0x1Fu))};
	if (min(normalize(w_normal).y, abs(normalize(cross(base_ddx, base_ddy)).y)) < 0.74) {   // sand doesn't stay on a cliff: sandstone from its foot up
		t_id[0] += ivec4(equal(t_id[0], ivec4(4)));
		t_id[1] += ivec4(equal(t_id[1], ivec4(4)));
	}
	ivec2 texture_ids[4] = ivec2[4](
		ivec2(t_id[0].x, t_id[1].x),
		ivec2(t_id[0].y, t_id[1].y),
		ivec2(t_id[0].z, t_id[1].z),
		ivec2(t_id[0].w, t_id[1].w));

	// uninterpolated weights.
	vec4 weights_id_1 = vec4(control >> uvec4(14u) & uvec4(0xFFu)) * DIV_255;
	vec4 weights_id_0 = 1.0 - weights_id_1;
	vec2 t_weights[4] = vec2[4](
				vec2(weights_id_0[0], weights_id_1[0]),
				vec2(weights_id_0[1], weights_id_1[1]),
				vec2(weights_id_0[2], weights_id_1[2]),
				vec2(weights_id_0[3], weights_id_1[3]));
	// interpolated weights
	if (bilerp) {
		t_weights = {vec2(0), vec2(0), vec2(0), vec2(0)};
		weights_id_0 *= weights;
		weights_id_1 *= weights;
		for (int i = 0; i < 4; i++) {
			vec2 w_0 = vec2(weights_id_0[i]);
			vec2 w_1 = vec2(weights_id_1[i]);
			ivec2 id_0 = texture_ids[i].xx;
			ivec2 id_1 = texture_ids[i].yy;
			t_weights[0] += fma(w_0, vec2(equal(texture_ids[0], id_0)), w_1 * vec2(equal(texture_ids[0], id_1)));
			t_weights[1] += fma(w_0, vec2(equal(texture_ids[1], id_0)), w_1 * vec2(equal(texture_ids[1], id_1)));
			t_weights[2] += fma(w_0, vec2(equal(texture_ids[2], id_0)), w_1 * vec2(equal(texture_ids[2], id_1)));
			t_weights[3] += fma(w_0, vec2(equal(texture_ids[3], id_0)), w_1 * vec2(equal(texture_ids[3], id_1)));
		}
	}

	vec4 blends = vec4(control >> uvec4(14u) & uvec4(0xFFu)) * DIV_255;
	vec3 lies = vec3((ivec3(TURF, EARTH, BLOWN) >> (blends.w > 0.5 ? t_id[1].w : t_id[0].w)) & ivec3(1));   // one corner will do: weighing all four costs a millisecond
	vec4 dd = vec4(base_ddx.xz, base_ddy.xz);
	vec2 ground_uv = v_vertex.xz;
	float steep = smoothstep(0.84, 0.62, normalize(w_normal).y);
	if (steep > 0.35 && v_vertex_xz_dist < mix(90.0, 170.0, fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))))) {   // from far off the long streaks read as gullies
		bool east = abs(w_normal.x) > abs(w_normal.z);
		ground_uv = east ? v_vertex.zy : v_vertex.xy;
		dd = east ? vec4(base_ddx.zy, base_ddy.zy) : vec4(base_ddx.xy, base_ddy.xy);
	}
	dd *= 1.0 + 40.0 * steep * smoothstep(50.0, 130.0, v_vertex_xz_dist);   // from far off only its colour: the rock below draws the rest
	ivec4 ids = ivec4(-1);
	vec4 seen[SLOTS] = { vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0) };
	vec4 total = vec4(0.0);
	accumulate_material(ground_uv, dd, w_normal.y, weights[3], blends[3], t_weights[3], texture_ids[3], ids, seen, total);
	if (bilerp) {
		accumulate_material(ground_uv, dd, w_normal.y, weights[2], blends[2], t_weights[2], texture_ids[2], ids, seen, total);
		accumulate_material(ground_uv, dd, w_normal.y, weights[1], blends[1], t_weights[1], texture_ids[1], ids, seen, total);
		accumulate_material(ground_uv, dd, w_normal.y, weights[0], blends[0], t_weights[0], texture_ids[0], ids, seen, total);
	}

	// Wetness/roughness modifier, converting 0 - 1 range to -1 to 1 range, clamped to Godot roughness values
	const float GROUND_ROUGHNESS = 0.95;
	float wetness = fma(color_map.a, -2., 1.);

	// Specular w/ non-light-facing suppression. Apply wetness after so it reflects the sky after sunset
	float terrain_facing_light = clamp(dot(w_normal, normalize(_light_direction)), 0.0, 1.0);
	float specular = clamp((1. - GROUND_ROUGHNESS) * terrain_facing_light + wetness, 0., 1.);

	ALBEDO = total.rgb / max(total.a, 1e-8) * color_map.rgb;
	ROUGHNESS = clamp(GROUND_ROUGHNESS - wetness, 0., 1.);
	SPECULAR = specular;
	vec3 ground_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (steep < 0.98) {   // what lies on it: patches that show from far off, and closer to, the turf and the stones
		float far = log2(max(dot(base_ddx.xz, base_ddx.xz), dot(base_ddy.xz, base_ddy.xz))) * 0.5 + 10.0;   // which mip, for a texel to the metre at 1024
		float green = clamp(max(ALBEDO.g - ALBEDO.r, ALBEDO.b - ALBEDO.g) * 10.0 - 0.2, 0.0, 1.0);   // where grass runs out into soil the colour tells, which the corner of a cell can't
		vec3 kind = vec3(vec2(green, 1.0 - green) * max(lies.x, lies.y), lies.z) * (1.0 - steep);
		float wide = v_wide;
		float thick = textureLod(ground_map, ground_at.xz * 0.047, far - 4.4).a - 0.5;
		float thin = thick * 0.75 + wide * 0.65;   // where little grows
		vec3 look = ALBEDO * (1.0 + thick * (kind.x * 0.50 + kind.y * 0.46 + kind.z * 0.18) + wide * (kind.x * 0.30 + kind.y * 0.34 + kind.z * 0.14));
		vec3 turf = look * mix(vec3(0.60, 0.76, 0.66), vec3(1.10, 0.93, 0.58), smoothstep(-0.30, 0.34, thin));   // deep and wet to dry straw
		look = mix(look, turf, kind.x);
		if (v_vertex_xz_dist < 60.0) {
			float near = smoothstep(60.0, 28.0, v_vertex_xz_dist);
			vec2 at = ground_at.xz * 0.36;
			vec3 close = textureLod(ground_map, at, far - 1.9).rgb - 0.5;
			float bare = kind.x * smoothstep(0.17, 0.27, thin - close.r * 0.45) * near;   // soil, between the last of the blades
			vec3 weigh = mix(kind * vec3(1.35, 1.25, 0.70), vec3(0.0, 1.25, 0.0), bare);
			look = mix(look, vec3(0.30, 0.205, 0.125) * (1.0 + wide), bare * 0.85);
			float up = dot(close, weigh);
			look *= 1.0 + up * near;
			look *= 1.0 + (up - dot(textureLod(ground_map, at - _light_direction.xz * 0.007, far - 1.9).rgb - 0.5, weigh)) * 0.9 * near;   // and it stands up to the light
		}
		float light = dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722));
		vec3 deep = mix(vec3(0.88), vec3(0.48, 0.50, 0.525), smoothstep(0.20, 0.38, light));   // light grass over half the picture is a glare: as in foliage.gdshader
		ALBEDO = look * mix(vec3(1.0), mix(vec3(mix(0.76, 0.86, smoothstep(-0.02, 0.05, ALBEDO.b - ALBEDO.r))), deep, green), noon);
	}
	if (steep > 0.02) {   // a face of rock: big blocks of it, beds that run through, smaller breaks close to
		float off = distance(ground_at, v_camera_pos);
		vec3 n = normalize(w_normal);
		vec3 sides = stone_sides(n);
		vec3 on = ground_at * vec3(1.0, 1.25, 1.0);
		vec3 slab = vec3(ground_at.x + ground_at.y * 0.35, ground_at.y * 0.62, ground_at.z - ground_at.y * 0.35);
		vec4 huge = stone_at(slab * 0.0058 + 0.13, sides);   // buttresses and the clefts between them
		vec4 big = stone_at(on * 0.021, sides);
		vec4 mid = off < 260.0 ? stone_near(on * 0.092 + 0.31, sides) : vec4(0.0, 0.0, 0.0, 0.6);
		float close = smoothstep(34.0, 14.0, off);
		vec4 fine = close > 0.0 ? stone_near(on * 0.41 + 0.17, sides) : vec4(0.0);
		float some = smoothstep(260.0, 140.0, off);
		vec3 lean = huge.xyz * mix(2.6, 1.2, close) + big.xyz * mix(0.9, 1.4, some) + mid.xyz * 1.1 * some + fine.xyz * 0.9 * close;
		n = normalize(n - lean * steep);
		float open = big.w * 0.5 + mix(0.62, mid.w, some) * 0.5;
		float cleft = smoothstep(0.66, 0.36, huge.w);
		open = mix(open, open * 0.65 + fine.w * 0.35, close);
		float bed = ground_at.y + big.w * 5.0 + sin(ground_at.x * 0.043 + ground_at.z * 0.031) * 3.0;
		float beds = sin(bed * 0.62) * 0.5 + sin(bed * 1.7 + 1.3) * 0.3 + sin(bed * 0.23) * 0.45;
		float pale = smoothstep(0.55, 0.85, min(ALBEDO.r, min(ALBEDO.g, ALBEDO.b)));   // snow keeps its own light
		vec3 stone = ALBEDO * (1.0 + beds * 0.15) * mix(mix(0.62, 0.40, some), mix(1.20, 1.42, some), smoothstep(0.28, 0.88, open));
		stone = mix(stone, stone * vec3(1.10, 0.99, 0.86), clamp(beds, 0.0, 1.0) * 0.6);
		if (ground_at.z < -150.0) {   // the range: grey stone with warm beds and dark ones, water stains, clefts in shadow
			float grey = dot(stone, vec3(0.35, 0.45, 0.2));
			float layer = ground_at.y + ground_at.x * 0.10 + huge.w * 16.0 + big.w * 4.0;
			float warm = smoothstep(0.25, 0.75, sin(layer * 0.17) * 0.6 + sin(layer * 0.41 + 2.0) * 0.4);
			float dark = smoothstep(0.35, 0.80, sin(layer * 0.13 + 2.6) * 0.65 + sin(layer * 0.53) * 0.35);
			vec3 range = mix(stone, grey * vec3(1.02, 0.99, 1.04), 0.55);
			range = mix(range, grey * vec3(1.34, 1.12, 0.90), warm * 0.55);
			range = mix(range, grey * vec3(0.62, 0.62, 0.72), dark * 0.6);
			range *= mix(1.10, 0.50, cleft);
			stone = range;
		}
		ALBEDO = mix(ALBEDO, mix(stone, ALBEDO * mix(0.80, 1.05, open), pale), steep);
		if (ground_at.z < -150.0) {   // on the north range snow lies on whatever is flat enough
			float snow = smoothstep(0.56, 0.72, n.y + (mid.w - 0.6) * 0.25) * smoothstep(64.0, 92.0, ground_at.y + big.w * 14.0) * steep;
			ALBEDO = mix(ALBEDO, vec3(0.80, 0.85, 0.94) * mix(1.0, 0.86, noon), snow);
			ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.62, 0.86, 0.45), steep * smoothstep(0.56, 0.74, n.y) * smoothstep(44.0, 22.0, ground_at.y) * 0.8);
		}
		NORMAL = mat3(VIEW_MATRIX) * n;
		ROUGHNESS = mix(ROUGHNESS, 0.86, steep);
	}
	if (ground_at.y < -1.1) {   // light through the water, dancing on the bottom
		vec2 p = ground_at.xz * 0.55, q = p;
		float net = 0.0;
		for (int i = 0; i < 3; i++) {
			float t = TIME * 0.55 + float(i) * 2.1;
			q = p + vec2(cos(t - q.x) + sin(t + q.y), sin(t - q.y) + cos(t + q.x));
			net += abs(sin(q.x + t) * cos(q.y + t * 0.7));
		}
		net = pow(1.0 - clamp(net / 1.9, 0.0, 1.0), 2.6);
		vec3 silt = mix(vec3(0.27, 0.32, 0.20), vec3(0.60, 0.50, 0.33), smoothstep(-2.7, -5.0, ground_at.y));   // sand, and greener in the rivers
		ALBEDO = mix(ALBEDO, silt * (0.80 + 0.5 * dot(ALBEDO, vec3(0.3, 0.55, 0.15))), mix(0.95, 0.88, smoothstep(-3.0, -5.0, ground_at.y)) * smoothstep(-1.1, -1.8, ground_at.y));
		ALBEDO *= 0.86 + net * 1.15 * smoothstep(-1.1, -2.2, ground_at.y) * exp((ground_at.y + 1.0) * 0.07);
	}
	if (wet > 0.0) {   // darker and shinier, with puddles where it is flat
		vec2 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		float level = smoothstep(0.985, 0.998, w_normal.y);
		float puddle = smoothstep(0.66, 0.72, wet_noise(at * 0.42) * 0.72 + wet_noise(at * 1.7 + 31.0) * 0.28) * level * smoothstep(0.35, 1.0, wet);
		ALBEDO *= mix(1.0, 0.80, wet) * mix(1.0, 0.62, puddle);
		ROUGHNESS = mix(ROUGHNESS, mix(0.62, 0.06, puddle), wet);
		SPECULAR = mix(SPECULAR, mix(0.35, 0.9, puddle), wet);
	}
}
