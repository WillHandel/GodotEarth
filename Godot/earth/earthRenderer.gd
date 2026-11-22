extends Node3D
class_name EarthRenderer

@export var radius: float = 100.0

@export var base_image_path: String = (
	"res://Godot/Textures/world.200401.3x5400x2700.jpg"
)

@export var global_normal_path: String = (
	"res://Godot/Textures/earth_normal.png"
)

var patches: Node3D
var roots: Array[PlanetPatch] = []
var earth_material: ShaderMaterial


func _ready() -> void:

	patches = Node3D.new()
	patches.name = "Patches"
	add_child(patches)

	earth_material = ShaderMaterial.new()
	earth_material.shader = load(
			"res://Godot/earth/earth.gdshader"
	) as Shader

	earth_material.set_shader_parameter(
			"global_albedo",
			load_earth_texture()
	)

	if ResourceLoader.exists(global_normal_path):

		earth_material.set_shader_parameter(
				"global_normal",
				load(global_normal_path)
		)

		earth_material.set_shader_parameter(
				"use_normal_map",
				true
		)

	for face in range(6):

		var patch := PlanetPatch.new()
		patches.add_child(patch)

		patch.configure(
				face,
				0,
				0,
				0,
				radius,
				earth_material
		)

		roots.append(patch)


func load_earth_texture() -> Texture2D:

	if ResourceLoader.exists(base_image_path):
		return load(base_image_path) as Texture2D

	# Blue placeholder until NASA imagery is added.
	var image := Image.create(
			2, 2, false, Image.FORMAT_RGBA8
	)

	image.fill(Color(0.05, 0.25, 0.45))

	return ImageTexture.create_from_image(image)
