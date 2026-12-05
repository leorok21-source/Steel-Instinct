extends Control

var panel: VBoxContainer
var title_label: Label
var sub: Label
var choice: String="arcade"
var player_index:int=0
var target_index:int=1
var page: String="main"

func _ready() -> void:
 var bg:=TextureRect.new()
 bg.texture=load("res://assets/menu.jpg")
 bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 add_child(bg)
 bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shade:=ColorRect.new()
 shade.color=Color(0.035,0.045,0.07,0.26)
 add_child(shade)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center:=CenterContainer.new()
 add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 center.anchor_right=0.52
 panel=VBoxContainer.new()
 panel.custom_minimum_size=Vector2(460,0)
 panel.add_theme_constant_override("separation",13)
 center.add_child(panel)
 show_main()

func clear() -> void:
 for c in panel.get_children():
  panel.remove_child(c)
  c.queue_free()

func heading(value:String,size_px:int) -> Label:
 var l:=Label.new()
 l.text=value
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",size_px)
 l.add_theme_color_override("font_color",Color("#e8d4ae"))
 panel.add_child(l)
 return l

func add_button(value:String, action:Callable, locked:bool=false) -> Button:
 var b:=Button.new()
 b.text=value
 b.custom_minimum_size=Vector2(460,57)
 b.add_theme_font_size_override("font_size",26)
 var normal:=StyleBoxFlat.new()
 normal.bg_color=Color("#182632ed")
 normal.border_color=Color("#687d84")
 normal.set_border_width_all(1)
 normal.set_corner_radius_all(5)
 b.add_theme_stylebox_override("normal",normal)
 var focus:StyleBoxFlat=normal.duplicate()
 focus.bg_color=Color("#355462")
 b.add_theme_stylebox_override("hover",focus)
 b.add_theme_stylebox_override("pressed",focus)
 panel.add_child(b)
 b.disabled=locked
 b.add_theme_stylebox_override("focus",focus)
 if not locked:
  b.pressed.connect(action)
 return b

func show_main() -> void:
 page="main"
 clear()
 heading("STEEL INSTINCT",62)
 heading("АРКАДНЫЙ ФАЙТИНГ   •   "+str(Session.money)+" монет",20)
 add_button("АРКАДА   /   10 боёв",func():show_select("arcade")).grab_focus()
 add_button("ТРЕНИРОВКА",func():show_select("training"))
 add_button("КРИПТА   /   Скоро",func():pass,true)
 add_button("ВЫХОД",func():get_tree().quit())

func show_select(selected_mode:String) -> void:
 choice=selected_mode
 page="select"
 clear()
 heading("ВЫБЕРИ БОЙЦА",38)
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",10)
 panel.add_child(grid)
 for i in range(Session.roster.size()):
  var r:Dictionary=Session.roster[i]
  var b:=Button.new()
  b.text=str(r.name)+"\n"+str(r.style)
  b.custom_minimum_size=Vector2(260,68)
  b.add_theme_font_size_override("font_size",20)
  grid.add_child(b)
  b.pressed.connect(func():choose_fighter(i))
 add_button("НАЗАД",show_main)

func choose_fighter(i:int) -> void:
 player_index=i
 if choice=="arcade":
  Session.start_arcade(i)
  return
 page="target"
 clear()
 heading("ВЫБЕРИ СОПЕРНИКА",38)
 for j in range(Session.roster.size()):
  var r:Dictionary=Session.roster[j]
  add_button(str(r.name),func():Session.start_training(player_index,j))
 add_button("НАЗАД",func():show_select("training"))

func _unhandled_key_input(event:InputEvent) -> void:
 if event.is_action_pressed("ui_cancel") and page!="main":
  show_main()
