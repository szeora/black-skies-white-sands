extends SceneTree

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIEWS: int = 8
const SIZE: int = 256
const OUTPUT: String = "res://world/terrain/tree_lods/"
const KINDS: Array[String] = ["pines", "cypresses", "holm_oaks", "olives"]

var _viewport: SubViewport = null
var _stage: Node3D = null
var _camera: Camera3D = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Bakes albedo and object-normal turntables from the actual tree meshes and their foliage looks.
func _initialize() -> void:
	_bake.call_deferred()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Renders each model in an isolated transparent viewport without changing player settings.
func _bake() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.01
	_camera.far = 256.0
	_stage.add_child(_camera)
	_camera.make_current()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for name: String in KINDS:
		var kind: ScatterKind = load("res://world/terrain/scatter/" + name + ".tres") \
				as ScatterKind
		for index: int in range(kind.models.size()):
			await _model(kind, name, index)
	quit()
	pass

# Captures eight azimuths using the actual alpha-cut leaf texture, tint and vertex shading.
func _model(kind: ScatterKind, name: String, index: int) -> void:
	var mesh: Mesh = PropMesh.mesh_in(kind.models[index])
	var bounds: AABB = mesh.get_aabb()
	var middle: Vector3 = bounds.get_center()
	var span: float = maxf(Vector2(bounds.size.x, bounds.size.z).length(), bounds.size.y) * 1.1
	_camera.size = span
	var shown: MeshInstance3D = MeshInstance3D.new()
	shown.mesh = mesh
	_stage.add_child(shown)
	for normals: bool in [false, true]:
		for surface: int in range(mesh.get_surface_count()):
			shown.set_surface_override_material(surface, _paint(kind, mesh, surface, normals))
		var atlas: Image = Image.create(SIZE * VIEWS, SIZE, false, Image.FORMAT_RGBA8)
		for view: int in range(VIEWS):
			var turn: float = TAU * float(view) / float(VIEWS)
			_camera.position = middle + Vector3(sin(turn), 0.0, cos(turn)) * span * 2.0
			_camera.look_at(middle)
			await process_frame
			await RenderingServer.frame_post_draw
			atlas.blit_rect(_viewport.get_texture().get_image(), Rect2i(0, 0, SIZE, SIZE),
					Vector2i(view * SIZE, 0))
		var path: String = OUTPUT + "%s_%d_%s.png" % [name, index,
				"normal" if normals else "colour"]
		atlas.save_png(ProjectSettings.globalize_path(path))
		print("BAKED ", path)
	var data: Dictionary = {"span": span, "centre": [middle.x, middle.y, middle.z],
			"views": VIEWS, "size": SIZE, "source": kind.models[index].resource_path}
	var file: FileAccess = FileAccess.open(OUTPUT + "%s_%d.json" % [name, index], FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t") + "\n")
	var material: String = _resource_text(name, index, middle, span)
	var resource: FileAccess = FileAccess.open(OUTPUT + "%s_%d.tres" % [name, index],
			FileAccess.WRITE)
	resource.store_string(material)
	shown.queue_free()
	await process_frame
	pass

# Writes the generated texture registrations as a normal ShaderMaterial resource.
func _resource_text(name: String, index: int, middle: Vector3, span: float) -> String:
	return """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/shaders/tree_impostor.gdshader" id="1_shader"]
[ext_resource type="Texture2D" path="%s%s_%d_colour.png" id="2_colour"]
[ext_resource type="Texture2D" path="%s%s_%d_normal.png" id="3_normal"]

[resource]
shader = ExtResource("1_shader")
shader_parameter/colour_atlas = ExtResource("2_colour")
shader_parameter/normal_atlas = ExtResource("3_normal")
shader_parameter/centre = Vector3(%s, %s, %s)
shader_parameter/span = %s
shader_parameter/views = 8.0
""" % [OUTPUT, name, index, OUTPUT, name, index, middle.x, middle.y, middle.z, span]

# An unlit copy of the current foliage appearance, or an encoded object-space normal.
func _paint(kind: ScatterKind, mesh: Mesh, surface: int, normals: bool) -> ShaderMaterial:
	var source: Material = mesh.surface_get_material(surface)
	var title: String = source.resource_name.to_lower() if source != null else ""
	var leaves: bool = title.contains("lea") or title.contains("pine")
	var shader: Shader = Shader.new()
	shader.code = '''shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color;
uniform vec4 bark_tint : source_color;
uniform bool leaves;
uniform bool normals;
varying vec3 object_normal;
void vertex() { object_normal = NORMAL; }
void fragment() {
	vec4 laid = texture(albedo_texture, UV);
	if (leaves && laid.a < 0.5) { discard; }
	float shade = COLOR.r;
	vec3 bark = mix(vec3(dot(laid.rgb, vec3(0.3, 0.59, 0.11))), laid.rgb, 0.5);
	float detail = 0.85 + 0.3 * clamp(dot(laid.rgb, vec3(0.33)) * 2.0, 0.0, 1.0);
	ALBEDO = leaves ? tint.rgb * detail * mix(0.55, 1.0, shade)
			: bark * bark_tint.rgb * mix(0.65, 1.0, shade);
	if (normals) { ALBEDO = normalize(object_normal) * 0.5 + 0.5; }
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
'''
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter(&"albedo_texture", PropMesh.albedo_in(mesh, surface))
	paint.set_shader_parameter(&"tint", kind.tint)
	paint.set_shader_parameter(&"bark_tint", kind.bark_tint)
	paint.set_shader_parameter(&"leaves", leaves)
	paint.set_shader_parameter(&"normals", normals)
	return paint
