extends SceneTree
func _initialize():
	root.add_child(preload("res://../tests/p1.gd").new())
