extends Node2D
const Motion=preload("res://world/solo_motion.gd")
const TideField=preload("res://world/tide_field.gd")
const Fighter=preload("res://world/fighter.gd")
const Painter=preload("res://world/painter.gd")
const SIZE=Vector2(1280,720)
const HP_ORB=Vector2(272,612)
var preview_build:=OS.has_feature("solo_preview")
const MIN_Y=416.0
const MAX_Y=596.0
const LIFT_CD=125
const RAPID_CD=178
const SECOND_CD=224
const RUSH_CD=297
const EDDY_CD=438
const ULT_CD=1224
const HERO_MAX_HP=200
const WARDEN_HP=925
const DODGE_CD=51
const COMBAT_SPEED_PERCENT=85
const RUSH_LINK_TICKS=137
const ECHO_MAX=2
const ECHO_REFILL_TICKS=255
const EXIT_X=1160.0
const EXIT_Y=448.0
const EXIT_LANE=67.0
const EXIT_FADE_TICKS=26
const CHASE_CD=242
const BREAK_CD=380
const JUGGLE_TICKS=147
const INPUT_BUFFER_TICKS=27
const JUGGLE_LINKS=3
const HIT_LINKS={
 "pike3":["sky_chase","tide_break"], "spear_lift":["sky_chase","tide_break"],
 "pikeair":["sky_chase","tide_break"], "sky_chase":["attack","tide_break","skill"],
 "rapid_thrust":["tide_break"], "pikeheavy":["tide_break"],
}
const ECHO_MOVES=["spear_lift","rapid_thrust","pikeheavy","pike_dive","tide_dash","sky_chase","tide_break","eddy_cast","ritual_cast"]
const Updates=preload("res://scripts/update_checker.gd")
const FontR=preload("res://assets/ui.otf")
const ROOM_NAMES=["外堤","货栈","沉钟渠","铸潮台","拆船场","潮契库","锁潮门"]
# Keep the old three-room record; five rooms are a different course.
const BEST_RUN_PATH="user://saves/best_run_7.json"
const Pad={"attack":Vector2(1101,620),"lift":Vector2(993,620),"skill":Vector2(1101,510),"jump":Vector2(1209,510),"dodge":Vector2(1209,620),"ult":Vector2(1209,400),"chase":Vector2(885,510),"break":Vector2(885,400),"launch":Vector2(993,510),"rush":Vector2(993,400),"eddy":Vector2(1101,400)}
const PadR={"attack":50.0,"lift":44.0,"skill":46.0,"jump":44.0,"dodge":44.0,"ult":47.0,"chase":44.0,"break":44.0,"launch":44.0,"rush":44.0,"eddy":46.0}
const ROLE_NAMES=["砚汐","赤翎","铃砂"]
const ROLE_COLORS=[Color("#90ece2"),Color("#ff9574"),Color("#f0d386")]
const CHAINS=[["cut1","cut2","cut3"],["pike1","pike2","pike3"],["bell1","bell2","bell3"]]
const AIR=["air","pikeair","bellair"]
var hero: Fighter
var fields: Array[TideField]=[]
var held_attack_key:=false
var command_motion:=Vector2.ZERO
var render_fraction:=1.0
var combat_clock:=0
var active_slot:=1
var banner:=0
var banner_slot:=0
var banner_kind:=""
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
var hud_focus_id:=-1
var hud_focus_hold:=0
var combo_age:=0
var air_combo:=0
var buffer: Array[Dictionary]=[]
var fx: Array[Dictionary]=[]
var trace: Array[Dictionary]=[]
var debug_boxes:=false
var input_vec:=Vector2.ZERO
var touch_pad: Dictionary={}
var stick_id:=-999
var stick_at:=Vector2(120,596)
var stick_now:=Vector2.ZERO
var echo_charges:=1
var echo_elapsed:=0
var exit_open:=false
var echoes: Array[Fighter]=[]
var bolts: Array[Dictionary]=[]
var exit_fade:=0
var audio={}
var muted:=false
var time_alive:=0.0
var audio_cursor:=0
var noise_rng:=RandomNumberGenerator.new()
var audio_players: Array[AudioStreamPlayer]=[]
var demo:=false
var _ready_done:=false
var update_ui:=false
var report_copied:=false
var update: Node
var update_state: Dictionary={}
var best_run:=0

func _ready() -> void:
 for i in 5:
  var p:=AudioStreamPlayer.new()
  add_child(p)
  audio_players.append(p)
 noise_rng.seed=41232
 audio={"swing":sound(.13,230,70,.32),"hit":sound(.14,108,52,.46),"air":sound(.27,425,855,.30),"boss":sound(.35,105,40,.4),"good":sound(.58,570,745,.06),"bell":sound(.48,1240,870,.03),"surge":sound(.31,460,85,.36),"pike":sound(.23,680,199,.26),
 "impact_light":sound(.107,860,236,.56), "impact_guard":sound(.17,1130,695,.32),
 "impact_heavy":impact_heavy_sound(), "windup":sound(.27,220,110,.30)}
 demo="--showcase" in OS.get_cmdline_user_args()
 start_run()
 if not demo:
  phase="title"
 var saved: Variant=JSON.parse_string(FileAccess.get_file_as_string(BEST_RUN_PATH)) if FileAccess.file_exists(BEST_RUN_PATH) else null
 if saved is Dictionary:
  best_run=clampi(int(saved.get("seconds",0)),0,1000000)
 update=Updates.new()
 update.auto_download_enabled=false
 add_child(update)
 update.state_changed.connect(func(v):
  if v.get("status")!=update_state.get("status"):
   report_copied=false
  update_state=v
 )
 update_state=update.state
 _ready_done=true
func start_run() -> void:
 tick=0
 combat_clock=0
 room=1
 next_id=1
 time_alive=0
 echo_charges=1
 echo_elapsed=0
 exit_open=false
 echoes.clear()
 bolts.clear()
 exit_fade=0
 combo=0
 hud_focus_id=-1
 hud_focus_hold=0
 combo_age=0
 air_combo=0
 hitstop=0
 transition=0
 rumble=0
 buffer.clear()
 fx.clear()
 trace.clear()
 fields.clear()
 held_attack_key=false
 active_slot=1
 banner=0
 hero=Fighter.new(0,"hero",Vector2(285,512),HERO_MAX_HP)
 hero.slot=1
 world_x=0
 phase="fight"
 spawn_wave()
func spawn_wave() -> void:
 mobs.clear()
 if room==1:
  add_mob("raider",Vector2(710,490),127)
  add_mob("raider",Vector2(830,552),136)
  add_mob("guard",Vector2(950,453),192)
 elif room==2:
  add_mob("raider",Vector2(680,535),149)
  add_mob("guard",Vector2(810,458),177)
  add_mob("raider",Vector2(900,552),149)
  add_mob("guard",Vector2(1015,488),160)
 elif room==3:
  add_mob("guard",Vector2(698,514),231)
  add_mob("raider",Vector2(785,419),160)
  add_mob("raider",Vector2(878,592),160)
  add_mob("guard",Vector2(1020,480),220)
 elif room==4:
  add_mob("guard",Vector2(718,450),254)
  add_mob("guard",Vector2(802,571),254)
  add_mob("raider",Vector2(959,519),188)
  add_mob("raider",Vector2(1110,451),180)
 elif room==5:
  add_mob("crusher",Vector2(730,485),251)
  add_mob("raider",Vector2(905,551),144)
  add_mob("sentry",Vector2(1060,455),157)
 elif room==6:
  add_mob("guard",Vector2(735,552),213)
  add_mob("sentry",Vector2(1115,441),149)
  add_mob("crusher",Vector2(921,500),248)
 else:
  add_mob("warden",Vector2(897,508),WARDEN_HP)
  add_mob("raider",Vector2(753,567),153)
  add_mob("guard",Vector2(1000,453),190)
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
  held_attack_key=false
  buffer.clear()
func _physics_process(delta: float) -> void:
 input_vec=keyboard()
 if stick_id!=-999:
  input_vec=stick_now
 if phase=="fight" and not exit_open:
  time_alive+=delta
 advance_combat_clock(input_vec)

## The fixed 60-Hz simulation stays unchanged. An integer phase accumulator
## paces only the fight, including enemy AI, movement, cooldowns and effects.
func advance_combat_clock(input_motion: Vector2) -> void:
 if phase!="fight":
  combat_clock=0
  step(input_motion)
  return
 combat_clock+=COMBAT_SPEED_PERCENT
 if combat_clock<100:
  return
 combat_clock-=100
 if demo:
  autoplay()
 step(input_vec if demo else input_motion)

func _process(_delta: float) -> void:
 if not is_physics_processing():
  render_fraction=1.0
 elif phase=="fight":
  render_fraction=minf(1.0,(float(combat_clock)+Engine.get_physics_interpolation_fraction()*COMBAT_SPEED_PERCENT)/100.0)
 else:
  render_fraction=Engine.get_physics_interpolation_fraction()
 queue_redraw()

func step(motion: Vector2) -> void:
 tick+=1
 if phase!="fight":
  return
 if exit_fade>0:
  exit_fade+=1
  if exit_fade==EXIT_FADE_TICKS/2:
   if room>=ROOM_NAMES.size():
    finish_run()
   else:
    next_room()
  elif exit_fade>=EXIT_FADE_TICKS:
   exit_fade=0
  return
 hero.update_hp_display()
 hud_focus_hold=maxi(0,hud_focus_hold-1)
 hero.snapshot()
 for e in echoes:
  e.snapshot()
 for enemy in mobs:
  enemy.update_hp_display()
  enemy.snapshot()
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
  air_combo=0
 for i in range(buffer.size()-1,-1,-1):
  buffer[i].left-=1
  if buffer[i].left<0:
   buffer.remove_at(i)
 banner=maxi(0,banner-1)
 command_motion=motion
 if echo_charges<ECHO_MAX:
  echo_elapsed+=1
  if echo_elapsed>=ECHO_REFILL_TICKS:
   echo_elapsed=0
   echo_charges+=1
 advance(hero)
 choose_player(motion)
 hero.update_walk_weight()
 update_casts(hero)
 for enemy in mobs:
  if enemy.hp>0 or enemy.slam_pending:
   advance(enemy)
   if enemy.hp>0:
    drive_enemy(enemy)
   enemy.update_walk_weight()
 if hero.live():
  apply_attack(hero)
 advance_echoes()
 advance_fields()
 advance_bolts()
 for enemy in mobs:
  if enemy.hp>0 and hero.hp>0 and enemy.live() and enemy.intersects(hero) and not enemy.hit_ids.has(hero.id):
   if not hero.invulnerable():
    hit(enemy,hero)
   else:
    enemy.hit_ids[hero.id]=true
    reward_dodge()
 if hero.hp<=0:
  phase="lost"
  return
 if not mobs.all(func(m): return m.hp<=0):
  return
 if transition<39:
  transition+=1
  if transition==39:
   play("good")
   exit_open=true
   bolts.clear()
 if exit_open and motion.x>.26 and hero.p.x>=EXIT_X and absf(hero.p.y-EXIT_Y)<=EXIT_LANE and hero.z<2.0 and hero.move=="":
  exit_fade=1

func finish_run() -> void:
 exit_fade=0
 phase="won"
 var seconds:=maxi(1,roundi(time_alive))
 if best_run==0 or seconds<best_run:
  best_run=seconds
  if not demo and DisplayServer.get_name()!="headless":
   save_best()

func reward_dodge() -> void:
 if hero.move!="dodge" or hero.age>=Fighter.DODGE_I or hero.dodge_reward:
  return
 hero.dodge_reward=true
 fx.append({"kind":"halo","p":hero.p,"life":22,"slot":hero.slot,"width":84})
 play("bell")

func hurt_hero(damage: int,face: int,heavy: bool,lift: float=0.0) -> void:
 hero.hp=maxi(0,hero.hp-damage)
 hero.flash=8
 if hero.super_armor():
  hero.inv=maxi(hero.inv,6)
  return
 hero.start("hurt")
 hero.face=-face
 hero.face_intent=-face
 hero.face_frames=0
 hero.hurt_length=23 if heavy else 18
 hero.lock=hero.hurt_length
 hero.inv=18 if heavy else 13
 hero.locomotion=Vector2.ZERO
 hero.walk_weight=0.0
 hero.speed=Vector2(float(face)*(246.0 if heavy else 184.0),0)
 if lift>0:
  hero.z=maxf(1.0,hero.z)
  hero.vz=lift
 combo=0
 air_combo=0

func advance_bolts() -> void:
 for i in range(bolts.size()-1,-1,-1):
  var b:=bolts[i]
  b.p+=Vector2(float(b.face)*9.7,0)
  b.life-=1
  var overlap: bool=absf(hero.p.x-b.p.x)<24.0 and absf(hero.p.y-b.p.y)<29.0 and hero.z<40.0
  if overlap and not exit_open:
   if not hero.invulnerable():
    hurt_hero(10,int(b.face),false)
    hero.impact_face=int(b.face)
    hitstop=maxi(hitstop,4)
    rumble=maxf(rumble,4.0)
    flash=.13
    fx.append({"kind":"hit","p":hero.p-Vector2(0,55),"life":25,"n":10,"face":b.face,"enemy":true,"strength":1})
    play("hit")
   else:
    reward_dodge()
   bolts.remove_at(i)
  elif b.life<=0 or b.p.x<40.0 or b.p.x>1240.0:
   bolts.remove_at(i)

func advance(f: Fighter) -> void:
 f.ground+=1
 f.walking=false
 f.basic_chain_pause=maxi(0,f.basic_chain_pause-1)
 f.basic_guard=maxi(0,f.basic_guard-1)
 if f.basic_window>0:
  f.basic_window-=1
 elif f.basic_flinches>0:
  f.basic_flinches=0
 f.buffs=maxi(0,f.buffs-1)
 if f.rush_left>0:
  f.rush_left-=1
  if f.rush_left==0:
   f.rush_stage=0
   f.rush_cd=maxi(f.rush_cd,RUSH_CD)
 if f.broken_ticks>0:
  f.broken_ticks-=1
  if f.broken_ticks==0:
   f.poise=Fighter.BREAK_MAX
   f.weak=false
   f.wait=12
   f.stagger=0
   f.juggle_float=0
   f.vz=minf(f.vz,0.0)
   fx.append({"kind":"halo","p":f.p,"life":19,"slot":1,"width":128})
 f.inv=maxi(0,f.inv-1)
 f.flash=maxi(0,f.flash-1)
 f.dodge_cd=maxi(0,f.dodge_cd-1)
 f.skill_cd=maxi(0,f.skill_cd-1)
 f.second_cd=maxi(0,f.second_cd-1)
 f.lift_cd=maxi(0,f.lift_cd-1)
 f.rush_cd=maxi(0,f.rush_cd-1)
 f.eddy_cd=maxi(0,f.eddy_cd-1)
 f.chase_cd=maxi(0,f.chase_cd-1)
 f.break_cd=maxi(0,f.break_cd-1)
 f.ult_cd=maxi(0,f.ult_cd-1)
 f.impact_age=maxi(0,f.impact_age-1)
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
   if f==hero and old=="pike3":
    f.basic_chain_pause=5
   if f.type=="warden" and old in ["boss","sweep","warden_counter","warden_charge","warden_stomp"]:
    f.wait=28 if old=="warden_charge" or old=="warden_stomp" else 19
    f.weak=true
   elif f.type!="hero":
    f.wait={"sentry":59,"crusher":46,"guard":24,"raider":20}.get(f.type,28)
 if f.move=="sentry_fire" and f.age==int(Fighter.Action.sentry_fire[0]):
  bolts.append({"p":f.p+Vector2(f.face*28,0),"face":f.face,"life":68})
  play("pike")
 if f.move=="warden_charge" and f.age>=28 and f.age<45:
  f.p.x+=float(f.face)*(14.0- (f.age-28)*.28)
 if f.move=="warden_stomp" and f.age==38:
  fx.append({"kind":"land","p":f.p,"life":20,"face":f.face,"strength":3,"width":226})
  rumble=maxf(rumble,8.0)
  play("impact_heavy")
 if f.move=="crusher_slam" and f.age>=36 and f.age<=43:
  f.p.x+=float(f.face)*4.0
 if f.move=="sky_chase" and f.chase_link and f.age==24:
  f.hit_ids.clear()
  play("pike")
 if f.move=="rapid_thrust":
  for row in Fighter.RAPID_IMPACTS:
   if f.age==int(row[0]):
    f.hit_ids.clear()
    play("pike")
 if f.z>0.0 or f.vz>0.0:
  if f.flight_age==0:
   f.flight_span=maxi(17,roundi(maxf(0.0,f.vz)*120.0/1050.0))
  f.flight_age+=1
  if f.type!="hero":
   f.juggle_age+=1
  var gravity:=1050.0
  if f.juggle_float>0:
   f.juggle_float-=1
   gravity=475.0
  if f.follow_float>0:
   f.follow_float-=1
   gravity=520.0
  if f.type!="hero" and f.airborne_hits==0 and f.decay>0:
   gravity=810.0
  f.vz-=gravity/60.0
  f.z=clampf(f.z+f.vz/60.0,0.0,183.0)
  if f.z>=182.9:
   f.vz=minf(0.0,f.vz)
  if f.z==0.0:
   f.vz=0.0
   f.flight_age=0
   f.airborne_hits=0
   f.juggle_age=0
   f.juggle_float=0
   f.follow_float=0
   if f.slam_pending:
    f.slam_pending=false
    f.lock=maxi(f.lock,14)
    fx.append({"kind":"land","p":f.p,"life":20,"face":f.impact_face,"strength":3})
    rumble=maxf(rumble,6.8)
    play("impact_heavy")
   f.air_used=false
   f.air_dodge_used=false
   f.ground=0
 f.p+=f.speed/60.0
 f.speed=f.speed.move_toward(Vector2.ZERO,22)
 clamp_to_stage(f)

func move_input(f: Fighter, motion: Vector2, speed: Vector2, ramp: float, plant: bool, brake: float=68.0) -> void:
 var desired:=motion*speed
 var response:=ramp if desired.length_squared()>4.0 else brake
 f.locomotion=f.locomotion.move_toward(desired,response)
 var prior:=f.p
 f.p+=f.locomotion/60.0
 clamp_to_stage(f)
 if plant and f.z<.5:
  var moved:=f.p.distance_to(prior)
  if moved>.32:
   f.walking=true
   f.gait_travel+=moved

func update_face(f: Fighter,x: float) -> void:
 if absf(x)<.31:
  f.face_frames=0
  return
 var wanted:=1 if x>0 else -1
 if f.face_intent!=wanted:
  f.face_intent=wanted
  f.face_frames=0
 f.face_frames+=1
 if f.face_frames>=3 and f.locomotion.x*float(wanted)>=-16.0:
  f.face=wanted

func choose_player(motion: Vector2) -> void:
 var f:=hero
 var input:=motion.limit_length()
 var used:=false
 for i in buffer.size():
  var a: String=buffer[i].key
  if consume(f,a,input):
   buffer.remove_at(i)
   used=true
   break
 if not used and phase=="fight" and f.basic_chain_pause==0 and (held_attack_key or "attack" in touch_pad.values()):
  consume(f,"attack",input)
 if f.lock>0:
  f.locomotion=Vector2.ZERO
  return
 if f.move=="":
  var ground:=f.z<.5
  var accel:=47.0 if ground else 32.0
  if ground and input.length_squared()>.09 and f.locomotion.length_squared()>400.0 and f.locomotion.dot(input)<0:
   accel=58.0
  move_input(f,input,Vector2(366,269) if ground else Vector2(309,228),accel,ground,55.0)
  update_face(f,input.x)
 elif f.move=="dodge":
  f.locomotion=f.locomotion.move_toward(Vector2.ZERO,98.0)
  if f.age<18:
   var t0:=float(f.age)/18.0
   var t1:=float(f.age+1)/18.0
   var dodge_speed: float=(278.0 if not f.air_dodge_used else 199.0)*(pow(1.0-t0,1.7)-pow(1.0-t1,1.7))
   f.p+=f.dodge_dir*Vector2(dodge_speed,dodge_speed*.70)
 elif f.move=="tide_dash":
  if f.age>=5 and f.age<=23:
   if absf(input.x)>.67 and int(signf(input.x))!=f.face and not f.turned and f.hit_ids.is_empty():
    f.face=int(signf(input.x))
    f.turned=true
    f.aim_id=-1
   var steer_y:=target_steer(f,input)*252.0
   var drive:=lerpf(14.0,23.0,sin(PI*(f.age-4)/20.0))+(1.65*maxi(f.rush_stage-1,0))
   f.p.x+=f.face*drive
   move_input(f,Vector2(0,signf(steer_y)),Vector2(0,absf(steer_y)),36.0,false)
  else:
   move_input(f,input,Vector2(72,130),32.0,false)
 elif f.move=="pikeheavy":
  if f.age<10 and absf(input.x)>.58 and not f.turned and int(signf(input.x))!=f.face:
   f.face=int(signf(input.x))
   f.turned=true
   f.aim_id=-1
  move_input(f,Vector2(input.x,target_steer(f,input)),Vector2(165,190),31.0,false)
  var impact: int=Fighter.Action.pikeheavy[0]
  if f.age>=impact-4 and f.age<=impact+7:
   f.p.x+=f.face*sin(PI*float(f.age-impact+5)/13.0)*5.5
 elif f.move=="rapid_thrust":
  var pulse:=f.rapid_pulse()
  if pulse>=0:
   f.p.x+=f.face*(4.0+2.0*pulse)
  if f.age<int(Fighter.RAPID_IMPACTS[2][0])+3:
   move_input(f,Vector2(0,target_steer(f,input)),Vector2(0,120),24.0,false)
 elif f.move in ["pikeair","sky_chase"] and (f.z>0.0 or f.move=="sky_chase"):
  var target:=air_target(f.aim_id,505.0)
  if target!=null and f.age>=2 and f.age<=(26 if f.move=="sky_chase" else 14):
   var offset:=target.p-f.p
   var follow_x: float=clampf((absf(offset.x)-105.0)/50.0,0.0,1.0)*signf(offset.x)
   var y: float=input.y if absf(input.y)>.18 else clampf(offset.y/38.0,-1.0,1.0)
   move_input(f,Vector2(input.x if absf(input.x)>.38 else follow_x,y),Vector2(1240,400) if f.move=="sky_chase" else Vector2(287,208),205.0 if f.move=="sky_chase" else 58.0,false,255.0 if f.move=="sky_chase" else 68.0)
  else:
   move_input(f,input,Vector2(188,146),30.0,false)
 elif f.move=="tide_break":
  move_input(f,input,Vector2(143,155),38.0,false)
  var row: Array=Fighter.Action[f.move]
  var wind:=Motion.accent(f.move,f.age,int(row[0]),int(row[1]))
  if f.move=="tide_break" and f.z>0.0 and f.age==int(row[0])-8:
   f.follow_float=0
   f.vz=-330.0
  if f.age<=int(row[0])+4:
   f.p.x+=float(f.face)*5.0*wind
 elif f.move=="eddy_cast":
  update_face(f,input.x)
  move_input(f,input,Vector2(118,111),24.0,false)
 elif f.move in ["pikeair","pike_dive"]:
  move_input(f,input,Vector2(180,144),28.0,false)
 else:
  f.locomotion=f.locomotion.move_toward(Vector2.ZERO,86.0)
 clamp_to_stage(f)

func consume(f: Fighter, a: String, motion: Vector2) -> bool:
 if a.begins_with("swap"):
  return false
 if f.lock>0:
  return false
 var on_ground:=f.z<=0 and f.vz<=0
 var free:=f.move==""
 var recover:=false
 if f.move in Fighter.Action:
  var row: Array=Fighter.Action[f.move]
  var threshold:=Motion.link_tick(f.move,row[0],row[1],row[2])
  recover=f.age>=threshold
 if f.move=="eddy_cast":
  recover=false
 if f.move=="sky_chase" and f.chase_link and f.age<29:
  recover=false
 var move_for_key: String={"chase":"sky_chase","break":"tide_break","launch":"spear_lift","lift":"rapid_thrust","skill":"pikeheavy" if on_ground else "pike_dive","rush":"tide_dash","eddy":"eddy_cast","ult":"ritual_cast"}.get(a,a)
 var skill_ready:=free or recover or (move_for_key in ECHO_MOVES and can_echo_move(f))
 if not f.hit_ids.is_empty() and not f.live() and not (f.move=="sky_chase" and f.chase_link and f.age<29) and move_for_key in HIT_LINKS.get(f.move,[]):
  if f.move!="rapid_thrust" or f.age>=int(Fighter.RAPID_IMPACTS[2][0])+int(Fighter.RAPID_IMPACTS[2][1]):
   skill_ready=true
 if a=="dodge" and (on_ground or not f.air_dodge_used) and (free or recover) and f.dodge_cd==0:
  var dir:=motion.normalized() if motion.length()>.18 else Vector2(f.face,0)
  f.dodge_dir=dir
  f.speed=Vector2.ZERO
  if not on_ground:
   f.air_dodge_used=true
   f.vz=clampf(f.vz,-118,118)
   f.follow_float=0
  f.start("dodge")
  f.dodge_reward=false
  f.dodge_cd=DODGE_CD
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
 if a=="jump" and f.move in ["lift","spear_lift"] and f.age>=int(Fighter.Action[f.move][0])+1 and not f.hit_ids.is_empty() and f.z<1:
  var previous_target:=f.aim_id
  f.vz=474
  f.start("")
  f.aim_id=previous_target
  return true
 if a=="attack":
  var chain: Array=CHAINS[f.slot]
  if not on_ground:
   if not f.air_used and (free or recover or (f.move=="sky_chase" and skill_ready)):
    f.air_used=true
    begin_player(AIR[f.slot],motion)
    return true
  elif free:
   begin_player(chain[0],motion)
   return true
  elif recover and f.move in [chain[0],chain[1]]:
   begin_player(chain[1] if f.move==chain[0] else chain[2],motion)
   return true
 if a=="chase" and skill_ready and f.chase_cd==0:
  begin_player("sky_chase",motion)
  var target:=air_target(f.aim_id,505.0)
  if target!=null:
   f.vz=clampf((target.z-f.z)*4.0+235.0,120.0,430.0)
  elif not on_ground:
   f.vz=maxf(f.vz,25.0)
  f.chase_cd=CHASE_CD
  return true
 if a=="break" and skill_ready and f.break_cd==0:
  begin_player("tide_break",motion)
  if not on_ground:
   f.follow_float=int(Fighter.Action.tide_break[0])-8
   f.vz=clampf(f.vz,22.0,70.0)
  f.break_cd=BREAK_CD
  return true
 if a=="launch" and on_ground and skill_ready and f.lift_cd==0:
  begin_player("spear_lift",motion)
  f.lift_cd=LIFT_CD
  return true
 if a=="lift" and on_ground and skill_ready and f.skill_cd==0:
  begin_player("rapid_thrust",motion)
  f.skill_cd=RAPID_CD
  return true
 if a=="skill" and f.second_cd==0 and skill_ready:
  var special: String="pikeheavy" if on_ground else "pike_dive"
  begin_player(special,motion)
  if not on_ground:
   f.follow_float=0
   f.vz=-400
  f.second_cd=SECOND_CD
  return true
 if a=="rush" and on_ground and skill_ready and f.rush_cd==0:
  if f.rush_left==0:
   f.rush_stage=0
  begin_player("tide_dash",motion)
  f.rush_stage+=1
  if f.rush_stage<3:
   f.rush_left=RUSH_LINK_TICKS
  else:
   f.rush_left=0
   f.rush_cd=RUSH_CD
  return true
 if a=="eddy" and on_ground and f.eddy_cd==0 and skill_ready:
  begin_player("eddy_cast",motion)
  f.eddy_cd=EDDY_CD
  return true
 if a=="ult" and on_ground and f.ult_cd==0 and skill_ready:
  begin_player("ritual_cast",motion)
  f.ult_cd=ULT_CD
  banner=59
  banner_slot=f.slot
  banner_kind="ult"
  rumble=6.5
  play(["surge","pike","bell"][f.slot])
  return true
 return false

func update_casts(f: Fighter)->void:
 if f.move in ["pikeheavy","pike_dive","spear_lift","tide_dash"]:
  var row: Array=Fighter.Action[f.move]
  if f.age==int(row[0])+int(row[1])-2:
   var key: String={"spear_lift":"sweep_fx","tide_dash":"rush_fx"}.get(f.move,"heavy_fx")
   fx.append({"kind":"tail","p":f.p-Vector2(0,f.z+50),"life":18,"face":f.face,"width":float(row[3]),"texture":key})
 if f.landed_effect:
  return
 if f.move not in ["eddy_cast","ritual_cast"] or f.age<int(Fighter.Action[f.move][0]):
  return
 f.landed_effect=true
 var ritual:=f.move=="ritual_cast"
 var center:=f.p+Vector2(f.face*(248.0 if ritual else 130.0),0)
 center.x=clampf(center.x,125.0,1155.0)
 var field:=TideField.new("ritual" if ritual else "eddy",center,f.id)
 field.detached=not ritual and f.echo_actor
 field.actor_p=f.p
 field.actor_face=f.face
 fields.append(field)
 if ritual:
  rumble=maxf(rumble,6.0)
  flash=.22
 play("bell")

func advance_fields() -> void:
 for i in range(fields.size()-1,-1,-1):
  var field:=fields[i]
  if field.kind=="eddy" and not field.detached:
   if hero.move!="eddy_cast":
    fields.remove_at(i)
    continue
   field.actor_p=hero.p
   field.actor_face=hero.face
   field.center=hero.p+Vector2(hero.face*108.0,0)
   field.center.x=clampf(field.center.x,90.0,1190.0)
  field.age+=1
  if field.finished():
   fields.remove_at(i)
   continue
  var hit_any:=false
  for enemy in mobs:
   if enemy.hp<=0 or not field.includes(enemy.p,enemy.z):
    continue
   if not enemy.super_armor() and enemy.z<12.0 and enemy.p.distance_to(field.center)>12.0:
    enemy.p=enemy.p.move_toward(field.center,2.8 if field.kind=="eddy" else 3.5)
    enemy.locomotion*=.80
   if field.has_pulse():
    hit_any=true
    hit_field(field,enemy)
  if field.has_pulse():
   if field.kind=="ritual":
    play("surge" if field.final_pulse() else "pike")
    rumble=maxf(rumble,13.0 if field.final_pulse() else 5.0)
    flash=maxf(flash,.50 if field.final_pulse() else .17)
    if hit_any and field.final_pulse():
     hitstop=maxi(hitstop,6)
   elif hit_any and field.final_pulse():
    hitstop=maxi(hitstop,2)
    play("bell")
   field.pulse+=1

func hit_field(field: TideField, enemy: Fighter) -> void:
 var damage:=int(field.config.damage[field.pulse])
 if enemy.type=="warden":
  if enemy.is_broken():
   damage=roundi(damage*1.10)
  else:
   damage=roundi(damage*.76)
   damage_poise(enemy,(18 if field.final_pulse() else 8) if field.kind=="ritual" else (10 if field.final_pulse() else 6))
 enemy.hp=maxi(0,enemy.hp-damage)
 enemy.flash=6
 if not enemy.super_armor():
  enemy.start("")
  enemy.lock=maxi(enemy.lock,12 if field.final_pulse() else 7)
  if field.final_pulse() and field.kind=="ritual":
   enemy.z=maxf(enemy.z,1.0)
   enemy.vz=maxf(enemy.vz,325.0)
 combo+=1
 combo_age=105
 contact(hero,enemy,damage,2 if field.final_pulse() else 1,false,false)
 trace.append({"tick":tick,"event":field.kind,"move":field.kind,"attacker":field.source,"target":enemy.id,"pulse":field.pulse})
 if trace.size()>220:
  trace.pop_front()

func apply_attack(f: Fighter)->void:
 for enemy in mobs:
  if enemy.hp>0 and f.intersects(enemy) and not f.hit_ids.has(enemy.id):
   hit(f,enemy)

func air_target(id: int,reach: float) -> Fighter:
 for e in mobs:
  if e.id==id and e.hp>0 and e.z>4.0 and absf(e.p.x-hero.p.x)<=reach and absf(e.p.y-hero.p.y)<137.0:
   return e
 return null

func select_target(move: String,motion: Vector2) -> Fighter:
 var row: Array=Fighter.Action[move]
 var radius_x:=505.0 if move=="sky_chase" else minf(410.0,float(row[3])+52.0)
 var radius_y:=clampf(float(row[4])+30.0,55.0,126.0)
 var best: Fighter=null
 var score:=INF
 for m in mobs:
  if m.hp<=0 or (move!="sky_chase" and not hero.vertical_reach(m.z,row)):
   continue
  var d:=m.p-hero.p
  if absf(d.x)>radius_x or absf(d.y)>radius_y:
   continue
  if absf(motion.x)>.30 and d.x*motion.x< -6.0:
   continue
  if absf(motion.y)>.42 and absf(motion.x)<.44 and d.y*motion.y < -11.0:
   continue
  var rank:=absf(d.x)+absf(d.y)*2.05+(36.0 if d.x*hero.face<0 else 0.0)
  if move in ["pikeair","sky_chase","tide_break"] and m.z>4.0:
   rank-=95.0
   if m.id==hero.aim_id:
    rank-=65.0
  if rank<score:
   score=rank
   best=m
 return best

func target_steer(f: Fighter,motion: Vector2) -> float:
 if absf(motion.y)>.13:
  return motion.y
 if f.aim_id<0:
  return 0.0
 for enemy in mobs:
  if enemy.id==f.aim_id and enemy.hp>0 and absf(enemy.p.y-f.p.y)<125.0 and absf(enemy.p.x-f.p.x)<410.0 and (enemy.p.x-f.p.x)*f.face>-30.0:
   return clampf((enemy.p.y-f.p.y)/57.0,-.59,.59)
 return 0.0

func can_echo_move(f: Fighter) -> bool:
 if echo_charges==0 or f.move not in ECHO_MOVES:
  return false
 var row: Array=Fighter.Action[f.move]
 if f.age<maxi(4,int(row[0])-5):
  return false
 match f.move:
  "eddy_cast":
   if f.age<8:
    return false
   if not f.landed_effect:
    return true
   return fields.any(func(field):return field.kind=="eddy" and not field.detached)
  "ritual_cast":
   return f.age<36
  "rapid_thrust":
   return f.age<28
  "sky_chase":
   return f.age<(29 if f.chase_link else 21)
 return f.age<int(row[0])+int(row[1])

func split_echo(from: Fighter, next: String) -> void:
 echo_charges-=1
 trace.append({"tick":tick,"event":"afterimage","move":from.move,"next":next,"attacker":from.id,"target":-1})
 play("bell")
 if from.move=="eddy_cast" and from.landed_effect:
  for field in fields:
   if field.kind=="eddy" and not field.detached:
    field.detached=true
    field.actor_p=from.p
    field.actor_face=from.face
    return
 var ghost:=Fighter.new(from.id,"hero",from.p,1)
 ghost.slot=from.slot
 ghost.start(from.move)
 ghost.age=from.age
 ghost.z=from.z
 ghost.vz=from.vz
 ghost.follow_float=from.follow_float
 ghost.face=from.face
 ghost.aim_id=from.aim_id
 ghost.rush_stage=from.rush_stage
 ghost.landed_effect=from.landed_effect
 ghost.chase_link=from.chase_link
 ghost.hit_ids=from.hit_ids.duplicate()
 ghost.echo_actor=true
 ghost.echo_fresh=true
 ghost.snapshot()
 echoes.append(ghost)

func advance_echoes() -> void:
 for i in range(echoes.size()-1,-1,-1):
  var f:=echoes[i]
  f.snapshot()
  if f.echo_fresh:
   f.echo_fresh=false
  else:
   advance(f)
  if f.move.is_empty():
   echoes.remove_at(i)
   continue
  if f.move=="tide_dash" and f.age>=5 and f.age<=23:
   f.p.x+=f.face*(lerpf(14.0,23.0,sin(PI*(f.age-4)/20.0))+1.65*maxi(f.rush_stage-1,0))
  elif f.move=="rapid_thrust" and f.rapid_pulse()>=0:
   f.p.x+=f.face*(4.0+2.0*f.rapid_pulse())
  elif f.move=="tide_break" and f.z>0.0 and f.age==12:
   f.follow_float=0
   f.vz=-330.0
  elif f.move=="sky_chase" and f.age<=22:
   for m in mobs:
    if m.id==f.aim_id and m.hp>0:
     var d: Vector2=m.p-f.p
     f.p+=Vector2(float(f.face)*clampf((d.x*f.face-105.0)*.09,0.0,14.0),clampf(d.y*.14,-5.0,5.0))
     break
  clamp_to_stage(f)
  update_casts(f)
  if f.live():
   apply_attack(f)

func begin_player(move: String,motion: Vector2) -> void:
 if move in ECHO_MOVES and can_echo_move(hero):
  split_echo(hero,move)
 var target:=select_target(move,motion)
 if absf(motion.x)>.30:
  hero.face=1 if motion.x>0 else -1
 elif target!=null and absf(target.p.x-hero.p.x)>9.0:
  hero.face=1 if target.p.x>hero.p.x else -1
 # Bleed off the lunge on a chain so a quick input cannot coast past the
 # selected target during the next weapon's wind-up.
 if hero.move=="sky_chase" and target!=null and absf(motion.x)<.38:
  hero.locomotion.x=clampf(hero.locomotion.x,-235.0,235.0)
 hero.face_intent=hero.face
 hero.start(move)
 if target!=null:
  hero.aim_id=target.id
 play(str({"spear_lift":"air","pikeheavy":"surge","pike_dive":"pike","tide_dash":"pike","eddy_cast":"bell","ritual_cast":"surge","sky_chase":"air","tide_break":"windup"}.get(move,"swing")))
 record("move",hero,null)

func damage_poise(f: Fighter,amount: int) -> void:
 if f.type!="warden" or f.is_broken() or f.hp<=0:
  return
 f.poise=maxi(0,f.poise-roundi(float(amount)*(1.40 if f.weak else 1.0)))
 if f.poise>0:
  return
 f.broken_ticks=Fighter.BREAK_TICKS
 f.weak=false
 f.basic_guard=0
 f.basic_window=0
 f.basic_flinches=0
 f.stagger=0
 f.juggle_age=0
 f.start("")
 f.locomotion=Vector2.ZERO
 f.speed=Vector2.ZERO
 f.lock=0
 f.wait=0
 fx.append({"kind":"shatter","p":f.p,"life":27})
 hitstop=maxi(hitstop,8)
 rumble=maxf(rumble,9.0)
 play("impact_heavy")
 record("break",hero,f)

func warden_intent(e: Fighter,d: Vector2) -> String:
 if absf(d.y)<53.0 and absf(d.x)>=210.0 and absf(d.x)<=454.0:
  return "warden_charge"
 if absf(d.x)>215.0 or absf(d.y)>92.0:
  return ""
 if absf(d.y)>52.0 or e.boss_pattern%3==2:
  return "warden_stomp"
 return "boss" if e.boss_pattern%3==0 else "sweep"

func drive_enemy(e: Fighter) -> void:
 if e.is_broken() or e.move!="" or e.lock>0 or e.z>0.1 or e.ground<8:
  e.locomotion=e.locomotion.move_toward(Vector2.ZERO,22.0)
  return
 var d:=hero.p-e.p
 if e.weak and e.wait>0:
  e.locomotion=Vector2.ZERO
  return
 e.weak=false
 if absf(d.x)>24.0:
  update_face(e,signf(d.x))
 if e.type=="warden" and e.wait<=0:
  var intent:=warden_intent(e,d)
  if intent!="":
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.boss_pattern+=1
   e.start(intent)
   play("boss")
   return
 if e.type=="sentry":
  if e.wait<=0 and absf(d.y)<28.0 and absf(d.x)<555.0:
   e.locomotion=Vector2.ZERO
   e.face=1 if d.x>=0 else -1
   e.start("sentry_fire")
   return
  var spacing:=signf(d.x)*clampf((absf(d.x)-300.0)/100.0,-.65,1.0)
  move_input(e,Vector2(spacing,clampf(d.y/85.0,-1.0,1.0)).limit_length(),Vector2(106,88),11.0,true)
  return
 if e.type=="crusher" and e.wait<=0 and absf(d.x)<138.0 and absf(d.y)<53.0:
  e.locomotion=Vector2.ZERO
  e.face=1 if d.x>=0 else -1
  e.start("crusher_slam")
  play("windup")
  return
 if e.basic_guard>0 and e.wait<=0 and e.type!="warden":
  var counter: String={"warden":"warden_counter","guard":"guard_counter","raider":"raider_counter","crusher":"crusher_slam"}[e.type]
  var stats: Array=Fighter.Action[counter]
  if absf(d.x)<float(stats[3])-9.0 and absf(d.y)<float(stats[4])-5.0:
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.start(counter)
   play("boss" if e.type=="warden" else "pike")
   return
 if e.type not in ["crusher","warden"] and e.wait<=0 and absf(d.y)<32.0 and absf(d.x)<82.0:
  e.locomotion=Vector2.ZERO
  e.start("guard" if e.type=="guard" else "enemy")
  return
 var approach_x:=signf(d.x)*smoothstep(64.0 if e.type!="warden" else 121.0,134.0 if e.type!="warden" else 206.0,absf(d.x))
 var approach_y:=signf(d.y)*smoothstep(9.0,56.0,absf(d.y))
 var pace:=124.0 if e.type=="warden" else (152.0 if e.type=="raider" else (94.0 if e.type=="crusher" else 115.0))
 move_input(e,Vector2(approach_x,approach_y).limit_length(),Vector2(pace,pace*.78),12.0,true)
 for other in mobs:
  if other!=e and other.hp>0 and e.p.distance_squared_to(other.p)<784:
   e.p+=e.p.direction_to(other.p)*-.47
 clamp_to_stage(e)

func hit(source: Fighter,target: Fighter) -> void:
 source.hit_ids[target.id]=true
 var row: Array=source.attack_row()
 var was_air:=target.z>4.0
 var damage:=int(row[7])
 var friendly:=source.type=="hero"
 var basic:=friendly and source.move in ["pike1","pike2","pike3","pikeair"]
 if friendly and source.buffs>0:
  damage=roundi(damage*1.18)
 if friendly and target.weak:
  damage+=9
 if not friendly:
  var heavy:=source.move in ["sweep","crusher_slam","warden_charge","warden_stomp","warden_counter"]
  var keeps_move:=target.super_armor()
  var recoil_face:=source.face
  if source.move=="warden_stomp" and absf(hero.p.x-source.p.x)>8.0:
   recoil_face=int(signf(hero.p.x-source.p.x))
  hurt_hero(damage,recoil_face,heavy,260.0 if source.move=="sweep" else 0.0)
  contact(source,target,damage,3 if heavy else 2,false,true)
  target.impact_face=recoil_face
  if keeps_move:
   fx.append({"kind":"armor","p":target.p-Vector2(0,target.z),"life":12})
  record("hit",source,target)
  return
 var armored:=target.super_armor()
 if target.type=="warden" and not target.is_broken():
  damage=roundi(damage*.76)
  var strain: int={"pike1":5,"pike2":6,"pike3":9,"pikeair":7,"spear_lift":18,"pikeheavy":20,"tide_dash":15,"sky_chase":11,"pike_dive":20,"tide_break":27}.get(source.move,9)
  if source.move=="rapid_thrust":
   strain=13 if source.rapid_pulse()==2 else 7
  damage_poise(target,strain)
  armored=target.super_armor()
 elif target.is_broken():
  damage=roundi(damage*1.10)
 var blocked:=false
 if target.type=="guard" and target.move=="" and target.lock==0 and target.z<1 and source.z<1:
  if (source.p.x-target.p.x)*target.face>0 and source.move not in ["lift","cut3","dashcut","wave","surge","pike_ult","bell_ult","spear_lift","pikeheavy","pike_dive","rapid_thrust","tide_break"]:
   blocked=true
 if blocked:
  damage=maxi(1,roundi(damage*.45))
  target.wait=0
 var suppress_basic_reaction:=false
 if basic and target.type!="warden" and not (source.move=="pikeair" and was_air):
  if target.basic_guard>0:
   suppress_basic_reaction=true
  else:
   var limit:=1 if target.type=="guard" else 2
   if target.basic_flinches>=limit and target.basic_window>0:
    target.basic_guard=76 if target.type!="warden" else 97
    target.basic_flinches=0
    target.basic_window=0
    target.wait=0
    suppress_basic_reaction=true
   else:
    target.basic_flinches+=1
    target.basic_window=65
  if suppress_basic_reaction:
   damage=maxi(1,roundi(damage*(.50 if target.type=="guard" else (.55 if target.type=="warden" else .72))))
 target.hp=maxi(0,target.hp-damage)
 target.flash=8
 var lift:=float(row[8])
 if friendly and was_air and source.move=="sky_chase" and source.age<24:
  source.chase_link=true
 var air_link:=friendly and was_air and source.move in ["pikeair","sky_chase"]
 if air_link and not armored and (target.is_broken() or (target.airborne_hits<JUGGLE_LINKS and target.juggle_age<JUGGLE_TICKS)):
  target.airborne_hits+=1
  target.juggle_float=20
  target.vz=clampf(maxf(target.vz,159.0-26.0*target.airborne_hits),0.0,165.0)
  if source.z>4.0:
   source.vz=maxf(source.vz,58.0 if source.move=="sky_chase" else 39.0)
   source.follow_float=21
 elif not air_link and lift>0 and not armored and not suppress_basic_reaction and (target.is_broken() or (target.stagger<3 and target.juggle_age<JUGGLE_TICKS)):
  target.vz=lift
  target.z=maxf(1,target.z)
  target.stagger+=1
  target.decay=100
 if lift<0 and target.z>0 and not armored:
  target.vz=lift
  target.juggle_float=0
  target.slam_pending=source.move in ["tide_break","pike_dive"]
 if not armored and not blocked and not suppress_basic_reaction:
  target.start("")
  target.lock=(10 if source.move=="pike3" else 7) if basic else (19 if source.move in ["lift","cut3","dive","spear_lift"] else 13)
  target.locomotion=Vector2.ZERO
  var push:=118.0
  if air_link or was_air and lift<0.0:
   push=34.0
  elif source.move=="tide_break":
   push=240.0
  elif source.move=="spear_lift":
   push=85.0
  target.speed=Vector2(source.face*push,0)
 combo+=1
 if was_air:
  air_combo+=1
 combo_age=105
 if armored and target.type!="warden":
  fx.append({"kind":"armor","p":target.p-Vector2(0,target.z),"life":12})
 var strength:=2
 if source.move in ["pike1","pike2","pikeair","sky_chase"] or (source.move=="rapid_thrust" and source.rapid_pulse()<2):
  strength=1
 elif source.move in ["tide_break","pike_dive","sweep","crusher_slam"]:
  strength=3
 contact(source,target,damage,strength,blocked or suppress_basic_reaction)
 record("hit",source,target)
func hud_enemy() -> Fighter:
 var nearest: Fighter=null
 var distance:=INF
 var focused: Fighter=null
 for e in mobs:
  if e.type=="warden" and (e.hp>0 or not exit_open):
   return e
  if e.id==hud_focus_id and (e.hp>0 or hud_focus_hold>0):
   focused=e
  if e.hp>0:
   var d:=hero.p.distance_squared_to(e.p)
   if d<distance:
    nearest=e
    distance=d
 return focused if focused!=null else nearest

func contact(source: Fighter,target: Fighter,damage: int,strength: int,blocked: bool=false,freeze: bool=true) -> void:
 var is_enemy:=target==hero
 target.update_hp_display()
 if not is_enemy:
  hud_focus_id=target.id
  hud_focus_hold=22
 var first_this_tick:=hitstop==0
 target.impact_age=15
 target.impact_strength=strength
 target.impact_face=source.face
 target.impact_blocked=blocked
 var center:=target.p-Vector2(float(source.face)*12.0,target.z+(66.0 if target.type=="warden" else 54.0))
 fx.append({"kind":"hit","p":center,"life":25,"n":damage,"face":source.face,
  "enemy":is_enemy,"strength":strength,"blocked":blocked,"airborne":target.z>4.0})
 if not freeze:
  return
 var pause: int=2 if blocked else ([0,4,6,9][strength] if not is_enemy else 7)
 if source.move=="rapid_thrust" and source.rapid_pulse()<2:
  pause=1
 hitstop=maxi(hitstop,pause)
 rumble=maxf(rumble,1.4 if blocked else [0.0,2.5,5.1,8.0][strength])
 flash=maxf(flash,.05 if blocked else [.0,.08,.13,.22][strength])
 if first_this_tick:
  play("impact_guard" if blocked else ["hit","impact_light","hit","impact_heavy"][strength])

func clamp_to_stage(f: Fighter) -> void:
 f.p.x=clampf(f.p.x,60,1220)
 f.p.y=clampf(f.p.y,MIN_Y,MAX_Y)
func record(event: String,src: Fighter,target: Fighter)->void:
 trace.append({"tick":tick,"event":event,"attacker":src.id,"target":target.id if target else -1,"move":src.move,"height":snappedf(src.z,.1),"target_height":snappedf(target.z,.1) if target else 0,"pulse":src.rapid_pulse() if src.move=="rapid_thrust" else -1})
 if trace.size()>220:
  trace.pop_front()
func queue_action(action: String)->void:
 # Keep distinct intended commands in order. A still-pending same button
 # simply refreshes its window instead of filling all four queue slots.
 for pending in buffer:
  if pending.key==action:
   pending.left=INPUT_BUFFER_TICKS
   return
 buffer.append({"key":action,"left":INPUT_BUFFER_TICKS})
 if buffer.size()>4:
  buffer.pop_front()

func next_room() -> void:
 room+=1
 echoes.clear()
 bolts.clear()
 exit_open=false
 transition=0
 fx.clear()
 combo=0
 hud_focus_id=-1
 hud_focus_hold=0
 combo_age=0
 air_combo=0
 hero.hp=mini(hero.max_hp,hero.hp+33)
 fields.clear()
 hero.p=Vector2(250,524)
 hero.locomotion=Vector2.ZERO
 hero.walk_weight=0
 hero.z=0
 hero.vz=0
 hero.flight_age=0
 hero.basic_chain_pause=0
 hero.speed=Vector2.ZERO
 hero.lock=0
 hero.inv=30
 if hero.rush_left>0:
  hero.rush_cd=maxi(hero.rush_cd,RUSH_CD)
 hero.rush_stage=0
 hero.rush_left=0
 hero.snapshot()
 hero.start("")
 buffer.clear()
 spawn_wave()
 phase="fight"
func save_best()->void:
 if DirAccess.make_dir_recursive_absolute("user://saves")!=OK:
  return
 var f:=FileAccess.open(BEST_RUN_PATH+".tmp",FileAccess.WRITE)
 if f==null:
  return
 f.store_string(JSON.stringify({"seconds":best_run}))
 f.flush()
 f.close()
 DirAccess.rename_absolute(BEST_RUN_PATH+".tmp",BEST_RUN_PATH)
func show_updates()->void:
 if preview_build:
  return
 update_ui=true
 if not update.busy and not update.content_downloader.busy and update_state.get("status") in ["idle","up_to_date"]:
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
func keyboard()->Vector2:
 var x:=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 var y:=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
 return Vector2(x,y).limit_length()
func _input(e: InputEvent)->void:
 # This scene handles both native touch and mouse. Godot's emulated
 # duplicate must never dispatch a second button press (download -> cancel).
 if e.device==InputEvent.DEVICE_ID_EMULATION and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
  return
 if e is InputEventKey and e.keycode==KEY_J and not e.echo:
  held_attack_key=e.pressed
 if e is InputEventKey and e.pressed and not e.echo:
  var keys: Dictionary={KEY_J:"attack",KEY_K:"lift",KEY_L:"skill",KEY_I:"launch",KEY_O:"rush",KEY_P:"eddy",KEY_Y:"chase",KEY_T:"break",KEY_SPACE:"jump",KEY_SHIFT:"dodge",KEY_U:"ult"}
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
 elif e is InputEventScreenTouch:
  touch(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag and e.index==stick_id:
  steer(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  touch(-1,e.position,e.pressed)
 elif e is InputEventMouseMotion and stick_id==-1:
  steer(e.position)
func steer(at: Vector2)->void:
 var raw:=((at-stick_at)/60.0).limit_length()
 var amplitude:=raw.length()
 stick_now=raw.normalized()*smoothstep(.13,.95,amplitude)
func touch(index: int,at: Vector2,down: bool)->void:
 if not down:
  touch_pad.erase(index)
  if stick_id==index:
   stick_id=-999
   stick_now=Vector2.ZERO
  return
 if update_ui:
  if Rect2(823,535,107,60).has_point(at):
   update_ui=false
  elif Rect2(350,535,221,60).has_point(at):
   update_action()
  elif Rect2(590,535,208,60).has_point(at):
   DisplayServer.clipboard_set(update.diagnostic_report())
   report_copied=true
  return
 if phase=="title" and Rect2(1030,37,203,54).has_point(at):
  show_updates()
  return
 if phase!="fight":
  if Rect2(453,478,374,91).has_point(at):
   confirm()
  return
 if Rect2(1206,19,44,43).has_point(at):
  muted=not muted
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
 elif at.x<205 and at.y>420 and stick_id==-999:
  stick_id=index
  stick_at=Vector2(clampf(at.x,71,145),clampf(at.y,472,644))
  steer(at)
func autoplay()->void:
 var target: Fighter=null
 var nearest:=INF
 for m in mobs:
  if m.hp>0 and hero.p.distance_squared_to(m.p)<nearest:
   nearest=hero.p.distance_squared_to(m.p)
   target=m
 if target==null:
  input_vec=Vector2(1.0,clampf((EXIT_Y-hero.p.y)/37.0,-1.0,1.0)).limit_length() if exit_open else Vector2.ZERO
  return
 var d:=target.p-hero.p
 input_vec=Vector2(signf(d.x) if absf(d.x)>156 else 0, signf(d.y) if absf(d.y)>12 else 0).limit_length()
 if tick%9==0 and absf(d.x)<230 and absf(d.y)<36:
  var action: String="attack"
  if hero.ult_cd==0 and absf(d.x)<=200 and absf(d.y)<=55:
   action="ult"
  elif hero.rush_left>0 or tick%78==0 and hero.rush_cd==0:
   action="rush"
  elif tick%36==0 and hero.skill_cd==0:
   action="lift"
  elif tick%27==0 and hero.second_cd==0:
   action="skill"
  elif target.z>8 and hero.chase_cd==0:
   action="chase"
  elif target.z>8 and hero.break_cd==0:
   action="break"
  elif tick%63==0 and hero.eddy_cd==0:
   action="eddy"
  queue_action("jump" if target.move=="sweep" else action)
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
func impact_heavy_sound()->AudioStreamWAV:
 var stream:=sound(.33,102,39,.38)
 var bytes:=stream.data
 for i in bytes.size()/2:
  var time:=float(i)/22050.0
  var clang: float=(sin(TAU*937.0*time)*.65+sin(TAU*1579.0*time)*.35)*exp(-time*38.0)
  bytes.encode_s16(i*2,clampi(bytes.decode_s16(i*2)+roundi(clang*6400.0),-32768,32767))
 stream.data=bytes
 return stream

func play(key: String)->void:
 if muted or not audio.has(key) or DisplayServer.get_name()=="headless":
  return
 var p:=audio_players[audio_cursor]
 audio_cursor=(audio_cursor+1)%audio_players.size()
 p.stream=audio[key]
 p.volume_db=-12
 p.pitch_scale=float(COMBAT_SPEED_PERCENT)/100.0 if phase=="fight" else 1.0
 p.play()
func _draw()->void:
 if hero!=null:
  Painter.paint(self)
