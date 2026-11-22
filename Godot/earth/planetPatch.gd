
extends Node3D
class_name PlanetPatch

const GRID: int = 17

const FACE_NORMALS: Array[Vector3] = [
	Vector3.RIGHT,
	Vector3.LEFT,
	Vector3.UP,
	Vector3.DOWN,
	Vector3.FORWARD,
	Vector3.BACK
]

const FACE_U: Array[Vector3] = [
	Vector3.BACK,
	Vector3.FORWARD,
	Vector3.RIGHT,
	Vector3.RIGHT,
	Vector3.RIGHT,
	Vector3.LEFT
]

var face: int
var level: int
var tile_x: int
var tile_y: int
var radius: float

var base_material: ShaderMaterial
var material_instance: ShaderMaterial
var mesh_instance: MeshInstance3D

var children: Array[PlanetPatch] = []
var detail_texture: Texture2D


func configure(
		f: int,
		lod: int,
		tx: int,
		ty: int,
		r: float,
		shader_material: ShaderMaterial
) -> void:

	face = f
	level = lod
	tile_x = tx
	tile_y = ty
	radius = r
	base_material = shader_material

	name = "Face%d_L%d_%d_%d" % [
		face, level, tile_x, tile_y
	]

	mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)

	material_instance = base_material.duplicate() as ShaderMaterial
	mesh_instance.material_override = material_instance

	rebuild_mesh()


static func point_on_cube(
		f: int,
		u: float,
		v: float
) -> Vector3:

	var normal: Vector3 = FACE_NORMALS[f]
	var axis_u: Vector3 = FACE_U[f]
	var axis_v: Vector3 = normal.cross(axis_u)

	var cube_point: Vector3 = (
			normal +
			u * axis_u +
			v * axis_v
	)

	return cube_point.normalized()


func get_bounds() -> Vector4:

	var divisions: float = pow(2.0, float(level))
	var step: float = 2.0 / divisions

	return Vector4(
			-1.0 + tile_x * step,
			-1.0 + tile_y * step,
			-1.0 + (tile_x + 1) * step,
			-1.0 + (tile_y + 1) * step
	)


func center_direction() -> Vector3:

	var b: Vector4 = get_bounds()

	return point_on_cube(
			face,
			(b.x + b.z) * 0.5,
			(b.y + b.w) * 0.5
	)


func estimated_world_width() -> float:
	return radius * 2.7 / pow(2.0, float(level))


func rebuild_mesh() -> void:

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var bounds: Vector4 = get_bounds()

	for row in range(GRID):
		for column in range(GRID):

			var fu: float = float(column) / float(GRID - 1)
			var fv: float = float(row) / float(GRID - 1)

			var u: float = lerpf(bounds.x, bounds.z, fu)
			var v: float = lerpf(bounds.y, bounds.w, fv)

			var direction: Vector3 = point_on_cube(
					face, u, v
			)

			var position: Vector3 = direction * radius

			vertices.append(position)
			normals.append(direction)
			uvs.append(Vector2(fu, fv))

			var east: Vector3 = (
				GeoCoordinates.localEast(direction)
			)

			tangents.append_array(
					PackedFloat32Array([
						east.x, east.y, east.z, 1.0
					])
			)

	for row in range(GRID - 1):
		for column in range(GRID - 1):

			var a: int = row * GRID + column
			var b: int = a + 1
			var c: int = a + GRID
			var d: int = c + 1

			indices.append_array(
					PackedInt32Array([
						a, b, c,
						b, d, c
					])
			)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)

	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES,
			arrays
	)

	mesh_instance.mesh = mesh


func make_children() -> void:

	if not children.is_empty():
		return

	for dy in range(2):
		for dx in range(2):

			var child := PlanetPatch.new()
			add_child(child)

			child.configure(
					face,
					level + 1,
					tile_x * 2 + dx,
					tile_y * 2 + dy,
					radius,
					base_material
			)

			children.append(child)

	mesh_instance.visible = false


func remove_children() -> void:

	mesh_instance.visible = true

	for child in children:
		child.queue_free()

	children.clear()


func leaf_count() -> int:

	if children.is_empty():
		return 1

	var total: int = 0

	for child in children:
		total += child.leaf_count()

	return total


# We will use this in Step 6 for online imagery.
func get_geographic_bbox() -> Dictionary:

	var bounds: Vector4 = get_bounds()

	var min_lat: float = 90.0
	var max_lat: float = -90.0
	var min_lon: float = 180.0
	var max_lon: float = -180.0

	for iy in range(9):
		for ix in range(9):

			var u: float = lerpf(
					bounds.x, bounds.z, float(ix) / 8.0
			)

			var v: float = lerpf(
					bounds.y, bounds.w, float(iy) / 8.0
			)

			var direction: Vector3 = point_on_cube(
					face, u, v
			)

			var gps: Vector2 = (
				GeoCoordinates.posToLatLon(direction)
			)

			min_lat = minf(min_lat, gps.x)
			max_lat = maxf(max_lat, gps.x)
			min_lon = minf(min_lon, gps.y)
			max_lon = maxf(max_lon, gps.y)

	# Complex dateline and polar cases require splitting.
	if max_lon - min_lon > 170.0:
		return {"supported": false}

	if max_lat > 89.5 or min_lat < -89.5:
		return {"supported": false}

	return {
		"supported": true,
		"bbox": Vector4(
				min_lon, min_lat,
				max_lon, max_lat
		)
	}


func set_detail(
		texture: Texture2D,
		bbox: Vector4
) -> void:

	detail_texture = texture

	material_instance.set_shader_parameter(
			"detail_albedo", texture
	)

	material_instance.set_shader_parameter(
			"detail_bbox", bbox
	)

	material_instance.set_shader_parameter(
			"use_detail", true
	)
