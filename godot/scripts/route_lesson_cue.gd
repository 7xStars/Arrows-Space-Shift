extends RefCounted

const View := preload("res://scripts/combat_view.gd")
const SEAM_GAP := "Watch the side edges for returning fire."
const ANTIPODAL_STORM := "Watch both ends for returning fire."
const PRIORITY_EVENTS := ["damage", "damage-debt", "debt-paid", "fold", "unfold", "klein-frame-turn",
	"echo-captured", "echo-released", "echo-ward", "evolution-chosen"]

enum Mode { CURRENT, CUE, ASSISTED }

static func mode_from(value: String) -> Mode:
	match value:
		"b": return Mode.CUE
		"b-assisted": return Mode.ASSISTED
	return Mode.CURRENT

static func text_for(state: Dictionary, mode: Mode) -> String:
	if mode == Mode.CURRENT or state.get("phase") != "running" or state.get("countdown", 0) > 0:
		return ""
	var campaign: Dictionary = state.campaign
	var wave: Dictionary = campaign.get("currentWave", {})
	if wave.get("kind") != "combat":
		return ""
	var seam_gap: bool = campaign.index == 12 and wave.get("id") == "sg-false-gap" and View.is_surface(state)
	var antipodal: bool = mode == Mode.ASSISTED and campaign.index == 23 and wave.get("id") == "antipodal-storm-third" \
		and state.chapter.get("projectiveSurface", false)
	if not (seam_gap or antipodal) or _recent_priority_event(state):
		return ""
	if _has_visible_fire(state, seam_gap):
		return SEAM_GAP if seam_gap else ANTIPODAL_STORM
	return ""

static func _has_visible_fire(state: Dictionary, side_return: bool) -> bool:
	var sources := {}
	for enemy: Dictionary in state.enemies:
		if not enemy.get("waveActive", false) or enemy.stage > state.stage:
			continue
		sources[enemy.id] = true
		var warning: Variant = enemy.get("telegraph")
		if warning is Dictionary and _matches(warning, "patternKey", side_return) \
			and enemy.get("routeActive", false) and enemy.hp > 0 \
			and not enemy.get("escaped", false) and View.can_prepare(state, enemy):
			return true
	for shot: Dictionary in state.enemyShots:
		if sources.has(shot.get("sourceId")) and not shot.get("dead", false) \
			and _matches(shot, "pattern", side_return) and View.in_shot_view(state, shot):
			return true
	return false

static func _matches(item: Dictionary, pattern_key: String, side_return: bool) -> bool:
	return item.get(pattern_key) == "return" if side_return else item.get("geometryRule") == "projective"

static func _recent_priority_event(state: Dictionary) -> bool:
	var events: Array = state.events
	for index in range(events.size() - 1, -1, -1):
		var event: Dictionary = events[index]
		if event.type == "chapter-start" or state.time - float(event.time) > 1.0:
			break
		if event.type in PRIORITY_EVENTS:
			return true
	return false
