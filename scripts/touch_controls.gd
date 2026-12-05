extends Control
signal movement(value: Vector2)
signal attack(button: int)
signal weapon_toggle

var stick_mode := true
var button_opacity := 0.15
var button_scale := 1.30
var movement_finger := -1
var fingers: Dictionary = {}
var direction := Vector2.ZERO
var config := ConfigFile.new()

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 if config.load("user://controls.cfg") == OK:
  stick_mode = config.get_value("touch","stick",true)
  button_opacity = config.get_value("touch","opacity",0.15)
  button_scale = config.get_value("touch","scale",1.30)

func configure(stick: bool, alpha: float, scale_factor: float) -> void:
 release_all()
 stick_mode = stick
 button_opacity = clampf(alpha,0.15,0.85)
 button_scale = clampf(scale_factor,0.8,1.3)
 config.set_value("touch","stick",stick_mode)
 config.set_value("touch","opacity",button_opacity)
 config.set_value("touch","scale",button_scale)
 config.save("user://controls.cfg")
 queue_redraw()

func center() -> Vector2:
 return Vector2(140, size.y - 145)

func attack_center(i: int) -> Vector2:
 var offsets := [Vector2(-70,0),Vector2(0,-70),Vector2(0,70),Vector2(70,0)]
 return Vector2(size.x-150,size.y-145) + offsets[i-1]*button_scale

func update_direction(p: Vector2) -> void:
 var raw := ((p-center())/(85.0*button_scale)).limit_length()
 direction = Vector2.ZERO if raw.length() < 0.22 else raw.normalized() * ((raw.length()-0.22)/0.78)
 if not stick_mode:
  direction = Vector2(signf(direction.x) if absf(direction.x)>0.25 else 0.0,signf(direction.y) if absf(direction.y)>0.25 else 0.0)
 movement.emit(direction)
 queue_redraw()

func _input(event: InputEvent) -> void:
 if not is_visible_in_tree():
  release_all()
  return
 if event is InputEventScreenTouch:
  if event.pressed:
   if event.position.distance_to(center()) < 115*button_scale and movement_finger == -1:
    movement_finger = event.index
    update_direction(event.position)
   else:
    for i in range(1,5):
     if event.position.distance_to(attack_center(i)) < 32*button_scale:
      fingers[event.index] = i
      if 1 in fingers.values() and 4 in fingers.values():
       weapon_toggle.emit()
      else:
       attack.emit(i)
      break
  else:
   fingers.erase(event.index)
   if movement_finger == event.index:
    movement_finger = -1
    direction = Vector2.ZERO
    movement.emit(direction)
    queue_redraw()
 elif event is InputEventScreenDrag and event.index == movement_finger:
  update_direction(event.position)

func release_all() -> void:
 movement_finger = -1
 fingers.clear()
 direction = Vector2.ZERO
 movement.emit(direction)
 queue_redraw()

func _notification(what: int) -> void:
 if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
  release_all()

func _draw() -> void:
 var tint := Color(0.8,0.88,1.0,button_opacity)
 if stick_mode:
  draw_circle(center(),85*button_scale,tint)
  draw_circle(center()+direction*45*button_scale,32*button_scale,tint)
 else:
  for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
   draw_rect(Rect2(center()+offset*45*button_scale-Vector2.ONE*24*button_scale,Vector2.ONE*48*button_scale),tint)
 for i in range(1,5):
  var center_point:=attack_center(i)
  var hue:=Color("#6fd3dc") if i<3 else Color("#f9a85e")
  hue.a=maxf(button_opacity,0.55)
  draw_circle(center_point,32*button_scale,Color(0.035,0.055,0.075,0.82 if i in fingers.values() else button_opacity))
  draw_arc(center_point,31*button_scale,0,TAU,48,hue,2.5,true)
  draw_string(ThemeDB.fallback_font,attack_center(i)+Vector2(-15,7),["","Р1","Р2","Н1","Н2"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color(1,1,1,maxf(button_opacity,0.45)))
