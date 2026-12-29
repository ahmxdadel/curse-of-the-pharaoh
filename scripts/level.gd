# ======================================================================
# THE DIRECTOR. Builds the level and decides what happens when things are touched.
# It turns the text map into 3D objects, then controls doors, the bridge, checkpoints,
# the exit, the sand chase and death.
# ======================================================================

extends Node3D
## The main scene: builds the current level from its text map and runs its rules.

const Levels := preload("res://scripts/levels.gd")
const Pickup := preload("res://scripts/pickup.gd")
const Mummy := preload("res://scripts/mummy.gd")
const Spikes := preload("res://scripts/spikes.gd")
const Story := preload("res://scripts/story.gd")
const TILE := 2.0

var player: CharacterBody3D
var view: Node3D
var ui: CanvasLayer
var world: Node3D
var checkpoint := Vector3.ZERO
var doors: Array[Block] = []
var bridge: Array[Block] = []
var gate: Block
var anubis_position := Vector3.INF
var torches: Array[Node3D] = []
var sand: MeshInstance3D
var portal: MeshInstance3D
var anubis: Node3D
var wind: CPUParticles3D
var environment: Environment  # sky and fog, its colours change in every level
var look: Dictionary          # the data of this level: name, colours and map
var lines: Array              # story lines that still need a gold tile
var carried_heart: Node3D     # the heart that Nadia carries in the last level
var needs_heart := false # the last level cannot be left without the Pharaoh's heart
var playing := false

# WHAT: Sets up everything that exists for the whole game: sky, player, camera, menus, music, wind.
# WHEN: Once, when the game opens. Then it builds the level and shows the title screen.
# HOW:  The two connect() lines mean "when the player says died or fell, run this function of mine".
func _ready() -> void:
	_add_sky()
	player = preload("res://objects/player.tscn").instantiate()
	player.add_to_group("player")
	view = preload("res://scripts/view.gd").new()
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 45
	camera.position.z = 12
	camera.current = true
	view.add_child(camera)
	view.target = player
	view.rotation_degrees = Vector3(-48, 0, 0)
	player.view = view
	add_child(player)
	add_child(view)
	ui = preload("res://scripts/ui.gd").new()
	ui.level_scene = self
	add_child(ui)
	player.died.connect(_on_player_died)
	player.fell.connect(respawn)
	_add_music()
	_add_wind()
	build(Game.level)
	ui.show_title()

# WHAT: Creates the sky, the light fog and the sun.
# WHEN: Once, from _ready. build() gives it new colours in every level.
# HOW:  WorldEnvironment holds the sky and fog. DirectionalLight3D is the sun and makes the shadows.
func _add_sky() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	environment.glow_enabled = true
	environment.fog_enabled = true
	environment.fog_density = 0.004
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color(1, 0.85, 0.65)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	add_child(sun)

# WHAT: Gives the sky and the fog the colours of this level.
# WHEN: Every time a level is built.
func _paint_sky(top: Color, horizon: Color) -> void:
	var sky: ProceduralSkyMaterial = environment.sky.sky_material
	sky.sky_top_color = top
	sky.sky_horizon_color = horizon
	sky.ground_horizon_color = horizon
	sky.ground_bottom_color = horizon.darkened(0.5)
	environment.fog_light_color = horizon

# WHAT: Creates sand grains blowing across the screen.
# WHEN: Once, from _ready. _process then keeps the wind around the player.
# HOW:  A particle system: 90 tiny boxes, each living 4 seconds, pushed to the right.
func _add_wind() -> void:
	wind = CPUParticles3D.new()
	wind.mesh = Art.box(Vector3(0.12, 0.02, 0.02))
	wind.material_override = Art.plain(Color(1, 0.85, 0.55), 0.3)
	wind.amount = 90
	wind.lifetime = 4.0
	wind.preprocess = 4.0
	wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind.emission_box_extents = Vector3(12, 2.5, 10)
	wind.direction = Vector3.RIGHT
	wind.spread = 12
	wind.gravity = Vector3(0, -0.15, 0)
	wind.initial_velocity_min = 1.5
	wind.initial_velocity_max = 3.5
	add_child(wind)

# WHAT: Plays the desert music in an endless loop.
# WHEN: Once, from _ready.
# HOW:  PROCESS_MODE_ALWAYS keeps the music playing even while the game is paused.
func _add_music() -> void:
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://sounds/desert_theme.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	music.stream = stream
	music.volume_db = -14
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	music.play()

# WHAT: Deletes the old level and creates a new one from its text map. The most important function here.
# WHEN: Game start, next level, restart, and back to the main menu.
# HOW:  1. Delete the old world and forget the old doors, bridge, torches and so on.
#       2. Read the map row by row, letter by letter.
#       3. Turn each letter's place in the text into a 3D position, and let _add_tile create the object.
#       4. Put the player and the camera at the start.
#       The last level ("finale") is different: it is an open desert with no pits.
func build(index: int) -> void:
	if world:
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	doors.clear()
	bridge.clear()
	torches.clear()
	gate = null
	portal = null
	anubis = null
	sand = null
	carried_heart = null
	needs_heart = false
	anubis_position = Vector3.INF
	Game.new_level()
	remove_child(player) # so the new level never sees the player at the old position
	look = Levels.DATA[index]
	lines = Story.LINES[index].duplicate()
	_paint_sky(look["sky"], look["light"])
	var map: Array = look["map"]
	assert(map.all(func(line): return line.length() == 9), "every map row must be 9 characters")
	for row in map.size():
		# Walls next to a door, gate, bridge or crumbling floor are too tall to jump over
		# "tall" is true when this row has one of those letters in it.
		var tall: bool = ["D", "G", "B", "F"].any(func(s): return map[row].contains(s))
		for column in map[row].length():
			# The last row is at z = 0, the level continues toward -z
			# column - 4 puts the middle column (number 4) at x = 0. TILE = 2 because each tile is 2 units wide.
			var spot := Vector3((column - 4) * TILE, 0, (row - map.size() + 1) * TILE)
			_add_tile(map[row][column], spot, (row + column) % 2 == 0, tall)
	if look.has("finale"):
		_build_desert(map.size() * TILE)
	else:
		Art.scenery(world, map.size() * TILE)
	if look.has("water"):
		Art.water(world, map.size() * TILE)
	player.position = checkpoint + Vector3(0, 0.5, 0)
	add_child(player)
	player.reset_pose()
	respawn()
	view.start_at(checkpoint, look.has("finale"))
	ui.update_hud()

# WHAT: Builds the open desert of the last level, with the Great Pyramid at the end of the road.
# WHEN: build() calls it, only for the level that has "finale" in its data.
# HOW:  The sand is one very big solid block, so the player can walk everywhere and never falls.
func _build_desert(length: float) -> void:
	_add_block(Vector3(0, -0.55, -length / 2), Vector3(400, 1, 400), Art.stone(Color(0.86, 0.68, 0.4), false))
	Art.scenery(world, length, -0.6)
	Art.great_pyramid(world, Vector3(0, 0, -length - 1))
	carried_heart = Art.part(world, Art.sphere(0.16), Art.plain(Color(0.9, 0.05, 0.15), 3.0), Vector3.ZERO)

# WHAT: Looks at ONE letter and creates the matching object: floor, wall, mummy, key, door...
# WHEN: build() calls it once for every letter of the map.
# HOW:  Space, ">" and "#" are handled first and then stop (return), because they need no normal floor.
#       Every other letter gets a floor block, then "match" picks what to put on top of it.
#       "dark" switches between two floor colours, which makes the chessboard look.
func _add_tile(symbol: String, spot: Vector3, dark: bool, tall: bool) -> void:
	if symbol == " ":
		return
	var floor_color: Color = look["floor"].darkened(0.08) if dark else look["floor"]
	if symbol == ">":
		var platform := _add_block(spot + Vector3(0, -0.5, TILE / 2), Vector3(2.4, 1, 3), Art.stone(Color(0.2, 0.55, 0.6)))
		platform.travel = 4.0
		platform.time = spot.z * 0.25  # so the platforms do not all move together
		return
	if symbol == "#":
		var top := 3.2 if tall else 0.5
		_add_block(spot + Vector3(0, (top - 1) / 2, 0), Vector3(2, top + 1, 2), Art.stone(look["wall"]))
		return
	var tile_color := floor_color.darkened(0.3) if symbol == "F" else floor_color
	var block := _add_block(spot + Vector3(0, -0.5, 0), Vector3(2, 1, 2), Art.stone(tile_color, symbol == "F"), symbol == "F")
	match symbol:
		"B":
			block.hide_until_raised()
			bridge.append(block)
		"S":
			checkpoint = spot
		"C":
			_add_area(spot, _on_checkpoint.bind(spot))
			Art.part(world, Art.box(Vector3(1.4, 0.06, 1.4)), Art.plain(Color(0.2, 0.9, 0.8), 0.6), spot + Vector3(0, 0.03, 0))
		"!":
			# The map is read from the far end, so the last line belongs to the first "!" we find
			_add_area(spot, _on_story_tile.bind(lines.pop_back()))
			Art.part(world, Art.box(Vector3(1.0, 0.05, 1.0)), Art.plain(Color(1, 0.8, 0.3), 0.8), spot + Vector3(0, 0.02, 0))
		"I":
			_add_block(spot + Vector3(0, 1.2, 0), Vector3(0.9, 2.4, 0.9), Art.stone(look["wall"].lightened(0.15)))
			Art.part(world, Art.box(Vector3(1.2, 0.25, 1.2)), Art.plain(Color(1, 0.76, 0.2), 0.3), spot + Vector3(0, 2.5, 0))
		"Y":
			var servant := Art.bowing_mummy()
			servant.position = spot
			servant.rotation.y = PI / 2 if spot.x < 0 else -PI / 2  # look at the road
			world.add_child(servant)
		"R":
			Game.relics_total += 1
			_add_pickup("relic", spot)
		"H": _add_pickup("heart", spot)
		"K": _add_pickup("key", spot)
		"Q":
			needs_heart = true
			_add_pickup("curse", spot)
		"M": _add_mummy(spot)
		"W": _add_mummy(spot).axis = Vector3.BACK
		"U": _add_mummy(spot, true)
		"Z": _add_mummy(spot, false, true)
		"N": _add_mummy(spot, false, false, true).destroyed.connect(_on_giant_destroyed)
		"T":
			var spikes := Spikes.new()
			spikes.position = spot
			world.add_child(spikes)
		"D":
			var door := _add_block(spot + Vector3(0, 1.5, 0), Vector3(2, 3, 0.6), Art.stone(Color(0.2, 0.5, 0.55)))
			doors.append(door)
			_add_area(spot + Vector3(0, 0, 1), _on_door_touched)
		"G":
			gate = _add_block(spot + Vector3(0, 1.5, 0), Vector3(2, 3, 0.6), Art.stone(Color(0.5, 0.15, 0.15)))
		"P":
			var plate := Art.part(world, Art.cylinder(0.7, 0.8, 0.12), Art.plain(Color(1, 0.3, 0.2), 1.0), spot + Vector3(0, 0.06, 0))
			_add_area(spot, _on_plate.bind(plate))
		"A":
			anubis_position = spot
			anubis = Art.anubis()
			anubis.position = spot
			world.add_child(anubis)
		"X":
			var ring := TorusMesh.new()
			ring.inner_radius = 1.0
			ring.outer_radius = 1.3
			ring.rings = 8
			portal = Art.part(world, ring, Art.plain(Color(0.2, 1, 0.9), 2.5), spot + Vector3(0, 1.3, 0), Vector3(90, 0, 0))
			portal.visible = not look.has("finale")  # the last level has a real door, not a portal
			_add_area(spot, _on_exit)
		"O":
			var torch := Art.torch()
			torch.position = spot
			world.add_child(torch)
			torches.append(torch)

# WHAT: Creates one solid stone block (floor, wall, door or platform) and returns it.
# WHEN: _add_tile calls it whenever it needs something solid.
func _add_block(pos: Vector3, size: Vector3, material: Material, crumbles := false) -> Block:
	var block := Block.new()
	block.position = pos
	block.size = size
	block.material = material
	block.crumbles = crumbles
	world.add_child(block)
	return block

# WHAT: Creates an invisible box that runs a function when the player walks into it.
# WHEN: Used for checkpoints, doors, the pressure plate and the exit.
# HOW:  on_player is a function passed in like a normal value. The box runs it only if the thing
#       that entered is in the "player" group.
func _add_area(pos: Vector3, on_player: Callable) -> void:
	var area := Area3D.new()
	area.position = pos + Vector3(0, 0.8, 0)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.6, 1.6, 1.6)
	area.add_child(shape)
	area.body_entered.connect(func(body): if body.is_in_group("player"): on_player.call())
	world.add_child(area)

# WHAT: Places something collectable: ankh, heart scarab, key or the Pharaoh's heart.
# HOW:  It listens to the item's "taken" signal, so _on_pickup runs when it is collected.
func _add_pickup(kind: String, spot: Vector3) -> void:
	var pickup := Pickup.new()
	pickup.kind = kind
	pickup.position = spot + Vector3(0, 0.8, 0)
	pickup.taken.connect(_on_pickup)
	world.add_child(pickup)

# WHAT: Places one mummy: normal, buried in the sand, a priest, or a giant.
# HOW:  All of them use the same script (mummy.gd). The true/false values choose the kind.
func _add_mummy(spot: Vector3, buried := false, priest := false, giant := false) -> Mummy:
	var mummy := Mummy.new()
	mummy.position = spot
	mummy.player = player
	mummy.buried = buried
	mummy.priest = priest
	mummy.giant = giant
	mummy.destroyed.connect(_on_mummy_destroyed)
	world.add_child(mummy)
	return mummy

# WHAT: Gives 250 points, and every second mummy leaves a heart scarab behind.
# WHEN: A mummy sends its "destroyed" signal.
# HOW:  % is the remainder of a division. mummies % 2 == 0 means "the count is even".
func _on_mummy_destroyed(place: Vector3) -> void:
	Game.add_score(250)
	Game.mummies += 1
	Art.popup(world, place, "+250")
	if Game.mummies % 2 == 0:  # every second mummy leaves a life
		_add_pickup.call_deferred("heart", place)

# WHAT: The giant leaves the key of the blue door on the floor.
# WHEN: The giant is destroyed (level IV).
# HOW:  call_deferred means "do it at the end of this frame", because Godot does not like
#       new touch zones while it is still checking the old ones.
func _on_giant_destroyed(place: Vector3) -> void:
	_add_pickup.call_deferred("key", place)
	ui.message("The giant falls. Something shines in the dust: a key!")

# WHAT: Gives the reward for the item that was collected.
# WHEN: An item sends its "taken" signal, together with its kind.
# HOW:  match works like if / else if: relic = points, heart = life, key = can open the door,
#       curse (the Pharaoh's heart) = the sand chase starts.
func _on_pickup(kind: String) -> void:
	match kind:
		"relic":
			Game.relics += 1
			Game.add_score(100)
			Art.popup(world, player.position, "+100")
		"heart":
			Game.change_health(1)
			Art.popup(world, player.position, "+1 life")
		"key":
			Game.has_key = true
			ui.message("You found the key. Now find the blue door.")
		"curse":
			_start_escape()

# WHAT: Shows one thought of Nadia at the bottom of the screen.
# WHEN: The player steps on a gold tile.
func _on_story_tile(line: String) -> void:
	ui.message(line, 7.0)

# WHAT: Remembers this tile as the place to come back to.
# WHEN: The player steps on a turquoise tile.
# HOW:  The "if" stops the message from repeating when it is already the current checkpoint.
func _on_checkpoint(spot: Vector3) -> void:
	if checkpoint != spot:
		checkpoint = spot
		ui.message("Checkpoint reached")

# WHAT: Opens the door if the player has the key. If not, it says the door is locked.
# WHEN: The player walks up to the blue door.
# HOW:  If the list of doors is empty, the door is already open, so there is nothing to do.
func _on_door_touched() -> void:
	if doors.is_empty():
		return
	if not Game.has_key:
		ui.message("The door is locked. You need the key.")
		return
	for door in doors:
		door.sink()
	doors.clear()

# WHAT: Raises the hidden bridge.
# WHEN: The player steps on the red pressure plate.
# HOW:  If the bridge is already visible, stop. If not, push the plate down a little and raise every bridge block.
func _on_plate(plate: MeshInstance3D) -> void:
	if bridge.is_empty() or bridge[0].visible:
		return
	plate.position.y -= 0.08
	Audio.play("res://sounds/break.ogg")
	for block in bridge:
		block.raise()
	ui.message("Somewhere, stone grinds. A bridge rises!")

# WHAT: Finishes the level.
# WHEN: The player enters the portal.
# HOW:  In level V the portal stays closed until the Pharaoh's heart is taken.
#       Otherwise: +1000 points, wait for the exit animation (await = wait until it ends),
#       then show "level complete". After the last level: the final scene and the end of the story.
func _on_exit() -> void:
	if not playing:
		return
	if needs_heart and not sand:
		ui.message("The portal is sealed. Take the Pharaoh's heart first.")
		return
	playing = false
	Game.add_score(1000)
	if look.has("finale"):
		await _play_ending()
		ui.show_ending(Game.finish())
	else:
		await player.play_exit()
		ui.show_level_complete()

# WHAT: Plays the final scene (ending.gd) at the door of the pyramid.
# WHEN: The player reaches the end of the last level.
# HOW:  The door is a little behind the last tile of the road.
func _play_ending() -> void:
	ui.stats.hide()  # no score on the screen during the film
	ui.message("")
	carried_heart.reparent(player)  # now the heart moves together with Nadia
	var ending := preload("res://scripts/ending.gd").new()
	world.add_child(ending)
	await ending.play(world, player, view, Vector3(0, player.position.y, portal.position.z - 3))

# WHAT: Opens the red gate behind Anubis.
# WHEN: ui.gd calls it when all the riddles are answered.
# HOW:  anubis_position becomes "infinitely far away", so the "Press E" message never shows again.
func open_gate() -> void:
	if gate:
		gate.sink()
		gate = null
		anubis_position = Vector3.INF

# WHAT: Starts the final chase: a giant box of sand appears behind the player.
# WHEN: The player takes the Pharaoh's heart.
# HOW:  It also saves this spot as the checkpoint, so dying in the chase does not repeat the whole level.
func _start_escape() -> void:
	checkpoint = Vector3(player.position.x, 0, player.position.z)
	sand = Art.part(world, Art.box(Vector3(20, 3, 60)), Art.stone(Color(0.9, 0.68, 0.25), false), Vector3(0, -0.8, _sand_start()))
	ui.message("The curse awakens! The sand is coming. RUN!")

# WHAT: Works out where the sand must start: its front edge is 9 units behind the player.
# HOW:  The box is 60 long and its position is its CENTRE, so the front edge is 30 units ahead of it.
#       That is why it is 9 + 30.
func _sand_start() -> float:
	return player.position.z + 9 + 30

# WHAT: Puts the player back at the last checkpoint, and moves the sand back too.
# WHEN: The player falls, the sand catches the player, or a level has just been built.
func respawn() -> void:
	player.teleport(checkpoint + Vector3(0, 0.5, 0))
	if sand:
		sand.position.z = _sand_start()

# WHAT: The small things that must happen all the time.
# WHEN: Every frame. delta is the time since the last frame.
# HOW:  1. Torches flicker, the portal spins, the Anubis statue turns its head to the player.
#       2. If the game is running: count the time, update the screen, move the sand,
#          and show "Press E" when the player is closer than 3 units to Anubis.
func _process(delta: float) -> void:
	for i in torches.size():
		# sin() goes smoothly up and down forever, so it is perfect for flickering, floating and swinging.
		var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.012 + i * 2.0) * 0.15
		torches[i].get_node("Flame").scale.y = flicker
		torches[i].get_node("Light").light_energy = 2.0 * flicker
	wind.position = player.position
	if portal:
		portal.rotate_object_local(Vector3.UP, delta * 1.5)
		portal.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.06)
	if carried_heart and playing:  # the heart floats next to Nadia
		carried_heart.position = player.position + Vector3(0.6, 0.9 + sin(Time.get_ticks_msec() * 0.004) * 0.1, 0)
	if anubis:  # the statue watches the player
		var way := player.position - anubis.position
		var head: Node3D = anubis.get_node("Head")
		head.rotation.y = lerp_angle(head.rotation.y, clampf(atan2(way.x, way.z), -1.3, 1.3), delta * 3)
	if not playing:
		return
	Game.time += delta
	ui.update_hud()
	if sand:
		sand.position.z -= 1.7 * delta
		# Has the front of the sand reached the player (and the player is not above it)?
		if player.position.z > sand.position.z - 30 and player.position.y < 1.5:
			player.hurt(sand.position)
			respawn()
	ui.show_talk_prompt(player.position.distance_to(anubis_position) < 3.0)

# WHAT: Stops the game, saves the best score, plays the death animation, shows "game over".
# WHEN: The player sends the "died" signal (no lives left).
func _on_player_died() -> void:
	playing = false
	Game.save_best()
	await player.play_death()
	ui.show_game_over()
