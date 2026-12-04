extends CharacterBody3D
class_name SteelFighter

signal health_changed(value: int)
signal defeated
signal attack_started(move: String)
@export var opponent: SteelFighter
@export var animation_player: AnimationPlayer
@export var model: Node3D
@export var move_speed: float = 3.8
var health: int = 1000
var weapon_drawn := false
var facing := 1.0
var axis := Vector2.ZERO
var attack_clock := 0.0
var stun := 0.0
var guarding := false
var pending_hit := false
var move: Dictionary = {}
var combo: Array[int] = []
var combo_clock := 0.0
var moves := {
 "1": {"damage":35,"startup":0.12,"active":0.08,"recovery":0.18,"reach":1.25,"animation":"punch_light"},
 "2": {"damage":65,"startup":0.22,"active":0.09,"recovery":0.28,"reach":1.35,"animation":"punch_heavy"},
 "3": {"damage":45,"startup":0.16,"active":0.10,"recovery":0.22,"reach":1.65,"animation":"kick_light"},
 "4": {"damage":85,"startup":0.28,"active":0.10,"recovery":0.35,"reach":1.8,"animation":"kick_heavy"},
 "123": {"damage":110,"startup":0.20,"active":0.12,"recovery":0.40,"reach":1.7,"animation":"combo_123"}
}

func play_move(name: String) -> void:
 if animation_player and animation_player.has_animation(name):
  animation_player.play(name, 0.08)

func toggle_weapon() -> void:
 if attack_clock <= 0.0 and stun <= 0.0 and health > 0:
  weapon_drawn = not weapon_drawn
  play_move("draw_weapon" if weapon_drawn else "sheath_weapon")

func press_attack(button: int) -> void:
 if health <= 0 or stun > 0.0 or attack_clock > 0.12:
  return
 if combo_clock <= 0:
  combo.clear()
 combo.append(button)
 if combo.size() > 3:
  combo.pop_front()
 combo_clock = 0.85
 var key := ""
 for item in combo:
  key += str(item)
 move = moves.get(key, moves.get(str(button), {})).duplicate()
 if move.is_empty():
  return
 if weapon_drawn:
  move.damage = int(move.damage * 1.15)
  move.reach += 0.45
 attack_clock = move.startup + move.active + move.recovery
 pending_hit = true
 var animation: String = move.animation
 play_move(("weapon_" if weapon_drawn else "") + animation)
 attack_started.emit(animation)

func receive_hit(damage: int) -> void:
 if health <= 0:
  return
 health = maxi(0, health - (int(damage * 0.15) if guarding else damage))
 stun = 0.10 if guarding else 0.30
 pending_hit = false
 attack_clock = 0.0
 play_move("block_hit" if guarding else "hit_reaction")
 health_changed.emit(health)
 if health == 0:
  play_move("knockout")
  defeated.emit()

func _physics_process(delta: float) -> void:
 if not is_on_floor():
  velocity.y -= 22.0 * delta
 if opponent and absf(opponent.position.x - position.x) > 0.05:
  facing = signf(opponent.position.x - position.x)
 if model:
  model.rotation.y = facing * PI / 2.0
 stun = maxf(0.0, stun - delta)
 combo_clock = maxf(0.0, combo_clock - delta)
 attack_clock = maxf(0.0, attack_clock - delta)
 guarding = health > 0 and stun <= 0 and attack_clock <= 0 and axis.x * facing < -0.4
 if pending_hit and attack_clock <= move.active + move.recovery:
  pending_hit = false
  if opponent and absf(opponent.position.x - position.x) <= move.reach and absf(opponent.position.y - position.y) < 1.1:
   opponent.receive_hit(move.damage)
 velocity.x = 0.0
 velocity.z = 0.0
 if health > 0 and stun <= 0.0 and attack_clock <= 0.0:
  velocity.x = axis.x * move_speed
  if axis.y < -0.5 and is_on_floor():
   velocity.y = 7.0
  if is_on_floor():
   play_move("block" if guarding else ("walk" if absf(axis.x) > 0.1 else "idle"))
 move_and_slide()
 position.x = clampf(position.x, -7.0, 7.0)
 position.z = 0.0
