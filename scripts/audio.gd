# ======================================================================
# SOUND PLAYER. Any script can write Audio.play("file") to make a sound.
# It is an autoload, so it always exists. It comes from Kenney's kit.
# Idea: 12 "speakers" are made once and used again and again, so many sounds can play together.
# ======================================================================

extends Node

# Code adapted from KidsCanCode

var num_players = 12
var bus = "master"

var available = []  # The available players.
var queue = []  # The queue of sounds to play.

# WHAT: Creates the 12 speakers and puts them in the "available" list.
# WHEN: Once, when the game opens.
func _ready():

	for i in num_players:
		var p = AudioStreamPlayer.new()
		add_child(p)
		
		available.append(p)
		
		p.volume_db = -10
		p.finished.connect(_on_stream_finished.bind(p))
		p.bus = bus


# WHAT: A speaker finished its sound, so it goes back to the free list.
func _on_stream_finished(stream): available.append(stream)

# WHAT: Puts a sound in the waiting line. _process plays it very soon after.
func play(sound_path): queue.append(sound_path)

# WHAT: If a sound is waiting and a speaker is free, play it (one sound per frame).
# WHEN: Every frame.
# HOW:  The pitch is a little random, so the same sound does not become boring.
func _process(_delta):

	if not queue.is_empty() and not available.is_empty():
		
		available[0].stream = load(queue.pop_front())
		available[0].play()
		available[0].pitch_scale = randf_range(0.9, 1.1)
		
		available.pop_front()
