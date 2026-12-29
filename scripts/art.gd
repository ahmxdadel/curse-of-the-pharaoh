# ======================================================================
# THE ARTIST. Makes the Egyptian models, stone textures and effects with code.
# Every model is simple shapes put together (boxes, cylinders, spheres), like LEGO.
# "static" means any script can use these directly, for example Art.box(), without creating an Art object.
# ======================================================================

class_name Art
## All the Egyptian visuals are made here in code: textures, materials and models.

static var _cache := {}

# WHAT: Makes a stone texture, with or without brick lines.
# HOW:  1. If this stone was made before, use it again (_cache). This saves time.
#       2. Go over a 64 x 64 picture pixel by pixel. Random noise makes each one lighter or darker.
#       3. Pixels on a brick edge are made darker, which draws the lines.
static func stone(color: Color, bricks := true) -> StandardMaterial3D:
	var id := "%s%s" % [color, bricks]
	if _cache.has(id):
		return _cache[id]
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 64:
			var shade := noise.get_noise_2d(x, y) * 0.25
			@warning_ignore("integer_division")
			var row := y / 16
			if bricks and (y % 16 == 0 or (x + row * 16) % 32 == 0):
				shade -= 0.3
			image.set_pixel(x, y, color.lightened(shade) if shade > 0 else color.darkened(-shade))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = Vector3(3, 2, 1)
	_cache[id] = material
	return material

# WHAT: Makes a material with one colour. If glow is more than 0, it also shines.
static func plain(color: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material

# WHAT: Adds one shape to a model, with its colour, place and rotation.
# WHEN: The most used function here. Every model below is built by calling it many times.
static func part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node

# WHAT: Makes a box shape of the given size.
static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

# WHAT: Makes a cylinder. If the top is 0 it is a cone. With only 4 sides it is a pyramid.
static func cylinder(top: float, bottom: float, height: float, sides := 12) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return mesh

# WHAT: Makes a ball.
static func sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	return mesh

# WHAT: Makes an invisible point where a limb is attached, like a shoulder or a hip.
# HOW:  When mummy.gd turns this point, the whole arm or leg turns with it.
static func joint(parent: Node3D, title: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = pos
	parent.add_child(node)
	return node

# WHAT: Builds the mummy: body, head, glowing eyes, arms, legs and a loose bandage.
# HOW:  The loop runs for side = -1 and side = 1, so it makes the left and right parts together.
#       A priest gets green eyes, a blue headdress and a golden collar.
static func mummy(priest := false) -> Node3D:
	var root := Node3D.new()
	var body := joint(root, "Body", Vector3.ZERO)
	var cloth := stone(Color(0.82, 0.76, 0.58))
	part(body, cylinder(0.27, 0.24, 0.6), cloth, Vector3(0, 0.65, 0))
	var head := joint(body, "Head", Vector3(0, 0.95, 0))
	part(head, sphere(0.27), cloth, Vector3(0, 0.2, 0))
	for side in [-1, 1]:
		part(head, sphere(0.055), plain(Color(0.3, 1, 0.3) if priest else Color(1, 0.15, 0.05), 4.0), Vector3(side * 0.1, 0.23, 0.24))
		var arm := joint(body, "ArmL" if side > 0 else "ArmR", Vector3(side * 0.33, 0.85, 0))
		part(arm, box(Vector3(0.15, 0.55, 0.15)), cloth, Vector3(0, -0.25, 0))
		var leg := joint(body, "LegL" if side > 0 else "LegR", Vector3(side * 0.13, 0.38, 0))
		part(leg, box(Vector3(0.17, 0.38, 0.2)), cloth, Vector3(0, -0.19, 0))
	var tail := joint(body, "Tail", Vector3(0.1, 0.8, -0.25))
	part(tail, box(Vector3(0.1, 0.6, 0.02)), plain(Color(0.9, 0.85, 0.65)), Vector3(0, -0.3, 0))
	if priest:  # striped headdress and golden collar
		part(head, cylinder(0.2, 0.36, 0.4, 4), plain(Color(0.1, 0.25, 0.7)), Vector3(0, 0.3, -0.08), Vector3(0, 45, 0))
		part(body, cylinder(0.34, 0.34, 0.08), plain(Color(1, 0.76, 0.2), 0.5), Vector3(0, 0.92, 0))
	return root

# WHAT: Builds the Anubis statue: black and gold, long nose, pointed ears, and a staff.
# HOW:  The head is a joint, so level.gd can turn it toward the player.
static func anubis() -> Node3D:
	var root := Node3D.new()
	var black := plain(Color(0.06, 0.06, 0.08))
	var gold := plain(Color(1, 0.76, 0.2), 0.4)
	part(root, box(Vector3(1.2, 0.3, 1.2)), stone(Color(0.5, 0.35, 0.2)), Vector3(0, 0.15, 0))
	part(root, cylinder(0.25, 0.4, 0.8), gold, Vector3(0, 0.7, 0))
	part(root, cylinder(0.4, 0.3, 0.7), black, Vector3(0, 1.45, 0))
	part(root, cylinder(0.45, 0.45, 0.12), gold, Vector3(0, 1.82, 0))
	var head := joint(root, "Head", Vector3(0, 1.95, 0))  # level.gd turns it toward the player
	part(head, box(Vector3(0.45, 0.45, 0.45)), black, Vector3(0, 0.2, 0))
	part(head, box(Vector3(0.22, 0.2, 0.45)), black, Vector3(0, 0.13, 0.4))
	for side in [-1, 1]:
		part(head, cylinder(0.0, 0.11, 0.5, 4), black, Vector3(side * 0.17, 0.65, 0))
		part(head, sphere(0.05), plain(Color(0.2, 1, 0.9), 5.0), Vector3(side * 0.12, 0.25, 0.23))
	part(root, cylinder(0.04, 0.04, 2.2), gold, Vector3(0.65, 1.2, 0.1))
	return root

# WHAT: Builds the player's sword, a khopesh (the curved sword of ancient Egypt).
# HOW:  Three thin boxes, two of them turned a little, look like a curve.
static func khopesh() -> Node3D:
	var root := Node3D.new()
	var bronze := plain(Color(1, 0.7, 0.25), 0.5)
	bronze.metallic = 0.6
	bronze.roughness = 0.3
	part(root, box(Vector3(0.07, 0.07, 0.3)), plain(Color(0.25, 0.12, 0.05)), Vector3(0, 0, 0))
	part(root, box(Vector3(0.22, 0.05, 0.06)), bronze, Vector3(0, 0, 0.17))
	part(root, box(Vector3(0.09, 0.04, 0.3)), bronze, Vector3(0, 0, 0.33))
	part(root, box(Vector3(0.12, 0.04, 0.3)), bronze, Vector3(0.07, 0, 0.56), Vector3(0, 28, 0))
	part(root, box(Vector3(0.1, 0.04, 0.28)), bronze, Vector3(0.08, 0, 0.78), Vector3(0, -25, 0))
	return root

# WHAT: Makes the glowing curve that stays in the air after a sword swing.
# HOW:  Walk along part of a circle in 25 steps. At each step add one inner point and one outer point.
#       Godot joins the points into a flat curved ribbon.
static func slash(half_angle: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var angle := lerpf(-half_angle, half_angle, i / 24.0)
		var way := Vector3(sin(angle), 0, cos(angle))
		tool.add_vertex(way * 0.9)
		tool.add_vertex(way * 1.7)
	var material := plain(Color(1, 0.97, 0.8, 0.9), 1.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	return node

# WHAT: A puff of small cubes: dust, sand or torn cloth. It deletes itself when finished.
static func burst(parent: Node3D, pos: Vector3, color: Color, amount: int) -> void:
	var dust := CPUParticles3D.new()
	dust.mesh = box(Vector3.ONE * 0.09)
	dust.material_override = plain(color)
	dust.amount = amount
	dust.lifetime = 0.7
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.direction = Vector3.UP
	dust.spread = 70
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 4.5
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.6
	dust.position = pos
	dust.finished.connect(dust.queue_free)
	parent.add_child(dust)
	dust.emitting = true

# WHAT: Text like "+250" that floats up, fades away, and deletes itself.
# HOW:  BILLBOARD means the text always faces the camera.
static func popup(parent: Node3D, pos: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://fonts/lilita_one_regular.ttf")
	label.font_size = 72
	label.outline_size = 20
	label.modulate = Color(1, 0.85, 0.3)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	label.outline_render_priority = 1
	label.position = pos + Vector3(0, 1, 0)
	parent.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", pos.y + 2.4, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)

# WHAT: Builds the golden ankh: a ring and two boxes in the shape of a cross.
static func ankh() -> Node3D:
	var root := Node3D.new()
	var gold := plain(Color(1, 0.75, 0.15), 1.0)
	var loop := TorusMesh.new()
	loop.inner_radius = 0.1
	loop.outer_radius = 0.19
	part(root, loop, gold, Vector3(0, 0.3, 0), Vector3(90, 0, 0))
	part(root, box(Vector3(0.09, 0.45, 0.09)), gold, Vector3(0, -0.1, 0))
	part(root, box(Vector3(0.36, 0.09, 0.09)), gold, Vector3(0, 0.07, 0))
	return root

# WHAT: Builds the blue scarab beetle that gives one life.
static func scarab() -> Node3D:
	var root := Node3D.new()
	var blue := plain(Color(0.05, 0.6, 0.9), 1.0)
	part(root, sphere(0.22), blue, Vector3.ZERO).scale = Vector3(1, 0.6, 1.3)
	part(root, sphere(0.12), plain(Color(1, 0.75, 0.15), 1.0), Vector3(0, 0, 0.32))
	for side in [-1, 1]:
		part(root, box(Vector3(0.35, 0.04, 0.06)), blue, Vector3(side * 0.25, 0, 0), Vector3(0, side * 25, 0))
	return root

# WHAT: Builds the green key: a ring, a long box, and a small tooth.
static func key() -> Node3D:
	var root := Node3D.new()
	var teal := plain(Color(0.2, 1, 0.7), 1.5)
	var loop := TorusMesh.new()
	loop.inner_radius = 0.12
	loop.outer_radius = 0.22
	part(root, loop, teal, Vector3(0, 0.25, 0), Vector3(90, 0, 0))
	part(root, box(Vector3(0.1, 0.5, 0.1)), teal, Vector3(0, -0.15, 0))
	part(root, box(Vector3(0.22, 0.1, 0.1)), teal, Vector3(0.1, -0.35, 0))
	return root

# WHAT: Builds a torch: a stick, a flame and a real light.
# HOW:  The flame and light have names, so level.gd can find them and make them flicker.
static func torch() -> Node3D:
	var root := Node3D.new()
	part(root, cylinder(0.07, 0.1, 1.4), stone(Color(0.35, 0.22, 0.1), false), Vector3(0, 0.7, 0))
	part(root, cylinder(0.0, 0.18, 0.45), plain(Color(1, 0.5, 0.05), 3.0), Vector3(0, 1.6, 0)).name = "Flame"
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = Color(1, 0.6, 0.25)
	light.light_energy = 2.0
	light.omni_range = 7.0
	light.position.y = 1.9
	root.add_child(light)
	return root

# WHAT: Builds the background: desert floor, big pyramids, small pyramids and obelisks.
# HOW:  "ground" is the height of the desert floor. Normal levels are high above it.
#       The loops repeat along the length of the level, on the left (-1) and on the right (1).
#       It is only decoration. The player cannot touch it.
static func scenery(parent: Node3D, length: float, ground := -14.0) -> void:
	var sand := stone(Color(0.78, 0.6, 0.32), false)
	var block := stone(Color(0.72, 0.55, 0.3))
	part(parent, box(Vector3(300, 1, 300)), sand, Vector3(0, ground, -length / 2))
	for spot in [Vector3(-40, 0, -length), Vector3(38, 0, -length - 15), Vector3(-55, 0, -5), Vector3(75, 0, -length - 55)]:
		var size := 18.0 + fmod(absf(spot.x), 10.0)
		var pyramid := part(parent, cylinder(0.0, size, size * 1.3, 4), block, spot + Vector3(0, size * 0.65 + ground, 0))
		pyramid.rotation_degrees.y = 45
	for z in range(4, int(length), 22):
		for side in [-1, 1]:
			var small := part(parent, cylinder(0.0, 8, 11, 4), block, Vector3(side * 27, ground + 5.5, -z), Vector3(0, 45, 0))
			small.scale.y = 1.0 + (z % 3) * 0.2
	for z in range(0, int(length), 14):
		for side in [-1, 1]:
			var base := Vector3(side * 15, ground, -z)
			part(parent, cylinder(0.5, 0.9, 16, 4), block, base + Vector3(0, 8, 0), Vector3(0, 45, 0))
			part(parent, cylinder(0.0, 0.5, 1.2, 4), plain(Color(1, 0.75, 0.15), 0.8), base + Vector3(0, 16.6, 0), Vector3(0, 45, 0))

# WHAT: Builds the Great Pyramid of the last level, with a golden top and a dark door.
# HOW:  A cylinder with 4 sides and no top is a pyramid. We turn it 45 degrees so one side looks at us.
#       create_convex_collision makes it solid, so nobody can walk through it.
static func great_pyramid(parent: Node3D, door: Vector3) -> void:
	var center := door + Vector3(0, 0, -24)
	var gold := plain(Color(1, 0.76, 0.2), 0.8)
	part(parent, cylinder(0.0, 34, 30, 4), stone(Color(0.85, 0.66, 0.4)), center + Vector3(0, 15, 0), Vector3(0, 45, 0)).create_convex_collision()
	part(parent, cylinder(0.0, 3.6, 3.2, 4), gold, center + Vector3(0, 28.7, 0), Vector3(0, 45, 0))
	part(parent, box(Vector3(6, 5, 5)), stone(Color(0.72, 0.52, 0.3)), door + Vector3(0, 2.5, -2.5))
	part(parent, box(Vector3(3.2, 3.8, 0.2)), gold, door + Vector3(0, 1.9, 0.05))
	part(parent, box(Vector3(2.4, 3.4, 0.2)), plain(Color(0.03, 0.02, 0.02)), door + Vector3(0, 1.7, 0.12))

# WHAT: The line of light that goes from the pyramid up to the sky in the final scene.
# HOW:  It starts completely flat (scale.y is almost 0). ending.gd makes it grow.
static func light_beam(parent: Node3D, door: Vector3) -> Node3D:
	var root := joint(parent, "Beam", door + Vector3(0, 28, -21))
	var glow := plain(Color(1, 0.9, 0.6, 0.6), 3.0)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	part(root, cylinder(0.9, 0.9, 120), glow, Vector3(0, 60, 0))
	root.scale.y = 0.001
	return root

# WHAT: A mummy that bows. It has no brain (no mummy.gd), it is only a statue.
# HOW:  We build a normal mummy and bend its body and arms.
static func bowing_mummy() -> Node3D:
	var root := mummy()
	root.add_to_group("bowing")
	var body := root.get_node("Body")
	body.rotation.x = 0.8
	for limb in ["LegL", "LegR"]:
		body.get_node(limb).rotation.x = -0.8  # the legs stay straight
	for limb in ["ArmL", "ArmR"]:
		body.get_node(limb).rotation.x = -1.2
	return root

# WHAT: The river under level III.
static func water(parent: Node3D, length: float) -> void:
	var blue := plain(Color(0.05, 0.4, 0.55, 0.8), 0.25)
	blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	part(parent, box(Vector3(60, 0.1, length + 60)), blue, Vector3(0, -3, -length / 2))
