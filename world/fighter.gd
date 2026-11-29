extends RefCounted
const Stats=preload("res://world/character_stats.gd")
const Knight=preload("res://world/knight_combat.gd")
const Motion=preload("res://world/solo_motion.gd")
const RAPID_IMPACTS := [
 [10,3,43,322,65,-14,100,22,0],
 [17,3,43,363,70,-20,108,28,0],
 [24,4,43,418,79,-28,115,42,-350]
]
const BREAK_MAX=120
const BREAK_TICKS=255
const DODGE_I=17
const DODGE_TOTAL=28
const ARMOR_WINDOWS={
 "pikeheavy":Vector2i(13,26), "pike_dive":Vector2i(13,23), "tide_dash":Vector2i(10,20),
 "tide_break":Vector2i(17,29), "ritual_cast":Vector2i(17,32),
 # Stop at the end of the hit window, before recovery starts.
 "guard":Vector2i(29,49), "raider_counter":Vector2i(18,30), "guard_counter":Vector2i(19,37),
 "crusher_slam":Vector2i(29,51), "sentry_fire":Vector2i(35,40),
 # The wolf commits at takeoff; the gargoyle can be interrupted during ascent.
 "abyss_cinder_claw":Vector2i(20,34), "abyss_shard_lunge":Vector2i(23,32),
 "wolf_lunge":Vector2i(15,29), "gargoyle_stoop":Vector2i(22,38),
}
const BASE_ACTION = {
 "abyss_maul":[45,8,84,208,76,0,65,24,0],
 "abyss_maul_advance":[38,8,73,150,51,0,70,22,0],
 "abyss_cinder_claw":[27,8,58,152,47,0,70,15,0],
 "abyss_glass_cross":[36,9,70,322,37,-15,116,21,0],
 "abyss_glass_cut":[30,9,64,188,60,0,96,23,0],
 "abyss_shard_lunge":[25,9,51,146,36,-8,79,13,0],
 "rapid_thrust":[10,0,43,418,79,-28,115,38,-350],
 "cut1":[7,4,19,123,36,0,73,19,0], "cut2":[7,5,21,137,39,0,77,24,0],
 "cut3":[11,5,29,159,47,0,84,40,115], "lift":[9,5,27,133,38,0,84,24,395],
 "air":[5,6,19,136,39,-47,105,25,220], "dive":[8,12,27,125,40,-155,84,37,0],
 "dashcut":[10,7,26,166,44,0,86,32,0], "enemy":[32,6,59,89,34,0,60,10,0],
 "wave":[0,1,2,204,49,0,91,15,160],
 "surge":[0,1,2,280,71,0,106,21,170],
 "wave_cast":[8,0,20,190,49,0,91,0,0],
 "surge_cast":[10,0,27,250,71,0,106,0,0],
 "pike1":[8,6,25,186,35,0,80,16,0], "pike2":[9,6,28,203,47,0,90,18,0],
 "pike3":[13,7,36,240,55,0,96,24,220], "pikeair":[9,6,30,214,42,-42,105,20,210],
 "spear_lift":[12,8,39,452,98,0,158,28,395],
 "pikeheavy":[16,12,49,352,82,-38,126,56,0], "pike_dive":[14,10,44,280,66,-155,62,58,-400],
 "pike_ult":[20,12,54,510,101,-105,155,104,-520],
 "tide_dash":[9,14,32,288,57,-18,99,34,48],
 "sky_chase":[14,7,42,298,83,-100,156,30,0],
 "tide_break":[20,9,53,392,102,-172,158,72,-660],
 "eddy_cast":[10,0,108,175,55,0,0,0,0],
 "ritual_cast":[20,0,52,352,92,0,0,0,0],
 "bell1":[8,5,21,119,41,0,86,14,0], "bell2":[8,5,24,137,46,0,91,16,0],
 "bell3":[12,7,31,161,53,0,102,25,230], "bellair":[6,6,21,138,42,-56,110,18,190],
 "mend":[7,4,22,154,53,0,96,16,0], "bell_ring":[9,8,25,177,65,-55,123,24,175],
 "bell_ult":[13,9,38,241,82,-69,149,34,120],
 "furnace_step":[13,0,44,0,0,0,0,0,0],
 "alpha_bite":[29,10,61,153,54,-25,106,24,0],
 "alpha_howl":[43,0,72,0,0,0,0,0,0],
 "wolf_lunge":[20,8,48,108,39,-21,84,13,0],
 "gargoyle_stoop":[28,10,61,133,47,-46,103,17,0],
 "guard":[42,7,74,121,26,0,63,14,0],
 "sentry_fire":[38,0,69,0,0,0,0,0,0],
 "crusher_slam":[43,8,83,172,67,0,53,19,0],

 "raider_counter":[23,7,49,155,38,0,67,12,0],
 "guard_counter":[28,9,60,196,46,0,70,18,0],
 "warden_counter":[42,11,83,242,53,0,72,24,0],
 "warden_charge":[28,20,63,119,47,0,76,23,0],
 "warden_stomp":[38,7,77,225,103,0,49,24,0],
 "warden_bell":[47,10,89,302,114,0,57,28,0],
 "warden_sky":[35,9,76,163,58,-52,103,25,0],
 "warden_banner":[41,0,70,0,0,0,0,0,0],
 "abyss_lance":[42,7,87,369,47,-15,139,33,0],
 "boss":[45,10,85,180,41,0,65,20,0], "sweep":[62,13,105,235,69,0,49,27,0],
}
static var Action:Dictionary=_actions()

static func _actions()->Dictionary:
 var result:=BASE_ACTION.duplicate()
 result.merge(Knight.ACTIONS)
 return result

var knight_guard_ticks:=0
var knight_ready:=true
var knight_charge:=0
var knight_gather:=false
var knight_stop_phase:=0
var knight_stop_ticks:=0
var knight_was_running:=false
var knight_bounce:=0.0
var knight_pull:=0
var knight_pull_target:=Vector2.ZERO
var id: int
var type: String
var adventure_art:=0
var abyss_species:=""
var banner_issued:=false
var forest_alpha:=false
var p: Vector2
var prev_p := Vector2.ZERO
var prev_z := 0.0
var prev_move := ""
var prev_age := 0
var locomotion := Vector2.ZERO
var gait_travel := 0.0
var prev_gait := 0.0
# A visual phase origin only; gameplay keeps its existing cumulative travel.
var run_distance_origin := 0.0
var run_visual_face := 1
var walk_weight := 0.0
var prev_walk_weight := 0.0
var walking_lean:=0.0
var prev_walking_lean:=0.0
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
var hp_trail := 0.0
var hp_seen := 0
var hp_delay := 0
var hp_kick := 0.0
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
var ult_cd:=0
var handoff := 0
var rush_stage := 0
var rush_left := 0
var aim_id := -1
var turned := false
var promoted_boss:=false
var poise:=BREAK_MAX
var broken_ticks:=0
var boss_pattern:=0
var hurt_length:=18
var dodge_reward := false
var buffs := 0
var landed_effect := false
var chase_link := false
var echo_actor := false
var echo_fresh := false
var combat_stats:Dictionary={}
var stat_cache:Dictionary={}
var timed_buffs:Array[Dictionary]=[]
var stat_ticks:=0
var stat_heal_fraction:=0.0
var stat_age_fraction:=0.0
var stat_action_advanced:=true
var stat_cooldown_fraction:=0.0
var affix_hits:=0
var low_guard_used:=false
func _init(serial: int, kind: String, pt: Vector2, health: int) -> void:
 id=serial
 type=kind
 p=pt
 prev_p=pt
 hp=health
 max_hp=health
 hp_seen=health
 hp_trail=float(health)
 face=1 if kind=="hero" else -1
func snapshot() -> void:
 prev_p=p
 prev_z=z
 prev_move=move
 prev_age=age
 prev_gait=gait_travel
 prev_walk_weight=walk_weight
 prev_walking_lean=walking_lean
func visual_p(alpha: float) -> Vector2:
 return prev_p.lerp(p,alpha)
func visual_z(alpha: float) -> float:
 return lerpf(prev_z,z,alpha)
func gait(alpha: float,stride: float) -> float:
 return fposmod(lerpf(prev_gait,gait_travel,alpha),stride)/stride
func visual_age(alpha: float)->float:
 return lerpf(float(prev_age),float(age),alpha) if prev_move==move else float(age)
func visual_walk(alpha: float) -> float:
 return lerpf(prev_walk_weight,walk_weight,alpha)

func update_walk_weight() -> void:
 var speed_norm:=clampf(locomotion.length()/(298.0 if type=="hero" else 94.0),0,1)
 var goal:=smoothstep(.03,.72,speed_norm) if walking else 0.0
 walk_weight=move_toward(walk_weight,goal,.23 if walking else .16)
 walking_lean=lerpf(walking_lean,clampf(locomotion.x/366.0,-1.0,1.0)*.057 if walking else 0.0,.26)
 if type=="hero":
  if move!="" or z>.5 or vz>0.0 or walk_weight<=.08:
   run_distance_origin=gait_travel
  elif prev_walk_weight<=.08 or run_visual_face!=face:
   run_distance_origin=prev_gait
  run_visual_face=face

func visual_run_distance(alpha: float) -> float:
 return maxf(0.0,lerpf(prev_gait,gait_travel,alpha)-run_distance_origin)

func invulnerable() -> bool:
 return inv>0 or (move=="dodge" and age<DODGE_I)

func is_boss() -> bool:
 return promoted_boss or type=="warden"

func shot_lanes() -> Array[float]:
 return [-70.0,0.0,70.0] if promoted_boss and type=="sentry" and boss_pattern%3==0 else [0.0]

func super_armor() -> bool:
 if is_boss():
  return broken_ticks==0
 var span: Vector2i=Knight.ARMOR.get(move,ARMOR_WINDOWS.get(move,Vector2i.ZERO))
 return age>=span.x and age<span.y

func is_broken() -> bool:
 return is_boss() and broken_ticks>0

func update_hp_display() -> void:
 if hp<hp_seen:
  hp_trail=maxf(hp_trail,float(hp_seen))
  hp_delay=9
  hp_kick=maxf(hp_kick,clampf(float(hp_seen-hp)*.17,1.2,6.0))
 elif hp>hp_seen:
  hp_trail=float(hp)
  hp_delay=0
 hp_seen=hp
 if hp_delay>0:
  hp_delay-=1
 else:
  hp_trail=move_toward(hp_trail,float(hp),maxf(1.0,(hp_trail-hp)*.17))
 hp_kick=move_toward(hp_kick,0.0,.42)

func start(name: String) -> void:
 move=name
 knight_gather=false
 stat_age_fraction=0.0
 stat_action_advanced=true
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
 if Knight.CHAINS.has(move):return Knight.CHAINS[move][Knight.pulse(move,age)]
 if move=="sky_chase" and chase_link and age>=24:
  return [24,5,42,315,84,-100,156,24,0]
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
 return int(Action[move][2]) if move in Action else (DODGE_TOTAL if move=="dodge" else (hurt_length if move=="hurt" else 0))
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
 if move in ["warden_stomp","warden_bell","abyss_maul"]:
  return Vector2(absf(dx)/float(a[3]),depth/float(a[4])).length_squared()<=1.0 and vertical_reach(target.z,a)
 var back: float=0.0 if type=="hero" else -15.0
 if move in ["knight_sweep","knight_fold","knight_ult"]:
  back=-float(a[3])*.20
 if move in ["bell_ult","bell_ring"]:
  back=-a[3]*.51
 return dx+body_x>=back and dx-body_x<=strike_reach() and depth<=a[4] and vertical_reach(target.z,a)


func add_stat_buff(buff_id:String,changes:Dictionary,ticks:int)->void:
 stat_cache={}
 for buff in timed_buffs:
  if buff.id==buff_id:
   buff.stats=changes.duplicate();buff.ticks=maxi(1,ticks)
   return
 timed_buffs.append({"id":buff_id,"stats":changes.duplicate(),"ticks":maxi(1,ticks)})

func clear_debuffs()->void:
 stat_cache={}
 timed_buffs=timed_buffs.filter(func(buff):return not str(buff.id).begins_with("poison") and not str(buff.id).begins_with("bleed") and not str(buff.id).begins_with("chill") and not str(buff.id).begins_with("stun"))

func current_stats()->Dictionary:
 if timed_buffs.is_empty() and not combat_stats.is_empty():return combat_stats
 if stat_cache.is_empty():stat_cache=Stats.apply_buffs(combat_stats if not combat_stats.is_empty() else Stats.blank(),timed_buffs)
 return stat_cache

func apply_debuff(kind:String,ticks:int,power:float=1.0)->bool:
 if kind not in ["poison","bleed","chill","stun"] or hp<=0:return false
 var stats:=current_stats()
 var resistance:=clampf(float(stats.status_resist)+float(stats.get(kind+"_resist",0.0)),0.0,0.90)
 var duration:=maxi(1,roundi(ticks*(1.0-resistance)))
 if kind=="stun":
  start("hurt");hurt_length=duration;lock=maxi(lock,duration)
 var changes:Dictionary={"move_speed":-0.20,"attack_speed":-0.10,"cast_speed":-0.10} if kind=="chill" else {}
 add_stat_buff(kind,changes,duration)
 for buff in timed_buffs:
  if buff.id==kind:buff.power=maxf(float(buff.get("power",0.0)),power);buff.elapsed=0
 return true

func tick_stat_effects()->void:
 stat_ticks+=1
 for index in range(timed_buffs.size()-1,-1,-1):
  var buff:Dictionary=timed_buffs[index]
  buff.ticks-=1
  buff.elapsed=int(buff.get("elapsed",0))+1
  if buff.id in ["poison","bleed"] and int(buff.elapsed)%Stats.TICKS_PER_SECOND==0 and hp>0:
   hp=maxi(0,hp-maxi(1,roundi(float(buff.get("power",1.0)))))
  if buff.id=="stun":lock=maxi(lock,2)
  if buff.ticks<=0:
   timed_buffs.remove_at(index)
   stat_cache={}
 if type=="hero" and not echo_actor and not combat_stats.is_empty():
  var stats:=current_stats()
  max_hp=maxi(1,roundi(float(stats.max_hp)))
  hp=mini(hp,max_hp)
  if hp>0:
   stat_heal_fraction+=float(stats.hp_regen)/float(Stats.TICKS_PER_SECOND)
   if stat_heal_fraction>=1.0:
    var restored:=int(stat_heal_fraction)
    hp=mini(max_hp,hp+restored);stat_heal_fraction-=restored
