
extends Node
class_name GeoPicker

signal point_selected(latitude: float, longitude: float)

var camera: Camera3D
var earth: Node3D
var planet_radius: float = 100.0


func configure(view_camera: Camera3D, earth_node: Node3D, radius: float) -> void:
	camera = view_camera
	earth = earth_node
	planet_radius = radius


func pick(mouse_position: Vector2) -> bool:

	if camera == null or earth == null:
		return false

	var world_origin: Vector3 = camera.project_ray_origin(mouse_position)
	var world_direction: Vector3 = camera.project_ray_normal(mouse_position)

	# Transform the camera ray into Earth's local space.
	var inverse: Transform3D = (earth.global_transform.affine_inverse())

	var local_origin: Vector3 = inverse * world_origin

	var local_direction: Vector3 = (inverse.basis * world_direction).normalized()

	var result: Dictionary = GeoCoordinates.raySphere(
			local_origin,
			local_direction,
			Vector3.ZERO,
			planet_radius
	)

	if not result["hit"]: return false

	var hit_position: Vector3 = result["position"]

	var gps: Vector2 = (GeoCoordinates.posToLatLon(hit_position))

	point_selected.emit(gps.x, gps.y)

	return true
