extends Node

func _ready() -> void:
 call_deferred("run")

func run() -> void:
 for index in range(Session.roster.size()):
  Session.player=index
  Session.enemy=(index+1)%Session.roster.size()
  var arena=preload("res://scenes/arena.tscn").instantiate()
  add_child(arena)
  arena.set_physics_process(false)
  if arena.fighters.size()!=2:
   fail("Missing model")
   return
  for attack in range(1,5):
   arena.reset_round()
   arena.fighters[0].x=-0.45
   arena.fighters[1].x=0.45
   arena.strike(0,attack)
   if arena.fighters[0].last=="" or arena.fighters[0].body.frame!=3:
    fail("Missing attack animation %s / %d" % [Session.roster[index].id,attack])
    return
   var saw_contact:=false
   for tick in range(85):
    arena._physics_process(1.0/60.0)
    if arena.fighters[0].body.frame==3+attack:
     saw_contact=true
   if not saw_contact or arena.training_damage<=0 or arena.fighters[1].hp!=1000:
    fail("Training hit failed")
    return
  arena.free()
 print("Combat verified for six fighters and four attacks each")
 get_tree().quit()

func fail(reason:String) -> void:
 push_error(reason)
 get_tree().quit(1)
