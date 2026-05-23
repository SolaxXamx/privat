extends CharacterBody3D
class_name MovementController

# --- Parametres sol ---
@export var gravity_multiplier := 3.0
@export var speed := 20.0
@export var crouch_speed := 5.0
@export var acceleration := 15.0
@export var deceleration := 19.0
@export var jump_height := 6.0

# --- Bunny hop ---
@export var auto_bhop := true
@export var air_acceleration := 15.0
@export var air_wish_speed := 3.0
@export var ground_friction := 2.5
@export var bhop_friction := 0.02
@export var jump_buffer_time := 0.12
@export var coyote_time := 0.10

# --- Accroupi ---
@export var standing_head_height := 1.6      # hauteur des yeux (était 0.64)
@export var crouching_head_height := 0.7     # hauteur accroupi (était 0.1)
@export var standing_collider_height := 1.8  # taille capsule debout (était 2.0)
@export var crouching_collider_height := 0.5 # taille capsule accroupi (était 0.15)
@export var crouch_transition_speed := 10.0

var objet_tenu = null
@onready var main = $Tete/Camera3D/Main

# --- Souris ---
@export var sensibilite_souris := 0.002
@onready var head := get_node_or_null("Tete") as Node3D
@onready var ray_interaction = head.get_node_or_null("Ray")
# --- Variables internes ---
var direction := Vector3.ZERO
var input_axis := Vector2.ZERO
var horizontal_speed := 0.0
var is_crouching := false
var standing_collision_offset_y := 0.0
var horizontal_velocity_magnitude := 0.0

var _jump_buffer_timer := 0.0
var _coyote_timer := 0.0
var _was_on_floor := false

@onready var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_multiplier
@onready var camera := get_node_or_null("Tete/Camera3D") as Camera3D
@onready var collision_shape := get_node_or_null("Collision") as CollisionShape3D
var collider: CapsuleShape3D = null

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		collider = collision_shape.shape as CapsuleShape3D
		standing_collision_offset_y = collision_shape.position.y
		standing_collider_height = collider.height
		floor_snap_length = 0.3

	# INITIALISE ici
	if head:
		ray_interaction = head.get_node_or_null("Ray")
		if ray_interaction:
			ray_interaction.object_detected.connect(_on_object_detected)
			ray_interaction.object_interacted.connect(_on_object_interacted)


func _on_object_detected(obj):
	print("Objet visé :", obj)

func _on_object_interacted(obj):
	print("Objet ramassé par le joueur :", obj)



func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and head and camera:
		rotate_y(-event.relative.x * sensibilite_souris)
		head.rotate_x(-event.relative.y * sensibilite_souris)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if event is InputEventMouseButton and event.pressed:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	# Input deplacement
	input_axis = Input.get_vector("move_back", "move_forward", "move_left", "move_right")
	direction_input()
	update_crouch_state(delta)

	# Jump buffer
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	elif _jump_buffer_timer > 0.0:
		_jump_buffer_timer -= delta

	# Coyote time
	if _was_on_floor and not is_on_floor():
		_coyote_timer = coyote_time
	elif _coyote_timer > 0.0:
		_coyote_timer -= delta

	var can_jump := is_on_floor() or _coyote_timer > 0.0
	var wants_jump := _jump_buffer_timer > 0.0
	if auto_bhop:
		wants_jump = Input.is_action_pressed("jump")

	if is_on_floor():
		if velocity.y < 0:
			velocity.y = 0
		if can_jump and wants_jump:
			_do_jump()
		accelerate_ground(delta)
	else:
		velocity.y -= gravity * delta
		if can_jump and wants_jump:
			_do_jump()
		accelerate_air(delta)

	_was_on_floor = is_on_floor()
	horizontal_velocity_magnitude = Vector2(velocity.x, velocity.z).length()
	move_and_slide()


func _do_jump() -> void:
	velocity.y = jump_height
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0


func direction_input() -> void:
	direction = Vector3.ZERO
	var aim: Basis = get_global_transform().basis
	if input_axis.x >= 0.5:
		direction -= aim.z
	if input_axis.x <= -0.5:
		direction += aim.z
	if input_axis.y <= -0.5:
		direction -= aim.x
	if input_axis.y >= 0.5:
		direction += aim.x
	direction.y = 0
	direction = direction.normalized()


func accelerate_ground(delta: float) -> void:
	var temp_vel := velocity
	temp_vel.y = 0
	var current_hspeed := temp_vel.length()

	# Friction sol style CS
	var friction_speed: float = max(current_hspeed, 0.1)
	var drop: float = friction_speed * ground_friction * delta
	var new_speed: float = max(current_hspeed - drop, 0.0)
	if current_hspeed > 0.0:
		temp_vel *= new_speed / current_hspeed

	velocity.x = temp_vel.x
	velocity.z = temp_vel.z

	# Acceleration vers la direction
	var target := direction * horizontal_speed
	var add_vel := target - Vector3(velocity.x, 0, velocity.z)
	var accel := acceleration * delta
	if add_vel.length() < accel:
		velocity.x = target.x
		velocity.z = target.z
	else:
		velocity.x += add_vel.normalized().x * accel
		velocity.z += add_vel.normalized().z * accel


func accelerate_air(delta: float) -> void:
	if direction == Vector3.ZERO:
		return
	# CS style : wish_speed bas dans les airs mais momentum conserve
	var wish_speed := air_wish_speed
	var current_speed := Vector3(velocity.x, 0, velocity.z).dot(direction)
	var add_speed := wish_speed - current_speed
	if add_speed <= 0.0:
		return
	var accel_speed := air_acceleration * wish_speed * delta
	if accel_speed > add_speed:
		accel_speed = add_speed
	velocity.x += direction.x * accel_speed
	velocity.z += direction.z * accel_speed


func update_crouch_state(delta: float) -> void:
	var wants_to_crouch := Input.is_action_pressed("crouch")
	is_crouching = wants_to_crouch
	if not wants_to_crouch and not can_stand_up():
		is_crouching = true

	horizontal_speed = speed
	if is_crouching:
		horizontal_speed = min(speed, crouch_speed)

	if head:
		var target_head_height := crouching_head_height if is_crouching else standing_head_height
		head.position.y = lerp(head.position.y, target_head_height, delta * crouch_transition_speed)

	if collider and collision_shape:
		var target_collider_height := crouching_collider_height if is_crouching else standing_collider_height
		collider.height = lerp(collider.height, target_collider_height, delta * crouch_transition_speed)
		var target_offset_y := standing_collision_offset_y - ((standing_collider_height - target_collider_height) * 0.5)
		collision_shape.position.y = lerp(collision_shape.position.y, target_offset_y, delta * crouch_transition_speed)


func can_stand_up() -> bool:
	if not collider or not collision_shape:
		return true
	var stand_shape := CapsuleShape3D.new()
	stand_shape.radius = collider.radius
	stand_shape.height = standing_collider_height
	var stand_local_transform := collision_shape.transform
	stand_local_transform.origin.y = standing_collision_offset_y
	var query := PhysicsShapeQueryParameters3D.new()
	query.set_shape(stand_shape)
	query.transform = global_transform * stand_local_transform
	query.exclude = [self]
	query.collision_mask = collision_mask
	var space_state := get_world_3d().direct_space_state
	var hits := space_state.intersect_shape(query, 1)
	return hits.is_empty()
