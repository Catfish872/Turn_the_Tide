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
 check(m.hp==181,"one damage application per attack")
 m=fixture(Vector2(347,512))
 m.z=95
 m.vz=0
 action("attack")
 advance(14)
 check(m.hp==200,"ground swing misses elevated target")
 m=fixture(Vector2(345,512))
 action("lift")
 advance(13)
 check(m.hp==176 and m.z>0 and m.vz>0,"launcher raises enemy")
 action("jump")
 advance(7)
 check(s.hero.z>0,"jump cancel from launcher on hit")
 action("attack")
 advance(10)
 check(m.hp==151 and m.z>0,"air follow-up hits elevated enemy")
 action("attack")
 advance(19)
 check(m.hp==151,"one air normal per jump")
 m=fixture(Vector2(347,512))
 action("attack")
 advance(14)
 s.queue_action("attack")
 advance(1)
 check(s.hero.move=="cut2","buffered recovery cancel enters cut2")
 m=fixture(Vector2(347,512))
 s.hero.face=-1
 s.hero.start("cut1")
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
 action("lift")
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
 # Three-actor trust cases: explicit buffered cutover and persistent committed attack.
 m=fixture(Vector2(416,512))
 action("attack")
 advance(13)
 check(m.hp==181,"body edge is hittable at the visible blade tip without closing distance")
 m=fixture(Vector2(416,556))
 action("attack")
 advance(15)
 check(m.hp==200,"wider blade does not collapse separate depth lanes")
 m=fixture(Vector2(452,512))
 action("skill")
 advance(8)
 check(s.waves.size()==2,"support casts two independent wave impacts")
 var cast_at: Vector2=s.waves[1].actor.p
 finger(6,s.SquadPads[1],true)
 finger(6,s.SquadPads[1],false)
 advance(4)
 check(s.active_slot==1 and s.swap_cd>0,"tap support-to-main avatar to switch")
 check(not s.swap_to(2),"global swap cooldown blocks rapid repeat")
 check(s.waves[1].actor.p.is_equal_approx(cast_at),"cast keeps its original world anchor")
 var hp_before:=m.hp
 advance(35)
 check(m.hp<hp_before and s.active_slot==1,"outgoing wave deals damage after incoming control")
 m=fixture(Vector2(418,512))
 check(s.swap_to(1),"switch to spear immediately at combat start")
 action("lift")
 advance(14)
 check(s.hero.manual_stage==1 and s.hero.move!="thrust2","manual chain does not advance without a press")
 action("lift")
 advance(13)
 check(s.hero.manual_stage==2,"second press advances spear chain")
 action("lift")
 advance(28)
 check(s.hero.manual_left==0 and s.hero.skill_cd>0 and s.trace.any(func(x):return x.move=="thrust3"),"third press finishes and starts cooldown")
 m=fixture(Vector2(418,512))
 check(s.swap_to(1),"switch for interrupted combo test")
 advance(39)
 action("lift")
 advance(8)
 check(s.swap_to(2),"switch after a committed manual stage")
 check(s.team[1].manual_left==0 and s.team[1].skill_cd>0,"unpressed spear stages never auto-cast after swap")
 s.hero.hp=77
 action("lift")
 advance(13)
 check(s.hero.hp==99 and s.party_guard>0,"healer restores shared health and activates protection")
 m=fixture(Vector2(418,512))
 s.hero.hp=90
 s.hero.handoff=100
 s.hero.inv=4
 check(s.swap_to(2) and s.hero.hp==115 and s.team[0].handoff==0 and s.hero.inv==4,"enhanced healer entry heals, consumes charge, and preserves invulnerability timing")
 m=fixture(Vector2(423,512))
 s.hero.energy=100
 action("ult")
 advance(10)
 check(s.waves.size()==3 and s.banner_kind=="ult","ultimate has a three-phase presentation")
 advance(8)
 check(s.swap_to(1) and s.waves.size()>=2,"main can enter during support ultimate")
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
