extends Node

func _ready() -> void:
 var arena=preload("res://scenes/arena.tscn").instantiate()
 add_child(arena)
 arena.set_physics_process(false)
 arena.touch.visible=true
 arena.fighters[0].x=-0.52
 arena.fighters[1].x=0.52
 arena.strike(0,4)
 for i in range(60):
  arena._physics_process(1.0/60)
  if arena.training_damage>0:
   break
 await RenderingServer.frame_post_draw
 var shot=get_viewport().get_texture().get_image()
 get_tree().quit(shot.save_png("res://build/fight.png"))
