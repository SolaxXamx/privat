extends Node

## Mets ce script sur le joueur ou sur la caméra.
## Dans joueur.tscn, crée un Marker3D nommé "Main" comme enfant de la Camera3D.
## Place Main devant la caméra, par exemple position z = -1.2.

@export var camera_path: NodePath
@export var main_path: NodePath
@export var distance_recuperation: float = 3.0
@export var action_recuperer: StringName = &"interagir"
@export var action_lacher: StringName = &"lacher"
@export var force_lancer: float = 5
@export var distance_interaction_porte: float = 3.0
@export var inventaire_path: NodePath
@export var crosshair_path: NodePath
@export var texture_crosshair_normal: Texture2D
@export var texture_crosshair_interaction: Texture2D

var item_tenu: RigidBody3D = null
var objets_slots: Array[RigidBody3D] = []
var slot_selectionne: int = 0

var camera: Camera3D = null
var main: Node3D = null
var inventaire: Node = null
var crosshair: TextureRect = null


func _ready() -> void:
	for i in range(5):
		objets_slots.append(null)

	camera = _get_node_depuis_path(camera_path) as Camera3D
	main = _get_node_depuis_path(main_path) as Node3D
	inventaire = _get_node_depuis_path(inventaire_path)
	crosshair = _get_node_depuis_path(crosshair_path) as TextureRect

	if camera == null:
		camera = _chercher_camera(owner if owner != null else self)

	if main == null and camera != null:
		main = camera.get_node_or_null("Main") as Node3D

	if main == null:
		main = _chercher_node3d_par_nom(owner if owner != null else self, "Main")

	if camera == null:
		push_warning("SystemeRecuperationItem : Camera3D introuvable. Renseigne camera_path.")

	if main == null:
		push_warning("SystemeRecuperationItem : node Main introuvable. Renseigne main_path ou ajoute Camera3D/Main.")

	if inventaire == null:
		inventaire = _chercher_node_par_methode(owner if owner != null else self, "mettre_objet")

	if inventaire == null and get_tree().current_scene != null:
		inventaire = _chercher_node_par_methode(get_tree().current_scene, "mettre_objet")

	if crosshair == null and inventaire != null:
		crosshair = _chercher_crosshair(inventaire)

	if crosshair == null:
		crosshair = _chercher_crosshair(owner if owner != null else self)

	if crosshair == null and get_tree().current_scene != null:
		crosshair = _chercher_crosshair(get_tree().current_scene)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var bouton: InputEventMouseButton = event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_WHEEL_UP:
			selectionner_slot_precedent()
		elif bouton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			selectionner_slot_suivant()

	if event is InputEventKey and event.pressed and not event.echo:
		var touche: InputEventKey = event as InputEventKey
		if touche.keycode >= KEY_1 and touche.keycode <= KEY_5:
			selectionner_slot(touche.keycode - KEY_1)
		elif touche.physical_keycode >= KEY_1 and touche.physical_keycode <= KEY_5:
			selectionner_slot(touche.physical_keycode - KEY_1)


func _physics_process(_delta: float) -> void:
	mettre_a_jour_crosshair()

	if _action_appuyee(action_recuperer, &"ui_accept"):
		if item_tenu == null and recuperer_item_devant_camera():
			return

		_essayer_interagir_porte()

	if _action_appuyee(action_lacher, &"ui_cancel") and item_tenu != null:
		lacher_item()


func mettre_a_jour_crosshair() -> void:
	if crosshair == null or texture_crosshair_normal == null or texture_crosshair_interaction == null:
		return

	if _peut_interagir_devant_camera():
		crosshair.texture = texture_crosshair_interaction
	else:
		crosshair.texture = texture_crosshair_normal


func _peut_interagir_devant_camera() -> bool:
	if item_tenu == null and _trouver_item_devant_camera() != null:
		return true

	return _trouver_porte_devant_camera() != null


func recuperer_item_devant_camera() -> bool:
	if camera == null or main == null:
		return false

	var item: RigidBody3D = _trouver_item_devant_camera()
	if item == null:
		return false

	var slot_libre: int = _premier_slot_objet_vide()
	if slot_libre == -1:
		print("Inventaire plein !")
		return false

	objets_slots[slot_libre] = item
	_ajouter_item_ui(slot_libre, _get_nom_item(item))
	selectionner_slot(slot_libre)
	return true


func lacher_item() -> void:
	if item_tenu == null or camera == null or main == null:
		return

	var objet: RigidBody3D = item_tenu
	objets_slots[slot_selectionne] = null
	_retirer_item_ui(slot_selectionne)
	item_tenu = null

	var parent_scene: Node = get_tree().current_scene
	var transform_depart: Transform3D = main.global_transform
	var direction_lancer: Vector3 = -camera.global_transform.basis.z.normalized()
	objet.call("lacher", parent_scene, transform_depart, direction_lancer * force_lancer)
	selectionner_slot(slot_selectionne)


func selectionner_slot(index: int) -> void:
	if index < 0 or index >= objets_slots.size():
		return

	if item_tenu != null:
		item_tenu.visible = false

	slot_selectionne = index
	item_tenu = objets_slots[slot_selectionne]
	if item_tenu != null:
		item_tenu.visible = true
		item_tenu.call("recuperer", main)

	if inventaire != null and inventaire.has_method("selectionner_slot"):
		inventaire.call("selectionner_slot", slot_selectionne)


func selectionner_slot_suivant() -> void:
	selectionner_slot((slot_selectionne + 1) % objets_slots.size())


func selectionner_slot_precedent() -> void:
	selectionner_slot((slot_selectionne - 1 + objets_slots.size()) % objets_slots.size())


func _premier_slot_objet_vide() -> int:
	for i in range(objets_slots.size()):
		if objets_slots[i] == null:
			return i

	return -1


func _ajouter_item_ui(index: int, nom_item: String) -> void:
	if inventaire != null and inventaire.has_method("mettre_objet"):
		inventaire.call("mettre_objet", index, nom_item)


func _retirer_item_ui(index: int) -> void:
	if inventaire != null and inventaire.has_method("retirer_objet"):
		inventaire.call("retirer_objet", index)


func _get_nom_item(item: Node) -> String:
	var nom_item_variant: Variant = item.get("nom_item")
	if nom_item_variant is String:
		var nom_item: String = nom_item_variant as String
		if not nom_item.is_empty():
			return nom_item

	return item.name


func _essayer_interagir_porte() -> bool:
	var porte: Node = _trouver_porte_devant_camera()
	if porte == null:
		return false

	porte.call("interagir", item_tenu)
	return true


func _trouver_porte_devant_camera() -> Node:
	if camera == null:
		return null

	var depart: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z.normalized()
	var arrivee: Vector3 = depart + direction * distance_interaction_porte
	var requete: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(depart, arrivee)
	requete.collide_with_areas = true
	requete.collide_with_bodies = true

	var resultat: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(requete)
	if resultat.is_empty():
		return null

	var body: Object = resultat.get("collider") as Object
	if body is Node:
		var node: Node = body as Node
		while node != null:
			if node.is_in_group("porte_interactive") and node.has_method("interagir"):
				return node

			node = node.get_parent()

	return null


func _trouver_item_devant_camera() -> RigidBody3D:
	var depart: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z.normalized()
	var arrivee: Vector3 = depart + direction * distance_recuperation
	var requete: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(depart, arrivee)
	requete.collide_with_areas = true
	requete.collide_with_bodies = true

	var resultat: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(requete)
	if resultat.is_empty():
		return null

	var collider: Object = resultat.get("collider") as Object
	if not collider is Node:
		return null

	var item: RigidBody3D = _trouver_item_depuis_node(collider as Node)
	if item == null:
		return null

	var distance_item: float = distance_recuperation
	var distance_exportee: Variant = item.get("distance_recuperation")
	if distance_exportee is float:
		distance_item = distance_exportee as float

	if depart.distance_to(item.global_position) <= distance_item:
		return item

	return null


func _trouver_item_depuis_node(node_depart: Node) -> RigidBody3D:
	var node: Node = node_depart
	while node != null:
		if node is RigidBody3D and _node_est_item_recuperable(node):
			return node as RigidBody3D

		node = node.get_parent()

	return null


func _node_est_item_recuperable(node: Node) -> bool:
	return node.is_in_group("item_recuperable") or (node.has_method("recuperer") and node.has_method("lacher"))


func _get_node_depuis_path(path: NodePath) -> Node:
	if str(path).is_empty():
		return null

	return get_node_or_null(path)


func _chercher_node_par_methode(node: Node, methode: String) -> Node:
	if node.has_method(methode):
		return node

	for enfant in node.get_children():
		var node_trouve: Node = _chercher_node_par_methode(enfant, methode)
		if node_trouve != null:
			return node_trouve

	return null


func _chercher_crosshair(node: Node) -> TextureRect:
	var noms_possibles: Array[String] = ["Crosshair", "crosshair", "CrossHair", "Viseur", "viseur", "TextureRect", "TextureRec", "Texture Rec", "TexturRec", "Textur Rec", "textur_rec", "textur rec"]
	return _chercher_texturerect_par_noms(node, noms_possibles)


func _chercher_texturerect_par_noms(node: Node, noms_possibles: Array[String]) -> TextureRect:
	if node is TextureRect:
		for nom in noms_possibles:
			if node.name == nom:
				return node as TextureRect

	for enfant in node.get_children():
		var texture_rect_trouve: TextureRect = _chercher_texturerect_par_noms(enfant, noms_possibles)
		if texture_rect_trouve != null:
			return texture_rect_trouve

	return null


func _chercher_camera(node: Node) -> Camera3D:
	if node is Camera3D:
		return node as Camera3D

	for enfant in node.get_children():
		var camera_trouvee: Camera3D = _chercher_camera(enfant)
		if camera_trouvee != null:
			return camera_trouvee

	return null


func _chercher_node3d_par_nom(node: Node, nom: String) -> Node3D:
	if node is Node3D and node.name == nom:
		return node as Node3D

	for enfant in node.get_children():
		var node_trouve: Node3D = _chercher_node3d_par_nom(enfant, nom)
		if node_trouve != null:
			return node_trouve

	return null


func _action_appuyee(action: StringName, fallback: StringName) -> bool:
	if InputMap.has_action(action):
		return Input.is_action_just_pressed(action)

	if InputMap.has_action(fallback):
		return Input.is_action_just_pressed(fallback)

	return false
