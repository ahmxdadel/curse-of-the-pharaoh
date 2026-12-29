# ======================================================================
# THE PLAYER. Walking, jumping, dashing, the sword, and getting hurt.
# The base (walk, jump, animations) comes from Kenney's 3D platformer kit.
# Dash, sword, damage and the endings were added for this game.
#
# IMPORTANT: "gravity" here is the player's FALLING SPEED, not a constant.
# Positive = falling down, negative = going up. That is why a jump sets it to a minus number.
# ======================================================================

extends CharacterBody3D

signal died
signal fell

@export_subgroup("Components")
@export var view: Node3D

@export_subgroup("Properties")
@export var movement_speed = 250
@export var jump_strength = 7

var movement_velocity: Vector3
var rotation_direction: float
var gravity = 0

var previously_floored = false

var jump_single = true
var jump_double = true

# Dash and damage
const DASH_SPEED = 11.0
const DASH_TIME = 0.18
const DASH_COOLDOWN = 0.8
const SAFE_TIME = 1.5 # no damage for this long after being hit
var dash_left = 0.0
var dash_wait = 0.0
var safe_left = 0.0

# Sword: two swings, then a spin that hits everything around
const ATTACK_TIME = 0.22
const SPIN_TIME = 0.4
const REACH = 2.0
var attack_left = 0.0
var combo = 0
var combo_left = 0.0 # time to press again and continue the combo
var slow_left = 0.0 # wrapped in bandages
var sword_pivot = Node3D.new()
var wraps = Node3D.new()

@onready var particles_trail = $ParticlesTrail
@onready var sound_footsteps = $SoundFootsteps
@onready var model = $Character
@onready var animation = $Character/AnimationPlayer

# WHAT: Dresses the character: explorer hat, sword, and the bandage rings that are hidden at first.
# WHEN: Once, when the player is created.
# HOW:  The sword hangs on an invisible point in the middle of the body (sword_pivot).
#       Turning that point swings the sword around the player.
func _ready():
	# Explorer hat, built from two cylinders
	var felt = Art.plain(Color(0.45, 0.27, 0.1))
	Art.part(model, Art.cylinder(0.42, 0.42, 0.05), felt, Vector3(0, 0.98, 0))
	Art.part(model, Art.cylinder(0.2, 0.26, 0.22), felt, Vector3(0, 1.1, 0))
	# The sword turns around a pivot in the middle of the body
	var sword = Art.khopesh()
	sword.position = Vector3(0, 0, 0.5)
	sword_pivot.position.y = 0.4
	sword_pivot.add_child(sword)
	model.add_child(sword_pivot)
	rest_sword()
	# Bandage rings, only visible while slowed
	for height in [0.3, 0.5, 0.7]:
		Art.part(wraps, Art.cylinder(0.36, 0.36, 0.08), Art.plain(Color(0.9, 0.85, 0.65)), Vector3(0, height, 0), Vector3(8, 0, 6))
	model.add_child(wraps)

# Functions

# WHAT: The heartbeat of the player. It runs every other function in the right order.
# WHEN: 60 times per second.
# HOW:  1. Read the keys and apply gravity.
#       2. Work out the speed, then let the dash or the attack change it.
#       3. move_and_slide() really moves the body and stops it at walls.
#       4. Turn to face the walking direction.
#       5. If the player fell below -6, lose a life and go back to the checkpoint.
#       6. Squash the body a little when it lands.
func _physics_process(delta):

	# Handle functions

	handle_controls(delta)
	handle_gravity(delta)

	handle_effects(delta)

	# Movement

	var applied_velocity: Vector3

	# lerp = move part of the way to the target. The player speeds up and slows down smoothly.
	applied_velocity = velocity.lerp(movement_velocity, delta * 10)
	# gravity counts downward but y counts upward, so the sign is flipped.
	applied_velocity.y = -gravity

	velocity = applied_velocity
	handle_dash(delta)
	handle_attack(delta)
	move_and_slide()

	# Rotation

	if attack_left <= 0 and Vector2(velocity.z, velocity.x).length() > 0:
		rotation_direction = Vector2(velocity.z, velocity.x).angle()

	rotation.y = lerp_angle(rotation.y, rotation_direction, delta * 10)

	# Falling/respawning

	if position.y < -6:
		take_damage()
		fell.emit()

	# Animation for scale (jumping and landing)

	model.scale = model.scale.lerp(Vector3(1, 1, 1), delta * 10)

	# Animation when landing

	if is_on_floor() and gravity > 2 and !previously_floored:
		model.scale = Vector3(1.25, 0.75, 1.25)
		Audio.play("res://sounds/land.ogg")

	previously_floored = is_on_floor()

# Handle animation(s)

# WHAT: Chooses the right animation (idle, walk, jump), the footstep sound and the dust trail.
# WHEN: Every physics step.
# HOW:  speed_factor is about 1 at full speed. The faster the player moves,
#       the faster the walk animation and the footsteps play.
func handle_effects(delta):

	particles_trail.emitting = false
	sound_footsteps.stream_paused = true

	if is_on_floor():
		var horizontal_velocity = Vector2(velocity.x, velocity.z)
		var speed_factor = horizontal_velocity.length() / movement_speed / delta
		if speed_factor > 0.05:
			if animation.current_animation != "walk":
				animation.play("walk", 0.1)

			if speed_factor > 0.3:
				sound_footsteps.stream_paused = false
				sound_footsteps.pitch_scale = speed_factor

			if speed_factor > 0.75:
				particles_trail.emitting = true

		elif animation.current_animation != "idle":
			animation.play("idle", 0.1)
			
		if animation.current_animation == "walk":
			animation.speed_scale = speed_factor
		else:
			animation.speed_scale = 1.0
			
	elif animation.current_animation != "jump":
		animation.play("jump", 0.1)

# Handle movement input

# WHAT: Reads WASD and the jump key.
# WHEN: Every physics step.
# HOW:  1. get_axis gives -1, 0 or 1 for each pair of keys.
#       2. Turn the direction with the camera, so "forward" is always away from the camera.
#       3. normalized() makes diagonal walking the same speed as straight walking.
#       4. If wrapped in bandages, move at only 40% speed.
func handle_controls(delta):

	# Movement

	var input := Vector3.ZERO

	input.x = Input.get_axis("move_left", "move_right")
	input.z = Input.get_axis("move_forward", "move_back")

	input = input.rotated(Vector3.UP, view.rotation.y)

	if input.length() > 1:
		input = input.normalized()

	movement_velocity = input * movement_speed * delta
	if slow_left > 0:
		movement_velocity *= 0.4

	# Jumping

	if Input.is_action_just_pressed("jump"):

		if jump_single or jump_double:
			jump()

# Handle gravity

# WHAT: Makes the player fall faster and faster, and stops the fall on the floor.
# WHEN: Every physics step.
# HOW:  The falling speed grows by 25 every second. On the floor it goes back to 0
#       and the first jump becomes available again.
func handle_gravity(delta):

	gravity += 25 * delta

	if gravity > 0 and is_on_floor():

		jump_single = true
		gravity = 0

# Jumping

# WHAT: Makes the player jump. It can be used twice before landing (double jump).
# WHEN: The jump key is pressed and at least one jump is left.
# HOW:  A negative gravity sends the player up.
#       First jump:  use up jump_single and allow the second one.
#       Second jump: use up jump_double, so there is no third jump.
func jump():

	Audio.play("res://sounds/jump.ogg")

	gravity = -jump_strength

	model.scale = Vector3(0.5, 1.5, 0.5)

	if jump_single:
		jump_single = false;
		jump_double = true;
	else:
		jump_double = false;

# Dash: a short burst forward that also holds you in the air

# WHAT: A short, fast burst forward. Also makes the player blink after being hurt.
# WHEN: Every physics step. The dash itself starts when Shift is pressed.
# HOW:  These variables are countdown timers: delta is taken away until they reach 0.
#       The dash lasts 0.18 s and is ready again 0.8 s after it started.
#       Gravity is 0 during the dash, so the player flies straight over gaps.
#       The dash is blocked while wrapped in bandages.
func handle_dash(delta):
	dash_wait -= delta
	safe_left -= delta
	model.visible = safe_left <= 0 or int(safe_left * 10) % 2 == 0 # blink when hurt
	if Input.is_action_just_pressed("dash") and dash_wait <= 0 and slow_left <= 0:
		dash_left = DASH_TIME
		dash_wait = DASH_COOLDOWN
		model.scale = Vector3(0.7, 0.7, 1.6)
		Audio.play("res://sounds/jump.ogg")
	if dash_left > 0:
		dash_left -= delta
		# transform.basis.z is the direction the player is facing.
		velocity = transform.basis.z * DASH_SPEED
		gravity = 0

# Sword

# WHAT: Counts down the sword timers and starts an attack when the button is pressed.
# WHEN: Every physics step.
# HOW:  A new attack cannot start until the last swing has finished (attack_left <= 0).
func handle_attack(delta):
	attack_left -= delta
	combo_left -= delta
	slow_left -= delta
	wraps.visible = slow_left > 0
	if Input.is_action_just_pressed("attack") and attack_left <= 0:
		attack()

# WHAT: One sword attack. Two normal swings, then the third press is a spin.
# WHEN: handle_attack calls it when the attack button is pressed.
# HOW:  1. Which hit of the combo is this: 1, 2 or 3?
#       2. Turn toward the closest enemy, so aiming is easy.
#       3. Check every enemy: is it close enough AND in front? The spin hits all around.
#       4. Damage it: 1 for a swing, 2 for a spin. Shake the camera if something was hit.
func attack():
	# Counts 1, 2, 3, 1, 2, 3... If the player waited too long, start again from 1.
	combo = combo % 3 + 1 if combo_left > 0 else 1
	var spin = combo == 3
	attack_left = SPIN_TIME if spin else ATTACK_TIME
	combo_left = attack_left + 0.5
	Audio.play("res://sounds/slash.wav")

	# Turn toward the closest enemy, so the player does not need perfect aim
	var closest = REACH + 0.6
	for enemy in get_tree().get_nodes_in_group("hittable"):
		var way = enemy.global_position - global_position
		if way.length() < closest:
			closest = way.length()
			rotation_direction = atan2(way.x, way.z)
	rotation.y = rotation_direction
	velocity = transform.basis.z * 3 # small step into the swing

	animate_sword(spin)

	var hit_something = false
	for enemy in get_tree().get_nodes_in_group("hittable"):
		var way = enemy.global_position - global_position
		# dot() compares two directions: 1 = straight ahead, 0 = to the side, -1 = behind.
		var in_front = spin or transform.basis.z.dot(way.normalized()) > 0.2
		if way.length() < REACH and in_front:
			enemy.take_hit(2 if spin else 1, global_position)
			hit_something = true
	if hit_something:
		view.shake(0.15)

# WHAT: Only the LOOK of the attack: the sword movement and the glowing curve in the air.
# WHEN: attack() calls it. It does no damage.
# HOW:  A Tween changes a value smoothly over time. Spin = the whole body turns once.
#       Normal swing = the sword goes from one side to the other. TAU is a full circle (360 degrees).
func animate_sword(spin):
	var slash = Art.slash(PI if spin else 1.7)
	slash.position.y = 0.45
	add_child(slash)
	var fade = slash.create_tween()
	fade.tween_property(slash.material_override, "albedo_color:a", 0.0, attack_left).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fade.tween_callback(slash.queue_free)

	sword_pivot.rotation = Vector3.ZERO
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if spin:
		model.rotation.y = 0
		tween.tween_property(model, "rotation:y", TAU, SPIN_TIME)
		tween.tween_callback(func(): model.rotation.y = 0)
	else:
		var side = -1.9 if combo == 1 else 1.9
		sword_pivot.rotation.y = side
		tween.tween_property(sword_pivot, "rotation:y", -side, ATTACK_TIME)
	tween.tween_interval(0.12)
	tween.tween_callback(func(): if attack_left <= 0: rest_sword())

# WHAT: Puts the sword back in its resting position.
func rest_sword():
	sword_pivot.rotation = Vector3(-0.5, -1.1, 0)

# WHAT: Makes the player slow for some seconds.
# WHEN: A priest's bandage hits the player (bandage.gd calls it).
func slow(seconds):
	slow_left = seconds
	Audio.play("res://sounds/hit.wav")

# Endings: the player stops obeying the controls and a tween takes over

# WHAT: The death animation: spin twice, then fall on the back.
# WHEN: level.gd calls it when no lives are left.
# HOW:  First it switches off the controls. "await" waits until the animation has finished.
func play_death():
	set_physics_process(false)
	model.visible = true
	animation.play("idle")
	var tween = create_tween()
	tween.tween_property(model, "rotation:y", TAU * 2, 0.6)
	tween.tween_property(model, "rotation:x", -PI / 2, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(model, "position:y", 0.3, 0.35)
	tween.tween_interval(0.5)
	await tween.finished

# WHAT: The level-finished animation: float up, spin, and shrink into the portal.
# WHEN: level.gd calls it when the player enters the exit.
func play_exit():
	set_physics_process(false)
	model.visible = true
	animation.play("jump")
	Audio.play("res://sounds/coin.ogg")
	var tween = create_tween()
	tween.tween_property(model, "position:y", 1.2, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(model, "rotation:y", TAU * 3, 1.0)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.35)
	await tween.finished

# WHAT: Makes the player normal again: standing up, full size, timers at 0, controls on, visible.
# WHEN: A new level is built. It undoes what play_death and play_exit did.
func reset_pose():
	model.transform = Transform3D.IDENTITY
	show()
	attack_left = 0
	slow_left = 0
	safe_left = 0
	rest_sword()
	set_physics_process(true)

# Damage

# WHAT: An enemy or trap hits the player: lose a life and get pushed away.
# WHEN: Called by a mummy's lunge, spikes, the sand, and a wrong riddle answer.
# HOW:  If the player was hit less than 1.5 s ago, ignore it. This stops spikes from
#       taking all the lives in one second.
#       away = my position - the enemy's position, which is the direction away from the enemy.
func hurt(from: Vector3):
	if safe_left > 0 or not is_physics_processing():
		return
	take_damage()
	var away = global_position - from
	away.y = 0
	velocity = away.normalized() * 8
	gravity = -4

# WHAT: Really removes one life. If it was the last one, tell the game the player died.
# WHEN: From hurt(), and directly when falling into a pit (so a fall always costs a life).
# HOW:  died.emit() sends a signal. level.gd is listening and shows the game over screen.
func take_damage():
	if Game.health <= 0:
		return
	safe_left = SAFE_TIME
	view.shake(0.4)
	Game.change_health(-1)
	Audio.play("res://sounds/break.ogg")
	if Game.health == 0:
		died.emit()

# Bounce after crushing a mummy

# WHAT: Pushes the player up after landing on a mummy's head.
# WHEN: mummy.gd calls it.
# HOW:  Same as a jump, and one more jump in the air is allowed.
func bounce():
	gravity = -jump_strength
	jump_double = true
	jump_single = false

# WHAT: Moves the player to a new place at once, with no leftover speed.
# WHEN: Coming back at a checkpoint.
# HOW:  The last line tells Godot not to draw a slide between the old and the new place.
func teleport(to: Vector3):
	position = to
	velocity = Vector3.ZERO
	movement_velocity = Vector3.ZERO
	gravity = 0
	dash_left = 0
	reset_physics_interpolation()
