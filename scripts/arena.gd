extends Node3D

const BODY_PATH = "res://assets/fighters/humanoid.glb"
var touch
var fighters: Array[Dictionary] = []
var motion := Vector2.ZERO
var hp_bars: Array[ProgressBar] = []
var clock_label: Label
var message: Label
var settings: VBoxContainer
var time_left := 90.0
var ai_wait := 0.0
var ended := false
var weapon := false
var chain: Array[int] = []
var chain_time := 0.0
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var arena_root: Node3D

func _ready() -> void:
 rng.randomize()
 $UI/Notice.hide()
 touch = $UI/Touch
 touch.visible = OS.has_feature("mobile")
 touch.movement.connect(func(v): motion = v)
 touch.attack.connect(func(i): strike(0,i))
 touch.weapon_toggle.connect(toggle_weapon)
 camera = $Camera3D
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 5.8
 camera.position = Vector3(0,2.8,10)
 camera.look_at(Vector3(0,1.25,0))
 build_stage()
 build_hud()
 if not ResourceLoader.exists(BODY_PATH):
  message.text = "Ошибка: модели не загружены"
  ended = true
  return
 var scene = load(BODY_PATH)
 for i in range(2):
  var pivot := Node3D.new()
  add_child(pivot)
  var body = scene.instantiate()
  pivot.add_child(body)
  var anim = find_anim(body)
  if anim:
   print("FIGHTER CLIPS: ",anim.get_animation_list())
  var tint := Color(0.35,0.68,0.95) if i == 0 else Color(0.95,0.33,0.24)
  tint_meshes(body,tint)
  fighters.append({"root":pivot,"body":body,"anim":anim,"hp":1000,"x":-2.2 if i==0 else 2.2,"y":0.0,"vy":0.0,"busy":0.0,"hit_at":0.0,"pending":false,"damage":0,"reach":0.0,"block":false,"last":"","stun":0.0,"facing":1.0 if i==0 else -1.0})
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
  for j in range(n.get_surface_override_material_count()):
   var mat = n.get_active_material(j)
   if mat is StandardMaterial3D:
    var copy = mat.duplicate()
    copy.albedo_color = copy.albedo_color.lerp(tint,0.32)
    n.set_surface_override_material(j,copy)
 for c in n.get_children():
  tint_meshes(c,tint)

func clip(i: int, candidates: Array, loop: bool = false) -> void:
 var f: Dictionary = fighters[i]
 var a = f.anim
 if not a:
  return
 for wanted in candidates:
  for name in a.get_animation_list():
   var key: String = str(name).to_lower()
   if key.contains(str(wanted).to_lower()):
    if f.last == name and a.is_playing():
     return
    f.last = name
    var anim = a.get_animation(name)
    anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
    a.play(name,0.09)
    return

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
 e.background_color = Color("#17232e")
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color("#b4c1d6")
 e.ambient_light_energy = 0.65
 env.environment = e
 add_child(env)
 block_mesh(Vector3(0,-0.16,0),Vector3(22,0.32,7),Color("#50565a"))
 block_mesh(Vector3(0,2.7,-3.7),Vector3(24,5.5,0.4),Color("#303942"))
 for j in range(-5,6):
  block_mesh(Vector3(j*2.2,2.7,-3.3),Vector3(0.22,5.5,0.45),Color("#20272e"))
  block_mesh(Vector3(j*2.2,3.8,-3.05),Vector3(1.4,0.12,0.18),Color("#b7864d"))
 for j in range(-9,10):
  block_mesh(Vector3(j*1.2,0.006,0),Vector3(0.02,0.012,6.8),Color("#363e43"))
 var light := OmniLight3D.new()
 light.position = Vector3(0,4,2)
 light.light_color = Color("#ffd2aa")
 light.light_energy = 2.0
 light.omni_range = 12.0
 add_child(light)

func label_at(pos: Vector2, value: String, font_size: int) -> Label:
 var l := Label.new()
 l.position = pos
 l.text = value
 l.add_theme_font_size_override("font_size",font_size)
 $UI.add_child(l)
 return l

func build_hud() -> void:
 label_at(Vector2(42,12),"ДЖОН ЛИ",24)
 label_at(Vector2(943,12),"КРИС МАКХОЛЛ",24)
 for i in range(2):
  var bar := ProgressBar.new()
  bar.position = Vector2(42 if i==0 else 788,48)
  bar.size = Vector2(450,25)
  bar.max_value = 1000
  bar.value = 1000
  bar.show_percentage = false
  var fill := StyleBoxFlat.new()
  fill.bg_color = Color("#41bfaa") if i==0 else Color("#e25a4d")
  bar.add_theme_stylebox_override("fill",fill)
  $UI.add_child(bar)
  hp_bars.append(bar)
 clock_label = label_at(Vector2(604,18),"90",36)
 message = label_at(Vector2(430,90),"",26)
 var btn := Button.new()
 btn.text = "Настройки"
 btn.position = Vector2(1060,100)
 $UI.add_child(btn)
 settings = VBoxContainer.new()
 settings.position = Vector2(840,155)
 settings.custom_minimum_size.x = 360
 $UI.add_child(settings)
 settings.hide()
 btn.pressed.connect(func(): settings.visible = not settings.visible)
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
 restart.text = "Новый бой"
 restart.position = Vector2(560,142)
 $UI.add_child(restart)
 restart.pressed.connect(reset_round)

func reset_round() -> void:
 if fighters.size()!=2:
  return
 ended = false
 weapon = false
 chain.clear()
 time_left = 90.0
 ai_wait = 0.3
 message.text = "БОЙ!"
 for i in range(2):
  var f: Dictionary = fighters[i]
  f.hp=1000
  f.x=-2.2 if i==0 else 2.2
  f.y=0.0
  f.vy=0.0
  f.busy=0.0
  f.stun=0.0
  f.pending=false
  f.block=false
  f.last=""
  hp_bars[i].value=1000
  clip(i,["idle_combat","idle_fight","idle_loop","idle"],true)

func toggle_weapon() -> void:
 if not ended:
  weapon = not weapon
  message.text = "Оружейный режим (тест урона)" if weapon else "Рукопашный режим"

func strike(i: int, button: int) -> void:
 if ended or fighters.size()!=2 or settings.visible:
  return
 var f: Dictionary = fighters[i]
 if f.busy>0.0 or f.stun>0.0:
  return
 var damage := [0,55,85,70,105]
 var duration := [0.0,0.36,0.54,0.48,0.65]
 f.busy=duration[button]
 f.hit_at=f.busy*0.58
 f.pending=true
 f.damage=damage[button]
 f.reach=1.55 if button<3 else 1.85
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
  1: clip(i,["punch_jab","jab","punch"])
  2: clip(i,["punch_cross","cross","hook","punch"])
  3: clip(i,["kick","punch_hook","punch"])
  4: clip(i,["kick","punch_cross","punch"])

func damage_target(i: int) -> void:
 var f: Dictionary=fighters[i]
 var o: Dictionary=fighters[1-i]
 if absf(f.x-o.x)>f.reach or absf(f.y-o.y)>0.85:
  return
 var amount: int=int(f.damage*0.18) if o.block else int(f.damage)
 o.hp=maxi(0,o.hp-amount)
 hp_bars[1-i].value=o.hp
 o.pending=false
 o.busy=0.0
 o.stun=0.12 if o.block else 0.32
 o.x=clampf(o.x+f.facing*0.20,-6.5,6.5)
 o.last=""
 clip(1-i,["block","hit_chest","hit"] if o.block else ["hit_head","hit_chest","hit"])
 if o.hp<=0:
  finish(i)

func finish(winner: int) -> void:
 ended=true
 message.text="ПОБЕДА!" if winner==0 else "ПОРАЖЕНИЕ"
 fighters[1-winner].last=""
 clip(1-winner,["death","die","fall"])
 clip(winner,["idle_loop","idle"],true)

func _unhandled_key_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_J: strike(0,1)
   KEY_K: strike(0,2)
   KEY_L: strike(0,3)
   KEY_I: strike(0,4)
   KEY_U: toggle_weapon()

func _physics_process(dt: float) -> void:
 if fighters.size()!=2 or ended or settings.visible:
  return
 time_left=maxf(0,time_left-dt)
 clock_label.text=str(ceili(time_left))
 chain_time=maxf(0,chain_time-dt)
 if time_left<=0:
  finish(0 if fighters[0].hp>=fighters[1].hp else 1)
  return
 var axis: float=motion.x
 var jump: bool=motion.y< -0.5
 if not OS.has_feature("mobile"):
  axis=Input.get_axis("ui_left","ui_right")
  jump=Input.is_action_pressed("ui_up")
 var dist: float=absf(fighters[0].x-fighters[1].x)
 var enemy_dir: float=signf(fighters[0].x-fighters[1].x)
 ai_wait-=dt
 var ai_axis: float=enemy_dir if dist>1.35 else 0.0
 if dist<1.8 and ai_wait<=0:
  strike(1,rng.randi_range(1,4))
  ai_wait=rng.randf_range(0.45,0.95)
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
    clip(i,["walk_back","walk","idle"] if f.block else ["walk_fwd","walk","idle"],true)
   else:
    clip(i,["idle_combat","idle_fight","idle_loop","idle"],true)
   if i==0 and jump and f.y<=0.001:
    f.vy=5.5
  f.vy-=18.0*dt
  f.y=maxf(0,f.y+f.vy*dt)
  if f.y<=0:
   f.vy=0.0
  f.root.position=Vector3(f.x,f.y,0)
  f.body.rotation.y=f.facing*PI/2.0
 camera.position.x=lerpf(camera.position.x,(fighters[0].x+fighters[1].x)*0.5,dt*5.0)
 camera.size=lerpf(camera.size,maxf(5.8,dist*0.72+2.0),dt*3.0)
