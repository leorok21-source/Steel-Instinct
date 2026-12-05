extends Node

const MENU="res://scenes/menu.tscn"
const ARENA="res://scenes/arena.tscn"
const SAVE="user://steel_progress.cfg"
var roster: Array=[]
var mode: String="training"
var player: int=0
var enemy: int=1
var match_no: int=1
var money: int=0
var opponents: Array[int]=[]
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
 var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://data/roster.json"))
 if parsed is Array:
  roster=parsed
 rng.randomize()
 var cfg:=ConfigFile.new()
 if cfg.load(SAVE)==OK:
  money=maxi(0,int(cfg.get_value("progress","money",0)))

func award(amount:int) -> void:
 money+=maxi(0,amount)
 var cfg:=ConfigFile.new()
 cfg.load(SAVE)
 cfg.set_value("progress","money",money)
 cfg.save(SAVE)

func start_arcade(index:int) -> void:
 player=index
 mode="arcade"
 match_no=1
 opponents.clear()
 var bag:Array[int]=[]
 for i in range(roster.size()):
  if i!=player:
   bag.append(i)
 if bag.is_empty():
  bag.append(player)
 while opponents.size()<10:
  bag.shuffle()
  if opponents.size()>0 and bag.size()>1 and bag[0]==opponents.back():
   var first:int=bag[0]
   bag[0]=bag[1]
   bag[1]=first
  for i in bag:
   if opponents.size()<10:
    opponents.append(i)
 enemy=opponents[0]
 get_tree().change_scene_to_file(ARENA)

func start_training(index:int,target:int) -> void:
 mode="training"
 player=index
 enemy=target
 match_no=1
 get_tree().change_scene_to_file(ARENA)

func next_match() -> void:
 if match_no<10:
  match_no+=1
  enemy=opponents[match_no-1]
  get_tree().change_scene_to_file(ARENA)
 else:
  get_tree().change_scene_to_file(MENU)
