extends RayCast3D

signal object_detected(obj)
signal object_interacted(obj)

func _process(_delta):
	if is_colliding():
		var obj = get_collider()
		if obj and obj.has_method("ramasser"):
			emit_signal("object_detected", obj)
			if Input.is_action_just_pressed("ui_accept"):
				obj.ramasser(owner)
				emit_signal("object_interacted", obj)
