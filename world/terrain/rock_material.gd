class_name RockMaterial
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: Shader = preload("res://assets/shaders/rock.gdshader")
const LIMESTONE_MAP: Texture2D = preload(
		"res://assets/textures/limestone/marble_cliff_04_diff.jpg")
const LIMESTONE_NORMAL: Texture2D = preload(
		"res://assets/textures/limestone/marble_cliff_04_nor_gl.jpg")

# =================================================================================================
# METHODS
# =================================================================================================

# Builds the shared stone for scattered boulders and disguised enemies, with optional tuning.
static func stone_paint(ground: ShaderMaterial, facets: float) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"facet_share", facets)
	lay_limestone(paint)
	if ground == null:
		return paint
	for uniform: Dictionary in SHADER.get_shader_uniform_list():
		var key: StringName = StringName(uniform["name"])
		var tuned: Variant = ground.get_shader_parameter(key)
		if str(key).begins_with("rock_") and tuned != null:
			paint.set_shader_parameter(key, tuned)
	return paint

# Supplies the limestone textures for reusable rock meshes unless already assigned.
static func lay_limestone(paint: ShaderMaterial) -> void:
	if paint.get_shader_parameter(&"rock_limestone_map") != null:
		return
	paint.set_shader_parameter(&"rock_limestone_map", LIMESTONE_MAP)
	paint.set_shader_parameter(&"rock_limestone_normal", LIMESTONE_NORMAL)
	paint.set_shader_parameter(&"rock_limestone_on", true)
	pass
