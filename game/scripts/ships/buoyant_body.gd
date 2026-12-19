class_name BuoyantBody
extends RigidBody3D
## Schwimmkörper: Auftrieb über Messpunkte ("Probes") gegen Ocean.height_at().
## Basis für Ruderboot, später Schaluppe, Brigantine, Galeone, Treibgut, Fässer.
## Kentern entsteht automatisch, wenn Wasser/Ladung den Schwerpunkt verschiebt
## (geplant: Wasser im Rumpf erhöht 'flooding' -> weniger Auftrieb auf einer Seite).

@export var probes: PackedVector3Array = PackedVector3Array()
@export var draft: float = 0.25 ## Eintauchtiefe im Gleichgewicht (m)
@export var max_probe_depth: float = 1.2
@export var vertical_damping: float = 2.5
@export var water_linear_drag: float = 0.6
@export var water_angular_drag: float = 2.2
@export var keel_drag: float = 3.5 ## bremst seitliches Driften (Kiel-Effekt)

var submerged_ratio: float = 0.0
var flooding: float = 0.0 ## 0..1, Wasser im Rumpf (für Schiffskampf vorgesehen)


func _ready() -> void:
	custom_integrator = false
	can_sleep = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if probes.is_empty():
		return
	var dt := state.step
	var xf := state.transform
	var n := probes.size()
	var g := 9.81
	var k := mass * g / (n * draft) * (1.0 - flooding * 0.85)
	var count := 0
	for p in probes:
		var wp := xf * p
		var water := Ocean.height_at(wp.x, wp.z)
		var depth := water - wp.y
		if depth <= 0.0:
			continue
		count += 1
		var offset := wp - xf.origin
		var v := state.get_velocity_at_local_position(offset)
		var f := k * minf(depth, max_probe_depth) - v.y * vertical_damping * mass / n
		state.apply_force(Vector3.UP * maxf(f, 0.0), offset)

	submerged_ratio = float(count) / n
	if count > 0:
		var r := submerged_ratio
		var lv := state.linear_velocity
		var local := xf.basis.inverse() * lv
		local.x *= maxf(0.0, 1.0 - keel_drag * r * dt)
		local.z *= maxf(0.0, 1.0 - water_linear_drag * r * dt * 0.3)
		lv = xf.basis * local
		lv.y *= maxf(0.0, 1.0 - water_linear_drag * r * dt)
		state.linear_velocity = lv
		state.angular_velocity *= maxf(0.0, 1.0 - water_angular_drag * r * dt)
