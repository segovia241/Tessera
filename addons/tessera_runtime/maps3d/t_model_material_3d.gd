class_name TModelMaterial3D
extends RefCounted
## The material imported models are drawn with, as the DS drew them: the exact texel, the wrap mode of
## each texture axis (repeat, mirror or clamp, read from the .glb, since an imported material keeps one
## mode for both axes and has no mirror), times the vertex color, which is the model's baked light, and
## unshaded. Transparent texels are cut, or blended when the source material blends.

const SHADERS: String = "res://addons/tessera_runtime/maps3d/t_model_3d%s.gdshader"
const GL_REPEAT: int = 10497
const GL_CLAMP: int = 33071
const GL_MIRROR: int = 33648


static func from(base: BaseMaterial3D, wraps: Dictionary = {}) -> ShaderMaterial:
	var blend: bool = base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA \
		or base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	var two_sided: bool = base.cull_mode == BaseMaterial3D.CULL_DISABLED
	var m: ShaderMaterial = ShaderMaterial.new()
	m.resource_name = base.resource_name
	m.shader = load(SHADERS % (("_blend" if blend else "") + ("_two_sided" if two_sided else "")))
	m.set_shader_parameter("tex", base.albedo_texture)
	m.set_shader_parameter("has_texture", base.albedo_texture != null)
	m.set_shader_parameter("color", base.albedo_color)
	var w: Array = wraps.get(base.resource_name, [GL_REPEAT, GL_REPEAT])
	m.set_shader_parameter("wrap", Vector2i(wrap_mode(w[0]), wrap_mode(w[1])))
	m.set_shader_parameter("cutoff", 0.5 if base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.02)
	return m


static func wrap_mode(gl: int) -> int:
	if gl == GL_CLAMP:
		return 0
	if gl == GL_MIRROR:
		return 2
	return 1


static func glb_wraps(path: String) -> Dictionary:
	var out: Dictionary = {}
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 20:
		return out
	var json: Variant = JSON.parse_string(bytes.slice(20, 20 + bytes.decode_u32(12)).get_string_from_utf8())
	if not json is Dictionary:
		return out
	var textures: Array = json.get("textures", [])
	var samplers: Array = json.get("samplers", [])
	for mat: Dictionary in json.get("materials", []):
		var info: Dictionary = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture", {})
		if not info.has("index"):
			continue
		var tex: Dictionary = textures[int(info.index)]
		var sampler: Dictionary = samplers[int(tex.sampler)] if tex.has("sampler") else {}
		out[mat.get("name", "")] = [int(sampler.get("wrapS", GL_REPEAT)), int(sampler.get("wrapT", GL_REPEAT))]
	return out
