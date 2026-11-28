extends RefCounted
const Motion=preload("res://world/solo_motion.gd")
const RAPID_IMPACTS := [
 [10,3,43,322,65,-14,100,19,0],
 [17,3,43,363,70,-20,108,25,0],
 [24,4,43,418,79,-28,115,38,-350]
]
const Action = {
 "rapid_thrust":[10,0,43,418,79,-28,115,38,-350],
 "cut1":[7,4,19,123,36,0,73,19,0], "cut2":[7,5,21,137,39,0,77,24,0],
 "cut3":[11,5,29,159,47,0,84,40,115], "lift":[9,5,27,133,38,0,84,24,395],
 "air":[5,6,19,136,39,-47,105,25,220], "dive":[8,12,27,125,40,-155,84,37,0],
 "dashcut":[10,7,26,166,44,0,86,32,0], "enemy":[32,6,59,89,34,0,60,10,0],
 "wave":[0,1,2,204,49,0,91,15,160],
 "surge":[0,1,2,280,71,0,106,21,170],
 "wave_cast":[8,0,20,190,49,0,91,0,0],
 "surge_cast":[10,0,27,250,71,0,106,0,0],
 "pike1":[8,6,25,186,35,0,80,23,0], "pike2":[9,6,28,203,47,0,90,27,0],
 "pike3":[13,7,36,240,55,0,96,37,220], "pikeair":[9,6,30,214,42,-42,105,28,210],
 "spear_lift":[12,8,39,452,98,0,158,25,395],
 "pikeheavy":[16,12,49,352,82,-38,126,44,0], "pike_dive":[14,10,44,280,66,-155,62,44,-400],
 "pike_ult":[20,12,54,510,101,-105,155,104,-520],
 "tide_dash":[9,14,32,288,57,-18,99,27,48],
 "sky_chase":[14,7,42,298,83,-100,156,25,0],
 "tide_break":[20,9,53,392,102,-172,158,48,-660],
 "eddy_cast":[10,0,108,175,55,0,0,0,0],
 "ritual_cast":[20,0,52,352,92,0,0,0,0],
 "bell1":[8,5,21,119,41,0,86,14,0], "bell2":[8,5,24,137,46,0,91,16,0],
 "bell3":[12,7,31,161,53,0,102,25,230], "bellair":[6,6,21,138,42,-56,110,18,190],
 "mend":[7,4,22,154,53,0,96,16,0], "bell_ring":[9,8,25,177,65,-55,123,24,175],
 "bell_ult":[13,9,38,241,82,-69,149,34,120],
 "guard":[42,7,74,121,26,0,63,14,0],
 "raider_counter":[23,7,49,155,38,0,67,12,0],
 "guard_counter":[28,9,60,196,46,0,70,18,0],
 "warden_counter":[42,11,83,242,53,0,72,24,0],
 "boss":[45,10,85,180,41,0,65,20,0], "sweep":[62,13,105,235,69,0,49,27,0],
}
var id: int
var type: String
var p: Vector2
var prev_p := Vector2.ZERO
var prev_z := 0.0
var locomotion := Vector2.ZERO
var gait_travel := 0.0
var prev_gait := 0.0
var face_intent := 1
var face_frames := 0
var dodge_dir := Vector2.RIGHT
var air_dodge_used := false
var airborne_hits := 0
var juggle_age := 0
var juggle_float := 0
var follow_float := 0
var slam_pending := false
var impact_age := 0
var impact_strength := 0
var impact_face := 1
var impact_blocked := false
var flight_age := 0
var flight_span := 0
var basic_chain_pause := 0
var basic_flinches := 0
var basic_window := 0
var basic_guard := 0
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
var lift_cd := 0
var rush_cd := 0
var eddy_cd := 0
var chase_cd := 0
var break_cd := 0
var stagger := 0
var decay := 0
var hit_ids: Dictionary = {}
var speed := Vector2.ZERO
var air_used := false
var weak := false
var walking := false
var slot := 0
var energy := 35
var handoff := 0
var rush_stage := 0
var rush_left := 0
var aim_id := -1
var turned := false
var boss_stun := 0
var boss_resist := 0
var dodge_reward := false
var buffs := 0
var landed_effect := false
var chase_link := false
func _init(serial: int, kind: String, pt: Vector2, health: int) -> void:
 id=serial
 type=kind
 p=pt
 prev_p=pt
 hp=health
 max_hp=health
 face=1 if kind=="hero" else -1
func snapshot() -> void:
 prev_p=p
 prev_z=z
 prev_gait=gait_travel
func visual_p(alpha: float) -> Vector2:
 return prev_p.lerp(p,alpha)
func visual_z(alpha: float) -> float:
 return lerpf(prev_z,z,alpha)
func gait(alpha: float,stride: float) -> float:
 return fposmod(lerpf(prev_gait,gait_travel,alpha),stride)/stride
func start(name: String) -> void:
 move=name
 age=0
 turned=false
 aim_id=-1
 landed_effect=false
 chase_link=false
 hit_ids.clear()
func rapid_pulse() -> int:
 for i in RAPID_IMPACTS.size():
  var row: Array=RAPID_IMPACTS[i]
  if age>=int(row[0]) and age<int(row[0])+int(row[1]):
   return i
 return -1

func attack_row() -> Array:
 if move=="sky_chase" and chase_link and age>=24:
  return [24,5,42,315,84,-100,156,20,0]
 if move=="rapid_thrust":
  var i:=rapid_pulse()
  return RAPID_IMPACTS[maxi(i,0)]
 return Action[move]

func live() -> bool:
 if not move in Action:
  return false
 if move=="rapid_thrust":
  return rapid_pulse()>=0
 var a: Array=attack_row()
 return age>=a[0] and age<a[0]+a[1]
func total() -> int:
 return int(Action[move][2]) if move in Action else (21 if move=="dodge" else 0)
func strike_reach() -> float:
 var a: Array=attack_row()
 return float(a[3])*Motion.reach_scale(age,int(a[0]),int(a[1])) if type=="hero" and move in Motion.MOVES else float(a[3])
func vertical_reach(target_height: float, row: Array) -> bool:
 var rise:=target_height-z
 return rise<float(row[6]) and rise+60.0>float(row[5])

func intersects(target) -> bool:
 var a: Array=attack_row()
 var dx: float=(target.p.x-p.x)*face
 var body_x := 0.0 if type!="hero" else (30.0 if target.type=="warden" else 20.0)
 var depth: float=absf(target.p.y-p.y)
 var back: float=0.0 if type=="hero" else -15.0
 if move in ["bell_ult","bell_ring"]:
  back=-a[3]*.51
 return dx+body_x>=back and dx-body_x<=strike_reach() and depth<=a[4] and vertical_reach(target.z,a)
