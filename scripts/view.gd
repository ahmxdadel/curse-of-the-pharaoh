# ======================================================================
# THE CAMERA. Follows the player, and can turn, zoom and shake.
# This node is an invisible point at the player. The real camera sits behind it,
# so turning the point swings the camera around the player.
# Follow, turn and zoom come from Kenney's kit. Mouse turning and shake were added.
# ======================================================================

extends Node3D

@export_group("Properties")
@export var target: Node

@export_group("Zoom")
@export var zoom_minimum = 16
@export var zoom_maximum = 4
@export var zoom_speed = 10

@export_group("Rotation")
@export var rotation_speed = 120

var camera_rotation:Vector3
var zoom = 12

@onready var camera = $Camera

# WHAT: Remembers the starting angle of the camera.
# WHEN: Once, at the start.
func _ready():
	
	camera_rotation = rotation_degrees # Initial rotation
	
	pass

# WHAT: Moves the camera smoothly to where it should be.
# WHEN: 60 times per second.
# HOW:  lerp goes part of the way each time, so the camera glides after the player and never jumps.
func _physics_process(delta):
	
	# Set position and rotation to targets
	
	self.position = self.position.lerp(target.position, delta * 4)
	rotation_degrees = rotation_degrees.lerp(camera_rotation, delta * 6)
	
	camera.position = camera.position.lerp(Vector3(0, 0, zoom), 8 * delta)
	
	handle_input(delta)

# Handle input

# WHAT: Turns the camera with the arrow keys and zooms with + and -.
# WHEN: Every physics step.
# HOW:  clamp keeps the angle between -80 and -10, so the camera cannot go under the floor,
#       and keeps the zoom distance between 4 and 16.
func handle_input(delta):
	
	# Rotation
	
	var input := Vector3.ZERO
	
	input.y = Input.get_axis("camera_left", "camera_right")
	input.x = Input.get_axis("camera_up", "camera_down")
	
	camera_rotation += input.limit_length(1.0) * rotation_speed * delta
	camera_rotation.x = clamp(camera_rotation.x, -80, -10)
	
	# Zooming
	
	zoom += Input.get_axis("zoom_in", "zoom_out") * zoom_speed * delta
	zoom = clamp(zoom, zoom_maximum, zoom_minimum)

# Hold the right mouse button to turn the camera
# WHAT: Turns the camera with the mouse while the right button is held.
# WHEN: Godot calls it when there is input that the menus did not use.
func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		camera_rotation.y -= event.relative.x * 0.3
		camera_rotation.x = clamp(camera_rotation.x - event.relative.y * 0.3, -80, -10)

# Camera shake: random offsets that fade out
var shake_power = 0.0

# WHAT: Puts the camera at the start of a level.
# WHEN: level.gd calls it when a level is built.
# HOW:  Normal levels: look down from above. Last level: look low, so we can see the big pyramid.
func start_at(place: Vector3, low: bool):
	position = place
	camera_rotation = Vector3(-10 if low else -48, 0, 0)
	rotation_degrees = camera_rotation
	zoom = 12
	camera.position.z = zoom
	set_physics_process(true)  # the final scene turns it off
	reset_physics_interpolation()

# WHAT: Starts a camera shake. A bigger number is a stronger shake.
# WHEN: The sword hits something (0.15) or the player is hurt (0.4).
func shake(power):
	shake_power = power

# WHAT: Does the shaking, and makes it fade out.
# WHEN: Every frame.
# HOW:  Move the picture by a small random amount. shake_power goes down to 0, so the shake stops.
func _process(delta):
	shake_power = move_toward(shake_power, 0.0, delta)
	$Camera.h_offset = randf_range(-1, 1) * shake_power
	$Camera.v_offset = randf_range(-1, 1) * shake_power
