extends RigidBody3D

@export var nom: String = "Clé spéciale"  # Nom de l'objet à ramasser

func ramasser(joueur):
	
	var copie = duplicate()
	joueur.main.add_child(copie)
	copie.position = Vector3(0.2,-0.2,-0.5)
	freeze = true       # bloque physique
	gravity_scale = 0   # enlève gravité
	copie.rotation = Vector3(0,90,0)
	joueur.objet_tenu = copie
	visible = false
	collision_layer = 0
