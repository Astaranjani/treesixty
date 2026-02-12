extends CharacterBody2D

# === MOVEMENT SETTINGS ===
const SPEED = 500.0
const JUMP_HEIGHT = 200.0
const JUMP_DISTANCE = 400.0
const ATTACK_DURATION = 0.4

# === STATE ===
var is_attacking = false
var is_jumping = false
var attack_timer = 0.0
var jump_timer = 0.0
var jump_start_pos = Vector2.ZERO
var jump_target_pos = Vector2.ZERO
var tile_height = 8
var base_y = 0
var current_layer = 0
var target_layer = 0

# === AUDIO ===
var jumpAudio = preload("res://assets/audio/sfx/myinstants.mp3")

# === REFERENCES ===
@onready var sprite = $AnimatedSprite2D
@onready var camera = $Camera2D
@onready var audio_player = $AudioStreamPlayer2D

func _ready():
	sprite.play("idle")
	sprite.speed_scale = 1.5
	add_to_group("player")
	base_y = global_position.y

func _physics_process(delta):
	# Handle attack timer
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0:
			is_attacking = false
			sprite.play("idle")
	
	# Handle jump
	if is_jumping:
		handle_jump(delta)
		return
	
	# Handle attacking
	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	# Handle movement
	handle_movement()
	
	# Update animation
	update_animation()
	
	# Move character
	move_and_slide()
	
	# Adjust height
	adjust_height_for_tiles()
	
	# Check water death - DISABLED FOR NOW
	# check_water_death()

func handle_movement():
	var input_dir = Vector2.ZERO
	
	if Input.is_key_pressed(KEY_W):
		input_dir.y = -1
	if Input.is_key_pressed(KEY_S):
		input_dir.y = 1
	if Input.is_key_pressed(KEY_A):
		input_dir.x = -1
	if Input.is_key_pressed(KEY_D):
		input_dir.x = 1
	
	var iso_dir = cartesian_to_isometric(input_dir)
	
	if iso_dir != Vector2.ZERO:
		velocity = iso_dir.normalized() * SPEED
		if iso_dir.x != 0:
			sprite.flip_h = (iso_dir.x < 0)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)

func cartesian_to_isometric(cartesian: Vector2) -> Vector2:
	var iso = Vector2.ZERO
	iso.x = cartesian.x - cartesian.y
	iso.y = (cartesian.x + cartesian.y) * 0.5
	return iso

func handle_jump(delta):
	jump_timer += delta
	var progress = jump_timer / 0.4
	
	if progress >= 1.0:
		is_jumping = false
		current_layer = target_layer
		global_position = jump_target_pos
		velocity = Vector2.ZERO
		sprite.play("idle")
	else:
		var new_pos = jump_start_pos.lerp(jump_target_pos, progress)
		var jump_curve = sin(progress * PI)
		var jump_offset = jump_curve * JUMP_HEIGHT
		new_pos.y -= jump_offset
		global_position = new_pos

func adjust_height_for_tiles():
	if is_jumping:
		return
	
	var y_offset = base_y - global_position.y
	var estimated_layer = int(y_offset / tile_height)
	estimated_layer = clamp(estimated_layer, 0, 11)
	current_layer = estimated_layer
	z_index = current_layer

func get_layer_at_position(pos: Vector2) -> int:
	var y_offset = base_y - pos.y
	var layer = int(y_offset / tile_height)
	return clamp(layer, 0, 11)

func try_jump():
	if is_jumping or is_attacking:
		return
	
	var input_dir = Vector2.ZERO
	
	if Input.is_key_pressed(KEY_W):
		input_dir.y = -1
	if Input.is_key_pressed(KEY_S):
		input_dir.y = 1
	if Input.is_key_pressed(KEY_A):
		input_dir.x = -1
	if Input.is_key_pressed(KEY_D):
		input_dir.x = 1
	
	if input_dir == Vector2.ZERO:
		return
	
	var iso_dir = cartesian_to_isometric(input_dir).normalized()
	jump_start_pos = global_position
	jump_target_pos = global_position + (iso_dir * JUMP_DISTANCE)
	
	var next_layer = get_layer_at_position(jump_target_pos)
	var layer_diff = abs(next_layer - current_layer)
	
	if layer_diff <= 1:
		is_jumping = true
		jump_timer = 0.0
		target_layer = next_layer
		sprite.play("idle")
		
		# 🎧 PLAY AUDIO WHEN JUMP STARTS
		audio_player.stop()
		audio_player.stream = jumpAudio
		audio_player.play()
	else:
		# jump blocked
		pass

func attack():
	if is_attacking or is_jumping:
		return
	
	is_attacking = true
	attack_timer = ATTACK_DURATION
	velocity = Vector2.ZERO
	sprite.play("kicking")

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		
		if event.keycode == KEY_SPACE:
			try_jump()
		
		elif event.keycode == KEY_ENTER:
			attack()
		
		elif event.keycode == KEY_E:
			throw_item()
		
		elif event.keycode == KEY_X:
			kick()

func update_animation():
	if is_attacking or is_jumping:
		return
	
	if velocity.length() > 10:
		sprite.play("running")
	else:
		sprite.play("idle")

func kick():
	if is_attacking or is_jumping:
		return
	is_attacking = true
	attack_timer = ATTACK_DURATION
	sprite.play("kicking")

func throw_item():
	if is_attacking or is_jumping:
		return
	is_attacking = true
	attack_timer = 0.4
	sprite.play("throwing")

func take_damage():
	sprite.play("hurt")

func die():
	sprite.play("daying")
	set_physics_process(false)
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()
