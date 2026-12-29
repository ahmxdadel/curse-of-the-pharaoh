# ======================================================================
# THE FINAL SCENE. A small film: Nadia walks into the Great Pyramid.
# The player cannot control anything here. The code moves everything step by step.
# "await" means: wait until this step is finished, then do the next line.
# ======================================================================

extends Node

# WHAT: Plays the whole final scene from start to end.
# WHEN: level.gd calls it when the player reaches the door of the pyramid.
# HOW:  1. Turn off the controls and the normal camera.
#       2. Nadia walks to the door and goes inside.
#       3. The camera goes far back, so we see the whole pyramid.
#       4. A line of light goes up to the sky, and the dead can finally rest.
func play(world: Node3D, player: CharacterBody3D, view: Node3D, door: Vector3) -> void:
	player.set_physics_process(false)
	view.set_physics_process(false)

	# Nadia walks to the door. PI is half a circle, so she looks at the pyramid.
	player.animation.play("walk")
	player.rotation.y = PI
	var walk := create_tween()
	walk.tween_property(player, "position", door, 4.0)
	walk.parallel().tween_property(view, "position", door + Vector3(0, 1, 2), 4.0)
	walk.parallel().tween_property(view.camera, "position:z", 9.0, 4.0)
	await walk.finished
	player.hide()
	Audio.play("res://sounds/break.ogg")

	# The camera moves far away
	var fly := create_tween().set_trans(Tween.TRANS_SINE)
	fly.tween_property(view, "rotation_degrees", Vector3(-1, 0, 0), 5.0)
	fly.parallel().tween_property(view.camera, "position:z", 78.0, 5.0)
	await fly.finished

	# The light rises from the top of the pyramid
	Audio.play("res://sounds/coin.ogg")
	var light := Art.light_beam(world, door)
	var rise := create_tween()
	rise.tween_property(light, "scale:y", 1.0, 2.0)

	# The mummies that were bowing become sand
	for mummy in get_tree().get_nodes_in_group("bowing"):
		Art.burst(world, mummy.global_position + Vector3(0, 0.5, 0), Color(1, 0.85, 0.5), 20)
		rise.parallel().tween_property(mummy, "scale", Vector3.ONE * 0.01, 2.0)
	rise.tween_interval(2.5)
	await rise.finished
