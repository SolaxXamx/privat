extends CanvasLayer

const NOMBRE_SLOTS: int = 5

# Les noms des objets gardés par le joueur. "" = slot vide.
var slots: Array[String] = []
var slot_selectionne: int = 0

@onready var liste_objets: ItemList = get_node_or_null("BarreInventaire/ItemList") as ItemList


func _ready() -> void:
	for i in range(NOMBRE_SLOTS):
		slots.append("")

	mettre_a_jour_affichage()


func ajouter_objet(nom_objet: String) -> bool:
	var index: int = premier_slot_vide()
	if index == -1:
		print("Inventaire plein !")
		return false

	mettre_objet(index, nom_objet)
	return true


func mettre_objet(index: int, nom_objet: String) -> void:
	if not _index_est_valide(index):
		print("Slot invalide : ", index + 1)
		return

	slots[index] = nom_objet
	selectionner_slot(index)
	print("Objet ajouté au slot ", index + 1, ": ", nom_objet)


func retirer_objet(index: int) -> String:
	if not _index_est_valide(index):
		print("Slot invalide : ", index + 1)
		return ""

	var objet: String = slots[index]
	slots[index] = ""
	print("Objet retiré du slot ", index + 1)
	mettre_a_jour_affichage()
	return objet


func selectionner_slot(index: int) -> void:
	if not _index_est_valide(index):
		return

	slot_selectionne = index
	mettre_a_jour_affichage()


func selectionner_slot_suivant() -> void:
	selectionner_slot((slot_selectionne + 1) % NOMBRE_SLOTS)


func selectionner_slot_precedent() -> void:
	selectionner_slot((slot_selectionne - 1 + NOMBRE_SLOTS) % NOMBRE_SLOTS)


func premier_slot_vide() -> int:
	for i in range(slots.size()):
		if slots[i].is_empty():
			return i

	return -1


func get_nom_slot(index: int) -> String:
	if not _index_est_valide(index):
		return ""

	return slots[index]


func mettre_a_jour_affichage() -> void:
	if liste_objets == null:
		push_warning("ItemList introuvable : vérifie le chemin BarreInventaire/ItemList dans ui_inventaire.tscn.")
		return

	liste_objets.clear()

	for i in range(slots.size()):
		var prefixe: String = "> " if i == slot_selectionne else "  "
		var nom_objet: String = slots[i]
		if nom_objet.is_empty():
			liste_objets.add_item("%s%d : Vide" % [prefixe, i + 1])
		else:
			liste_objets.add_item("%s%d : %s" % [prefixe, i + 1, nom_objet])

	liste_objets.select(slot_selectionne)


func afficher_inventaire() -> void:
	print("--- Inventaire ---")

	for i in range(slots.size()):
		var nom_objet: String = slots[i]
		if nom_objet.is_empty():
			print("Slot ", i + 1, ": Vide")
		else:
			print("Slot ", i + 1, ": ", nom_objet)

	print("Slot sélectionné : ", slot_selectionne + 1)
	print("------------------")


func _index_est_valide(index: int) -> bool:
	return index >= 0 and index < slots.size()
