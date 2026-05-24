extends CharacterBody3D

@export var speed := 2.5
@export var stop_distance := 1.5
var is_dead := false
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var player = get_tree().root.find_child("Michiko", true, false)

# Updated path based on your scene tree screenshot
@onready var anim_player = $AnimationPlayer 

func _ready():
	add_to_group("enemies")
	
	if anim_player:
		# --- DEBUG PRINT: Look at the Output tab at the bottom of Godot ---
		var anim_list = anim_player.get_animation_list()
		print("Jett's available animations: ", anim_list)
		
		if anim_list.size() > 0:
			# This plays the VERY FIRST animation found automatically
			anim_player.play(anim_list[0]) 
	else:
		print("ERROR: AnimationPlayer still not found! Make sure it's named exactly 'AnimationPlayer'.")

func _physics_process(delta):
	if is_dead: return 

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0

	if is_instance_valid(player):
		var player_pos = player.global_position
		var enemy_pos = global_position
		
		var look_target = player_pos
		look_target.y = enemy_pos.y 
		if enemy_pos.distance_to(look_target) > 0.1:
			look_at(look_target, Vector3.UP)
		
		var distance = enemy_pos.distance_to(player_pos)
		if distance > stop_distance:
			var direction = (player_pos - enemy_pos).normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			
			# If there is a second animation for running, it would be anim_list[1]
			# For now, let's keep the fighting stance looping
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)
			
	move_and_slide()

func take_damage():
	if is_dead: return 
	is_dead = true
	velocity = Vector3.ZERO
	remove_from_group("enemies")
	
	if anim_player:
		anim_player.stop()
	
	var tween = create_tween()
	tween.tween_property(self, "rotation_degrees:x", 90, 0.4).set_trans(Tween.TRANS_BOUNCE)
	
	await get_tree().create_timer(1.5).timeout
	queue_free()
