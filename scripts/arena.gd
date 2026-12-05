extends Node3D

var body_paths: Array[String]=[]
var training:=false
var match_won:=false
var mode_label:Label
var back_button:Button
var training_damage:=0
var touch
var fighters: Array[Dictionary] = []
var motion := Vector2.ZERO
var hp_bars: Array[ProgressBar] = []
var clock_label: Label
var player_name: Label
var enemy_name: Label
var menu_button: Button
var restart_button: Button
var message: Label
var settings: VBoxContainer
var time_left := 90.0
var ai_wait := 0.0
var ended := false
var rounds := [0,0]
var between_rounds := 0.0
var intro_time := 0.0
var weapon := false
var chain: Array[int] = []
var chain_time := 0.0
var buffered_attack := 0
var buffer_time := 0.0
var jump_held := false
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var arena_root: Node3D

func _ready() -> void:
 rng.randomize()
 training=Session.mode=="training"
 for index in [Session.player,Session.enemy]:
  body_paths.append("res://assets/fighters/"+str(Session.roster[index].id)+".glb")
 $UI/Notice.hide()
 touch = $UI/Touch
 touch.visible = OS.has_feature("mobile")
 touch.movement.connect(func(v): motion = v)
 touch.attack.connect(func(i): strike(0,i))
 touch.weapon_toggle.connect(toggle_weapon)
 camera = $Camera3D
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 3.15
 camera.position = Vector3(0,1.95,10)
 camera.look_at(Vector3(0,1.16,0))
 build_stage()
 build_hud()
 if not ResourceLoader.exists(body_paths[0]) or not ResourceLoader.exists(body_paths[1]):
  message.text = "Ошибка: модели не загружены"
  ended = true
  return
 for i in range(2):
  var scene = load(body_paths[i])
  var pivot := Node3D.new()
  add_child(pivot)
  var body = scene.instantiate()
  pivot.add_child(body)
  body.scale = Vector3.ONE * 1.16
  var anim = find_anim(body)
  if anim:
   print("FIGHTER CLIPS: ",anim.get_animation_list())
  var tint := Color(0.35,0.68,0.95) if i == 0 else Color(0.95,0.33,0.24)
  # Each model has its own clothing and textures.
  fighters.append({"root":pivot,"body":body,"anim":anim,"hp":1000,"x":-1.58 if i==0 else 1.58,"y":0.0,"vy":0.0,"busy":0.0,"hit_at":0.0,"pending":false,"damage":0,"reach":0.0,"block":false,"last":"","stun":0.0,"facing":1.0 if i==0 else -1.0})
 reset_round()

func find_anim(n: Node):
 if n is AnimationPlayer:
  return n
 for c in n.get_children():
  var a = find_anim(c)
  if a:
   return a
 return null

func tint_meshes(n: Node, tint: Color) -> void:
 if n is MeshInstance3D:
  for j in range(n.mesh.get_surface_count() if n.mesh else 0):
   var mat = n.get_active_material(j)
   if mat is StandardMaterial3D:
    var copy = mat.duplicate()
    copy.albedo_color = copy.albedo_color.lerp(tint,0.14)
    n.set_surface_override_material(j,copy)
 for c in n.get_children():
  tint_meshes(c,tint)

func canon(value: String) -> String:
 var r:=RegEx.new()
 r.compile("[^a-z0-9]")
 return r.sub(value.to_lower(),"",true)

func clip(i: int, candidates: Array, loop: bool = false) -> void:
 var f: Dictionary = fighters[i]
 var a = f.anim
 if not a:
  return
 var cache_key := str(candidates)
 var cached: Dictionary = f.get("clips",{})
 if cached.has(cache_key) and f.last == cached[cache_key] and a.is_playing():
  return
 var selected := ""
 for wanted in candidates:
  for name in a.get_animation_list():
   var key: String = canon(str(name).get_file())
   if key == canon(str(wanted)):
    selected = str(name)
    break
  if not selected.is_empty():
   break
 if selected.is_empty():
  for wanted in candidates:
   for name in a.get_animation_list():
    var key: String = str(name).to_lower().get_file()
    if key.contains("crouch") or key.contains("sitting") or key.contains("kneel"):
     continue
    if key.begins_with(str(wanted).to_lower()+"_"):
     selected = str(name)
     break
   if not selected.is_empty():
    break
 if selected.is_empty():
  return
 if f.last == selected and a.is_playing():
  return
 cached[cache_key]=selected
 f.clips=cached
 f.last = selected
 var animation: Animation = a.get_animation(selected)
 animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
 a.play(selected,0.07,1.0 if loop else anim_speed(f,animation))

func anim_speed(f: Dictionary, animation: Animation) -> float:
 return clampf(animation.length / maxf(0.25,f.busy),0.9,2.6) if f.busy>0 else 1.0

func block_mesh(pos: Vector3, dimensions: Vector3, color: Color) -> void:
 var m := MeshInstance3D.new()
 var mesh := BoxMesh.new()
 mesh.size = dimensions
 m.mesh = mesh
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = 0.83
 m.material_override = mat
 m.position = pos
 add_child(m)

func build_stage() -> void:
 var env := WorldEnvironment.new()
 var e := Environment.new()
 e.background_mode = Environment.BG_COLOR
 e.background_color = Color("#161c26")
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color("#9eb2d6")
 e.ambient_light_energy = 0.45
 env.environment=e
 add_child(env)
 var backdrop:=MeshInstance3D.new()
 var quad:=QuadMesh.new()
 quad.size=Vector2(20,6.6)
 backdrop.mesh=quad
 backdrop.position=Vector3(0,2.2,-4.2)
 var bm:=StandardMaterial3D.new()
 bm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 bm.albedo_texture=load("res://assets/stage/depot.jpg")
 bm.albedo_color=Color(0.72,0.78,0.87)
 backdrop.material_override=bm
 add_child(backdrop)
 var floor_node:=MeshInstance3D.new()
 var plane:=PlaneMesh.new()
 plane.size=Vector2(24,10)
 floor_node.mesh=plane
 var fm:=StandardMaterial3D.new()
 fm.albedo_texture=load("res://assets/stage/floor.jpg")
 fm.albedo_color=Color("#a3a5a5")
 fm.uv1_scale=Vector3(10,5,1)
 fm.roughness=0.92
 floor_node.material_override=fm
 floor_node.position=Vector3(0,-0.02,0.6)
 add_child(floor_node)
 $Light.light_color=Color("#ffd7ab")
 $Light.light_energy=1.25
 $Light.rotation=Vector3(-0.70,-0.4,0)
 $Light.shadow_enabled=true
 var rim:=DirectionalLight3D.new()
 rim.rotation=Vector3(-0.30,2.2,0)
 rim.light_color=Color("#7c9dff")
 rim.light_energy=0.65
 add_child(rim)

func label_at(pos: Vector2, value: String, font_size: int) -> Label:
 var l := Label.new()
 l.position = pos
 l.text = value
 l.add_theme_font_size_override("font_size",font_size)
 l.add_theme_color_override("font_color",Color("#fff4dd"))
 l.add_theme_color_override("font_outline_color",Color("#16151a"))
 l.add_theme_constant_override("outline_size",4)
 $UI.add_child(l)
 return l

func build_hud() -> void:
 player_name=label_at(Vector2(42,12),str(Session.roster[Session.player].name).to_upper(),24)
 enemy_name=label_at(Vector2(943,12),str(Session.roster[Session.enemy].name).to_upper(),24)
 for i in range(2):
  var bar := ProgressBar.new()
  bar.position = Vector2(42 if i==0 else 788,48)
  bar.size = Vector2(450,25)
  bar.max_value = 1000
  bar.value = 1000
  bar.show_percentage = false
  var fill := StyleBoxFlat.new()
  fill.bg_color = Color("#a6d346")
  fill.border_color = Color("#d8d2ab")
  fill.set_border_width_all(2)
  var bg:=StyleBoxFlat.new()
  bg.bg_color=Color("#5e252c")
  bg.border_color=Color("#a7a099")
  bg.set_border_width_all(2)
  bar.add_theme_stylebox_override("background",bg)
  if i==1:
   bar.fill_mode=ProgressBar.FILL_END_TO_BEGIN
  bar.add_theme_stylebox_override("fill",fill)
  $UI.add_child(bar)
  hp_bars.append(bar)
 clock_label = label_at(Vector2(604,18),"90",36)
 message = label_at(Vector2(430,90),"",26)
 var btn := Button.new()
 menu_button=btn
 btn.text = "Настройки"
 btn.position = Vector2(1060,100)
 $UI.add_child(btn)
 settings = VBoxContainer.new()
 settings.position = Vector2(840,155)
 settings.custom_minimum_size.x = 360
 $UI.add_child(settings)
 settings.hide()
 btn.pressed.connect(func():
  settings.visible = not settings.visible
  touch.release_all()
  touch.visible = OS.has_feature("mobile") and not settings.visible
 )
 var mode := OptionButton.new()
 mode.add_item("Стик")
 mode.add_item("Крестовина")
 mode.select(0 if touch.stick_mode else 1)
 settings.add_child(mode)
 var lab := Label.new()
 lab.text = "Непрозрачность"
 settings.add_child(lab)
 var alpha := HSlider.new()
 alpha.min_value = 0.15
 alpha.max_value = 0.85
 alpha.step = 0.05
 alpha.value = touch.button_opacity
 settings.add_child(alpha)
 var lab2 := Label.new()
 lab2.text = "Размер"
 settings.add_child(lab2)
 var sc := HSlider.new()
 sc.min_value = 0.8
 sc.max_value = 1.3
 sc.step = 0.05
 sc.value = touch.button_scale
 settings.add_child(sc)
 mode.item_selected.connect(func(i): touch.configure(i==0,alpha.value,sc.value))
 alpha.value_changed.connect(func(v): touch.configure(mode.selected==0,v,sc.value))
 sc.value_changed.connect(func(v): touch.configure(mode.selected==0,alpha.value,v))
 var restart := Button.new()
 restart_button=restart
 restart.text = "Новый бой"
 restart.position = Vector2(560,142)
 $UI.add_child(restart)
 restart.pressed.connect(func():
  if match_won and not training:
   Session.next_match()
  else:
   rounds=[0,0]
   reset_round()
 )
 back_button=Button.new()
 back_button.text="В меню"
 $UI.add_child(back_button)
 back_button.pressed.connect(func():get_tree().change_scene_to_file(Session.MENU))
 mode_label=label_at(Vector2.ZERO,"",19)
 get_viewport().size_changed.connect(layout_hud)
 layout_hud()

func layout_hud() -> void:
 var w:=get_viewport().get_visible_rect().size.x
 var bw:=(w-215.0)/2.0
 player_name.position.x=32
 enemy_name.position.x=w-enemy_name.get_minimum_size().x-32
 hp_bars[0].position.x=32
 hp_bars[1].position.x=w-bw-32
 for bar in hp_bars:
  bar.size.x=bw
 clock_label.position.x=w/2.0-25
 message.position.x=w/2.0-220
 message.size.x=440
 message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 menu_button.position.x=w-190
 restart_button.position.x=w/2.0-65
 settings.position.x=w-400
 back_button.position=Vector2(32,94)
 mode_label.position=Vector2(w/2.0-220,67)
 mode_label.size.x=440
 mode_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func reset_round() -> void:
 if fighters.size()!=2:
  return
 ended = false
 between_rounds=0.0
 intro_time=0.0 if training else 1.1
 match_won=false
 restart_button.text="Сброс тренировки" if training else "Повторить бой"
 restart_button.visible=training
 training_damage=0
 mode_label.text="ТРЕНИРОВКА" if training else "БОЙ %d / 10   •   %d монет" % [Session.match_no,Session.money]
 motion = Vector2.ZERO
 touch.release_all()
 weapon = false
 chain.clear()
 buffered_attack = 0
 buffer_time = 0.0
 jump_held = false
 time_left = 90.0
 ai_wait = 1.5
 message.text = "Свободная тренировка" if training else "РАУНД "+str(rounds[0]+rounds[1]+1)
 for i in range(2):
  var f: Dictionary = fighters[i]
  f.hp=1000
  f.x=-1.58 if i==0 else 1.58
  f.y=0.0
  f.vy=0.0
  f.busy=0.0
  f.stun=0.0
  f.pending=false
  f.block=false
  f.last=""
  hp_bars[i].value=1000
  f.root.position=Vector3(f.x,0,0)
  f.body.rotation.y=(1.0 if i==0 else -1.0)*1.35
  clip(i,["fight_idle","Fighting stance","Idle"],true)

func toggle_weapon() -> void:
 if not ended and not settings.visible and intro_time<=0:
  weapon = not weapon
  message.text = "Оружейный режим (тест урона)" if weapon else "Рукопашный режим"

func strike(i: int, button: int) -> void:
 if ended or intro_time>0 or fighters.size()!=2 or settings.visible:
  return
 var f: Dictionary = fighters[i]
 if f.busy>0.0 or f.stun>0.0:
  if i == 0:
   buffered_attack = button
   buffer_time = 0.24
  return
 var damage := [0,55,85,70,105]
 var duration := [0.0,0.48,0.70,0.65,0.80]
 var profile: Dictionary=Session.roster[Session.player if i==0 else Session.enemy]
 f.busy=duration[button]/float(profile.speed)
 f.hit_at=f.busy*0.58
 f.pending=true
 f.damage=damage[button] if i==0 else roundi(damage[button]*0.55)
 f.reach=(1.55 if button<3 else 1.85)*float(profile.reach)
 f.last=""
 if i==0:
  if chain_time<=0:
   chain.clear()
  chain.append(button)
  chain_time=1.1
  if chain.size()>=3:
   f.damage+=45
   message.text="КОМБО!"
   chain.clear()
  if weapon:
   f.damage+=20
   f.reach+=0.4
 match button:
  1: clip(i,["Punch"])
  2: clip(i,["punch_combo","Punch combo (jab, cross, hook)","Low punch"])
  3: clip(i,["kick_front","Front kick"])
  4: clip(i,["kick_roundhouse","Roundhouse kick"])

func damage_target(i: int) -> void:
 var f: Dictionary=fighters[i]
 var o: Dictionary=fighters[1-i]
 if absf(f.x-o.x)>f.reach or absf(f.y-o.y)>0.85:
  return
 var amount: int=int(f.damage*0.18) if o.block else int(f.damage)
 if training:
  training_damage+=amount
  message.text="Урон: %d   •   Всего: %d" % [amount,training_damage]
  o.hp=1000
 else:
  o.hp=maxi(0,o.hp-amount)
 hp_bars[1-i].value=o.hp
 o.pending=false
 o.busy=0.0
 o.stun=0.12 if o.block else 0.32
 if not training:
  o.x=clampf(o.x+f.facing*0.20,-6.5,6.5)
 o.last=""
 clip(1-i,["Block (unarmed)","Block"] if o.block else ["hit","Hit reaction"])
 if o.hp<=0:
  finish(i)

func finish(winner: int) -> void:
 ended=true
 rounds[winner]+=1
 if rounds[winner]>=2:
  match_won=winner==0
  if match_won:
   var reward:int=100+50*Session.match_no
   if Session.match_no==10:
    reward+=1000
   Session.award(reward)
   message.text="АРКАДА ПРОЙДЕНА! +%d" % reward if Session.match_no==10 else "ПОБЕДА! +%d монет" % reward
   restart_button.text="В меню" if Session.match_no==10 else "Следующий бой"
  else:
   message.text="ПОРАЖЕНИЕ"
   restart_button.text="Повторить бой"
  restart_button.show()
 else:
  message.text="НОКАУТ  •  %d : %d" % [rounds[0],rounds[1]]
  between_rounds=2.5
 touch.release_all()
 fighters[1-winner].last=""
 clip(1-winner,["Death (fall backward)","Knockdown"])
 clip(winner,["fight_idle","Fighting stance","Idle"],true)

func _input(event: InputEvent) -> void:
 if event is InputEventJoypadButton and event.pressed and is_instance_valid(settings) and not settings.visible and not ended:
  if event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y]:
   strike(0,[3,4,1,2][event.button_index])
   get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_J: strike(0,1)
   KEY_K: strike(0,2)
   KEY_L: strike(0,3)
   KEY_I: strike(0,4)
   KEY_U: toggle_weapon()

func _physics_process(dt: float) -> void:
 if fighters.size()!=2 or settings.visible:
  return
 if ended:
  if between_rounds>0:
   between_rounds-=dt
   if between_rounds<=0:
    reset_round()
  return
 if intro_time>0:
  intro_time-=dt
  if intro_time<=0:
   message.text="БОЙ!"
  return
 if not training:
  time_left=maxf(0,time_left-dt)
 clock_label.text="∞" if training else str(ceili(time_left))
 chain_time=maxf(0,chain_time-dt)
 buffer_time=maxf(0,buffer_time-dt)
 if buffer_time<=0:
  buffered_attack=0
 elif buffered_attack>0 and fighters[0].busy<=0 and fighters[0].stun<=0:
  var next_button: int=buffered_attack
  buffered_attack=0
  strike(0,next_button)
 if not training and time_left<=0:
  finish(0 if fighters[0].hp>=fighters[1].hp else 1)
  return
 var axis: float=motion.x
 var jump: bool=motion.y< -0.5
 var horizontal := Input.get_axis("ui_left","ui_right")+float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
 for device in Input.get_connected_joypads():
  var analog := Input.get_joy_axis(device,JOY_AXIS_LEFT_X)
  if absf(analog)>0.24 and absf(analog)>absf(horizontal):
   horizontal=analog
 if absf(horizontal)>absf(axis):
  axis=clampf(horizontal,-1,1)
 jump=jump or Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W)
 var jump_pressed: bool = jump and not jump_held
 jump_held = jump
 var dist: float=absf(fighters[0].x-fighters[1].x)
 var enemy_dir: float=signf(fighters[0].x-fighters[1].x)
 ai_wait-=dt
 var ai_axis: float=enemy_dir if not training and dist>1.35 else 0.0
 if not training and dist<1.8 and ai_wait<=0:
  strike(1,rng.randi_range(1,4))
  ai_wait=rng.randf_range(1.15,1.85)
 for i in range(2):
  var f: Dictionary=fighters[i]
  var o: Dictionary=fighters[1-i]
  var a: float=axis if i==0 else ai_axis
  f.facing=1.0 if o.x>=f.x else -1.0
  f.stun=maxf(0,f.stun-dt)
  f.busy=maxf(0,f.busy-dt)
  if f.pending and f.busy<=f.hit_at:
   f.pending=false
   damage_target(i)
   if ended:
    break
  f.block=a*f.facing< -0.35 and f.busy<=0 and f.stun<=0
  if f.busy<=0 and f.stun<=0:
   if absf(a)>0.12:
    if absf(o.x-f.x)>0.72 or a*f.facing<0:
     f.x=clampf(f.x+a*3.0*dt,-6.5,6.5)
    clip(i,["walk_back","Walk backwards","Walk"] if f.block else ["Walk"],true)
   else:
    clip(i,["fight_idle","Fighting stance","Idle"],true)
   if i==0 and jump_pressed and f.y<=0.001:
    f.vy=5.5
  f.vy-=18.0*dt
  f.y=maxf(0,f.y+f.vy*dt)
  if f.y<=0:
   f.vy=0.0
  f.root.position=Vector3(f.x,f.y,0)
  f.body.rotation.y=f.facing*1.35
 camera.position.x=lerpf(camera.position.x,(fighters[0].x+fighters[1].x)*0.5,dt*5.0)
 camera.size=lerpf(camera.size,maxf(2.95,dist/get_viewport().get_visible_rect().size.aspect()+0.95),dt*3.0)
