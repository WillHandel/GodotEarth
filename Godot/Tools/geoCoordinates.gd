extends RefCounted
class_name GeoCoordinates

# Earth Radius in meters
const EarthRadiusM: float = 6371008.8

# Latitude and Longitude are in degrees. The returned value is in planet-local Godot unites
static func LatLonToPos(latitude: float, longitude: float, radius: float = 100) -> Vector3:
	var lat: float = deg_to_rad(latitude)
	var lon: float = deg_to_rad(longitude)
	
	return Vector3(cos(lat)*sin(lon),sin(lat),-cos(lat)*cos(lon)) * radius

# Returns Vector2(Latitude, Longitude)
static func posToLatLon(position: Vector3) -> Vector2:

	if position.length_squared() < 0.000000000001:
		push_warning("Cannot convert planet center to GPS.")
		return Vector2.ZERO

	var direction: Vector3 = position.normalized()
	var latitude: float = rad_to_deg(atan2(direction.y,sqrt(direction.x * direction.x + direction.z * direction.z)))
	var longitude: float = rad_to_deg(atan2(direction.x, -direction.z))

	if absf(absf(latitude) - 90.0) < 0.000001:
		longitude = 0.0

	return Vector2(latitude, longitude)

# Returns the nearest intersection of a ray and sphere.
static func raySphere(origin: Vector3, direction: Vector3, center: Vector3, radius: float) -> Dictionary:

	var d: Vector3 = direction.normalized()
	var o: Vector3 = origin - center

	var b: float = o.dot(d)
	var c: float = o.dot(o) - radius * radius
	var discriminant: float = b * b - c

	if discriminant < 0.0: return {"hit": false}

	var t: float = -b - sqrt(discriminant)

	if t < 0.0: t = -b + sqrt(discriminant)
	if t < 0.0: return {"hit": false}

	return {
		"hit": true,
		"position": origin + d * t,
		"distance": t
	}

# Converts a direction into equirectangular UV coordinates.
static func directionToUv(direction: Vector3) -> Vector2:
	var gps: Vector2 = posToLatLon(direction)
	var u: float = wrapf((gps.y + 180.0) / 360.0,0.0,1.0)
	var v: float = (90.0 - gps.x) / 180.0
	return Vector2(u, v)

static func localEast(direction: Vector3) -> Vector3:

	var gps: Vector2 = posToLatLon(direction)
	var lon: float = deg_to_rad(gps.y)

	return Vector3(cos(lon), 0.0, sin(lon))


static func metersToRender(meters: float, planet_radius: float) -> float:
	return meters * planet_radius / EarthRadiusM