extends Node3D

@export var enemy_scene: PackedScene 
@export var spawn_distance_ahead := 25.0  # How far forward they spawn
@export var spawn_width := 6.0            # Side-to-side randomness
@export var max_enemies := 5     

var is_spawning = false 

# Finds the player so the spawner knows where 'forward' is
@onready var player = get_tree().root.find_child("Michiko", true, false)

func _ready():
	spawn_batch()

func _process(_delta):
	if is_spawning: return
	
	var living_enemies = get_tree().get_nodes_in_group("enemies")
	if living_enemies.size() == 0:
		spawn_batch()

func spawn_batch():
	if enemy_scene == null: return
	if not is_instance_valid(player): return
		
	is_spawning = true
	await get_tree().create_timer(1.0).timeout
	
	var amount = randi_range(3, max_enemies)
	
	for i in range(amount):
		var enemy = enemy_scene.instantiate()
		get_parent().add_child(enemy)
		
		# --- DYNAMIC FORWARD SPAWNING ---
		# 1. Get player position and their forward direction (negative Z)
		var player_pos = player.global_position
		var forward = -player.global_transform.basis.z 
		
		# 2. Calculate a spot ahead of the player
		# We add some random width (X) and random depth (Z)
		var offset_x = randf_range(-spawn_width, spawn_width)
		var offset_z = randf_range(spawn_distance_ahead, spawn_distance_ahead + 10.0)
		
		# 3. Position the enemy based on player's current location
		enemy.global_position = player_pos + (forward * offset_z) + (player.global_transform.basis.x * offset_x)
		enemy.global_position.y = 1.5 # Drop onto floor
		
	is_spawning = false
