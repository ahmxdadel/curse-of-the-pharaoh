# ======================================================================
# THE PRIEST'S WEAPON. A roll of bandage that flies straight and slows the player.
# ======================================================================

extends Area3D
## A roll of bandage thrown by a mummy priest. It slows the player. The sword can cut it.

const SPEED := 6.0

var way := Vector3.FORWARD
var life := 2.5

# WHAT: Builds the bandage: how it looks, and its round touch zone.
# WHEN: Once, when a priest throws it.
# HOW:  It joins the "hittable" group, so the player can cut it with the sword.
func _ready() -> void:
	add_to_group("hittable")
	Art.part(self, Art.cylinder(0.2, 0.2, 0.3), Art.stone(Color(0.9, 0.85, 0.65)), Vector3.ZERO, Vector3(0, 0, 90))
	Art.part(self, Art.box(Vector3(0.12, 0.03, 0.8)), Art.plain(Color(0.9, 0.85, 0.65)), Vector3(0, 0.15, -0.4))
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.25
	add_child(shape)
	body_entered.connect(_on_body_entered)

# WHAT: Flies forward while spinning, and disappears after 2.5 seconds.
# WHEN: 60 times per second.
func _physics_process(delta: float) -> void:
	position += way * SPEED * delta
	rotate_y(delta * 12)
	life -= delta
	if life <= 0:
		queue_free()

# WHAT: If it hits the player, slow the player for 2 seconds. Whatever it hits, it breaks.
func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.slow(2.0)
	_break()

# WHAT: The sword cut it, so it breaks.
# HOW:  It has the same name as the mummy's function, so the sword can call take_hit
#       without knowing what it hit. The _ in the names means "I do not use this value".
func take_hit(_damage: int, _from: Vector3) -> void:
	_break()

# WHAT: A small puff of cloth, then the bandage is deleted.
func _break() -> void:
	Art.burst(get_parent(), position, Color(0.9, 0.85, 0.65), 12)
	queue_free()
