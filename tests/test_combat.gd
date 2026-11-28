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
func run()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process_input(false)
 check(s._ready_done,"first boot")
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
 advance(18)
 check(m.hp==96 and s.hero.energy==0,"ultimate hurts in wide front range, no self-recharge")
 m=fixture(Vector2(260,512))
 s.hero.face=1
 s.hero.start("pike_ult")
 advance(55)
 check(m.hp==200,"ultimate does not hit behind the spear")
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
