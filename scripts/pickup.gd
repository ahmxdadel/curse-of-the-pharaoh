# ======================================================================
# THINGS TO COLLECT. Ankh, heart scarab, key, and the Pharaoh's heart.
# One script for all four. "kind" says which one it is.
# ======================================================================

extends Area3D
## Anything collected by touching it: "relic", "heart", "key" or "curse" (the Pharaoh's heart).

signal taken(kind: String)

var kind := "relic"
var time := 0.0
var model: Node3D

# WHAT: Chooses the right model for its kind and adds a round touch zone.
# WHEN: Once, when the item is created.
func _ready() -> void:
	match kind:
		"relic": model = Art.ankh()
		"heart": model = Art.scarab()
		"key": model = Art.key()
		"curse":
			model = Node3D.new()
			Art.part(model, Art.sphere(0.4), Art.plain(Color(0.9, 0.05, 0.15), 3.0), Vector3.ZERO)
	add_child(model)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.6
	add_child(shape)
	body_entered.connect(_on_body_entered)

# WHAT: Makes the item turn and float up and down, so it is easy to notice.
# WHEN: Every frame.
func _process(delta: float) -> void:
	time += delta
	model.rotate_y(2 * delta)
	model.position.y = sin(time * 4) * 0.12

# WHAT: The player collects the item.
# WHEN: Something touches it.
# HOW:  1. If it is not the player, or it was already taken, stop.
#       2. Play a sound and send the "taken" signal. level.gd gives the reward.
#       3. Fly up, spin, shrink, and delete itself.
func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or not monitoring:
		return
	Audio.play("res://sounds/coin.ogg")
	taken.emit(kind)
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y + 1.2, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(self, "rotation:y", TAU * 2, 0.35)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.15)
	tween.tween_callback(queue_free)
