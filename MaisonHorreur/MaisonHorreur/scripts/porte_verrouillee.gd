extends Node3D

## Porte simple : elle s'ouvre si le joueur tient le bon objet.
## Si ce node est le parent de toute la scène, ne le déplace pas et ne le fais pas tourner.
## Dans ce cas, renseigne :
## - porte_a_tourner_path : le Node3D de la vraie porte à animer.
## - charniere_path : un Marker3D placé au bord de la porte, côté charnière.

@export var nom_objet_requis: String = "Clé"
@export var angle_ouverture_degres: float = 90.0
@export var temps_ouverture: float = 0.35
@export var verrouillee: bool = true
@export var ouverte: bool = false

## Node3D de la porte à déplacer. Laisse vide pour utiliser ce node.
@export var porte_a_tourner_path: NodePath

## Marker3D/Node3D placé sur la charnière. Laisse vide pour tourner autour de l'origine de la porte.
@export var charniere_path: NodePath

var _porte_a_tourner: Node3D = null
var _charniere: Node3D = null
var _transform_fermee: Transform3D = Transform3D.IDENTITY
var _progression_ouverture: float = 0.0
var _tween_porte: Tween = null


func _ready() -> void:
	add_to_group("porte_interactive")
	_porte_a_tourner = _get_node3d_depuis_path(porte_a_tourner_path, self)
	_charniere = _get_node3d_depuis_path(charniere_path, _porte_a_tourner)
	_transform_fermee = _porte_a_tourner.global_transform
	_progression_ouverture = 1.0 if ouverte else 0.0
	_appliquer_progression(_progression_ouverture)


func interagir(item_tenu: Node) -> bool:
	if ouverte:
		fermer()
		return true

	if verrouillee and not _item_est_bonne_cle(item_tenu):
		print("La porte est verrouillée. Il faut : ", nom_objet_requis)
		return false

	verrouillee = false
	ouvrir()
	return true


func ouvrir() -> void:
	ouverte = true
	_animer_vers(1.0)


func fermer() -> void:
	ouverte = false
	_animer_vers(0.0)


func _item_est_bonne_cle(item_tenu: Node) -> bool:
	if nom_objet_requis.is_empty():
		return true

	if item_tenu == null:
		return false

	var nom_item_variant: Variant = item_tenu.get("nom_item")
	if nom_item_variant is String:
		var nom_item: String = nom_item_variant as String
		return nom_item == nom_objet_requis

	return false


func _get_node3d_depuis_path(path: NodePath, fallback: Node3D) -> Node3D:
	if not str(path).is_empty():
		var node: Node3D = get_node_or_null(path) as Node3D
		if node != null:
			return node

	return fallback


func _animer_vers(progression_cible: float) -> void:
	if _tween_porte != null:
		_tween_porte.kill()

	_tween_porte = create_tween()
	_tween_porte.tween_method(_appliquer_progression, _progression_ouverture, progression_cible, temps_ouverture)


func _appliquer_progression(progression: float) -> void:
	_progression_ouverture = progression

	var angle: float = deg_to_rad(angle_ouverture_degres) * progression
	if _charniere == null or _charniere == _porte_a_tourner:
		_porte_a_tourner.global_transform = _transform_fermee.rotated(Vector3.UP, angle)
		return

	var pivot_transform: Transform3D = Transform3D(Basis(), _charniere.global_position)
	var rotation_transform: Transform3D = Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO)
	_porte_a_tourner.global_transform = pivot_transform * rotation_transform * pivot_transform.affine_inverse() * _transform_fermee
