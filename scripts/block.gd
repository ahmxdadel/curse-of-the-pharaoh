# ======================================================================
# ONE STONE BLOCK. Used for floors, walls, doors, the gate, the bridge and the moving platform.
# One script does all of these, because each is a box that sometimes moves.
# ======================================================================

class_name Block
extends AnimatableBody3D
## A solid stone block. It can also crumble, move side to side, or stay hidden until raised.

var size := Vector3(2, 1, 2)
var material: Material
var crumbles := false
var travel := 0.0  # how far a moving platform goes to each side
var time := 0.0
var home: Vector3
var falling := false
var shape := CollisionShape3D.new()

# WHAT: Builds the box you see and the box you can stand on.
# WHEN: Once, when the block is created.
# HOW:  A crumbling block also gets a thin invisible sensor on top, to feel the player's feet.
func _ready() -> void:
	sync_to_physics = false
	home = position
	Art.part(self, Art.box(size), material, Vector3.ZERO)
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	add_child(shape)
	if crumbles:
		var detector := Area3D.new()
		var detector_shape := CollisionShape3D.new()
		detector_shape.shape = BoxShape3D.new()
		detector_shape.shape.size = Vector3(1.6, 0.3, 1.6)
		detector_shape.position.y = size.y / 2 + 0.15
		detector.add_child(detector_shape)
		detector.body_entered.connect(_on_stepped)
		add_child(detector)

# WHAT: Moves the platform left and right. Normal blocks have travel = 0, so they stay still.
# WHEN: 60 times per second.
# HOW:  sin() goes smoothly between -1 and 1, so the platform slows down at each end.
func _physics_process(delta: float) -> void:
	if travel > 0:
		time += delta
		position.x = home.x + sin(time * 0.9) * travel

# WHAT: The cracked stone falls after the player steps on it.
# WHEN: The sensor on top feels something.
# HOW:  A Tween plays the steps in order: sink a little (warning), wait 0.6 s, fall,
#       wait 3 s, come back. "falling" stops it from starting twice.
func _on_stepped(body: Node3D) -> void:
	if not body.is_in_group("player") or falling:
		return
	falling = true
	Audio.play("res://sounds/fall.ogg")
	var tween := create_tween()
	tween.tween_property(self, "position:y", home.y - 0.06, 0.1)  # small, so the player can still run off it
	tween.tween_interval(0.6)
	tween.tween_property(self, "position:y", home.y - 15, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(3.0)  # comes back, so the player can never get stuck
	tween.tween_property(self, "position:y", home.y, 0.4)
	tween.tween_callback(func(): falling = false)

# WHAT: Hides the bridge block deep below and makes it not solid.
# WHEN: level.gd calls it when the level is built.
func hide_until_raised() -> void:
	position.y = home.y - 8
	visible = false
	shape.disabled = true

# WHAT: The bridge block becomes visible and solid, and rises into place in 1 second.
# WHEN: The player steps on the pressure plate.
func raise() -> void:
	visible = true
	Art.burst(get_parent(), home + Vector3(0, 0.6, 0), Color(0.8, 0.65, 0.4), 15)
	shape.set_deferred("disabled", false)
	create_tween().tween_property(self, "position:y", home.y, 1.0).set_trans(Tween.TRANS_BACK)

# WHAT: The door or gate goes down into the floor, so the way is open.
# WHEN: The door is opened with the key, or Anubis opens the gate.
func sink() -> void:
	Art.burst(get_parent(), position - Vector3(0, 1.2, 0), Color(0.8, 0.65, 0.4), 30)
	Audio.play("res://sounds/break.ogg")
	var tween := create_tween()
	tween.tween_property(self, "position:y", home.y - 3.2, 1.2)
	tween.tween_callback(func(): shape.disabled = true)
