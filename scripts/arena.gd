extends Node3D

func _ready() -> void:
 $UI/Touch.visible = OS.has_feature("mobile")
