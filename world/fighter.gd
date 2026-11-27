extends RefCounted
const Action = {
 "cut1":[7,4,19,99,31,0,73,19,0], "cut2":[7,5,21,111,36,0,77,24,0],
 "cut3":[11,5,29,130,43,0,84,40,115], "lift":[9,5,27,104,35,0,84,24,395],
 "air":[5,6,19,110,37,-47,105,25,220], "dive":[8,12,27,125,40,-155,84,37,0],
 "dashcut":[10,7,26,145,40,0,86,32,0], "enemy":[27,6,51,89,34,0,60,10,0],
 "guard":[35,7,63,121,26,0,63,14,0],
 "boss":[38,10,76,180,41,0,65,20,0], "sweep":[55,13,96,235,69,0,49,27,0],
}
var id: int
var type: String
var p: Vector2
var z := 0.0
var vz := 0.0
var face := 1
var hp: int
var max_hp: int
var move := ""
var age := 0
var lock := 0
var inv := 0
var flash := 0
var wait := 0
var ground := 0
var dodge_cd := 0
var skill_cd := 0
var second_cd := 0
var stagger := 0
var decay := 0
var hit_ids: Dictionary = {}
var speed := Vector2.ZERO
var air_used := false
var weak := false
var walking := false
func _init(serial: int, kind: String, pt: Vector2, health: int) -> void:
 id=serial
 type=kind
 p=pt
 hp=health
 max_hp=health
 face=1 if kind=="hero" else -1
func start(name: String) -> void:
 move=name
 age=0
 hit_ids.clear()
func live() -> bool:
 if not move in Action:
  return false
 var a: Array=Action[move]
 return age>=a[0] and age<a[0]+a[1]
func total() -> int:
 return int(Action[move][2]) if move in Action else (21 if move=="dodge" else 0)
func intersects(target) -> bool:
 var a: Array=Action[move]
 var dx: float=(target.p.x-p.x)*face
 var rise: float=target.z-z
 return dx>=-15 and dx<=a[3] and absf(target.p.y-p.y)<=a[4] and rise<a[6] and rise+60>a[5]
