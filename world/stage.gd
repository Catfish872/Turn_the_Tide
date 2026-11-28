extends Node2D
const Fighter=preload("res://world/fighter.gd")
const Painter=preload("res://world/painter.gd")
const SIZE=Vector2(1280,720)
const MIN_Y=416.0
const MAX_Y=596.0
const LIFT_CD=74
const SECOND_CD=112
const DODGE_CD=51
const Updates=preload("res://scripts/update_checker.gd")
const FontR=preload("res://assets/ui.otf")
const Pad={"attack":Vector2(1124,600),"lift":Vector2(1018,535),"skill":Vector2(1110,487),"jump":Vector2(1223,510),"dodge":Vector2(1220,625),"ult":Vector2(1169,374)}
const PadR={"attack":51.0,"lift":39.0,"skill":40.0,"jump":41.0,"dodge":41.0,"ult":45.0}
const SquadPads=[Vector2(930,367),Vector2(1004,367),Vector2(1078,367)]
const ROLE_NAMES=["砚汐","赤翎","铃砂"]
const ROLE_COLORS=[Color("#90ece2"),Color("#ff9574"),Color("#f0d386")]
const CHAINS=[["cut1","cut2","cut3"],["pike1","pike2","pike3"],["bell1","bell2","bell3"]]
const AIR=["air","pikeair","bellair"]
const SWAP_CD=34
var hero: Fighter
var team: Array[Fighter]=[]
var active_slot:=0
var swap_cd:=0
var waves: Array[Dictionary]=[]
var banner:=0
var banner_slot:=0
var banner_kind:=""
var party_guard:=0
var healing:=0
var mobs: Array[Fighter]=[]
var next_id:=1
var tick:=0
var room:=1
var world_x:=0.0
var phase:="title"
var transition:=0
var hitstop:=0
var rumble:=0.0
var flash:=0.0
var combo:=0
var combo_age:=0
var buffer: Array[Dictionary]=[]
var fx: Array[Dictionary]=[]
var trace: Array[Dictionary]=[]
var debug_boxes:=false
var input_vec:=Vector2.ZERO
var touch_pad: Dictionary={}
var stick_id:=-999
var stick_at:=Vector2(120,596)
var stick_now:=Vector2.ZERO
var route:=""
var audio={}
var muted:=false
var time_alive:=0.0
var audio_cursor:=0
var noise_rng:=RandomNumberGenerator.new()
var audio_players: Array[AudioStreamPlayer]=[]
var demo:=false
var _ready_done:=false
var update_ui:=false
var update: Node
var update_state: Dictionary={}
var best_run:=0

func _ready() -> void:
 for i in 5:
  var p:=AudioStreamPlayer.new()
  add_child(p)
  audio_players.append(p)
 noise_rng.seed=41232
 audio={"swing":sound(.13,230,70,.32),"hit":sound(.14,108,52,.46),"air":sound(.27,425,855,.30),"boss":sound(.35,105,40,.4),"good":sound(.58,570,745,.06),"bell":sound(.48,1240,870,.03),"surge":sound(.31,460,85,.36),"pike":sound(.23,680,199,.26)}
 demo="--showcase" in OS.get_cmdline_user_args()
 start_run()
 if not demo:
  phase="title"
 var saved: Variant=JSON.parse_string(FileAccess.get_file_as_string("user://saves/best_run.json")) if FileAccess.file_exists("user://saves/best_run.json") else null
 if saved is Dictionary:
  best_run=clampi(int(saved.get("seconds",0)),0,1000000)
 update=Updates.new()
 update.auto_download_enabled=false
 add_child(update)
 update.state_changed.connect(func(v):update_state=v)
 update_state=update.state
 _ready_done=true
func start_run() -> void:
 tick=0
 room=1
 next_id=1
 time_alive=0
 route=""
 combo=0
 combo_age=0
 hitstop=0
 transition=0
 rumble=0
 buffer.clear()
 fx.clear()
 trace.clear()
 team.clear()
 waves.clear()
 active_slot=0
 swap_cd=0
 banner=0
 party_guard=0
 healing=0
 for i in 3:
  var member:=Fighter.new(-i,"hero",Vector2(285,512),140)
  member.slot=i
  team.append(member)
 hero=team[0]
 world_x=0
 phase="fight"
 spawn_wave()
func spawn_wave() -> void:
 mobs.clear()
 if room==1:
  add_mob("raider",Vector2(710,490),52)
  add_mob("raider",Vector2(830,552),58)
  add_mob("guard",Vector2(950,453),92)
 elif room==2:
  add_mob("raider",Vector2(680,535),61)
  add_mob("guard",Vector2(810,458),72)
  add_mob("raider",Vector2(900,552),62)
  add_mob("guard",Vector2(1015,488),68)
 else:
  add_mob("warden",Vector2(897,508),440)
  add_mob("raider",Vector2(753,567),55)
  add_mob("guard",Vector2(1000,453),65)
func add_mob(kind: String, at: Vector2, hp: int) -> Fighter:
 var h:=Fighter.new(next_id,kind,at,hp)
 h.wait=24+next_id*11%32
 next_id+=1
 mobs.append(h)
 return h

func _notification(what: int)->void:
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
  stick_id=-999
  stick_now=Vector2.ZERO
  input_vec=Vector2.ZERO
  touch_pad.clear()
  buffer.clear()
func _physics_process(delta: float) -> void:
 input_vec=keyboard()
 if stick_id!=-999:
  input_vec=stick_now
 if demo and phase=="fight":
  autoplay()
 step(input_vec)
 time_alive+=delta if phase=="fight" else 0.0
 queue_redraw()

func step(motion: Vector2) -> void:
 tick+=1
 if phase!="fight":
  return
 if hitstop>0:
  hitstop-=1
  return
 for i in range(fx.size()-1,-1,-1):
  fx[i].life-=1
  if fx[i].life<=0:
   fx.remove_at(i)
 rumble=move_toward(rumble,0,0.41)
 flash=move_toward(flash,0,.035)
 combo_age=maxi(0,combo_age-1)
 if combo_age==0:
  combo=0
 for b in buffer:
  b.left-=1
 while not buffer.is_empty() and buffer.front().left<0:
  buffer.pop_front()
 swap_cd=maxi(0,swap_cd-1)
 banner=maxi(0,banner-1)
 party_guard=maxi(0,party_guard-1)
 for member in team:
  if member==hero:
   advance(member)
  else:
   member.skill_cd=maxi(0,member.skill_cd-1)
   member.second_cd=maxi(0,member.second_cd-1)
   member.dodge_cd=maxi(0,member.dodge_cd-1)
   member.buffs=maxi(0,member.buffs-1)
 choose_player(motion)
 update_casts()
 for enemy in mobs:
  if enemy.hp>0:
   advance(enemy)
   drive_enemy(enemy)
 if hero.live():
  apply_attack(hero)
 advance_waves()
 for enemy in mobs:
  if enemy.hp>0 and hero.hp>0 and enemy.live() and enemy.intersects(hero) and not enemy.hit_ids.has(hero.id):
   if hero.inv==0:
    hit(enemy,hero)
   elif hero.move=="dodge" and not hero.dodge_reward:
    hero.dodge_reward=true
    enemy.hit_ids[hero.id]=true
    hero.energy=mini(100,hero.energy+9)
    hero.handoff=mini(100,hero.handoff+19)
    fx.append({"kind":"halo","p":hero.p,"life":22,"slot":hero.slot,"width":84})
    play("bell")
 if hero.hp<=0:
  phase="lost"
  return
 if mobs.all(func(m): return m.hp<=0):
  transition+=1
  if transition>=39:
   play("good")
   if room==1:
    phase="reward"
   elif room==2:
    phase="gate"
   else:
    phase="won"
    var seconds:=maxi(1,roundi(time_alive))
    if best_run==0 or seconds<best_run:
     best_run=seconds
     if not demo and DisplayServer.get_name()!="headless":
      save_best()
 
func advance(f: Fighter) -> void:
 f.ground+=1
 f.walking=false
 f.buffs=maxi(0,f.buffs-1)
 if f.manual_left>0:
  f.manual_left-=1
  if f.manual_left==0:
   f.manual_stage=0
   f.skill_cd=maxi(f.skill_cd,45)
 f.inv=maxi(0,f.inv-1)
 f.flash=maxi(0,f.flash-1)
 f.dodge_cd=maxi(0,f.dodge_cd-1)
 f.skill_cd=maxi(0,f.skill_cd-1)
 f.second_cd=maxi(0,f.second_cd-1)
 f.wait=maxi(0,f.wait-1)
 f.lock=maxi(0,f.lock-1)
 f.decay=maxi(0,f.decay-1)
 if f.decay==0 and f.z==0:
  f.stagger=0
 if f.move!="":
  f.age+=1
  if f.age>=f.total():
   var old:=f.move
   f.start("")
   if f.type=="warden" and old in ["boss","sweep"]:
    f.wait=35 if old=="boss" else 53
    f.weak=true
   elif f.type!="hero":
    f.wait=31
 if f.z>0.0 or f.vz>0.0:
  f.vz-=1050.0/60.0
  f.z=maxf(0.0,f.z+f.vz/60.0)
  if f.z==0.0:
   f.vz=0.0
   f.air_used=false
   f.ground=0
 f.p+=f.speed/60.0
 f.speed=f.speed.move_toward(Vector2.ZERO,22)
 clamp_to_stage(f)

func choose_player(motion: Vector2) -> void:
 var f:=hero
 var i:=0
 while i<buffer.size():
  var a: String=buffer[i].key
  if consume(f,a,motion):
   if f!=hero:
    buffer.clear()
    f=hero
   else:
    buffer.remove_at(i)
   break
  i+=1
 if f.lock>0:
  return
 if f.move=="":
  if absf(motion.x)>.23:
   f.face=1 if motion.x>0 else -1
  var pace:=1.0 if f.z==0 else .66
  f.p+=Vector2(motion.x*4.25,motion.y*3.35)*pace
 elif f.move=="dodge":
  if f.age<12:
   var slide:=f.speed.normalized()
   if slide.length()<.01:
    slide=Vector2(f.face,0)
   f.p+=slide*10
 elif f.move in ["dashcut","cut3","thrust1","thrust2","thrust3","pikeheavy"] and f.age>=4 and f.age<12:
  f.p.x+=f.face*(8.0 if f.move in ["dashcut","thrust1","thrust3","pikeheavy"] else 4.4)
  if f.move=="thrust2":
   f.p.y+=motion.y*4.4
 clamp_to_stage(f)

func consume(f: Fighter, a: String, motion: Vector2) -> bool:
 if a.begins_with("swap"):
  return swap_to(int(a.trim_prefix("swap")))
 if f.lock>0:
  return false
 var on_ground:=f.z<=0 and f.vz<=0
 var free:=f.move==""
 var recover:=f.move in Fighter.Action and f.age>=int(Fighter.Action[f.move][0])+int(Fighter.Action[f.move][1])-1
 if a=="dodge" and on_ground and (free or recover) and f.dodge_cd==0:
  var dir:=motion.normalized() if motion.length()>.18 else Vector2(f.face,0)
  f.speed=dir*252
  f.start("dodge")
  f.dodge_reward=false
  f.dodge_cd=DODGE_CD
  f.inv=15
  fx.append({"p":f.p,"life":17,"kind":"dust","face":f.face})
  play("air")
  return true
 if a=="jump" and on_ground and (free or recover):
  f.vz=438
  f.ground=1
  f.start("")
  if absf(motion.x)>.24:
   f.face=1 if motion.x>0 else -1
  fx.append({"p":f.p,"life":12,"kind":"dust","face":f.face})
  return true
 if a=="jump" and f.move=="lift" and f.age>=13 and not f.hit_ids.is_empty() and f.z<1:
  f.vz=474
  f.start("")
  return true
 if a=="attack":
  var chain: Array=CHAINS[f.slot]
  if not on_ground:
   if not f.air_used and (free or recover):
    f.air_used=true
    begin_player(AIR[f.slot],motion)
    return true
  elif free:
   begin_player(chain[0],motion)
   return true
  elif recover and f.move in [chain[0],chain[1]]:
   begin_player(chain[1] if f.move==chain[0] else chain[2],motion)
   return true
 if a=="lift" and on_ground and (free or recover):
  if f.slot==1 and f.manual_left>0:
   f.manual_stage+=1
   begin_player("thrust%d"%f.manual_stage,motion)
   f.manual_left=66 if f.manual_stage<3 else 0
   if f.manual_stage==3:
    f.skill_cd=92
    f.manual_stage=0
   return true
  if f.skill_cd==0:
   if f.slot==0:
    begin_player("lift",motion)
    f.skill_cd=LIFT_CD
   elif f.slot==1:
    f.manual_stage=1
    f.manual_left=66
    begin_player("thrust1",motion)
   else:
    begin_player("mend",motion)
    f.skill_cd=210
   return true
 if a=="skill" and f.second_cd==0 and (free or recover):
  var special: String=["wave_cast","pikeheavy","bell_ring"][f.slot]
  if f.slot==0 and not on_ground:
   special="dive"
   f.vz=-530
  elif f.slot==1 and not on_ground:
   f.vz=-400
  begin_player(special,motion)
  f.second_cd=[122,108,138][f.slot]
  return true
 if a=="ult" and f.energy>=100 and (free or recover):
  f.energy=0
  begin_player(["surge_cast","pike_ult","bell_ult"][f.slot],motion)
  banner=33
  banner_slot=f.slot
  banner_kind="ult"
  rumble=6.5
  play(["surge","pike","bell"][f.slot])
  return true
 return false

func swap_to(slot: int) -> bool:
 if slot<0 or slot>=team.size() or slot==active_slot or swap_cd>0 or hero.lock>0:
  return false
 var from:=hero
 var entering:=team[slot]
 if from.move in ["wave_cast","surge_cast","pike_ult","bell_ult","thrust1","thrust2","thrust3"] and not from.landed_effect:
  var start_at:=int(Fighter.Action[from.move][0])
  if from.age<maxi(3,start_at-4):
   return false
  if from.move in ["wave_cast","surge_cast"]:
   cast_wave(from,from.move=="surge_cast",maxi(0,start_at-from.age))
  elif from.move=="bell_ult":
   schedule_bell(from,maxi(1,start_at-from.age))
  else:
   leave_committed_strike(from)
 elif from.move in ["pike_ult","bell_ult","thrust1","thrust2","thrust3"] and from.live():
  leave_committed_strike(from)
 var enhanced:=from.handoff>=100
 if enhanced:
  from.handoff=0
 if from.manual_left>0:
  from.skill_cd=maxi(from.skill_cd,46)
 from.manual_stage=0
 from.manual_left=0
 entering.p=from.p
 entering.z=from.z
 entering.vz=from.vz
 entering.face=from.face
 entering.hp=from.hp
 entering.inv=from.inv
 entering.dodge_cd=maxi(entering.dodge_cd,from.dodge_cd)
 entering.air_used=from.air_used
 entering.speed=Vector2.ZERO
 from.start("")
 entering.start("")
 active_slot=slot
 hero=entering
 swap_cd=SWAP_CD
 banner=23 if enhanced else 0
 banner_slot=slot
 banner_kind="swap"
 fx.append({"kind":"halo","p":entering.p,"life":24,"slot":slot,"width":113 if enhanced else 55})
 if enhanced:
  if slot==2:
   heal(25)
   party_guard=maxi(party_guard,145)
  elif slot==1:
   entering.buffs=182
   entering.energy=mini(100,entering.energy+12)
   for enemy in mobs:
    if enemy.hp>0 and enemy.z>10 and enemy.p.distance_to(entering.p)<200 and enemy.type!="warden":
     enemy.vz=-440
  else:
   cast_wave(entering,false)
  play("bell")
 record("swap",entering,null)
 return true

func heal(amount: int) -> void:
 var old:=hero.hp
 hero.hp=mini(hero.hp+amount,hero.max_hp)
 healing+=hero.hp-old
 fx.append({"kind":"heal","p":hero.p-Vector2(0,hero.z+43),"life":26,"n":hero.hp-old})

func update_casts()->void:
 var f:=hero
 if f.landed_effect or not f.move in Fighter.Action or f.age<int(Fighter.Action[f.move][0]):
  return
 f.landed_effect=true
 match f.move:
  "wave_cast","surge_cast":
   cast_wave(f,f.move=="surge_cast")
  "mend":
   heal(22)
   party_guard=maxi(party_guard,100)
   play("bell")
  "bell_ult":
   heal(42)
   party_guard=maxi(party_guard,190)
   fx.append({"kind":"halo","p":f.p,"life":43,"slot":2,"width":246})
  "pike_ult":
   fx.append({"kind":"halo","p":f.p+Vector2(f.face*132,0),"life":34,"slot":1,"width":145})

func cast_wave(f: Fighter, ultimate: bool, delay: int=0)->void:
 var offsets: Array=[0,27,55] if ultimate else [0,27]
 for i in offsets.size():
  var p:=f.p+Vector2(f.face*(i*30 if ultimate else i*46),0)
  var actor:=Fighter.new(f.id,"hero",p,f.hp)
  actor.slot=f.slot
  actor.face=f.face
  actor.z=f.z
  actor.start("surge" if ultimate else "wave")
  waves.append({"actor":actor,"left":int(offsets[i])+delay,"life":33,"live":false,"type":"wave","heal":0,"active_ticks":5 if ultimate else 4})
 if ultimate:
  fx.append({"kind":"halo","p":f.p,"life":43,"slot":0,"width":166})
 record("cast",f,null)

func schedule_bell(f: Fighter,delay: int)->void:
 var actor:=Fighter.new(f.id,"hero",f.p,f.hp)
 actor.slot=f.slot
 actor.face=f.face
 actor.start("bell_ult")
 waves.append({"actor":actor,"left":delay,"life":35,"live":false,"type":"wave","heal":42,"active_ticks":8})

func leave_committed_strike(f: Fighter)->void:
 var actor:=Fighter.new(f.id,"hero",f.p,f.hp)
 actor.slot=f.slot
 actor.face=f.face
 actor.z=f.z
 actor.buffs=f.buffs
 actor.start(f.move)
 actor.hit_ids=f.hit_ids.duplicate()
 var start_at:=int(Fighter.Action[f.move][0])
 waves.append({"actor":actor,"left":maxi(0,start_at-f.age),"life":24,"live":false,"type":"finish","heal":0,"active_ticks":maxi(0,start_at+int(Fighter.Action[f.move][1])-maxi(start_at,f.age))})

func apply_attack(f: Fighter)->void:
 for enemy in mobs:
  if enemy.hp>0 and f.intersects(enemy) and not f.hit_ids.has(enemy.id):
   hit(f,enemy)

func advance_waves()->void:
 for i in range(waves.size()-1,-1,-1):
  var wave: Dictionary=waves[i]
  if wave.left>0:
   wave.left-=1
   continue
  if not wave.live:
   wave.live=true
   if wave.heal>0:
    heal(wave.heal)
    party_guard=maxi(party_guard,190)
   play(["surge","pike","bell"][wave.actor.slot])
  if wave.active_ticks>0:
   apply_attack(wave.actor)
   wave.active_ticks-=1
  wave.life-=1
  if wave.life<=0:
   waves.remove_at(i)

func begin_player(move: String,motion: Vector2) -> void:
 if absf(motion.x)>.25:
  hero.face=1 if motion.x>0 else -1
 elif hero.move=="" and motion.length()<.13:
  var target: Fighter=null
  var distance:=174.0
  for m in mobs:
   if m.hp>0 and absf(m.p.y-hero.p.y)<43.0 and absf(m.p.x-hero.p.x)<distance:
    distance=absf(m.p.x-hero.p.x)
    target=m
  if target!=null:
   hero.face=1 if target.p.x>hero.p.x else -1
 hero.start(move)
 play("air" if move=="lift" else "swing")
 record("move",hero,null)

func drive_enemy(e: Fighter) -> void:
 if e.move!="" or e.lock>0 or e.z>0.1 or e.ground<10:
  return
 var d:=hero.p-e.p
 if e.weak and e.wait>0:
  return
 e.weak=false
 e.face=1 if d.x>=0 else -1
 if e.wait<=0 and absf(d.y)<(47.0 if e.type=="warden" else 30.0) and absf(d.x)<(160.0 if e.type=="warden" else 77.0):
  if e.type=="warden":
   e.start("sweep" if e.hp<180 or (tick/31)%3==0 else "boss")
   play("boss")
  else:
   e.start("guard" if e.type=="guard" else "enemy")
  return
 var advance_x:=signf(d.x) if absf(d.x)>(117.0 if e.type=="warden" else 61.0) else 0.0
 var advance_y:=signf(d.y) if absf(d.y)>9.0 else 0.0
 var pace:=1.16 if e.type=="warden" else (1.42 if e.type=="raider" else .91)
 e.walking=absf(advance_x)+absf(advance_y)>0
 e.p+=Vector2(advance_x*pace,advance_y*pace*.78)
 for other in mobs:
  if other!=e and other.hp>0 and e.p.distance_squared_to(other.p)<784:
   e.p+=e.p.direction_to(other.p)*-.75
 clamp_to_stage(e)

func hit(source: Fighter,target: Fighter) -> void:
 source.hit_ids[target.id]=true
 var row: Array=Fighter.Action[source.move]
 var damage:=int(row[7])
 var friendly:=source.type=="hero"
 if friendly:
  if source.buffs>0:
   damage=roundi(damage*1.18)
  var gain:=4 if source.move in ["cut1","cut2","cut3","pike1","pike2","pike3","bell1","bell2","bell3"] else 7
  var member:=team[source.slot]
  if source.move not in ["surge","pike_ult","bell_ult"]:
   member.energy=mini(100,member.energy+gain)
  member.handoff=mini(100,member.handoff+gain*2)
 if target==hero and party_guard>0:
  damage=maxi(1,roundi(damage*.70))
 if friendly and route=="刃":
  damage+=5
 if friendly and target.weak:
  damage+=9
 var armored:=target.type=="warden" and target.move!="" and not target.weak
 var blocked:=false
 if target.type=="guard" and target.move=="" and target.lock==0 and target.z<1 and source.z<1:
  if (source.p.x-target.p.x)*target.face>0 and source.move not in ["lift","cut3","dashcut","wave","surge","thrust2","thrust3","pike_ult","bell_ult"]:
   blocked=true
 if armored:
  damage=roundi(damage*.8)
 if blocked:
  damage=maxi(1,roundi(damage*.45))
  target.wait=0
 target.hp=maxi(0,target.hp-damage)
 target.flash=8
 var lift:=float(row[8])
 if lift>0 and not armored and target.type!="warden" and target.stagger<3:
  target.vz=lift
  target.z=maxf(1,target.z)
  if route=="风" and friendly:
   target.vz+=63
  target.stagger+=1
  target.decay=100
 if lift<0 and target.z>0 and target.type!="warden":
  target.vz=lift
 if not armored and not blocked:
  target.start("")
  target.lock=19 if source.move in ["lift","cut3","dive"] else 13
  target.speed=Vector2(source.face*(118 if target.type!="warden" else 44),0)
 if target==hero:
  hero.inv=24
  if source.move=="sweep":
   hero.vz=260
   hero.z=maxf(1,hero.z)
  combo=0
 else:
  combo+=1
  combo_age=105
 fx.append({"kind":"hit","p":target.p-Vector2(0,target.z+39),"life":25,"n":damage,"face":source.face,"enemy":target==hero})
 hitstop=maxi(hitstop,3 if friendly else 5)
 rumble=4.6 if friendly else 8.5
 flash=.12
 play("hit")
 record("hit",source,target)
func clamp_to_stage(f: Fighter) -> void:
 f.p.x=clampf(f.p.x,60,1220)
 f.p.y=clampf(f.p.y,MIN_Y,MAX_Y)
func record(event: String,src: Fighter,target: Fighter)->void:
 trace.append({"tick":tick,"event":event,"attacker":src.id,"target":target.id if target else -1,"move":src.move,"height":snappedf(src.z,.1),"target_height":snappedf(target.z,.1) if target else 0})
 if trace.size()>220:
  trace.pop_front()
func queue_action(action: String)->void:
 buffer.append({"key":action,"left":12})
 if buffer.size()>4:
  buffer.pop_front()

func next_room() -> void:
 room+=1
 transition=0
 waves.clear()
 swap_cd=0
 hero.p=Vector2(250,524)
 hero.z=0
 hero.vz=0
 hero.speed=Vector2.ZERO
 hero.lock=0
 hero.inv=30
 hero.skill_cd=0
 hero.second_cd=0
 hero.start("")
 buffer.clear()
 spawn_wave()
 phase="fight"
func card(which: int)->void:
 if phase=="reward":
  route=["刃","风","甲"][which]
  hero.hp=mini(hero.max_hp,hero.hp+(54 if which==2 else 33))
  next_room()
func save_best()->void:
 if DirAccess.make_dir_recursive_absolute("user://saves")!=OK:
  return
 var f:=FileAccess.open("user://saves/best_run.json.tmp",FileAccess.WRITE)
 if f==null:
  return
 f.store_string(JSON.stringify({"seconds":best_run}))
 f.flush()
 f.close()
 DirAccess.rename_absolute("user://saves/best_run.json.tmp","user://saves/best_run.json")
func show_updates()->void:
 update_ui=true
 if not update.busy and not update.content_downloader.busy and update_state.get("status")!="content_ready":
  update.check_for_updates()
func update_action()->void:
 if update.content_downloader.busy:
  update.cancel_download()
 elif update_state.get("status")=="available":
  if bool(update_state.get("requires_apk",false)) or str(update_state.get("content_manifest","")).is_empty():
   update.open_releases()
  elif update.open_download()!=OK:
   update_state={"status":"download_error","message":"无法开始下载，请稍后重试。"}
 elif update_state.get("status")!="content_ready":
  update.check_for_updates()
func confirm()->void:
 if update_ui:
  return
 if phase in ["title","won","lost"]:
  start_run()
 elif phase=="gate":
  hero.hp=mini(hero.max_hp,hero.hp+36)
  next_room()
func keyboard()->Vector2:
 var x:=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 var y:=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
 return Vector2(x,y).limit_length()
func _input(e: InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo:
  var keys: Dictionary={KEY_J:"attack",KEY_K:"lift",KEY_L:"skill",KEY_SPACE:"jump",KEY_SHIFT:"dodge",KEY_U:"ult",KEY_4:"swap0",KEY_5:"swap1",KEY_6:"swap2"}
  if e.keycode==KEY_ESCAPE and update_ui:
   update_ui=false
  elif e.keycode==KEY_U and phase=="title":
   if update_ui:
    update_ui=false
   else:
    show_updates()
  elif e.keycode in keys and phase=="fight":
   queue_action(keys[e.keycode])
  elif e.keycode==KEY_ENTER:
   confirm()
  elif e.keycode==KEY_F2:
   debug_boxes=not debug_boxes
  elif e.keycode==KEY_M:
   muted=not muted
  elif e.keycode in [KEY_1,KEY_2,KEY_3]:
   card(e.keycode-KEY_1)
 elif e is InputEventScreenTouch:
  touch(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag and e.index==stick_id:
  steer(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  touch(-1,e.position,e.pressed)
 elif e is InputEventMouseMotion and stick_id==-1:
  steer(e.position)
func steer(at: Vector2)->void:
 stick_now=((at-stick_at)/60.0).limit_length()
 if stick_now.length()<.12:
  stick_now=Vector2.ZERO
func touch(index: int,at: Vector2,down: bool)->void:
 if not down:
  touch_pad.erase(index)
  if stick_id==index:
   stick_id=-999
   stick_now=Vector2.ZERO
  return
 if update_ui:
  if Rect2(754,457,117,66).has_point(at):
   update_ui=false
  elif Rect2(401,457,310,66).has_point(at):
   update_action()
  return
 if phase=="title" and Rect2(1030,37,203,54).has_point(at):
  show_updates()
  return
 if phase=="reward":
  for i in 3:
   if Rect2(216+i*289,335,264,167).has_point(at):
    card(i)
  return
 if phase!="fight":
  if Rect2(453,478,374,91).has_point(at):
   confirm()
  return
 if Rect2(200,654,150,54).has_point(at):
  muted=not muted
  return
 for i in SquadPads.size():
  if at.distance_to(SquadPads[i])<=37.0:
   queue_action("swap%d"%i)
   touch_pad[index]="swap%d"%i
   return
 var best_key:=""
 var best:=1.0
 for key in Pad:
  var dist: float=at.distance_to(Pad[key])/(float(PadR[key])+7.0)
  if dist<best:
   best=dist
   best_key=key
 if best_key!="":
  queue_action(best_key)
  touch_pad[index]=best_key
 elif at.x<400 and at.y>420 and stick_id==-999:
  stick_id=index
  stick_at=Vector2(clampf(at.x,71,345),clampf(at.y,472,644))
  steer(at)
func autoplay()->void:
 var target: Fighter=null
 var nearest:=INF
 for m in mobs:
  if m.hp>0 and hero.p.distance_squared_to(m.p)<nearest:
   nearest=hero.p.distance_squared_to(m.p)
   target=m
 if target==null:
  input_vec=Vector2.ZERO
  return
 var d:=target.p-hero.p
 input_vec=Vector2(signf(d.x) if absf(d.x)>70 else 0, signf(d.y) if absf(d.y)>12 else 0).limit_length()
 if tick%9==0 and absf(d.x)<118 and absf(d.y)<34:
  queue_action("jump" if target.move=="sweep" else ("lift" if tick%27==0 else "attack"))
func sound(seconds: float,hz0: float,hz1: float,noisy: float)->AudioStreamWAV:
 var b:=PackedByteArray()
 b.resize(roundi(22050.0*seconds)*2)
 var angle:=0.0
 for i in b.size()/2:
  var p:=i/(22050.0*seconds)
  angle+=TAU*lerpf(hz0,hz1,p)/22050.0
  var envelope:=minf(1,p*180)*pow(1-p,2.8)
  var v:=sin(angle)*.67+sin(angle*2.03)*.22+noise_rng.randf_range(-noisy,noisy)
  b.encode_s16(i*2,roundi(v*envelope*16000))
 var s:=AudioStreamWAV.new()
 s.format=AudioStreamWAV.FORMAT_16_BITS
 s.mix_rate=22050
 s.data=b
 return s
func play(key: String)->void:
 if muted or not audio.has(key) or DisplayServer.get_name()=="headless":
  return
 var p:=audio_players[audio_cursor]
 audio_cursor=(audio_cursor+1)%audio_players.size()
 p.stream=audio[key]
 p.volume_db=-12
 p.play()
func _draw()->void:
 if hero!=null:
  Painter.paint(self)
