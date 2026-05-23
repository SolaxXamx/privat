extends RigidBody3D
class_name ItemRecuperable

## Nom affiché quand le joueur regarde l'objet.
@export var nom_item: String = "Objet"

## Distance maximale pour récupérer cet objet.
@export var distance_recuperation: float = 3.0

var _gravity_scale_depart: float = 1.0
var _collision_layer_depart: int = 1
var _collision_mask_depart: int = 1
var _parent_depart: Node = null


func _ready() -> void:
	_gravity_scale_depart = gravity_scale
	_collision_layer_depart = collision_layer
	_collision_mask_depart = collision_mask
	_parent_depart = get_parent()


func recuperer(main: Node3D) -> void:
	if main == null:
		return

	# L'objet n'a plus de gravité pendant qu'il est dans la main.
	gravity_scale = 0.0
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	# On désactive les collisions pour éviter que l'objet pousse le joueur.
	collision_layer = 0
	collision_mask = 0

	# On met l'objet dans le node Main, donc il suit la caméra si Main est enfant de la caméra.
	reparent(main)
	transform = Transform3D.IDENTITY


func lacher(parent_scene: Node, transform_depart: Transform3D, force_lancer: Vector3 = Vector3.ZERO) -> void:
	var nouveau_parent := parent_scene
	if nouveau_parent == null:
		nouveau_parent = _parent_depart

	if nouveau_parent != null:
		reparent(nouveau_parent)

	global_transform = transform_depart
	gravity_scale = _gravity_scale_depart
	collision_layer = _collision_layer_depart
	collision_mask = _collision_mask_depart
	freeze = false

	if force_lancer != Vector3.ZERO:
		apply_central_impulse(force_lancer)
