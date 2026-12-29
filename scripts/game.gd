# ======================================================================
# SCORE KEEPER. Remembers the player's lives, score, key and time.
# Godot loads this script once at the start and never deletes it (an "autoload"),
# so the numbers stay safe while levels are deleted and rebuilt.
# Any other script can reach it by writing Game.score, Game.health and so on.
# ======================================================================

extends Node
## Autoload "Game": everything that must survive when a level is rebuilt.

const MAX_HEALTH := 5
const SAVE_PATH := "user://best_score.save"

var level := 0
var health := MAX_HEALTH
var score := 0
var score_at_start := 0  # score when this level began, restored on a restart
var relics := 0
var relics_total := 0
var has_key := false
var time := 0.0
var mummies := 0  # destroyed in this run
var best := 0

# WHAT: Loads the best score from the last time the game was played.
# WHEN: Once, when the game opens.
# HOW:  If the save file exists, read the one number inside it. If not, best stays 0.
func _ready() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		best = FileAccess.open(SAVE_PATH, FileAccess.READ).get_32()

# WHAT: Puts everything back to the start: level 1, full lives, zero score.
# WHEN: The player presses "Start the expedition", "Play again" or "Main menu".
func new_game() -> void:
	level = 0
	health = MAX_HEALTH
	score = 0
	score_at_start = 0
	time = 0.0
	mummies = 0

# WHAT: Forgets the ankhs and the key, because they belong to one level only.
# WHEN: Every time a level is built. Lives and score are NOT touched here.
func new_level() -> void:
	relics = 0
	relics_total = 0
	has_key = false

# WHAT: Adds points to the score.
# WHEN: Ankh +100, mummy +250, riddles +500, level finished +1000.
func add_score(points: int) -> void:
	score += points

# WHAT: Adds or removes lives. +1 is a heart scarab, -1 is damage.
# HOW:  clampi keeps the result between 0 and 5, so lives never go below 0 or above the maximum.
func change_health(amount: int) -> void:
	health = clampi(health + amount, 0, MAX_HEALTH)

# WHAT: Adds the bonus for winning, saves the best score, and returns the bonus to show on screen.
# WHEN: Once, after the last level.
# HOW:  500 points per life left, plus 5 points for every second under 20 minutes (1200 seconds).
#       maxi(0, ...) means a slow player gets 0 time bonus, never a negative one.
func finish() -> int:
	var bonus := health * 500 + maxi(0, 1200 - int(time)) * 5
	score += bonus
	save_best()
	return bonus

# WHAT: Writes the score to the save file, but only if it beats the old record.
# WHEN: When the player dies and when the player wins.
func save_best() -> void:
	if score > best:
		best = score
		FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_32(best)
