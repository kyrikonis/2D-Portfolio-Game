extends StaticBody2D

signal dialogue_requested(dialogue_data)

export var character_name: String = "Portfolio NPC"
export var dialogue_lines: Array = []
export var sprite_texture: Texture

onready var sprite = $Sprite
onready var interaction_area = $InteractionArea
onready var collision_shape = $CollisionShape2D

var is_player_nearby = false
var can_interact = true
var cooldown_timer = null

func _ready():
	if sprite_texture:
		sprite.texture = sprite_texture
	
	# Connect signals
	if interaction_area:
		interaction_area.connect("body_entered", self, "_on_InteractionArea_body_entered")
		interaction_area.connect("body_exited", self, "_on_InteractionArea_body_exited")

func _input(event):
	# Only respond to input if player is nearby, can interact, AND no dialogue is active
	if is_player_nearby and can_interact and event.is_action_pressed("ui_accept"):
		var dialogue_manager = get_tree().current_scene.find_node("DialogueManager")
		if dialogue_manager and dialogue_manager.is_dialogue_active:
			return  # Don't start new dialogue if one is active
		
		# Double check - wait one frame to ensure dialogue has fully ended
		yield(get_tree(), "idle_frame")
		
		# Check again after waiting
		if dialogue_manager and dialogue_manager.is_dialogue_active:
			return
			
		start_dialogue()

func _on_InteractionArea_body_entered(body):
	if body.name == "Player":
		is_player_nearby = true
		if can_interact:
			show_interaction_prompt()

func _on_InteractionArea_body_exited(body):
	if body.name == "Player":
		is_player_nearby = false
		hide_interaction_prompt()

func start_dialogue():
	print("start_dialogue() called")
	if dialogue_lines.size() > 0:
		print("Emitting dialogue signal with ", dialogue_lines.size(), " lines")
		can_interact = false  # Disable interaction
		emit_signal("dialogue_requested", {
			"character_name": character_name,
			"dialogue_lines": dialogue_lines
		})
		# Start cooldown timer
		start_cooldown()
	else:
		print("No dialogue lines found!")

func start_cooldown():
	cooldown_timer = Timer.new()
	cooldown_timer.wait_time = 1.0  # 1 second cooldown
	cooldown_timer.one_shot = true
	add_child(cooldown_timer)
	cooldown_timer.connect("timeout", self, "_on_cooldown_finished")
	cooldown_timer.start()

func _on_cooldown_finished():
	can_interact = true
	if cooldown_timer:
		cooldown_timer.queue_free()
		cooldown_timer = null
	
	# Show prompt again if player is still nearby
	if is_player_nearby:
		show_interaction_prompt()

func show_interaction_prompt():
	if can_interact:
		print("Press ENTER to interact with " + character_name)

func hide_interaction_prompt():
	pass
