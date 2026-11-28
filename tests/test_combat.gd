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
 advance(1)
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
 m=fixture(Vector2(467,512))
 action("lift")
 advance(15)
 check(s.hero.manual_stage==1 and s.hero.move!="thrust2","unpressed follow-up never starts")
 action("lift")
 advance(15)
 check(s.hero.manual_stage==2,"second press advances chain")
 action("lift")
 advance(35)
 check(s.hero.manual_left==0 and s.hero.skill_cd>0 and s.trace.any(func(x):return x.move=="thrust3"),"third press finishes and starts cooldown")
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
  check(poses.size()>=4,"distinct in-engine poses: "+move)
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
 advance(53)
 s.touch(7,s.Pad.attack,false)
 check(s.trace.any(func(x):return x.move=="pike3") and not "attack" in s.touch_pad.values(),"mobile attack button repeats while held and releases correctly")
 m=fixture(Vector2(712,480))
 action("rush")
 for i in 22:
  s.step(Vector2.DOWN)
 check(s.hero.p.x>459.0 and s.hero.p.y>548.0 and s.hero.rush_cd>0,"rush travels forward and steers across depth during cast")
 m=fixture(Vector2(475,522))
 action("eddy")
 advance(13)
 check(s.fields.size()==1 and s.hero.move=="eddy_cast","small field has distinct committed cast and remains in play")
 check(not s.consume(s.hero,"rush",Vector2.ZERO),"queued attack cannot skip the startup and recovery")
 action("rush")
 advance(14)
 check(s.hero.move=="tide_dash" and s.fields.size()==1,"buffered follow-up starts before the field fades")
 advance(80)
 check(s.trace.filter(func(x):return x.event=="eddy" and x.target==m.id).size()==3,"field applies one hit per pulse")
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
 # End-to-end automated clear using normal attack/input/state transitions.
 s.start_run()
 var max_room:=1
 for i in 5200:
  if s.phase=="fight":
   s.autoplay()
   var closest: Fighter=null
   for m2 in s.mobs:
    if m2.hp>0 and (closest==null or s.hero.p.distance_squared_to(m2.p)<s.hero.p.distance_squared_to(closest.p)):
     closest=m2
   if closest!=null and closest.move in ["enemy","boss","sweep"]:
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
 check(max_room==3 and s.phase=="won","complete all three encounters through actual combat")
 s.queue_free()
 await process_frame
 for msg in failures:
  printerr("FAIL: ",msg)
 print("combat checks=",checks," failures=",failures.size())
 quit(1 if failures else 0)
