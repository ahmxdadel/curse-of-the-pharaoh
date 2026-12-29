# ======================================================================
# SPIKE TRAP. Down for 1.7 seconds, up for 1.3 seconds, again and again.
# ======================================================================

extends Area3D
## Spikes that stay down for a while, then shoot up.

const PERIOD := 3.0
const UP_TIME := 1.3

var time := 0.0
var spikes := Node3D.new()

# WHAT: Builds 9 metal spikes (3 x 3) and the zone that hurts.
# WHEN: Once, when the trap is created.
func _ready() -> void:
	var metal := Art.plain(Color(0.75, 0.75, 0.8))
	for x in [-0.55, 0.0, 0.55]:
		for z in [-0.55, 0.0, 0.55]:
			Art.part(spikes, Art.cylinder(0.0, 0.14, 0.7, 6), metal, Vector3(x, 0.35, z))
	add_child(spikes)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.6, 0.4, 1.6)
	shape.position.y = 0.25
	add_child(shape)

# WHAT: Answers one question: are the spikes up right now?
# HOW:  fmod is the remainder of a division, so the clock goes 0 to 3 and starts again.
#       In the last 1.3 seconds of each round the spikes are up.
func is_up() -> bool:
	return fmod(time, PERIOD) > PERIOD - UP_TIME

# WHAT: Moves the spikes and hurts the player who stands on them.
# WHEN: 60 times per second.
# HOW:  Three heights: hidden (-0.75), a small warning peek (-0.55), fully up (0).
#       The peek comes 0.4 s before the spikes, so the player has a fair chance.
func _physics_process(delta: float) -> void:
	time += delta
	# A small peek just before rising warns the player
	var height := 0.0 if is_up() else (-0.55 if fmod(time, PERIOD) > PERIOD - UP_TIME - 0.4 else -0.75)
	spikes.position.y = move_toward(spikes.position.y, height, delta * 6)
	if is_up():
		for body in get_overlapping_bodies():
			if body.is_in_group("player"):
				body.hurt(global_position)
