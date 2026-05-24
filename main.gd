extends Node3D

@onready var player = $Michiko 
@onready var score_label = $CanvasLayer/ScoreLabel
@onready var time_label = $CanvasLayer/TimeLabel
@onready var crosshair = $CanvasLayer/Crosshair
@onready var shoot_sound = $Michiko/ShootSound 
# Reference to your existing music node under World (Main)
@onready var background_music = $BackgroundMusic 

var udp := PacketPeerUDP.new()
var port := 4242
var speed := 8.0          
var strafe_speed := 15.0  
var kills := 0
var time_left := 60.0     
var can_shoot := true
var game_over_triggered := false

func _ready():
	udp.close()
	var err = udp.bind(port)
	if err == OK:
		print("UDP Bind Success: Listening on port 4242")
	
	# Start background music immediately when the scene loads
	if background_music:
		background_music.play()

func _process(_delta):
	if time_left > 0:
		time_left -= _delta
		if time_label:
			time_label.text = "Time: " + str(int(time_left))
	else:
		# Check if we just hit game over to stop music once
		if not game_over_triggered:
			game_over_triggered = true
			if background_music:
				background_music.stop()
		
		if time_label: 
			time_label.text = "GAME OVER"
		return

	if is_instance_valid(player):
		player.velocity = Vector3.ZERO 

	if udp.get_available_packet_count() > 0:
		var msg = udp.get_packet().get_string_from_utf8()
		
		if is_instance_valid(player):
			var forward_dir = -player.global_transform.basis.z
			var right_dir = player.global_transform.basis.x
			
			match msg:
				"FORWARD":
					player.velocity = forward_dir * speed
				"LEFT":
					player.velocity = -right_dir * strafe_speed
				"RIGHT":
					player.velocity = right_dir * strafe_speed
				"SHOOT":
					shoot_effect()
	
	if is_instance_valid(player) and player.has_method("move_and_slide"):
		player.move_and_slide()

func shoot_effect():
	if not can_shoot: return
	var cam = player.find_child("Camera3D", true)
	var ray = player.find_child("RayCast3D", true)
	if not cam or not ray: return

	can_shoot = false
	
	# Play gun sound effect
	if shoot_sound:
		shoot_sound.play()
	
	var tracer = create_bullet_mesh(Color.YELLOW)
	get_tree().root.add_child(tracer)
	tracer.global_transform = cam.global_transform
	tracer.global_position -= cam.global_transform.basis.z * 1.5

	if ray.is_colliding():
		var target = ray.get_collider()
		# Check if target exists and has take_damage method
		if target.has_method("take_damage") and not target.is_dead:
			target.take_damage()
			update_score()

	var target_pos = tracer.global_position - cam.global_transform.basis.z * 80
	animate_bullet(tracer, target_pos)
	
	if crosshair:
		for line in crosshair.get_children(): line.color = Color.RED
	
	# Cooldown for both the visual flash and the shooting trigger
	await get_tree().create_timer(0.3).timeout 
	if crosshair:
		for line in crosshair.get_children(): line.color = Color.GREEN
	can_shoot = true

func create_bullet_mesh(color: Color) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = Vector3(0.1, 0.1, 2.0)
	m.mesh = b
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 8.0
	m.material_override = mat
	return m

func animate_bullet(obj, target):
	var tween = create_tween()
	tween.tween_property(obj, "global_position", target, 0.2)
	tween.finished.connect(func(): if is_instance_valid(obj): obj.queue_free())

func update_score():
	kills += 1
	if score_label:
		score_label.text = "Kills: " + str(kills)
