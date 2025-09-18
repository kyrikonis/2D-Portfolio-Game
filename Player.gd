extends KinematicBody2D

signal player_moving_signal
signal player_stopped_signal
signal player_entering_door_signal
signal player_entered_door_signal

export var speed = 4.0
const TILE_SIZE = 16

onready var anim_tree = $AnimationTree
onready var anim_state = anim_tree.get("parameters/playback")
onready var ray = $RayCast2D
onready var door_ray = $DoorRayCast2D

enum PlayerState { IDLE, TURNING, WALKING }
enum FacingDirection { LEFT, RIGHT, UP, DOWN}

var player_state = PlayerState.IDLE
var facing_direction = FacingDirection.DOWN

var initial_position = Vector2(0,0)
var input_direction = Vector2(0,0)
var is_moving = false
var percent_moved_to_next_tile = 0.0
var stop_input: bool = false
var dialogue_manager = null


func _ready():
	anim_tree.active = true
	initial_position = position
	dialogue_manager = get_tree().current_scene.find_node("DialogueManager")
	print("DialogueManager found: ", dialogue_manager != null)
	connect_to_npcs()

func _physics_process(delta):
	if player_state == PlayerState.TURNING or stop_input:
		return
	elif is_moving == false:
		process_player_movement_input()
	elif input_direction != Vector2.ZERO:
		anim_state.travel("Walk")
		move(delta)
	else:
		anim_state.travel("Idle")
		is_moving = false
		
func process_player_movement_input():
	if input_direction.y == 0:
		input_direction.x = int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	if input_direction.x == 0:
		input_direction.y = int(Input.is_action_pressed("ui_down")) - int(Input.is_action_pressed("ui_up"))
		
	if input_direction != Vector2.ZERO:
		anim_tree.set("parameters/Idle/blend_position", input_direction)
		anim_tree.set("parameters/Walk/blend_position", input_direction)
		anim_tree.set("parameters/Turn/blend_position", input_direction)
		
		if need_to_turn():
			player_state = PlayerState.TURNING
			anim_state.travel("Turn")
		else:
			initial_position = position
			is_moving = true
	else:
		anim_state.travel("Idle")

func need_to_turn():
	var new_facing_direction
	if input_direction.x < 0:
		new_facing_direction = FacingDirection.LEFT
	elif input_direction.x > 0:
		new_facing_direction = FacingDirection.RIGHT
	elif input_direction.y < 0:
		new_facing_direction = FacingDirection.UP
	elif input_direction.y > 0:
		new_facing_direction = FacingDirection.DOWN
	
	if facing_direction != new_facing_direction:
		facing_direction = new_facing_direction
		return true
	facing_direction = new_facing_direction
	return false

func finished_turning():
	player_state = PlayerState.IDLE
	
func move(delta):
	var velocity = input_direction * speed * TILE_SIZE
	var collision = move_and_collide(velocity * delta)
	
	if collision:
		is_moving = false
		percent_moved_to_next_tile = 0.0
		emit_signal("player_stopped_signal")
	else:
		if percent_moved_to_next_tile == 0:
			emit_signal("player_moving_signal")
		percent_moved_to_next_tile += speed * delta
		if percent_moved_to_next_tile >= 1.0:
			percent_moved_to_next_tile = 0.0
			is_moving = false
			emit_signal("player_stopped_signal")
		
func connect_to_npcs():
	var npcs = get_tree().get_nodes_in_group("npcs")
	print("Found ", npcs.size(), " NPCs in group 'npcs'")
	for npc in npcs:
		print("Connecting to NPC: ", npc.name)
		if npc.has_signal("dialogue_requested"):
			npc.connect("dialogue_requested", self, "_on_dialogue_requested")
			print("Successfully connected to ", npc.name)
		else:
			print("NPC ", npc.name, " doesn't have dialogue_requested signal")

func _on_dialogue_requested(dialogue_data):
	print("Player received dialogue request for: ", dialogue_data.character_name)
	if dialogue_manager:
		print("Starting dialogue with DialogueManager")
		dialogue_manager.start_dialogue(dialogue_data)
	else:
		print("DialogueManager not found!")

func set_stop_input(value: bool):
	   stop_input = value
