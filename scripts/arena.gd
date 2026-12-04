extends Node3D

var touch: Control
var feedback: Label
var hits := 0
var motion := Vector2.ZERO
var status := "Коснись кнопок"

func _ready() -> void:
 touch = $UI/Touch
 touch.visible = true
 $UI/Notice.text = "STEEL INSTINCT  /  0.0.1\nТехнический тест управления — без моделей бойцов"
 touch.movement.connect(_movement)
 touch.attack.connect(_attack)
 touch.weapon_toggle.connect(_weapon)
 var panel := VBoxContainer.new()
 panel.position = Vector2(35,110)
 panel.custom_minimum_size = Vector2(420,0)
 $UI.add_child(panel)
 var mode := OptionButton.new()
 mode.add_item("Стик")
 mode.add_item("Крестовина")
 mode.select(0 if touch.stick_mode else 1)
 panel.add_child(mode)
 var alpha_label := Label.new()
 alpha_label.text = "Непрозрачность кнопок"
 panel.add_child(alpha_label)
 var alpha := HSlider.new()
 alpha.min_value = 0.15
 alpha.max_value = 0.85
 alpha.step = 0.05
 alpha.value = touch.button_opacity
 alpha.custom_minimum_size.y = 40
 panel.add_child(alpha)
 var size_label := Label.new()
 size_label.text = "Размер кнопок"
 panel.add_child(size_label)
 var scale_slider := HSlider.new()
 scale_slider.min_value = 0.8
 scale_slider.max_value = 1.3
 scale_slider.step = 0.05
 scale_slider.value = touch.button_scale
 scale_slider.custom_minimum_size.y = 40
 panel.add_child(scale_slider)
 mode.item_selected.connect(func(i): touch.configure(i == 0, alpha.value, scale_slider.value))
 alpha.value_changed.connect(func(v): touch.configure(mode.selected == 0, v, scale_slider.value))
 scale_slider.value_changed.connect(func(v): touch.configure(mode.selected == 0, alpha.value, v))
 feedback = Label.new()
 feedback.position = Vector2(520,180)
 feedback.add_theme_font_size_override("font_size",30)
 $UI.add_child(feedback)
 _refresh()

func _movement(v: Vector2) -> void:
 motion = v
 _refresh()

func _attack(i: int) -> void:
 hits += 1
 status = ["","Удар рукой 1","Удар рукой 2","Удар ногой 3","Удар ногой 4"][i]
 _refresh()

func _weapon() -> void:
 status = "Переключение оружия 1+4"
 _refresh()

func _refresh() -> void:
 if feedback:
  feedback.text = "%s\nВвод: %.1f / %.1f\nНажатий: %d" % [status,motion.x,motion.y,hits]
