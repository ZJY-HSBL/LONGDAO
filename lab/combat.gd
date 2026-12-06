extends RefCounted
# Fixed attack timing and analytic swept hit region, not a mesh/animation collider.
const WINDUP = 0.23
const ACTIVE = 0.24
const RECOVERY = 0.38
const TOTAL = WINDUP + ACTIVE + RECOVERY
var elapsed: float = -1.0
var stamina: float = 100.0
var guarding: bool = false
var hp: float = 100.0
var hits: Dictionary = {}
var mounted: bool = false
var attack_origin := Vector3.ZERO
var attack_heading: float = 0.0
var attack_range: float = 1.85
var attack_damage: float = 30.0

func start_attack(origin: Vector3, heading: float, on_horse: bool = false, speed: float = 0.0) -> bool:
	if elapsed >= 0.0 or guarding or stamina < 18.0 or hp <= 0.0:
		return false
	stamina -= 18.0
	elapsed = 0.0
	hits.clear()
	mounted = on_horse
	attack_origin = origin
	attack_heading = heading
	attack_range = 2.5 if mounted else 1.85
	attack_damage = 30.0 + (clampf(absf(speed),0,8)*2.0 if mounted else 0.0)
	return true

func phase() -> String:
	if elapsed < 0.0:
		return "guard" if guarding else "ready"
	if elapsed < WINDUP:
		return "windup"
	if elapsed < WINDUP + ACTIVE:
		return "active"
	return "recovery"

func set_guard(value: bool):
	guarding = value and elapsed < 0.0 and stamina >= 8.0 and hp > 0.0

func angle_at(t: float) -> float:
	return lerpf(-1.05,1.05,clampf((t-WINDUP)/ACTIVE,0.0,1.0))

func take_hit(amount: float, incoming: Vector3, heading: float) -> float:
	var facing := Vector3(0,0,-1).rotated(Vector3.UP,heading)
	var flat := Vector3(incoming.x,0,incoming.z)
	var blocked := guarding and stamina >= 8.0 and flat.length_squared() > 0.0001 and facing.dot(flat.normalized()) >= 0.5
	if blocked:
		stamina -= 8.0
	var applied: float = amount*0.2 if blocked else amount
	hp = maxf(0.0,hp-applied)
	if stamina < 8.0 or hp <= 0.0:
		guarding = false
	return applied

func tick(delta: float, targets: Array, current_origin: Variant = null) -> Array:
	var events: Array = []
	delta = clampf(delta,0.0,0.1)
	if hp <= 0.0:
		elapsed = -1.0
		guarding = false
		return events
	if current_origin is Vector3:
		attack_origin = current_origin
	if elapsed < 0.0:
		stamina = minf(100.0,stamina+delta*(4.0 if guarding else 15.0))
		return events
	var before := elapsed
	elapsed += delta
	# Evaluate the whole angle interval crossed by this tick, not only the final sample.
	if before < WINDUP+ACTIVE and elapsed >= WINDUP:
		var a := angle_at(maxf(before,WINDUP))
		var b := angle_at(minf(elapsed,WINDUP+ACTIVE))
		var forward := Vector3(0,0,-1).rotated(Vector3.UP,attack_heading)
		for target in targets:
			var id: String = str(target["id"])
			var state = target["state"]
			if hits.has(id) or state.hp <= 0.0:
				continue
			var rel: Vector3 = target["position"]-attack_origin
			if absf(rel.y) > 1.5:
				continue
			rel.y = 0
			var distance := rel.length()
			if distance < 0.12 or distance > attack_range:
				continue
			var bearing := forward.signed_angle_to(rel.normalized(),Vector3.UP)
			if bearing < a-0.22 or bearing > b+0.22:
				continue
			hits[id] = true
			var actual: float = state.take_hit(attack_damage,-rel,float(target["heading"]))
			events.append({"id":id,"damage":actual,"blocked":actual<attack_damage})
	if elapsed >= TOTAL:
		elapsed = -1.0
	return events
