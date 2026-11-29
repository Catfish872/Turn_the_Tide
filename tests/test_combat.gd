extends SceneTree
const Scene=preload("res://main.tscn")
const Fighter=preload("res://world/fighter.gd")
var failures: Array[String]=[]
var checks:=0
var s
func _initialize()->void:
 call_deferred("run")
func check(expression: bool, name: String)->void:
 checks+=1
 if not expression:
  failures.append(name)
func advance(n: int)->void:
 for t in n:
  s.step(Vector2.ZERO)
func action(key: String)->void:
 s.queue_action(key)
 s.step(Vector2.ZERO)
func fixture(at: Vector2)->Fighter:
 s.start_run()
 s.mobs.clear()
 var m: Fighter=s.add_mob("raider",at,200)
 m.wait=9999
 m.lock=9999
 return m
func finger(id: int,at: Vector2,down: bool)->void:
 var e:=InputEventScreenTouch.new()
 e.index=id
 e.position=at
 e.pressed=down
 s._input(e)
func real_touch(index: int,at: Vector2,down: bool)->void:
 var event:=InputEventScreenTouch.new()
 event.index=index
 event.position=root.get_final_transform()*at
 event.pressed=down
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func update_touch_regression()->void:
 var tag:="android-v9.8.7"
 var url:="https://github.com/Catfish872/Turn_the_Tide/releases/download/"+tag+"/"
 var candidate:={"status":"available","tag":tag,"version_name":"9.8.7","version_code":90807,"content_manifest":url+"content-manifest.json","content_signature":url+"content-manifest.sig"}
 s.update_ui=true
 s.update._set_state(candidate)
 var old_mouse:=Input.emulate_mouse_from_touch
 var old_touch:=Input.emulate_touch_from_mouse
 Input.emulate_mouse_from_touch=true
 Input.emulate_touch_from_mouse=false
 s.set_process_input(true)
 real_touch(0,Vector2(470,565),true)
 real_touch(0,Vector2(470,565),false)
 check(s.update.content_downloader.busy and s.update_state.diag.phase=="queued","one physical touch cannot immediately cancel update through its emulated mouse event")
 s.update.cancel_download()
 await process_frame
 await process_frame
 check(s.update_state.status=="download_error" and s.update_state.diag.code=="CANCELLED","cancel before deferred work cannot repaint a dead download")
 s.update_ui=false
 var m:=fixture(Vector2(484,512))
 real_touch(0,s.Pad.attack,true)
 real_touch(0,s.Pad.attack,false)
 check(s.buffer.size()==1 and m.hp==200,"one touch enqueues one combat command")
 Input.emulate_mouse_from_touch=false
 Input.emulate_touch_from_mouse=true
 s.buffer.clear()
 var mouse:=InputEventMouseButton.new()
 mouse.position=root.get_final_transform()*s.Pad.attack
 mouse.button_index=MOUSE_BUTTON_LEFT
 mouse.pressed=true
 Input.parse_input_event(mouse)
 Input.flush_buffered_events()
 check(s.buffer.size()==1,"native mouse works without its emulated touch duplicate")
 var up:=mouse.duplicate() as InputEventMouseButton
 up.pressed=false
 Input.parse_input_event(up)
 Input.flush_buffered_events()
 Input.emulate_mouse_from_touch=old_mouse
 Input.emulate_touch_from_mouse=old_touch
 s.set_process_input(false)

func paced_air_route(spacing: float,reaction_ticks: int) -> void:
 var mob:=fixture(Vector2(285.0+spacing,526))
 mob.type="guard"
 mob.hp=550
 mob.max_hp=550
 var buttons:=["launch","chase","break"]
 var moves:=["spear_lift","sky_chase","tide_break"]
 var follow:=0
 var next_press:=0
 var land_count:=0
 var peak_combo:=0
 for frame in 285:
  if frame==next_press and follow<buttons.size():
   finger(7,s.Pad[buttons[follow]],true)
   finger(7,s.Pad[buttons[follow]],false)
   next_press=-1
  s.advance_combat_clock(Vector2.ZERO)
  peak_combo=maxi(peak_combo,s.combo)
  if follow<moves.size():
   var expected: String=moves[follow]
   var hits: Array=s.trace.filter(func(e):return e.event=="hit" and e.move==expected and e.target==mob.id)
   if hits.size()>=(2 if expected=="sky_chase" else 1):
    follow+=1
    next_press=frame+reaction_ticks+1
  if s.fx.any(func(v):return v.kind=="land"):
   land_count+=1
 check(follow==3 and peak_combo==4 and mob.hp==396,"3 presses with automatic air follow-up: %d / %d"%[spacing,reaction_ticks])
 check(land_count>0 and mob.z==0.0 and not mob.slam_pending,"heavy finisher makes airborne target land: %d / %d"%[spacing,reaction_ticks])
 if follow<3:
  print("MISS ROUTE ",spacing," ",reaction_ticks," ",follow," hp=",mob.hp," ",s.trace)

func check_loop_floor(motif, key: String)->void:
 var first: AtlasTexture=motif.clip_frame(key,0)
 if first==null:
  check(false,"locomotion atlas present: "+key)
  return
 var pixels: Image=first.atlas.get_image()
 if pixels.is_compressed():
  pixels.decompress()
 var sole_rows: Array[int]=[]
 for frame in range(16):
  var pose: AtlasTexture=motif.clip_frame(key,frame)
  var region:=Rect2i(pose.region)
  var sole: int=-1
  for y in range(region.size.y-1, floori(region.size.y*.64),-1):
   for x in range(region.size.x):
    if pixels.get_pixel(region.position.x+x,region.position.y+y).a>.45:
     sole=y
     break
   if sole!=-1:
    break
  var offset: float=motif.walk_sole_offset(key,frame)*float(region.size.y)/208.0
  sole_rows.append(sole+roundi(offset) if sole!=-1 else -100)
 check(sole_rows.min()>=0 and sole_rows.max()-sole_rows.min()<=9 and absi(sole_rows[15]-sole_rows[0])<=5,"planted foot stays registered through the actual atlas seam: "+key)

func run()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process_input(false)
 check(s._ready_done,"first boot")
 await update_touch_regression()
 var m:=fixture(Vector2(346,568))
 action("attack")
 advance(22)
 check(m.hp==200,"other lane must miss")
 m=fixture(Vector2(347,512))
 action("attack")
 advance(5)
 check(m.hp==200,"startup must not hit")
 advance(10)
 check(m.hp==184,"one damage application per attack")
 m=fixture(Vector2(347,512))
 m.z=145
 m.vz=0
 action("attack")
 advance(14)
 check(m.hp==200,"ground swing misses elevated target")
 m=fixture(Vector2(345,512))
 action("launch")
 advance(15)
 check(m.hp==172 and m.z>0 and m.vz>0,"launcher raises enemy")
 action("jump")
 advance(7)
 check(s.hero.z>0,"jump cancel from launcher on hit")
 action("attack")
 advance(10)
 check(m.hp==152 and m.z>0,"air follow-up hits elevated enemy")
 action("attack")
 advance(19)
 check(m.hp==152,"one air normal per jump")
 m=fixture(Vector2(347,512))
 action("attack")
 advance(14)
 s.queue_action("attack")
 advance(11)
 check(s.hero.move=="pike2","buffered recovery cancel enters cut2")
 m=fixture(Vector2(347,512))
 s.hero.face=-1
 s.hero.start("pike1")
 advance(20)
 check(m.hp==200,"behind attacker does not hit")
 var b:=fixture(Vector2(346,512))
 b.type="warden"
 b.face=-1
 b.start("sweep")
 b.age=43
 action("jump")
 advance(18)
 check(s.hero.hp==s.HERO_MAX_HP,"jump clears low sweep")
 b=fixture(Vector2(347,512))
 b.type="warden"
 b.face=-1
 b.start("sweep")
 b.age=47
 advance(18)
 check(s.hero.hp==s.HERO_MAX_HP-27,"low sweep hits grounded target")
 b=fixture(Vector2(346,512))
 b.type="warden"
 b.face=-1
 b.start("boss")
 b.age=31
 action("dodge")
 advance(10)
 check(s.hero.hp==s.HERO_MAX_HP,"dodge evades before impact")
 b=fixture(Vector2(345,512))
 b.type="warden"
 b.start("boss")
 action("launch")
 advance(16)
 check(b.z==0 and b.move=="boss","armored boss is not launched")
 s.phase="title"
 finger(0,Vector2(630,512),true)
 finger(0,Vector2(630,512),false)
 check(s.phase=="select_character","title opens character selection by touch")
 finger(0,s.CharacterSelect.PRIMARY.get_center(),true)
 finger(0,s.CharacterSelect.PRIMARY.get_center(),false)
 check(s.phase=="harbor","character entry opens harbor by touch")
 s.start_run()
 finger(4,Vector2(130,582),true)
 var d:=InputEventScreenDrag.new()
 d.index=4
 d.position=Vector2(188,582)
 s._input(d)
 finger(5,s.Pad.attack,true)
 check(s.stick_now.x>.9 and s.buffer.back().key=="attack","two-finger move plus attack")
 finger(5,s.Pad.attack,false)
 check(s.stick_id==4,"release attack preserves held movement")
 finger(4,Vector2(188,582),false)
 check(s.stick_now==Vector2.ZERO and s.stick_id==-999,"release stick")
 # Solo input, width/height separation, and reusable animation timing.
 m=fixture(Vector2(481,512))
 action("attack")
 advance(19)
 check(m.hp==184,"normal hits spear-tip enemy without contact")
 m=fixture(Vector2(481,558))
 action("attack")
 advance(19)
 check(m.hp==200,"normal misses a different depth lane")
 m=fixture(Vector2(586,570))
 action("skill")
 advance(29)
 check(m.hp==144,"wide sweep reaches the wider depth lane")
 m=fixture(Vector2(550,531))
 action("lift")
 advance(94)
 var thrust_hits: Array=s.trace.filter(func(ev):return ev.event=="hit" and ev.move=="rapid_thrust")
 check(thrust_hits.size()==3 and m.hp==108,"one press performs all three wide hits, once per target per stage")
 check(s.trace.filter(func(ev):return ev.event=="move" and ev.move=="rapid_thrust").size()==1,"all three strokes share one cast and one cooldown")
 if thrust_hits.size()==3:
  check(thrust_hits.map(func(ev):return ev.pulse)==[0,1,2] and int(thrust_hits[2].tick)-int(thrust_hits[0].tick)<=18,"three hits occur distinctly and rapidly in under 0.3s")
 m=fixture(Vector2(696,548))
 action("launch")
 advance(17)
 check(m.hp==172 and m.z>0,"doubled launcher reaches a target outside the old footprint")
 m=fixture(Vector2(178,512))
 s.hero.face=1
 action("lift")
 check(s.hero.face==-1 and s.hero.aim_id==m.id,"neutral aim turns toward nearby target")
 m=fixture(Vector2(178,512))
 s.hero.face=-1
 s.queue_action("lift")
 s.step(Vector2.RIGHT)
 check(s.hero.face==-1 and s.hero.aim_id==m.id,"a reachable enemy still locks when the joystick points away")
 m=fixture(Vector2(772,582))
 check(s.hero.ult_cd==0,"ultimate is ready at the start without charging")
 action("ult")
 advance(18)
 check(m.hp==200,"ultimate anticipation does not hit")
 advance(39)
 check(m.hp<200 and s.hero.ult_cd>1000 and s.fields.size()==1,"ultimate deals damage and starts an independent cooldown")
 check(not s.consume(s.hero,"ult",Vector2.ZERO),"a second ultimate cannot bypass cooldown")
 var at: Vector2=s.hero.p
 for i in 16:
  s.step(Vector2.LEFT)
 check(s.hero.p.x<at.x-20 and s.fields.size()==1,"movement resumes before full ritual ends")
 advance(120)
 check(m.hp==40 and s.fields.is_empty(),"four sustain strikes and one final blow resolve once per target")
 m=fixture(Vector2(190,512))
 s.hero.face=1
 s.hero.start("ritual_cast")
 advance(183)
 check(m.hp==200,"ultimate cannot hit behind the visible domain")
 m=fixture(Vector2(450,512))
 action("swap2")
 advance(15)
 check(s.hero.slot==1 and s.hero.move=="","no party swap in solo mode")
 var motion=preload("res://world/solo_motion.gd")
 motion.load_packs()
 for move in motion.MOVES:
  var row: Array=Fighter.Action[move]
  var poses: Dictionary={}
  for age in row[2]:
   poses[motion.pose_index(move,age,row[0],row[1],row[2])]=true
  check(poses.size()>=16 and poses.size()<=24,"16–24 sampled frames in a full action: "+move)
  if move in ["pike1","pike2","pike3","pikeair","pike_dive","tide_dash","spear_lift","pikeheavy","ritual_cast","rapid_thrust"]:
   var played: Dictionary={}
   for t in range(motion.link_tick(move,row[0],row[1],row[2])):
    played[motion.pose_index(move,t,row[0],row[1],row[2])]=true
   check(played.size()>=16,"regular chain does not skip too many rendered poses: "+move)
  check(motion.clip_frame(motion.MOVES[move][0],0)!=null and motion.clip_frame(motion.MOVES[move][1],5)!=null,"generated assets load: "+move)
 # Distance-driven pose sampling and directional skill controls.
 m=fixture(Vector2(702,512))
 var x: float=s.hero.p.x
 s.step(Vector2.RIGHT)
 check(s.hero.p.x-x<2.0 and s.hero.p.x>x and s.hero.locomotion.x<100,"movement smoothly accelerates")
 for i in 10:
  s.step(Vector2.RIGHT)
 check(s.hero.locomotion.x>350 and s.hero.gait_travel>29,"gait advances with actual travel")
 var fixed_face: int=s.hero.face
 for i in 8:
  s.step(Vector2(.45 if i%2==0 else -.45,0))
 check(s.hero.face==fixed_face,"small alternating direction cannot flicker facing")
 advance(16)
 var still_gait: float=s.hero.gait_travel
 advance(10)
 check(is_equal_approx(still_gait,s.hero.gait_travel),"animation stops advancing at rest")
 m=fixture(Vector2(366,512))
 s.held_attack_key=true
 advance(77)
 check(s.trace.any(func(x):return x.move=="pike1") and s.trace.any(func(x):return x.move=="pike3"),"holding attack repeats the full combo")
 s.held_attack_key=false
 var prior_moves: int=s.trace.filter(func(x):return x.event=="move").size()
 advance(35)
 check(s.trace.filter(func(x):return x.event=="move").size()==prior_moves,"release stops queuing new attacks")
 m=fixture(Vector2(377,512))
 s.touch(7,s.Pad.attack,true)
 advance(63)
 s.touch(7,s.Pad.attack,false)
 check(s.trace.any(func(x):return x.move=="pike3") and not "attack" in s.touch_pad.values(),"mobile attack button repeats while held and releases correctly")
 m=fixture(Vector2(765,460))
 action("rush")
 for i in 23:
  s.step(Vector2.DOWN)
 check(s.hero.p.x>600.0 and s.hero.p.y>548.0 and s.hero.rush_left>0,"first dash travels farther while steering depth")
 advance(11)
 check(s.hero.rush_stage==1,"rush next phase waits for another press")
 var first_end: float=s.hero.p.x
 s.queue_action("rush")
 for i in 37:
  s.step(Vector2.LEFT)
 check(s.hero.rush_stage==2 and s.hero.p.x<first_end-270.0,"second dash can reverse and has a separate travel segment")
 s.queue_action("rush")
 s.step(Vector2.RIGHT)
 check(s.hero.rush_stage==3 and s.hero.rush_cd>0 and s.hero.rush_left==0,"third dash starts cooldown with no fourth phase")
 m=fixture(Vector2(880,520))
 action("rush")
 advance(9)
 for i in 10:
  s.step(Vector2.LEFT)
 check(s.hero.face==-1,"strong opposite input can redirect a dash once before contact")
 m=fixture(Vector2(475,522))
 action("eddy")
 advance(5)
 check(not s.consume(s.hero,"rush",Vector2.ZERO),"no cutover before the real field forms")
 advance(13)
 check(s.fields.size()==1 and s.hero.move=="eddy_cast" and not s.fields[0].detached,"hero casts weapon attacks before handoff")
 check(not s.consume(s.hero,"attack",Vector2.ZERO),"basic attack cannot hand off the field")
 var field=s.fields[0]
 var frozen: Vector2=field.center
 action("rush")
 check(s.hero.move=="tide_dash" and s.fields[0]==field and field.detached and s.echo_charges==0,"successful ability leaves a single live afterimage")
 advance(110)
 check(s.trace.filter(func(x):return x.event=="eddy" and x.target==m.id).size()==4 and field.center==frozen,"afterimage keeps original location and completes only remaining pulses")
 m=fixture(Vector2(475,522))
 s.echo_charges=0
 action("eddy")
 advance(20)
 check(not s.consume(s.hero,"rush",Vector2.ZERO) and not s.fields[0].detached,"without a charge the original caster must finish")
 advance(236)
 check(s.echo_charges==1,"one charge regenerates every five active combat seconds")
 advance(900)
 check(s.echo_charges==2 and s.echo_elapsed==0,"passive stops at a maximum of two charges")
 m=fixture(Vector2(810,520))
 action("rush")
 advance(100)
 check(s.hero.rush_stage==1 and s.hero.rush_left>0,"manual rush continuation is still ready after 100 simulation frames")
 action("rush")
 advance(153)
 check(s.hero.rush_stage==0 and s.hero.rush_cd>0,"unused continuation finally expires and begins cooldown")
 # No cutover from a button or from a different depth lane.
 m=fixture(Vector2(470,522))
 s.hero.p=Vector2(1180,505)
 for n in 50:
  s.step(Vector2.RIGHT)
 check(not s.exit_open and s.exit_fade==0 and s.room==1,"closed exit never advances with an enemy alive")
 m.hp=0
 s.hero.p=Vector2(1180,592)
 advance(50)
 s.confirm()
 for n in 25:
  s.step(Vector2.RIGHT)
 check(s.exit_open and s.exit_fade==0 and s.room==1,"clear opens door but confirm and wrong lane do not advance")
 s.hero.p=Vector2(1150,505)
 s.hero.hp=70
 for n in 55:
  s.step(Vector2.RIGHT)
 check(s.room==2 and s.phase=="fight" and not s.exit_open and s.hero.hp==103,"walking through the exit changes room and keeps deterministic recovery")
 # Cleared rooms stay controllable without touching resources.
 m=fixture(Vector2(470,522))
 m.hp=0
 s.hero.ult_cd=400
 advance(50)
 check(s.exit_open and s.hero.ult_cd==350,"opening the exit does not top up skills")
 finger(3,s.Pad.lift,true)
 finger(3,s.Pad.lift,false)
 advance(4)
 check(s.hero.move=="rapid_thrust" and s.hero.skill_cd>0,"skill remains usable after the gate opens")
 finger(5,Vector2(500,224),true)
 finger(5,Vector2(500,224),false)
 check(s.hero.skill_cd>0 and s.hero.ult_cd>0 and s.echo_charges==1,"no artificial practice refill")
 advance(60)
 s.hero.p=Vector2(1161,505)
 for n in 46:
  s.step(Vector2.RIGHT)
 check(s.room==2 and s.hero.ult_cd>0 and s.hero.skill_cd>0,"ultimate and regular cooldown continue between rooms")
 m=fixture(Vector2(475,514))
 m.hp=0
 advance(54)
 action("ult")
 check(s.exit_open and s.hero.move=="ritual_cast" and s.hero.ult_cd==s.ULT_CD,"the ultimate can actually be used in an already cleared room")
 advance(60)
 var cd_before: int=s.hero.ult_cd
 s.hero.p=Vector2(1158,448)
 for n in range(53):
  s.step(Vector2.RIGHT)
 check(s.room==2 and s.hero.ult_cd>0 and s.hero.ult_cd<cd_before and s.echo_charges==1,"clear-room ultimate cannot be refreshed at the next gate; echo charges are independent")
 m=fixture(Vector2(419,510))
 action("lift")
 var waited:=0
 while not s.trace.any(func(ev):return ev.event=="hit" and ev.move=="rapid_thrust") and waited<40:
  advance(1)
  waited+=1
 action("break")
 advance(55)
 var cuts: Array=s.trace.filter(func(ev):return ev.event=="hit" and ev.move=="rapid_thrust")
 check(cuts.size()==3 and s.hero.break_cd>0 and s.echo_charges==0,"rapid-thrust echo retains all three separate strikes and spends one charge")
 check(s.trace.any(func(ev):return ev.event=="afterimage" and ev.move=="rapid_thrust" and ev.next=="tide_break"),"any eligible unfinished weapon action can pass to echo, not just eddy")
 m=fixture(Vector2(500,512))
 action("skill")
 advance(12)
 s.hero.eddy_cd=50
 check(not s.consume(s.hero,"eddy",Vector2.ZERO) and s.echo_charges==1,"cooldown does not spend charge on impossible skill")
 s.hero.eddy_cd=0
 check(s.consume(s.hero,"eddy",Vector2.ZERO) and s.echo_charges==0 and s.echoes.size()==1,"eddy can also receive a handoff from a different move")
 m=fixture(Vector2(520,520))
 action("rush")
 advance(10)
 check(s.consume(s.hero,"rush",Vector2.ZERO) and s.hero.rush_stage==2 and s.echo_charges==0 and s.echoes.size()==1,"rush recast can donate its previous unfinished stage")
 check(s.LIFT_CD<s.RAPID_CD and s.RAPID_CD<s.SECOND_CD and s.SECOND_CD<s.RUSH_CD and s.RUSH_CD<s.BREAK_CD and s.BREAK_CD<s.EDDY_CD,"light, middle and heavy moves use differentiated cooldowns")
 m=fixture(Vector2(610,512))
 m.type="sentry"
 m.wait=0
 m.lock=0
 m.ground=25
 advance(83)
 check(s.hero.hp==s.HERO_MAX_HP-10 and s.trace.is_empty(),"sentry fires a travel-time projectile, not a melee attack")
 m=fixture(Vector2(610,512))
 m.type="sentry"
 m.wait=0
 m.lock=0
 m.ground=25
 advance(49)
 for n in 40:
  s.step(Vector2.DOWN)
 check(s.hero.hp==s.HERO_MAX_HP,"a bolt misses when the player changes floor lanes")
 m=fixture(Vector2(402,516))
 m.type="crusher"
 m.wait=0
 m.lock=0
 m.ground=25
 advance(33)
 check(m.move=="crusher_slam" and s.hero.hp==s.HERO_MAX_HP,"crusher signals the slow ground hit before impact")
 advance(23)
 check(s.hero.hp==s.HERO_MAX_HP-19,"crusher punish applies once in its lane")
 for name in ["outer","warehouse","bell","forge","yard","archive","sluice"]:
  var plate: Texture2D=load("res://assets/rooms/%s.webp"%name)
  check(plate!=null and plate.get_size()==Vector2(1280,720),"unique full-size room plate: "+name)
 for kind in ["sentry","crusher"]:
  for clip in [kind+"_walk",kind+"_attack"]:
   var clips=preload("res://world/solo_motion.gd")
   clips.load_packs()
   check(clips.frames.has(clip) and clips.frames[clip].size()==16,"new enemy uses its own 16-frame atlas: "+clip)
 var motif=preload("res://world/solo_motion.gd")
 for loop in ["run_registered","raider_walk","guard_walk","warden_walk","sentry_walk","crusher_walk"]:
  check_loop_floor(motif,loop)
 check(motif.loop_index(.9999)==15 and motif.loop_index(1.0)==0 and motif.loop_index(2.00001)==0,"runtime gait wraps at exactly one full stride")
 m=fixture(Vector2(1150,565))
 var initialx: float=s.hero.p.x
 var max_step:=0.0
 for n in 85:
  var last: float=s.hero.p.x
  s.step(Vector2.RIGHT)
  max_step=maxf(max_step,s.hero.p.x-last)
 check(max_step<6.2 and s.hero.p.x>initialx+250,"crossing multiple gait seams never teleports the physics root")
 m=fixture(Vector2(990,568))
 var end_x: float=s.hero.p.x
 for n in 60:
  s.step(Vector2(1,.22))
 var last_face: int=s.hero.face
 var flips:=0
 var early_flip:=false
 var max_shift:=0.0
 for n in 26:
  var last: Vector2=s.hero.p
  s.step(Vector2(-1,.22))
  var change: Vector2=s.hero.p-last
  max_shift=maxf(max_shift,change.length())
  if last_face!=s.hero.face:
   flips+=1
   early_flip=early_flip or change.x>.3
  last_face=s.hero.face
 check(flips==1 and not early_flip and max_shift<6.25 and s.hero.p.x>end_x,"left/right reversal follows real velocity, with no position snap")
 var prev_weight: float=s.hero.walk_weight
 for n in 12:
  s.step(Vector2.ZERO)
  check(absf(s.hero.walk_weight-prev_weight)<=.25,"drawn run fades to stationary stance without transition jump")
  prev_weight=s.hero.walk_weight
 check(s.hero.walk_weight==0.0,"true idle after movement stops")
 m=fixture(Vector2(473,512))
 var hud_foe: Fighter=s.add_mob("sentry",Vector2(750,510),150)
 hud_foe.wait=1000
 hud_foe.lock=1000
 check(s.hud_enemy()==m,"enemy UI defaults to nearest rather than an arbitrary array entry")
 hud_foe.hp=102
 s.contact(s.hero,hud_foe,48,3,false,false)
 check(s.hud_enemy()==hud_foe and hud_foe.hp_trail==150 and hud_foe.hp_kick>=5.0,"damaged target gets focus, old health remains as trailing fill and strong impact shakes")
 advance(35)
 check(hud_foe.hp_trail==102 and hud_foe.hp_kick==0.0,"damage trail eases to actual HP after a delay")
 m.type="warden"
 check(s.hud_enemy()==m,"boss remains pinned while a nearby add is hit")
 finger(6,s.HP_ORB,true)
 check(s.stick_id!=6,"health orb is display only, not a hidden joystick spot")
 finger(6,s.HP_ORB,false)
 b=fixture(Vector2(399,512))
 b.type="warden"
 b.start("boss")
 b.age=5
 advance(12)
 action("launch")
 advance(22)
 check(b.poise<Fighter.BREAK_MAX and b.move=="boss" and b.z==0.0,"intact boss pushback is resisted while damage reduces the break gauge")
 b.poise=1
 b.age=8
 s.hero.lift_cd=0
 s.hero.start("")
 action("launch")
 advance(17)
 check(b.is_broken() and b.poise==0 and not b.super_armor() and b.z>0.0,"breaking hit stops boss attacks and launches normally")
 check(s.fx.filter(func(event):return event.kind=="boss_break").size()==1,"breaking hit spawns exactly one distinct visual")
 check(s.audio.has("boss_break") and s.audio.boss_break != s.audio.get("impact_heavy"),"boss break uses a distinct sound asset")
 s.damage_poise(b,99)
 check(s.fx.filter(func(event):return event.kind=="boss_break").size()==1,"hits during break cannot spawn another break visual")
 b.stagger=99
 b.juggle_age=99
 b.z=19.0
 b.vz=0.0
 var prior_poised: int=b.broken_ticks
 s.hero.start("")
 s.hero.lift_cd=0
 action("launch")
 advance(22)
 check(b.is_broken() and b.broken_ticks<prior_poised and b.stagger>99,"during break the boss is not limited by ordinary lift resistance")
 advance(310)
 check(not b.is_broken() and b.poise==Fighter.BREAK_MAX and b.super_armor(),"boss restores its gauge and resistance after the timed opening")
 m=fixture(Vector2(370,512))
 m.start("enemy")
 m.face=-1
 m.age=int(Fighter.Action.enemy[0])-1
 s.hero.start("rapid_thrust")
 s.hero.age=1
 advance(1)
 check(s.hero.hp==s.HERO_MAX_HP-10 and s.hero.move=="hurt" and s.hero.lock>0 and s.hero.speed.x<0,"unarmored attack is interrupted by a visible recoil state")
 advance(30)
 check(s.hero.move=="" and s.hero.lock==0,"the separate hit animation recovers, instead of leaving permanent lock")
 m=fixture(Vector2(350,512))
 m.start("enemy")
 m.face=-1
 m.age=int(Fighter.Action.enemy[0])-1
 s.hero.start("pikeheavy")
 s.hero.age=13
 advance(1)
 check(s.hero.hp==s.HERO_MAX_HP-10 and s.hero.move=="pikeheavy" and s.hero.lock==0 and s.hero.super_armor(),"a committed armored phase still loses HP without losing the attack")
 s.hero.age=3
 check(not s.hero.super_armor(),"early heavy-skill wind-up does not have super armor")
 s.hero.age=27
 check(not s.hero.super_armor(),"armor expires even while the actor is finishing")
 m=fixture(Vector2(444,512))
 m.type="crusher"
 m.start("crusher_slam")
 m.age=30
 action("launch")
 advance(17)
 check(m.move=="crusher_slam" and m.z==0.0 and m.hp<200,"armor on an enemy special resists launch but not damage")
 for spec in [["guard","guard",0],["raider_counter","raider",0],["guard_counter","guard",0],["crusher_slam","crusher",0],["gargoyle_stoop","raider",10]]:
  m=fixture(Vector2(444,512))
  m.type=spec[1]
  m.adventure_art=spec[2]
  var move_id:String=spec[0]
  var window:Vector2i=Fighter.ARMOR_WINDOWS[move_id]
  var attack:Array=Fighter.Action[move_id]
  check(window.y==int(attack[0])+int(attack[1]),move_id+" armor reaches the last active hit without occupying recovery")
  for armor_tick in [window.x-1,window.x,window.y-1,window.y]:
   m.hp=200
   m.lock=0
   m.stagger=0
   m.vz=0.0
   m.z=0.0
   m.start(move_id)
   m.age=armor_tick
   s.hero.start("spear_lift")
   s.hero.age=12
   s.hit(s.hero,m)
   var protected:bool=armor_tick>=window.x and armor_tick<window.y
   check(m.hp<200 and (m.move==move_id)==protected and (m.z==0.0)==protected,move_id+" armor and direct hit agree at tick "+str(armor_tick))
 m=fixture(Vector2(1100,578))
 var dodge_from: float=s.hero.p.x
 s.queue_action("dodge")
 s.step(Vector2.RIGHT)
 check(s.hero.invulnerable(),"dodge is invulnerable from first step")
 for n in range(20):
  s.step(Vector2.RIGHT)
 check(s.hero.p.x-dodge_from>269 and not s.hero.invulnerable() and s.hero.move=="dodge","ground dodge travels 278 logical pixels and has a punishable recovery")
 b=fixture(Vector2(590,511))
 b.type="warden"
 check(s.warden_intent(b,Vector2(-305,0))=="warden_charge" and s.warden_intent(b,Vector2(-120,66))=="warden_stomp","boss responds differently to lane distance and side position")
 b.start("warden_stomp")
 b.age=38
 s.hero.p=b.p-Vector2(135,39)
 check(b.intersects(s.hero),"stomp checks both sides of the boss")
 s.hero.z=62.0
 check(not b.intersects(s.hero),"radial stomp can be jumped")
 m=fixture(Vector2(740,425))
 s.hero.face=1
 check(s.hero.ult_cd==0,"ultimate is ready at the start without charging")
 action("ult")
 advance(155)
 check(m.hp==200,"ritual respects ellipse depth, not the bounding rectangle")
 m=fixture(Vector2(750,512))
 action("jump")
 advance(7)
 action("dodge")
 check(s.hero.air_dodge_used and s.hero.move=="dodge","player can air dash once per jump")
 s.hero.dodge_cd=0
 s.hero.start("")
 check(not s.consume(s.hero,"dodge",Vector2.RIGHT),"air dash may not repeat before landing")
 var template=preload("res://world/solo_motion.gd")
 for walk in ["raider_walk","guard_walk","warden_walk"]:
  check(template.clip_frame(walk,0)!=null and template.clip_frame(walk,7)!=null,"each enemy has a separate walk atlas: "+walk)
 var borders={"thrust":17,"sweep":17,"plunge":23,"guard_attack":16,"raider_attack":16,"crusher_attack":16,"sentry_attack":16,"warden_attack":16,"warden_walk":16,"warden_portrait":1}
 for key in borders:
  var sampled: Variant=template.armor_contours(key,int(borders[key])-1)
  check(sampled!=null and not sampled.is_empty() and sampled[0][0]==sampled[0][-1],"super armor has actual closed silhouette curves at every clip tail: "+key)
 for icon in range(10):
  check(template.clip_frame("skills",icon)!=null,"skill icon "+str(icon))
 for enemy_kind in ["raider","guard","warden"]:
  for clip in [enemy_kind+"_walk",enemy_kind+"_attack"]:
   check(template.frames.get(clip,[]).size()==16,"each enemy motion has sixteen texture cells: "+clip)
 for attack in ["enemy","guard","boss","sweep","warden_charge","warden_stomp","raider_counter","guard_counter","warden_counter"]:
  var shape: Array=Fighter.Action[attack]
  var indices: Dictionary={}
  for t in shape[2]:
   indices[template.sampled_frame(16,t,shape[0],shape[1],shape[2])]=true
  check(indices.size()==16,"enemy attack displays all 16 frames: "+attack)
 for field_kind in ["eddy","ritual"]:
  var last: int=-1
  var increasing:=true
  var frames_seen: Dictionary={}
  for t in range(96 if field_kind=="eddy" else 153):
   var index:=template.field_frame(field_kind,t)
   increasing=increasing and index>=last
   last=index
   frames_seen[index]=true
  check(increasing and frames_seen.size()==23 and template.frames.get(field_kind,[]).size()==23,"field effects use all frames once in increasing order: "+field_kind)
 var last_eddy_pose: int=-1
 var eddy_forward:=true
 for t in range(108):
  var pose:=template.pose_index("eddy_cast",t,10,0,108)
  eddy_forward=eddy_forward and pose>=last_eddy_pose
  last_eddy_pose=pose
 check(eddy_forward and last_eddy_pose==22,"eddy caster and transferred copy share a non-repeating body sequence")
 # Both level-one careers can land a whole opening chain on an unarmored target.
 var previous_profile=s.harbor
 var previous_class:int=s.active_class
 for career in [0,1]:
  s.active_class=career
  s.harbor=s.Harbor.new("","",career)
  var expected:=["pike1","pike2","pike3"] if career==0 else ["knight_one","knight_two","knight_three"]
  for species in ["raider","guard"]:
   s.start_adventure("warehouse",44)
   s.mobs.clear()
   s.hero.p=Vector2(350,510)
   s.hero.face=1
   var opponent:Fighter=s.add_mob(species,s.hero.p+Vector2(100,0),2400)
   opponent.face=-1
   opponent.start("guard" if species=="guard" else "enemy")
   var moves:Array=[]
   var peak_guard:=0
   s.touch(6,s.Pad.attack,true)
   for i in 100:
    s.step(Vector2.ZERO)
    peak_guard=maxi(peak_guard,opponent.basic_guard)
    moves=s.trace.filter(func(row):return row.event=="hit" and row.attacker==s.hero.id and row.target==opponent.id).map(func(row):return row.move)
    if moves.size()>=3:break
   s.touch(6,s.Pad.attack,false)
   check(s.harbor.level()==1 and not s.action_unlocked("lift") and moves==expected and peak_guard==0 and opponent.vz>0.0,"level-one chain reaches its launcher before anti-loop: %d / %s"%[career,species])
   # Isolate the pressure rule from spacing and recovery for the next contact.
   s.hero.start(expected[0])
   s.hit(s.hero,opponent)
   check(opponent.basic_guard>0 and s.hero.hp==s.hero.max_hp,"fourth sustained basic contact activates anti-loop: %d / %s"%[career,species])
 s.harbor=previous_profile
 s.active_class=previous_class
 # Dodge can override any lancer skill without donating the canceled move.
 for skill in s.ECHO_MOVES:
  fixture(Vector2(525,512))
  s.hero.start(skill)
  s.hero.age=1
  s.echo_charges=0 if skill=="eddy_cast" else 2
  var stored_charges:int=s.echo_charges
  s.queue_action("launch")
  s.queue_action("dodge")
  s.step(Vector2.RIGHT)
  check(s.hero.move=="dodge" and s.hero.invulnerable() and s.echoes.is_empty() and s.echo_charges==stored_charges,"forced dodge precedes other skills and spends no passive: "+skill)
  check(not s.consume(s.hero,"dodge",Vector2.ZERO),"dodge cooldown still applies: "+skill)
 fixture(Vector2(540,512))
 s.hero.start("pike_dive")
 s.hero.z=50.0
 check(s.consume(s.hero,"dodge",Vector2.RIGHT) and s.hero.air_dodge_used,"one airborne skill cancel uses the existing air limit")
 s.hero.dodge_cd=0
 s.hero.start("pike_dive")
 check(not s.consume(s.hero,"dodge",Vector2.RIGHT),"a second airborne cancel does not bypass the air limit")
 s.hero.air_dodge_used=false
 s.hero.lock=7
 check(not s.consume(s.hero,"dodge",Vector2.RIGHT),"forced dodge does not escape hitstun")
 # Close-range long hold: enemy takes damage but must be able to finish an attack.
 m=fixture(Vector2(345,512))
 m.hp=880
 m.max_hp=880
 m.wait=0
 m.lock=0
 m.ground=25
 s.touch(6,s.Pad.attack,true)
 var protected:=false
 for i in 210:
  s.step(Vector2.ZERO)
  protected=protected or m.basic_guard>0
 s.touch(6,s.Pad.attack,false)
 check(protected and m.hp<880 and s.hero.hp<s.HERO_MAX_HP,"basic attacks alone cannot keep an enemy permanently flinched")
 # Verify the uniform combat rate at the mobile runtime entry point.
 m=fixture(Vector2(1100,530))
 var before: float=s.hero.p.x
 for frame in 120:
  s.advance_combat_clock(Vector2.RIGHT)
 check(s.tick==102 and s.hero.p.x>before+500,"combat sim uses 85% time without degrading physics steps")
 s.phase="title"
 var before_tick: int=s.tick
 for frame in 60:
  s.advance_combat_clock(Vector2.ZERO)
 check(s.tick==before_tick+60,"menus remain at normal speed")
 for sep in [86.0,198.0,365.0,455.0]:
  for delay in [0,20,30]:
   paced_air_route(sep,delay)
 for new_move in ["sky_chase","tide_break"]:
  var shape: Array=Fighter.Action[new_move]
  var seen: Dictionary={}
  var prior: int=-1
  var monotonic:=true
  for t in shape[2]:
   var pose: int=template.pose_index(new_move,t,shape[0],shape[1],shape[2])
   monotonic=monotonic and pose>=prior
   seen[pose]=true
   prior=pose
  check(monotonic and seen.size()>=16 and seen.size()<=24,"new attack has a full nonlooping clip: "+new_move)
 for id in s.Pad:
  for other in s.Pad:
   if id!=other:
    check(s.Pad[id].distance_to(s.Pad[other])>=s.PadR[id]+s.PadR[other],"new thumb buttons leave existing targets clear: "+id+" "+other)
 # The new multiplier applies to every ordinary enemy and elite, but never to the boss or player.
 var prior_waves: Array=[[127,136,192],[149,177,149,160],[231,160,160,220],[254,254,188,180],[251,144,157],[213,149,248],[925,153,190]]
 s.start_run()
 for stage_index in prior_waves.size():
  s.room=stage_index+1
  s.spawn_wave()
  for j in prior_waves[stage_index].size():
   var multiplier:=2.5 if s.mobs[j].type=="warden" else 1.75
   check(s.mobs[j].max_hp==roundi(prior_waves[stage_index][j]*multiplier),"encounter HP increase is exact for room %d actor %d"%[s.room,j])
 # Each contact is aligned with a deliberate key pose, and reaches the matching rest frame.
 for key in ["pikeheavy","spear_lift","pike_dive","tide_break"]:
  var row: Array=Fighter.Action[key]
  check(motion.pose_index(key,row[0],row[0],row[1],row[2])>=10,"contact has fully committed body pose: "+key)
  check(motion.body_pose(key,float(row[2]),row[0],row[1],row[2]).is_zero_approx(),"art settles within the action: "+key)
 check(motion.pose_index("rapid_thrust",24,10,0,43)==17,"third stab reaches the extended key pose")
 # Basic-only holding, no skill or dodge, through the actual rooms.
 s.start_run()
 check(s.hero.hp==200 and s.hero.max_hp==200 and s.mobs[0].max_hp==222,"initial hero HP stays at 200; first mob gets +75%")
 check(s.ULT_CD==1224 and s.ULT_CD>s.EDDY_CD and Fighter.Action.tide_break[7]>Fighter.Action.pikeheavy[7] and Fighter.Action.pikeheavy[7]>Fighter.Action.pike3[7],"damage and cooldown ladder reflects heavy attacks")
 s.touch(6,s.Pad.attack,true)
 var suffered:=false
 for i in 6200:
  if s.phase=="fight":
   var enemy: Fighter=null
   for mob in s.mobs:
    if mob.hp>0 and (enemy==null or s.hero.p.distance_squared_to(mob.p)<s.hero.p.distance_squared_to(enemy.p)):
     enemy=mob
   var movement:=Vector2.ZERO
   if enemy!=null:
    var distance: Vector2=enemy.p-s.hero.p
    movement=Vector2(signf(distance.x) if absf(distance.x)>65 else 0.0,signf(distance.y) if absf(distance.y)>15 else 0.0).limit_length()
   elif s.exit_open:
    movement=Vector2(1.0,clampf((s.EXIT_Y-s.hero.p.y)/37.0,-1.0,1.0)).limit_length()
   var hp: int=s.hero.hp
   s.step(movement)
   suffered=suffered or s.hero.hp<hp
  else:
   break
 s.touch(6,s.Pad.attack,false)
 print("HOLD_ONLY phase=",s.phase," room=",s.room," took_damage=",suffered)
 check(suffered and (s.phase!="won" or s.hero.hp<s.HERO_MAX_HP),"normal hold does not guarantee a no-damage clear")
 # End-to-end automated clear using normal attack/input/state transitions.
 s.start_run()
 var max_room:=1
 var saw_break:=false
 for i in 15000:
  if s.phase=="fight":
   s.autoplay()
   var closest: Fighter=null
   for m2 in s.mobs:
    if m2.hp>0 and (closest==null or s.hero.p.distance_squared_to(m2.p)<s.hero.p.distance_squared_to(closest.p)):
     closest=m2
   var warden: Fighter=null
   for actor in s.mobs:
    if actor.type=="warden" and actor.hp>0:
     warden=actor
     break
   if warden!=null and warden.move in ["boss","sweep","warden_charge","warden_stomp","warden_counter"]:
    var a: Array=Fighter.Action[warden.move]
    var warn: int=int(a[0])-warden.age
    var dx: float=s.hero.p.x-warden.p.x
    var dy: float=s.hero.p.y-warden.p.y
    if warn>=-int(a[1]) and absf(dx)<520.0:
     s.buffer.clear()
     var side:=1.0 if dy>=0.0 else -1.0
     if s.hero.p.y>559.0 or s.hero.p.y<453.0:
      side=-signf(dy) if absf(dy)>25 else (1.0 if s.hero.p.y<500.0 else -1.0)
     var away:=signf(dx) if absf(dx)>10.0 else float(-warden.face)
     if s.hero.p.x<235.0 or s.hero.p.x>1040.0:
      away=1.0 if s.hero.p.x<235.0 else -1.0
     var low: bool=warden.move in ["sweep","warden_stomp"]
     s.input_vec=Vector2(away,side*.85).normalized()
     if low and warn>=7 and warn<=17 and absf(dx)<float(a[3])+45.0 and absf(dy)<float(a[4])+17.0:
      s.queue_action("jump")
     if warn<=9 and warn>=-4 and absf(dx)<float(a[3])+65.0 and absf(dy)<float(a[4])+11.0 and (not low or s.hero.z<55.0):
      if s.hero.move=="" and s.hero.dodge_cd==0:
       s.queue_action("dodge")
   elif closest!=null and closest.move in ["enemy","guard","crusher_slam","raider_counter","guard_counter"]:
    var a: Array=Fighter.Action[closest.move]
    var warn: int=int(a[0])-closest.age
    if warn==8:
     s.queue_action("dodge")
   s.step(s.input_vec)
  else:
   break
  if s.room>max_room:
   print("ROOM_ENTER ",s.room," HP ",s.hero.hp)
  max_room=maxi(max_room,s.room)
  saw_break=saw_break or s.mobs.any(func(mob):return mob.is_broken())
 print("ENCOUNTER phase=",s.phase," room=",max_room," hp=",s.hero.hp," ticks=",s.tick)
 if s.phase!="won":
  print(s.trace.slice(maxi(0,s.trace.size()-12)))
 check(max_room==s.ROOM_NAMES.size() and s.phase=="won","complete all seven encounters through actual combat")
 check(s.mobs[0].max_hp==2313,"final boss gets +150% HP, rounded half up")
 check(saw_break,"full final fight reaches a real break without test-only meter changes")
 s.queue_free()
 await process_frame
 for msg in failures:
  printerr("FAIL: ",msg)
 print("combat checks=",checks," failures=",failures.size())
 quit(1 if failures else 0)
