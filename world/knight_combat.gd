extends RefCounted

# [wind-up, active, length, reach, depth, floor, ceiling, base damage, lift]
const ACTIONS:={
 "knight_one":[8,6,25,184,43,0,86,17,0],
 "knight_two":[10,6,27,206,53,0,104,19,0],
 "knight_three":[13,7,36,227,66,0,119,27,172],
 "knight_air":[9,6,30,186,54,-75,102,22,138],
 "knight_guard":[7,0,25,0,0,0,0,0,0],
 "knight_counter":[9,6,28,252,65,0,100,12,0],
 "knight_rise":[18,7,44,294,75,0,159,38,418],
 "knight_sweep":[15,9,42,292,88,-35,131,50,85],
 "knight_drop":[18,8,48,268,85,-150,116,57,-430],
 "knight_drive":[13,8,36,238,66,-12,100,46,70],
 "knight_fold":[19,8,56,352,97,-22,130,74,12],
 "knight_pursuit":[12,7,35,234,69,-55,184,53,230],
 "knight_break":[23,8,53,379,94,-130,141,91,-610],
 "knight_ult":[25,8,80,492,128,-165,180,78,22],
}
const SECOND_IMPACT:=[52,9,80,520,136,-177,188,119,-550]
const SLOTS:={
 "launch":["knight_rise","lift_cd",144],
 "lift":["knight_sweep","skill_cd",193],
 "skill":["knight_drop","second_cd",248],
 "rush":["knight_drive","rush_cd",294],
 "eddy":["knight_fold","eddy_cd",450],
 "chase":["knight_pursuit","chase_cd",245],
 "break":["knight_break","break_cd",402],
 "ult":["knight_ult","ult_cd",1224],
}
const LABELS:={
 "launch":"升斩","lift":"横扫","skill":"坠铁","rush":"沉肩",
 "eddy":"断垒","chase":"追斩","break":"裂地","ult":"黑炉落日","dodge":"格挡"
}
const ARMOR:={
 "knight_rise":Vector2i(8,25),"knight_sweep":Vector2i(13,25),
 "knight_drop":Vector2i(12,27),"knight_drive":Vector2i(7,23),
 "knight_fold":Vector2i(13,27),"knight_break":Vector2i(16,32),"knight_ult":Vector2i(20,63)
}
const POISE:={"knight_rise":17,"knight_drop":17,"knight_drive":18,"knight_fold":22,"knight_break":28,"knight_ult":23}
const REFILL:=410
const GUARD_ACTIVE:=17
const GUARD_CD:=70
const GATHER_PROTECTED:=["alpha_howl","warden_banner","furnace_step"]

static func try_action(s,f,key:String,motion:Vector2)->bool:
 var ground:bool=f.z<=0 and f.vz<=0
 var current:String=f.move
 var ready:bool=current=="" or (ACTIONS.has(current) and f.age>=ceili(f.total()*.69))
 if current=="knight_guard" and f.knight_counter>0:
  if key=="dodge":
   f.knight_counter=0
   f.start("knight_counter") # Counter toward the side that attacked, not the nearest new target.
   s.play("skill_dash")
   return true
  # Successful block may flow into an attack in lieu of the counter.
  if f.age>=8:ready=true
 if key=="dodge":
  if not ground or not ready or f.dodge_cd>0:return false
  if absf(motion.x)>.21:
   f.face=int(signf(motion.x))
   f.face_intent=f.face
  f.knight_counter=0
  f.start("knight_guard")
  f.dodge_cd=GUARD_CD
  s.play("ui_cancel")
  return true
 if key=="attack":
  if not ready:return false
  var move:="knight_one"
  if not ground:
   if f.air_used:return false
   f.air_used=true
   move="knight_air"
  elif current=="knight_one":move="knight_two"
  elif current=="knight_two":move="knight_three"
  elif current=="knight_three":return false
  s.begin_player(move,motion)
  return true
 if key=="jump":
  if not ground or not ready:return false
  f.vz=435.0
  f.ground=1
  f.start("")
  s.play("jump")
  return true
 if not SLOTS.has(key):return false
 var slot:Array=SLOTS[key]
 var move:String=slot[0]
 var linked:bool=not f.hit_ids.is_empty() and not f.live() and current in ["knight_rise","knight_sweep","knight_pursuit"] and key in ["lift","skill","chase","break"]
 if (not ready and not linked) or int(f.get(slot[1]))>0:return false
 if not ground and key not in ["skill","chase","break"]:return false
 s.pay_mana(key)
 s.begin_player(move,motion)
 f.set(slot[1],slot[2])
 if key=="ult":
  s.banner=50
  s.banner_slot=1
  s.banner_kind="ult"
 if f.knight_ready:
  f.knight_ready=false
  f.knight_charge=REFILL
  f.knight_gather=true
 return true

static func gather(s,f)->void:
 if not f.knight_gather or not f.live():return
 f.knight_gather=false
 var row:Array=f.attack_row()
 var width:=float(row[3])*(1.24 if f.move=="knight_fold" else 1.00)
 var depth:=float(row[4])*(1.28 if f.move=="knight_fold" else 1.04)
 pull(s,f,width,depth,true)

static func pull(s,f,width:float,depth:float,interrupt:bool)->void:
 var front:=width*.52
 # Quadratic radius centered comfortably in front of the sword user.
 var center:Vector2=f.p+Vector2(f.face*front,0)
 s.fx.append({"kind":"knight_pull","p":center,"life":25,"rx":width*.53,"ry":depth})
 for e in s.mobs:
  if e.hp<=0 or not f.vertical_reach(e.z,f.attack_row()):continue
  var gap:Vector2=e.p-center
  if Vector2(gap.x/(width*.53),gap.y/depth).length_squared()>1.0:continue
  var mid_attack:bool=e.move not in ["","hurt"] and e.total()>0 and e.age<int(e.attack_row()[0])+int(e.attack_row()[1])
  if interrupt and mid_attack and e.move not in GATHER_PROTECTED:
   e.start("")
   e.lock=maxi(e.lock,15 if e.is_boss() and not e.is_broken() else 11)
   e.locomotion=Vector2.ZERO
   e.speed=Vector2.ZERO
   s.record("knight_interrupt",f,e)
  if not e.is_boss() or e.is_broken():
   e.knight_pull_target=center
   e.knight_pull=10

static func movement(s,f,input:Vector2)->void:
 f.locomotion=f.locomotion.move_toward(Vector2.ZERO,95.0)
 var row:Array=f.attack_row()
 var target_x:=INF
 for e in s.mobs:
  if e.hp<=0 or absf(e.p.y-f.p.y)>float(row[4]):continue
  var ahead:float=(e.p.x-f.p.x)*f.face
  if ahead>=-1.0:target_x=minf(target_x,ahead)
 match f.move:
  "knight_rise","knight_drive","knight_pursuit":
   if f.age>=4 and f.age<=int(row[0])+1:
    var propelled:float={"knight_rise":16.0,"knight_drive":22.0,"knight_pursuit":21.0}[f.move]
    var shift:=minf(propelled,maxf(0.0,target_x-49.0))
    f.p.x+=float(f.face)*shift
    if shift>0.0 and f.move=="knight_rise":
     for e in s.mobs:
      var gap:float=(e.p.x-f.p.x)*f.face
      if e.hp>0 and e.z<8.0 and not e.super_armor() and gap>-12.0 and gap<73.0 and absf(e.p.y-f.p.y)<51.0:
       e.p.x+=f.face*minf(shift*.64,10.0)
       s.clamp_to_stage(e)
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,138),25.0,false)
  "knight_drop","knight_break":
   if f.z>1.0 and f.age>=int(row[0])-5:f.vz=minf(f.vz,-740.0)
   if f.age>=int(row[0])-5 and f.age<=int(row[0])+1:
    f.p.x+=f.face*minf(7.0,maxf(0.0,target_x-53.0))
  "knight_one","knight_sweep","knight_three":
   if f.age>=int(row[0])-4 and f.age<int(row[0])+1:
    f.p.x+=f.face*minf(4.0,maxf(0.0,target_x-52.0))

const RUN_LEAD:=19.0
const RUN_PERIOD:=248.0
const RUN_MARKS:=[0.0,.164,.32,.426,.50,.664,.82,.927]

static func run_pose(travel:float)->int:
 var phase:=fposmod(maxf(0.0,travel-RUN_LEAD)/RUN_PERIOD,1.0)
 for pose in range(RUN_MARKS.size()-1,-1,-1):
  if phase>=float(RUN_MARKS[pose]):return pose
 return 0

static func track_stride(f)->void:
 var running:bool=f.walking and f.move.is_empty() and f.z<=.5
 if f.knight_was_running and not running and f.move.is_empty() and f.z<=.5:
  var travel:float=f.visual_run_distance(1.0)
  # Recovery starts from the last stride phase and converges on the idle pose.
  f.knight_stop_phase=run_pose(travel)
  f.knight_stop_ticks=10 if travel>=RUN_LEAD else 0
 elif not running:
  f.knight_stop_ticks=maxi(0,f.knight_stop_ticks-1)
 else:
  f.knight_stop_ticks=0
 f.knight_was_running=running
