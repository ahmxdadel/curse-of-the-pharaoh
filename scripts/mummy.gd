# ======================================================================
# THE ENEMY. This is the enemy AI.
# The mummy is always in exactly ONE state (like a mood), and each state has its own behaviour.
#   BURIED  hidden in the sand       RISING  climbing out
#   WALK    patrolling               CHASE   going after the player
#   WINDUP  arms up, a warning       LUNGE   the attack
#   STUNNED pushed back by a hit     DOWN    on the floor, but it can get up again
# ======================================================================

extends Area3D
## The undead enemy. It is a state machine: at every moment it is in exactly one State.
## Four kinds use this script: a walker, an ambusher (starts buried), a priest (throws bandages)
## and a giant (bigger, stronger, carries the key).

signal destroyed(place: Vector3)

enum State { BURIED, RISING, WALK, CHASE, WINDUP, LUNGE, STUNNED, DOWN }

const Bandage := preload("res://scripts/bandage.gd")
const SIGHT := 6.5
const WALK_SPEED := 1.4
const CHASE_SPEED := 2.7
const LUNGE_SPEED := 7.0
const HEALTH := 4

var player: CharacterBody3D
var axis := Vector3.RIGHT
var buried := false
var priest := false
var giant := false
var size := 1.0  # the giant is 1.7 times bigger

var state := State.WALK
var timer := 0.0     # time left in the current state
var cooldown := 0.0  # time until the next attack
var health := HEALTH
var home: Vector3
var direction := 1.0
var push := Vector3.ZERO  # direction of a lunge or a knockback
var time := randf() * 6.0
var model: Node3D
var body: Node3D

# WHAT: Builds the mummy: its body, its touch zone, and its first state.
# WHEN: Once, when the mummy is created.
# HOW:  The group "hittable" is how the player's sword finds it.
#       The giant is the same mummy, only bigger and with more health.
func _ready() -> void:
	add_to_group("hittable")
	home = position
	model = Art.mummy(priest)
	if giant:
		size = 1.7
		health = 10
	model.scale = Vector3.ONE * size
	body = model.get_node("Body")
	add_child(model)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.35 * size
	shape.shape.height = 1.4 * size
	shape.position.y = 0.7 * size
	add_child(shape)
	body_entered.connect(_on_body_entered)
	if buried:
		state = State.BURIED
		model.visible = false

# WHAT: Switches to another state and sets how long it lasts.
# WHEN: Every time the mummy changes its behaviour.
func change(new_state: State, seconds := 0.0) -> void:
	state = new_state
	timer = seconds

# WHAT: The brain. It looks at the current state and decides what to do.
# WHEN: 60 times per second.
# HOW:  1. Count down the timers.
#       2. Measure how far away the player is, and in which direction.
#       3. "match state" runs only the part for the current state.
#       4. Keep away from other mummies, and animate the body.
func _physics_process(delta: float) -> void:
	time += delta
	timer -= delta
	cooldown -= delta
	var to_player := player.global_position - global_position
	var same_height := absf(to_player.y) < 2.0
	to_player.y = 0
	var distance := to_player.length()
	var toward := to_player.normalized()
	match state:
		# Wait under the sand. Come out when the player is near.
		State.BURIED:
			if distance < 3.5 and same_height:
				_rise()
		# Cannot act until the timer ends. If stunned, slide backward, slower and slower.
		State.RISING, State.STUNNED:
			if state == State.STUNNED:
				_step(push, 4.0 * maxf(timer, 0.0) / 0.35, delta)
			if timer <= 0:
				change(State.CHASE)
		# Walk up to 3 units from home, then turn around. Also turn at walls and pits. If the player is seen: chase.
		State.WALK:
			var too_far := (position - home).dot(axis) * direction > 3.0
			if too_far or not _step(axis * direction, WALK_SPEED, delta):
				direction = -direction
			_face(axis * direction, delta)
			if distance < SIGHT and same_height:
				Audio.play("res://sounds/growl.wav")
				change(State.CHASE)
		# Too far away: give up. Close and ready: attack. A priest backs away instead, to throw from a distance.
		State.CHASE:
			_face(toward, delta)
			if distance > SIGHT * 1.5 or not same_height:
				home = position
				change(State.WALK)
			elif cooldown <= 0 and (priest or distance < 1.8 * size):
				change(State.WINDUP, 0.45)
			elif priest and distance < 3.5:
				_step(-toward, WALK_SPEED, delta)
			elif not priest and distance > 0.9:
				_step(toward, CHASE_SPEED, delta)
		State.WINDUP:  # arms go up: this is the player's warning
			_face(toward, delta)
			if timer <= 0:
				push = toward
				if priest:
					_throw()
				else:
					change(State.LUNGE, 0.25)
		# Jump forward fast for 0.25 s. Touching the player now hurts.
		State.LUNGE:
			_step(push, LUNGE_SPEED, delta)
			if distance < 0.85 * size and absf(player.global_position.y - global_position.y) < 1.0:
				player.hurt(global_position)
			if timer <= 0:
				cooldown = 1.1
				change(State.CHASE)
		# On the floor for 4 s. If nobody hits it again, it gets up.
		State.DOWN:
			if timer <= 0:
				_stand_up()
	_keep_apart(delta)
	_animate(delta)

# WHAT: Takes one small step, but only if there is floor there.
#       Returns true if it moved, false if it is stuck.
# HOW:  It tries three directions: straight, only sideways, only forward/back.
#       So it slides along a wall and does not get stuck on it.
func _step(way: Vector3, speed: float, delta: float) -> bool:
	for option in [way, Vector3(way.x, 0, 0), Vector3(0, 0, way.z)]:
		if option.length() > 0.1 and _can_stand(position + option.normalized() * 0.45):
			position += option * speed * delta
			return true
	return false

# WHAT: Asks "is there floor at this place?" This is why mummies do not fall into pits.
# HOW:  Shoot an invisible ray from above, straight down.
#       Hits nothing = pit. Hits something high = wall. Hits at height 0 = safe floor.
func _can_stand(place: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(place + Vector3.UP, place + Vector3.DOWN * 0.4)
	ray.hit_from_inside = true
	ray.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and absf(hit["position"].y) < 0.2

# WHAT: Stops mummies from standing inside each other.
# WHEN: Every physics step.
# HOW:  If another mummy is closer than 0.8, take a small step away from it.
#       Bandages are also "hittable", so has_method checks that the other one really is a mummy.
func _keep_apart(delta: float) -> void:
	for other in get_tree().get_nodes_in_group("hittable"):
		var gap: Vector3 = position - other.position
		gap.y = 0
		if other != self and other.has_method("_keep_apart") and gap.length() < 0.8 and state != State.DOWN:
			_step(gap.normalized(), 1.5, delta)

# WHAT: Turns the mummy smoothly to look in a direction.
# HOW:  atan2 changes a direction into an angle. lerp_angle turns toward it bit by bit.
func _face(way: Vector3, delta: float) -> void:
	model.rotation.y = lerp_angle(model.rotation.y, atan2(way.x, way.z), minf(delta * 8, 1))

# WHAT: Moves the arms, legs, head and body. There are no animation files, it is all maths.
# WHEN: Every physics step.
# HOW:  1. Each state chooses a pose: leg swing (stride), arm angle (arms), body lean (lean).
#       2. sin() swings the legs back and forth, one leg opposite to the other.
#       3. lerpf moves to the new pose smoothly.
func _animate(delta: float) -> void:
	var stride := 0.0
	var arms := 0.0
	var lean := 0.0
	match state:
		# Walk up to 3 units from home, then turn around. Also turn at walls and pits. If the player is seen: chase.
		State.WALK:
			stride = 0.5
			arms = 0.3
		# Too far away: give up. Close and ready: attack. A priest backs away instead, to throw from a distance.
		State.CHASE:
			stride = 0.9
			arms = -1.5
			lean = 0.2
		State.WINDUP:
			arms = -2.8
			lean = -0.35
		# Jump forward fast for 0.25 s. Touching the player now hurts.
		State.LUNGE:
			arms = -1.4
			lean = 0.6
		State.STUNNED:
			arms = 0.6
			lean = -0.5
		# On the floor for 4 s. If nobody hits it again, it gets up.
		State.DOWN:
			lean = -PI / 2
			body.position.x = sin(time * 50) * 0.05 if timer < 1.2 else 0.0  # shakes before it rises
	var swing := sin(time * (6.0 if state == State.WALK else 11.0)) * stride
	var blend := minf(delta * 12, 1)
	body.rotation.x = lerpf(body.rotation.x, lean, blend)
	body.rotation.z = lerpf(body.rotation.z, swing * 0.15, blend)
	body.position.y = 0.25 if state == State.DOWN else absf(swing) * 0.06
	body.get_node("LegL").rotation.x = swing
	body.get_node("LegR").rotation.x = -swing
	for arm in ["ArmL", "ArmR"]:
		var side := 1.0 if arm == "ArmL" else -1.0
		var limb: Node3D = body.get_node(arm)
		limb.rotation.x = lerpf(limb.rotation.x, arms + sin(time * 5 + side) * 0.15, blend)
	body.get_node("Head").rotation.z = sin(time * 3) * 0.2
	body.get_node("Head").rotation.y = sin(time * 1.7) * 0.25
	body.get_node("Tail").rotation.x = 0.5 + sin(time * 9) * 0.35

# WHAT: The buried mummy climbs out of the sand, with dust and a growl.
# WHEN: The player comes closer than 3.5 units.
func _rise() -> void:
	change(State.RISING, 0.8)
	model.visible = true
	model.position.y = -1.5
	create_tween().tween_property(model, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Art.burst(get_parent(), position, Color(0.85, 0.65, 0.35), 30)
	Audio.play("res://sounds/growl.wav")

# WHAT: The priest throws a bandage at the player.
# WHEN: At the end of the priest's WINDUP (a normal mummy lunges instead).
# HOW:  Create a bandage in front of the priest, tell it which way to fly, then wait 2.4 s.
func _throw() -> void:
	var bandage := Bandage.new()
	bandage.position = position + push * 0.6 + Vector3(0, 0.8, 0)
	bandage.way = push
	get_parent().add_child(bandage)
	Audio.play("res://sounds/slash.wav")
	cooldown = 2.4
	change(State.CHASE)

# WHAT: The mummy gets hit.
# WHEN: Called by the player's sword, and by a jump on the head.
# HOW:  1. Under the sand: cannot be hit.
#       2. Already on the floor: destroyed for good.
#       3. Otherwise lose health. A weak hit (1) does not stop an attack that has already started.
#       4. No health left: fall down for 4 s. Still some health: pushed back for a moment.
func take_hit(damage: int, from: Vector3) -> void:
	if state == State.BURIED or state == State.RISING:
		return
	Audio.play("res://sounds/hit.wav")
	Art.burst(get_parent(), position + Vector3(0, 0.8, 0), Color(0.9, 0.85, 0.65), 10)
	if state == State.DOWN:
		_destroy()
		return
	_flash()
	health -= damage
	var attacking := state == State.WINDUP or state == State.LUNGE
	if health > 0 and attacking and damage < 2:
		return  # only the spin or a jump on the head can stop an attack
	push = position - from
	push.y = 0
	push = push.normalized()
	cooldown = 0.0  # angry: it attacks as soon as it recovers
	if health <= 0:
		change(State.DOWN, 4.0)  # not dead yet: hit it again or it gets up
	else:
		change(State.STUNNED, 0.35)

# WHAT: The mummy gets up again with half health (2 of 4, or 5 of 10 for the giant).
# WHEN: 4 seconds on the floor passed and nobody finished it.
func _stand_up() -> void:
	health = 5 if giant else 2
	body.position.x = 0
	Audio.play("res://sounds/growl.wav")
	change(State.CHASE)

# WHAT: The mummy is gone for good.
# HOW:  1. Switch everything off, so it cannot hit or be hit.
#       2. Send the "destroyed" signal. level.gd gives the points.
#       3. Squash it flat, then delete it (queue_free).
func _destroy() -> void:
	remove_from_group("hittable")
	set_physics_process(false)
	set_deferred("monitoring", false)
	destroyed.emit(position)
	Art.burst(get_parent(), position + Vector3(0, 0.3, 0), Color(0.85, 0.7, 0.4), 40)
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(1.5, 0.05, 1.5), 0.3)
	tween.tween_callback(queue_free)

# WHAT: Turns the mummy white for a very short moment, so the player sees the hit.
# HOW:  Put a white layer on every body part, wait 0.08 s, take it off.
func _flash() -> void:
	var white := Art.plain(Color.WHITE, 2.0)
	var parts := body.find_children("*", "MeshInstance3D", true, false)
	for part in parts:
		part.material_overlay = white
	await get_tree().create_timer(0.08, false).timeout
	for part in parts:
		if is_instance_valid(part):
			part.material_overlay = null

# WHAT: Checks whether the player jumped on the mummy's head.
# WHEN: Something touches the mummy.
# HOW:  If the player is more than 0.8 above the mummy's feet (more for the giant), it came from above:
#       the player bounces and the mummy takes 2 damage.
#       Just touching a mummy from the side does not hurt. Only its lunge does.
func _on_body_entered(other: Node3D) -> void:
	var standing := state not in [State.BURIED, State.RISING, State.DOWN]
	if other == player and standing and other.global_position.y > global_position.y + 0.8 * size:
		player.bounce()
		take_hit(2, position)
