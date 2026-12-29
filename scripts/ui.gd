# ======================================================================
# THE SCREEN. Lives and score at the top, messages, menus, and the talk with Anubis.
# One box is used for every menu: _show() empties it and fills it with new text and buttons.
# RIDDLES is a list. "correct" is the number of the right answer, counting from 0.
# ======================================================================

extends CanvasLayer
## HUD, menus and the conversation with Anubis.

const Levels := preload("res://scripts/levels.gd")
const Story := preload("res://scripts/story.gd")
const GOLD := Color(1, 0.8, 0.3)

const RIDDLES := [
	{"ask": "What walks on four legs in the morning, two at noon and three in the evening?",
		"answers": ["A camel", "A human being", "A scarab"], "correct": 1},
	{"ask": "Which river gave Egypt its life?",
		"answers": ["The Nile", "The Tigris", "The Amazon"], "correct": 0},
	{"ask": "What do I weigh against the feather of Ma'at?",
		"answers": ["The gold", "The sword", "The heart"], "correct": 2},
	{"ask": "The more you take from me, the bigger I become. What am I?",
		"answers": ["A hole in the sand", "A pyramid", "A river"], "correct": 0},
	{"ask": "Why did you come here, daughter of Yusuf?",
		"answers": ["To be famous", "To be rich", "To give back what was stolen"], "correct": 2},
]

var level_scene: Node3D
var font: Font = preload("res://fonts/lilita_one_regular.ttf")
var stats: Label
var notice: Label
var prompt: Label
var panel: PanelContainer
var content: VBoxContainer
var riddle := 0
var notice_time := 0.0
var talk_allowed := false
var red: ColorRect  # flashes when the player is hurt
var last_health := 0

# WHAT: Creates everything on the screen: red flash, score text, messages, and the menu box.
# WHEN: Once, at the start.
# HOW:  PROCESS_MODE_ALWAYS means the menus still work while the game is paused.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	red = ColorRect.new()
	red.color = Color(0.9, 0.05, 0.0)
	red.modulate.a = 0.0
	red.set_anchors_preset(Control.PRESET_FULL_RECT)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(red)
	stats = _hud_label(Control.PRESET_TOP_LEFT, 30)
	stats.position = Vector2(24, 16)
	notice = _hud_label(Control.PRESET_BOTTOM_WIDE, 28)
	notice.offset_top = -110
	notice.offset_bottom = -20
	notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD
	prompt = _hud_label(Control.PRESET_CENTER_TOP, 34)
	prompt.text = "Press E to speak with Anubis"
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y = 150
	prompt.hide()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.06, 0.03, 0.93)
	style.border_color = GOLD
	style.set_border_width_all(4)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", style)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	center.add_child(panel)
	panel.hide()

# WHAT: Makes one text label in the game's style, so the same lines are not written three times.
# WHEN: _ready calls it for the score, the message and the "Press E" text.
func _hud_label(preset: int, size: int) -> Label:
	var label := Label.new()
	label.set_anchors_preset(preset)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if preset != Control.PRESET_TOP_LEFT else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label

# WHAT: Writes the level name, lives, ankhs, key, score and time on the screen.
# WHEN: Every frame while playing (level.gd calls it).
# HOW:  If there are fewer lives than last time, the player was just hurt, so flash red.
#       In the text, %s is filled with a word and %d with a number. %02d shows 5 as 05.
#       time / 60 gives the minutes, time % 60 gives the seconds left over.
func update_hud() -> void:
	if not stats:
		return
	if Game.health < last_health:
		red.modulate.a = 0.45
		create_tween().tween_property(red, "modulate:a", 0.0, 0.5)
	last_health = Game.health
	@warning_ignore("integer_division")
	stats.text = "%s\nLife %s     Relics %d/%d     %s\nScore %d     Time %d:%02d" % [
		Levels.DATA[Game.level]["name"], "♥ ".repeat(Game.health), Game.relics, Game.relics_total,
		"KEY" if Game.has_key else "", Game.score, int(Game.time) / 60, int(Game.time) % 60]

# WHAT: Shows a short message at the bottom for a few seconds.
func message(text: String, seconds := 3.5) -> void:
	notice.text = text
	notice_time = seconds

# WHAT: Shows or hides "Press E to speak with Anubis".
# WHEN: Every frame while playing. level.gd says if the player is near.
func show_talk_prompt(near: bool) -> void:
	talk_allowed = near
	prompt.visible = near and not panel.visible

# WHAT: Counts down and removes the message when its time is over.
# WHEN: Every frame.
func _process(delta: float) -> void:
	if notice_time > 0:
		notice_time -= delta
		if notice_time <= 0:
			notice.text = ""

# WHAT: Listens for two keys: E talks to Anubis, Esc pauses or continues.
# WHEN: Godot calls it when a key is pressed.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and talk_allowed and not panel.visible:
		_talk()
	elif event.is_action_pressed("pause") and level_scene.playing:
		if panel.visible:
			_close()
		else:
			_show("Paused", "WASD move   SPACE jump (twice)   SHIFT dash\nLEFT CLICK or F: sword (3 hits = spin attack)\nArrows or right mouse: camera   +/- zoom   E talk",
				[["Continue", _close], ["Restart level", _start_level], ["Quit game", get_tree().quit]])

# WHAT: Opens the menu box with a title, a text and buttons, and pauses the game.
# WHEN: Every menu uses it: title, pause, riddles, game over, victory.
# HOW:  1. Delete what was in the box before.
#       2. Add the title and the text.
#       3. Add a button for each item. item[0] is the words, item[1] is the function it runs.
#       4. Show the box and pause the game.
func _show(title: String, text: String, buttons: Array) -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	for line in [[title, 44, GOLD], [text, 24, Color.WHITE]]:
		var label := Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		label.custom_minimum_size.x = 760
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", line[2])
		content.add_child(label)
	for item in buttons:
		var button := Button.new()
		button.text = item[0]
		button.add_theme_font_override("font", font)
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(item[1])
		content.add_child(button)
	panel.show()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.25)
	prompt.hide()
	get_tree().paused = true
	content.get_child(2).grab_focus()  # so the menus also work from the keyboard

# WHAT: Hides the menu box and lets the game continue.
func _close() -> void:
	panel.hide()
	get_tree().paused = false

# WHAT: Tells a part of the story, one page after another.
# WHEN: Before the first level, before every level, and at the end of the game.
# HOW:  "pages" is a list of texts and "number" is the page we are on.
#       "Next" calls this same function again with number + 1.
#       After the last page (or "Skip story") it runs "after", the function that comes next.
func tell(title: String, pages: Array, after: Callable, number := 0) -> void:
	if number == pages.size() - 1:
		_show(title, pages[number], [["Continue", after]])
	else:
		_show(title, pages[number], [["Next", tell.bind(title, pages, after, number + 1)], ["Skip story", after]])

# WHAT: Shows the first screen: the best score, Start, Choose a level and Quit.
func show_title() -> void:
	level_scene.playing = false
	_show("CURSE OF THE PHARAOH",
		"A daughter looks for her father.\nA king looks for his heart.\n\nBest score: %d" % Game.best,
		[["Start the expedition", _new_game], ["Choose a level", _choose_level], ["Quit", get_tree().quit]])

# WHAT: Shows a button for every level, so we can show any level quickly.
# WHEN: "Choose a level" is pressed.
func _choose_level() -> void:
	var buttons := []
	for i in Levels.DATA.size():
		buttons.append([Levels.DATA[i]["name"], _jump_to.bind(i)])
	buttons.append(["Back", show_title])
	_show("Choose a level", "", buttons)

# WHAT: Starts a new game from the chosen level.
func _jump_to(number: int) -> void:
	Game.new_game()
	Game.level = number
	_tell_chapter()

# WHAT: Resets the score and lives, tells the beginning of the story, then starts level 1.
# WHEN: "Start the expedition" or "Play again" is pressed.
func _new_game() -> void:
	Game.new_game()
	tell("Prologue", Story.PROLOGUE, _tell_chapter)

# WHAT: Tells the story of the current level, then starts it.
func _tell_chapter() -> void:
	tell("Chapter %d" % (Game.level + 1), Story.CHAPTERS[Game.level], _start_level)

# WHAT: Builds the current level again and starts playing.
# WHEN: New game, next level, "Restart level" and "Try this level again".
# HOW:  The score goes back to what it was when the level began,
#       so nobody can restart again and again to collect points.
func _start_level() -> void:
	# After dying, the player gets full lives again. A restart from the pause menu keeps the lives left.
	if Game.health <= 0:
		Game.health = Game.MAX_HEALTH
	Game.score = Game.score_at_start
	level_scene.build(Game.level)
	_close()
	level_scene.playing = true
	stats.show()
	message(Levels.DATA[Game.level]["hint"], 8.0)

# WHAT: Shows how many ankhs were found and the score, with a button to go on.
func show_level_complete() -> void:
	_show("Level complete!", "Ankhs recovered: %d of %d\nScore: %d" % [Game.relics, Game.relics_total, Game.score],
		[["Go deeper", _next_level]])

# WHAT: Goes to the next level, gives full lives, and remembers the score at this moment.
# WHEN: "Go deeper" is pressed.
func _next_level() -> void:
	Game.level += 1
	Game.score_at_start = Game.score
	Game.health = Game.MAX_HEALTH
	_tell_chapter()

# WHAT: Shows the losing screen: try the level again, or go to the main menu.
func show_game_over() -> void:
	_show("The curse takes you", "Score: %d" % Game.score,
		[["Try this level again", _start_level], ["Main menu", _back_to_title]])

# WHAT: Resets everything, builds level 1 in the background, and shows the title.
func _back_to_title() -> void:
	Game.new_game()
	level_scene.build(0)
	show_title()

# WHAT: Tells the end of the story, then shows the winning screen.
# WHEN: The final scene is over.
func show_ending(bonus: int) -> void:
	tell("The Weighing of the Heart", Story.ENDING, show_victory.bind(bonus))

# WHAT: Shows the winning screen with the bonus, the final score and the best score.
func show_victory(bonus: int) -> void:
	_show("The End", "The Pharaoh can rest at last. Thank you for playing.\n\nLife and time bonus: %d\nFinal score: %d\nBest score: %d" % [bonus, Game.score, Game.best],
		[["Play again", _new_game], ["Main menu", _back_to_title]])

# WHAT: Starts the talk with Anubis from the first riddle.
# WHEN: The player presses E near the statue.
func _talk() -> void:
	riddle = 0
	_show("Anubis", "\"Living one. My gate opens only for the wise.\nAnswer my %d questions. A wrong answer costs you life.\"" % RIDDLES.size(),
		[["I am ready", _ask], ["Not yet", _close]])

# WHAT: Shows the next riddle. If there are none left, gives 500 points and opens the gate.
# HOW:  Each answer becomes a button. bind() gives the button a true or false in advance,
#       so when it is pressed, _answer already knows if it was the right one.
func _ask() -> void:
	if riddle >= RIDDLES.size():
		Game.add_score(500)
		_show("Anubis", "\"You have spoken truly. Pass, and may your heart be light.\"",
			[["Enter", func(): _close(); level_scene.open_gate()]])
		return
	var current: Dictionary = RIDDLES[riddle]
	var buttons := []
	for i in current["answers"].size():
		buttons.append([current["answers"][i], _answer.bind(i == current["correct"])])
	_show("Riddle %d of %d" % [riddle + 1, RIDDLES.size()], current["ask"], buttons)

# WHAT: Right answer: go to the next riddle. Wrong answer: the player is hurt and must start again.
# WHEN: An answer button is pressed.
func _answer(correct: bool) -> void:
	if correct:
		Audio.play("res://sounds/coin.ogg")
		riddle += 1
		_ask()
		return
	_close()
	level_scene.player.hurt(level_scene.anubis_position)
	message("\"Wrong!\" says Anubis. Think, then speak to him again.")
