extends CanvasLayer

onready var dialogue_box = $DialogueBox
onready var character_name_label = $DialogueBox/NameLabel
onready var dialogue_text = $DialogueBox/DialogueText
onready var continue_indicator = $DialogueBox/ContinueIndicator

var current_dialogue = []
var current_line_index = 0
var is_dialogue_active = false
var text_speed = 0.03
var current_text = ""
var is_text_complete = false
var typing_timer = null

func _ready():
	dialogue_box.visible = false
	continue_indicator.visible = false

func _input(event):
	if is_dialogue_active and event.is_action_pressed("ui_accept"):
		get_tree().set_input_as_handled()  # Consume the input
		if is_text_complete:
			next_line()
		else:
			complete_text_immediately()

func start_dialogue(dialogue_data):
	print("DialogueManager: Starting dialogue for ", dialogue_data.character_name)
	
	# Don't allow new dialogue if one is already active
	if is_dialogue_active:
		print("DialogueManager: Dialogue already active, ignoring")
		return
	
	# Validate dialogue data
	if not dialogue_data.has("dialogue_lines") or dialogue_data.dialogue_lines.empty():
		print("DialogueManager: No dialogue lines provided")
		return
	
	# Make a copy of the dialogue lines to avoid modifying the original
	current_dialogue = dialogue_data.dialogue_lines.duplicate()
	current_line_index = 0
	is_dialogue_active = true
	is_text_complete = false
	
	# Set up UI
	character_name_label.text = dialogue_data.character_name
	dialogue_text.text = ""
	continue_indicator.visible = false
	dialogue_box.visible = true
	
	# Stop player movement
	var player = get_tree().current_scene.find_node("Player")
	if player and player.has_method("set_stop_input"):
		player.set_stop_input(true)
	
	print("DialogueManager: Dialogue initialized, displaying first line")
	display_current_line()

func display_current_line():
	if not is_dialogue_active:
		return
	
	print("DialogueManager: Displaying line ", current_line_index)
	
	# Check if we've reached the end
	if current_line_index >= current_dialogue.size():
		print("DialogueManager: Reached end of dialogue")
		end_dialogue()
		return
	
	# Get current line text
	current_text = str(current_dialogue[current_line_index])
	if current_text.empty():
		print("DialogueManager: Empty line, skipping to next")
		next_line()
		return
	
	# Clean up any existing timer
	if typing_timer != null:
		typing_timer.queue_free()
		typing_timer = null
	
	# Reset text state
	dialogue_text.text = ""
	is_text_complete = false
	continue_indicator.visible = false
	
	# Start typing effect
	start_typing_effect()

func start_typing_effect():
	typing_timer = Timer.new()
	typing_timer.wait_time = text_speed
	typing_timer.autostart = false
	add_child(typing_timer)
	
	var char_index = 0
	
	while char_index < current_text.length() and is_dialogue_active and typing_timer != null:
		dialogue_text.text = current_text.substr(0, char_index + 1)
		char_index += 1
		
		typing_timer.start()
		yield(typing_timer, "timeout")
	
	# Clean up timer
	if typing_timer != null:
		typing_timer.queue_free()
		typing_timer = null
	
	# Complete the line if dialogue is still active
	if is_dialogue_active:
		dialogue_text.text = current_text
		is_text_complete = true
		continue_indicator.visible = true
		print("DialogueManager: Line complete")

func complete_text_immediately():
	if not is_dialogue_active:
		return
	
	# Stop typing timer
	if typing_timer != null:
		typing_timer.queue_free()
		typing_timer = null
	
	# Show complete text
	dialogue_text.text = current_text
	is_text_complete = true
	continue_indicator.visible = true
	print("DialogueManager: Text completed immediately")

func next_line():
	if not is_dialogue_active or not is_text_complete:
		return
	
	# Check if this is the last line
	if current_line_index >= current_dialogue.size() - 1:
		print("DialogueManager: Reached last line, ending dialogue")
		end_dialogue()
		return
	
	print("DialogueManager: Moving to next line")
	current_line_index += 1
	display_current_line()

func end_dialogue():
	print("DialogueManager: Ending dialogue")
	
	# Clean up timer
	if typing_timer != null:
		typing_timer.queue_free()
		typing_timer = null
	
	# Reset state (but don't clear the original dialogue_lines)
	is_dialogue_active = false
	is_text_complete = false
	current_line_index = 0
	current_text = ""
	current_dialogue = []  # Only clear the copy
	
	# Hide UI
	dialogue_box.visible = false
	continue_indicator.visible = false
	
	# Re-enable player movement
	var player = get_tree().current_scene.find_node("Player")
	if player and player.has_method("set_stop_input"):
		player.set_stop_input(false)
	
	print("DialogueManager: Dialogue ended and cleaned up")

func set_stop_input(value: bool):
	pass
