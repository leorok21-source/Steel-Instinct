extends Node3D

var hit_pause := 0.0
var clock := 0.0
var impact := AudioStreamPlayer.new()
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
 for i in range(2):
  var profile: Dictionary=Session.roster[Session.player if i==0 else Session.enemy]
  var pivot:=Node3D.new()
  add_child(pivot)
  var body:=Sprite3D.new()
  body.texture=load("res://assets/duel/"+str(profile.id)+".webp")
  body.hframes=4
  body.vframes=3
  body.pixel_size=0.009
  body.position.y=1.107
  body.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  pivot.add_child(body)
  fighters.append({"root":pivot,"body":body,"hp":1000,"x":0.0,"y":0.0,"vy":0.0,"busy":0.0,"hit_at":0.0,"pending":false,"damage":0,"reach":0.0,"block":false,"last":"","stun":0.0,"facing":1.0,"attack":1})
 impact.stream=preload("res://assets/duel/contact.wav")
 add_child(impact)
 reset_round()

func build_stage() -> void:
 var layer:=CanvasLayer.new()
 layer.layer=-1
 add_child(layer)
 var plate:=TextureRect.new()
 plate.texture=preload("res://assets/duel/foundry.jpg")
 plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(plate)
 plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var env:=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_CANVAS
 env.environment.background_canvas_max_layer=-1
 add_child(env)

func pose(f:Dictionary,frame:int) -> void:
 f.body.frame=frame
 f.body.flip_h=f.facing<0
 f.last=str(frame)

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
  fill.bg_color = Color("#55b8c2") if i==0 else Color("#d9864f")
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
 hit_pause=0.0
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
  f.facing=1.0 if i==0 else -1.0
  pose(f,0)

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
 f.reach=(1.13 if button<3 else 1.45)*float(profile.reach)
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
 f.attack=button
 pose(f,3)

func damage_target(i: int) -> void:
 var f: Dictionary=fighters[i]
 var o: Dictionary=fighters[1-i]
 if absf(f.x-o.x)>f.reach or absf(f.y-o.y)>0.85:
  return
 var amount: int=int(f.damage*0.18) if o.block else int(f.damage)
 hit_pause=0.045 if o.block else 0.065
 impact.pitch_scale=1.22 if o.block else (1.10-0.07*f.attack)
 impact.play()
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
 pose(o,2 if o.block else (9 if f.attack==4 else 8))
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
 pose(fighters[1-winner],10)
 pose(fighters[winner],0)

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
 if hit_pause>0:
  hit_pause-=dt
  return
 clock+=dt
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
 var ai_axis: float=enemy_dir if not training and dist>0.98 else 0.0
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
   pose(f,3+int(f.attack))
   damage_target(i)
   if ended:
    break
  f.block=a*f.facing< -0.35 and f.busy<=0 and f.stun<=0
  if f.busy<=0 and f.stun<=0:
   if absf(a)>0.12:
    if absf(o.x-f.x)>0.72 or a*f.facing<0:
     f.x=clampf(f.x+a*3.0*dt,-6.5,6.5)
    pose(f,2 if f.block else int(clock*6.0)%2)
   else:
    pose(f,0)
   if i==0 and jump_pressed and f.y<=0.001:
    f.vy=5.5
  f.vy-=18.0*dt
  f.y=maxf(0,f.y+f.vy*dt)
  if f.y<=0:
   f.vy=0.0
  f.root.position=Vector3(f.x,f.y,0)
  if f.busy>0 and not f.pending and f.busy<f.hit_at*0.37:
   pose(f,3)
  elif f.y>0.03 and f.busy<=0 and f.stun<=0:
   pose(f,11)
  var thrust:=0.0
  if f.busy>0 and not f.pending:
   thrust=sin(clampf(f.busy/maxf(0.01,f.hit_at),0.0,1.0)*PI*0.5)*0.21
  f.body.position.x=thrust*f.facing
  f.body.position.y=1.107+(0.012*sin(clock*5.0+i) if f.busy<=0 and f.stun<=0 else 0.0)
 camera.position.x=lerpf(camera.position.x,(fighters[0].x+fighters[1].x)*0.5,dt*5.0)
 camera.size=lerpf(camera.size,maxf(2.95,dist/get_viewport().get_visible_rect().size.aspect()+0.95),dt*3.0)
