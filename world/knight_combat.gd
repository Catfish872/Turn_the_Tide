extends RefCounted

const Awakening=preload("res://world/awakening_cutin.gd")

const GUARD_ACTIVE:=48
const GUARD_RECOVERY:=3
const GUARD_DAMAGE_TAKEN:=.12

# [wind-up, active, length, reach, depth, floor, ceiling, base damage, lift]
const ACTIONS:={
 "knight_one":[8,6,25,184,43,0,86,17,0],
 "knight_two":[10,6,27,206,53,0,104,19,0],
 "knight_three":[13,7,36,227,66,0,119,27,172],
 "knight_air":[9,6,30,186,54,-75,102,22,138],
 "knight_guard":[7,0,GUARD_ACTIVE+GUARD_RECOVERY,0,0,0,0,0,0],
 "knight_counter":[2,6,28,286,77,-55,137,32,310],
 "knight_rise":[18,7,44,343,91,0,159,38,418],
 "knight_sweep":[15,9,42,347,144,-35,131,50,85],
 "knight_drop":[18,8,48,320,103,-150,116,57,-430],
 "knight_drive":[13,8,36,289,82,-20,119,46,285],
 "knight_fold":[19,6,96,411,116,-22,130,12,0],
 "knight_pursuit":[12,7,35,287,86,-55,184,53,230],
 "knight_break":[18,6,88,343,93,-130,148,18,0],
 "knight_ult":[24,6,128,488,129,-165,180,21,0],
}
# Each row is a separate sweep, drive or finisher. No repeat button.
const CHAINS:={
 "knight_fold":[ACTIONS.knight_fold,[36,6,96,350,110,-30,137,14,0],[53,6,96,393,121,-30,143,18,0],[73,8,96,443,126,-35,166,46,324]],
 "knight_break":[ACTIONS.knight_break,[38,6,88,385,105,-73,156,24,118],[62,8,88,461,119,-150,178,71,-610]],
 "knight_ult":[ACTIONS.knight_ult,[40,6,128,510,135,-165,180,24,0],[56,6,128,528,140,-165,183,27,0],[73,7,128,553,147,-171,188,35,121],[98,10,128,602,153,-179,193,134,-550]],
}
const CHAIN_FX:={
 "knight_fold":["sweep","sweep","rise","break"],
 "knight_break":["drive","rise","ult_burst"],
 "knight_ult":["ult_wave","drive","sweep","rise","ult_burst"],
}
const CHAIN_POISE:={"knight_fold":[4,4,5,9],"knight_break":[7,8,13],"knight_ult":[4,4,4,5,6]}

static func pulse(move:String,age:int)->int:
 var rows:Array=CHAINS[move]
 for i in range(rows.size()-1,-1,-1):
  if age>=int(rows[i][0]):return i
 return 0

static func finisher(move:String,age:int)->bool:
 return CHAINS.has(move) and pulse(move,age)==CHAINS[move].size()-1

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
 "knight_rise":Vector2i(5,30),"knight_sweep":Vector2i(10,28),
 "knight_drop":Vector2i(7,33),"knight_drive":Vector2i(4,28),
 "knight_pursuit":Vector2i(7,21),"knight_counter":Vector2i(0,28),"knight_fold":Vector2i(9,85),
 "knight_break":Vector2i(8,75),"knight_ult":Vector2i(14,111)
}
const BOUNCE:={"knight_drop":325.0,"knight_break":371.0}
const POISE:={"knight_rise":17,"knight_drop":17,"knight_drive":18,"knight_counter":16}
const REFILL:=410
const GUARD_CD:=70
const GATHER_PROTECTED:=["alpha_howl","warden_banner","furnace_step"]

static func try_action(s,f,key:String,motion:Vector2)->bool:
 var ground:bool=f.z<=0 and f.vz<=0
 var current:String=f.move
 if key=="dodge":
  var attacking:bool=ACTIONS.has(current) and current not in ["knight_guard","knight_counter"]
  if f.dodge_cd>0 or (not attacking and (not ground or current!="")):return false
  f.locomotion=Vector2.ZERO
  if absf(motion.x)>.21:
   f.face=int(signf(motion.x))
   f.face_intent=f.face
  f.start("knight_guard")
  f.knight_guard_ticks=GUARD_ACTIVE
  face_threat(s,f)
  f.dodge_cd=GUARD_CD
  s.play("ui_cancel")
  return true
 var ready:bool=current=="" or (ACTIONS.has(current) and f.age>=ceili(f.total()*.69))
 # Attack inputs cannot interrupt a live guard or cut off a multi-hit strike.
 if CHAINS.has(current):
  var final:Array=CHAINS[current][-1]
  ready=f.age>=int(final[0])+int(final[1])
 elif current=="knight_guard":ready=f.age>=GUARD_ACTIVE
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
 var linked:bool=not f.hit_ids.is_empty() and not f.live() and current in ["knight_rise","knight_sweep","knight_pursuit","knight_drop","knight_drive"] and key in ["lift","skill","chase","break"]
 if (not ready and not linked) or int(f.get(slot[1]))>0:return false
 if not ground and key not in ["skill","chase","break"]:return false
 s.pay_mana(key)
 s.begin_player(move,motion)
 f.set(slot[1],slot[2])
 if key=="ult":
  s.banner=Awakening.HOLD_TICKS
  s.banner_slot=1
  s.banner_kind="ult"
 if f.knight_ready:
  f.knight_ready=false
  f.knight_charge=REFILL
  f.knight_gather=true
 return true

static func face_threat(s,f)->void:
 # Choose the soonest attack that could actually reach this lane, not an idle enemy.
 var best:=INF
 var side:int=f.face
 for e in s.mobs:
  if e.hp<=0 or e.move.is_empty() or e.total()==0 or e.move=="hurt":continue
  var row:Array=e.attack_row()
  if int(row[1])<=0 or e.age>=int(row[0])+int(row[1]) or e.hit_ids.has(f.id) or not e.intersects(f):continue
  var d:Vector2=e.p-f.p
  var score:=maxf(0.0,float(row[0]-e.age))+absf(d.x)*.02
  if score<best:
   best=score
   side=int(signf(d.x)) if absf(d.x)>1.0 else -e.face
 for b in s.bolts:
  var delta:Vector2=f.p-b.p
  if absf(delta.y)>=29.0 or delta.x*float(b.face)<0.0:continue
  var eta:=maxf(0.0,(absf(delta.x)-24.0)/9.7)
  if eta<best and eta<GUARD_ACTIVE:
   best=eta
   side=-int(b.face)
 f.face=side
 f.face_intent=side

static func counter(s,f,side:int)->void:
 f.face=side
 f.face_intent=side
 f.face_frames=0
 f.locomotion=Vector2.ZERO
 f.start("knight_counter")
 s.fx.append({"kind":"knight_parry","p":f.p+Vector2(side*47,-91),"life":18})
 s.play("impact_heavy")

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
  if (not e.is_boss() or e.is_broken()) and (interrupt or not e.super_armor()):
   e.knight_pull_target=center
   e.knight_pull=10

static func movement(s,f,input:Vector2)->void:
 var steering:=false
 var row:Array=f.attack_row()
 var target_x:=INF
 var locked=s.aim_target(f)
 if locked!=null:target_x=absf(locked.p.x-f.p.x)
 for e in s.mobs:
  if locked!=null:break
  if e.hp<=0 or absf(e.p.y-f.p.y)>float(row[4]):continue
  var ahead:float=(e.p.x-f.p.x)*f.face
  if ahead>=-1.0:target_x=minf(target_x,ahead)
 match f.move:
  "knight_guard":
   if f.age<GUARD_ACTIVE:face_threat(s,f)
  "knight_fold","knight_break","knight_ult":
   var i:=pulse(f.move,f.age)
   if f.move=="knight_break" and f.z>1.0 and i==2:f.vz=minf(f.vz,-740.0)
   # Short planted steps follow the first strokes without copying the lancer's long dashes.
   if f.age>=4 and f.age<21:
    var step:=8.0 if f.move=="knight_break" else (4.0 if f.move=="knight_fold" else 2.8)
    f.p.x+=f.face*minf(step,maxf(0.0,target_x-82.0))
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,152),23.0,false)
   elif f.move=="knight_break" and f.age>=27 and f.age<38:
    f.p.x+=f.face*minf(4.0,maxf(0.0,target_x-82.0))
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,120),21.0,false)
   elif f.move=="knight_fold" and f.age>=28 and f.age<68:
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,108),19.0,false)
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
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,202),29.0,false)
  "knight_drop":
   if f.z>1.0 and f.age>=int(row[0])-5:f.vz=minf(f.vz,-740.0)
   if f.age>=int(row[0])-5 and f.age<=int(row[0])+1:
    f.p.x+=f.face*minf(8.0,maxf(0.0,target_x-59.0))
   if f.age<=int(row[0])+2:
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,156),23.0,false)
  "knight_sweep":
   if f.age>=3 and f.age<=int(row[0])+1:
    f.p.x+=f.face*minf(5.0,maxf(0.0,target_x-64.0))
    steering=true
    s.move_input(f,Vector2(0,s.target_steer(f,input)),Vector2(0,145),22.0,false)
  "knight_one","knight_three":
   if f.age>=int(row[0])-4 and f.age<int(row[0])+1:
    f.p.x+=f.face*minf(4.0,maxf(0.0,target_x-52.0))

 if not steering:f.locomotion=f.locomotion.move_toward(Vector2.ZERO,95.0)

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
