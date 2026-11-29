extends RefCounted

const Space = preload("res://scripts/space_core.gd")
const Edge = preload("res://scripts/edge_core.gd")

static func is_boss(s: Dictionary) -> bool:
	return s.get("chapter", {}).get("kind", "") == "boss"

static func is_surface_route(s: Dictionary) -> bool:
	var chapter: Dictionary = s.get("chapter", {})
	return chapter.get("kind", "") == "level" and chapter.get("kleinSurface", false)

static func has_chart(s: Dictionary) -> bool:
	return is_boss(s) or is_surface_route(s)

static func is_projective(s: Dictionary) -> bool:
	var chapter: Dictionary = s.get("chapter", {})
	return chapter.get("projectiveSurface", false) or chapter.get("projectiveBoss", false)

static func hybrid_active(s: Dictionary) -> bool:
	var campaign: Dictionary = s.get("campaign", {})
	return s.get("chapter", {}).get("hybrid", false) and campaign.get("hybridPhase", 1) >= 3 and s.get("time", 0.0) >= campaign.get("hybridJoinReadyAt", campaign.get("phaseBreakUntil", 0.0))

static func uses_projective(s: Dictionary, actor: Dictionary = {}) -> bool:
	return is_projective(s) or hybrid_active(s) or (s.get("chapter", {}).get("hybrid", false) and s.get("campaign", {}).get("hybridPhase", 1) == 2 and actor.get("projective", false))

static func origin(s: Dictionary) -> float:
	if is_surface_route(s):
		return s.get("surfaceViewZ", 0.0)
	return 0.0 if is_boss(s) else s.get("cameraZ", 0.0)

static func axis(s: Dictionary) -> float:
	return s.facing if is_surface_route(s) else 1.0

static func y(s: Dictionary, z: float) -> float:
	return axis(s) * Space.space_distance(origin(s), z, s.fields)

static func z(s: Dictionary, chart_y: float) -> float:
	return Space.advance_through_space(origin(s), axis(s) * chart_y, s.fields)

static func trace(point: Dictionary, dx: float, dy: float, projective: bool) -> Dictionary:
	return Edge.trace_projective_surface(point, dx, dy) if projective else Edge.trace_klein(point, dx, dy)

static func normalize(point: Dictionary, projective: bool) -> Dictionary:
	var bounds: Dictionary = Edge.KLEIN_BOUNDS
	if point.y >= bounds.bottom - Edge.EPS and point.y <= bounds.top + Edge.EPS:
		point.y = clampf(point.y, bounds.bottom, bounds.top)
	if point.x < bounds.left or point.x > bounds.right or point.y < bounds.bottom or point.y > bounds.top:
		return trace(point, 0.0, 0.0, projective)
	return point
