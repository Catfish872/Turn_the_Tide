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
 check(m.hp==177,"one damage application per attack")
 m=fixture(Vector2(347,512))
 m.z=145
 m.vz=0
 action("attack")
 advance(14)
 check(m.hp==200,"ground swing misses elevated target")
 m=fixture(Vector2(345,512))
 action("launch")
 advance(15)
 check(m.hp==175 and m.z>0 and m.vz>0,"launcher raises enemy")
 action("jump")
 advance(7)
 check(s.hero.z>0,"jump cancel from launcher on hit")
 action("attack")
 advance(10)
 check(m.hp==147 and m.z>0,"air follow-up hits elevated enemy")
 action("attack")
 advance(19)
 check(m.hp==147,"one air normal per jump")
 m=fixture(Vector2(347,512))
 action("attack")
 advance(14)
 s.queue_action("attack")
 advance(6)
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
 check(s.hero.hp==140,"jump clears low sweep")
 b=fixture(Vector2(347,512))
 b.type="warden"
 b.face=-1
 b.start("sweep")
 b.age=47
 advance(18)
 check(s.hero.hp==113,"low sweep hits grounded target")
 b=fixture(Vector2(346,512))
 b.type="warden"
 b.face=-1
 b.start("boss")
 b.age=31
 action("dodge")
 advance(10)
 check(s.hero.hp==140,"dodge evades before impact")
 b=fixture(Vector2(345,512))
 b.type="warden"
 b.start("boss")
 action("launch")
 advance(16)
 check(b.z==0 and b.move=="boss","armored boss is not launched")
 s.phase="title"
 finger(0,Vector2(630,512),true)
 finger(0,Vector2(630,512),false)
 check(s.phase=="fight","title works by touch")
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
 check(m.hp==177,"normal hits spear-tip enemy without contact")
 m=fixture(Vector2(481,558))
 action("attack")
 advance(19)
 check(m.hp==200,"normal misses a different depth lane")
 m=fixture(Vector2(586,570))
 action("skill")
 advance(29)
 check(m.hp==156,"wide sweep reaches the wider depth lane")
 m=fixture(Vector2(550,531))
 action("lift")
 advance(94)
 var thrust_hits: Array=s.trace.filter(func(ev):return ev.event=="hit" and ev.move=="rapid_thrust")
 check(thrust_hits.size()==3 and m.hp==118,"one press performs all three wide hits, once per target per stage")
 check(s.trace.filter(func(ev):return ev.event=="move" and ev.move=="rapid_thrust").size()==1,"all three strokes share one cast and one cooldown")
 if thrust_hits.size()==3:
  check(thrust_hits.map(func(ev):return ev.pulse)==[0,1,2] and int(thrust_hits[2].tick)-int(thrust_hits[0].tick)<=18,"three hits occur distinctly and rapidly in under 0.3s")
 m=fixture(Vector2(696,548))
 action("launch")
 advance(17)
 check(m.hp==175 and m.z>0,"doubled launcher reaches a target outside the old footprint")
 m=fixture(Vector2(178,512))
 s.hero.face=1
 action("lift")
 check(s.hero.face==-1 and s.hero.aim_id==m.id,"neutral aim turns toward nearby target")
 m=fixture(Vector2(178,512))
 s.hero.face=-1
 s.queue_action("lift")
 s.step(Vector2.RIGHT)
 check(s.hero.face==1 and s.hero.aim_id==-1,"explicit direction wins over target behind player")
 m=fixture(Vector2(772,582))
 s.hero.energy=100
 action("ult")
 advance(18)
 check(m.hp==200,"ultimate anticipation does not hit")
 advance(39)
 check(m.hp<200 and s.hero.energy==0 and s.fields.size()==1,"ultimate's early pulse deals damage without self-recharge")
 var at: Vector2=s.hero.p
 for i in 16:
  s.step(Vector2.LEFT)
 check(s.hero.p.x<at.x-20 and s.fields.size()==1,"movement resumes before full ritual ends")
 advance(120)
 check(m.hp==95 and s.fields.is_empty(),"four sustain strikes and one final blow resolve once per target")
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
 check(s.hero.move=="tide_dash" and s.fields[0]==field and field.detached,"successful ability leaves a single live afterimage")
 advance(110)
 check(s.trace.filter(func(x):return x.event=="eddy" and x.target==m.id).size()==4 and field.center==frozen,"afterimage keeps original location and completes only remaining pulses")
 b=fixture(Vector2(399,512))
 b.type="warden"
 b.start("boss")
 b.age=5
 advance(12)
 action("launch")
 advance(13)
 var resistance: int=b.boss_resist
 check(resistance>0 and b.move=="boss" and b.z==0,"boss can flinch without resetting its move or being launched")
 var locked: int=b.boss_stun
 s.boss_control(b,20)
 check(b.boss_stun==locked,"boss resistance prevents chaining stun")
 m=fixture(Vector2(740,425))
 s.hero.face=1
 s.hero.energy=100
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
 for icon in range(10):
  check(template.clip_frame("skills",icon)!=null,"skill icon "+str(icon))
 for enemy_kind in ["raider","guard","warden"]:
  for clip in [enemy_kind+"_walk",enemy_kind+"_attack"]:
   check(template.frames.get(clip,[]).size()==16,"each enemy motion has sixteen texture cells: "+clip)
 for attack in ["enemy","guard","boss","sweep","raider_counter","guard_counter","warden_counter"]:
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
 check(protected and m.hp<880 and s.hero.hp<140,"basic attacks alone cannot keep an enemy permanently flinched")
 # Basic-only holding, no skill or dodge, through the actual rooms.
 s.start_run()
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
   var hp: int=s.hero.hp
   s.step(movement)
   suffered=suffered or s.hero.hp<hp
  elif s.phase=="reward":
   s.card(0)
  elif s.phase=="gate":
   s.confirm()
  else:
   break
 s.touch(6,s.Pad.attack,false)
 print("HOLD_ONLY phase=",s.phase," room=",s.room," took_damage=",suffered)
 check(suffered and (s.phase!="won" or s.hero.hp<140),"normal hold does not guarantee a no-damage clear")
 # End-to-end automated clear using normal attack/input/state transitions.
 s.start_run()
 var max_room:=1
 for i in 7700:
  if s.phase=="fight":
   s.autoplay()
   var closest: Fighter=null
   for m2 in s.mobs:
    if m2.hp>0 and (closest==null or s.hero.p.distance_squared_to(m2.p)<s.hero.p.distance_squared_to(closest.p)):
     closest=m2
   if closest!=null and closest.move in ["enemy","boss","sweep","raider_counter","guard_counter","warden_counter"]:
    var a: Array=Fighter.Action[closest.move]
    if closest.age==a[0]-13 and closest.move=="sweep":
     s.queue_action("jump")
    if closest.age==a[0]-8 and closest.move!="sweep":
     s.queue_action("dodge")
   s.step(s.input_vec)
  elif s.phase=="reward":
   finger(1,Vector2(351,403),true)
  elif s.phase=="gate":
   finger(1,Vector2(620,511),true)
  else:
   break
  max_room=maxi(max_room,s.room)
 print("ENCOUNTER phase=",s.phase," room=",max_room," hp=",s.hero.hp," ticks=",s.tick)
 check(max_room==5 and s.phase=="won","complete all five encounters through actual combat")
 s.queue_free()
 await process_frame
 for msg in failures:
  printerr("FAIL: ",msg)
 print("combat checks=",checks," failures=",failures.size())
 quit(1 if failures else 0)
