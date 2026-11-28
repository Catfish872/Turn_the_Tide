extends SceneTree
const Level=preload("res://main.tscn")
const Fighter=preload("res://world/fighter.gd")
var s
var enemy
var segment:=0
var t:=0
var demonstrated:=false
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 scenario(0)
 physics_frame.connect(sample)

func scenario(which: int)->void:
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(365,510)
 s.hero.snapshot()
 segment=which
 t=0
 if which<2:
  enemy=s.add_mob("guard" if which==1 else "raider",Vector2(444,510),300)
 else:
  s.room=7
  enemy=s.add_mob("warden",Vector2(748,510),s.WARDEN_HP)
 enemy.lock=4000
 enemy.wait=4000

func tap(key: String)->void:
 s.touch(8,s.Pad[key],true)
 s.touch(8,s.Pad[key],false)

func steer(direction: Vector2)->void:
 var base:=Vector2(125,590)
 if s.stick_id!=4:
  s.touch(4,base,true)
 s.steer(base+direction*72.0)

func release_stick()->void:
 s.touch(4,Vector2(125,590),false)

func sample()->void:
 t+=1
 if segment==0:
  if t==24:
   tap("lift")
   enemy.face=-1
   enemy.start("enemy")
   enemy.age=30
  if t==58:
   assert(s.hero.hp==s.HERO_MAX_HP-10)
  if t==120:
   scenario(1)
 elif segment==1:
  if t==19:
   tap("skill")
  if s.hero.move=="pikeheavy" and s.hero.age==13:
   enemy.face=-1
   enemy.start("guard")
   enemy.age=41
  if t==48:
   assert(s.hero.hp<s.HERO_MAX_HP and not s.trace.any(func(ev):return ev.event=="move" and ev.move=="hurt"))
  if t==91:
   steer(Vector2(1.0,-.12).normalized())
   tap("dodge")
  if t==108:
   release_stick()
  if t==150:
   scenario(2)
 elif segment==2:
  if t==18:
   enemy.face=-1
   enemy.start("warden_charge")
  if t==43:
   steer(Vector2.DOWN)
   tap("dodge")
  if t==68:
   release_stick()
  if t==112:
   s.hero.p=Vector2(376,504)
   s.hero.snapshot()
   enemy.p=Vector2(560,504)
   enemy.snapshot()
   enemy.poise=17
   enemy.start("warden_stomp")
   enemy.age=3
   tap("launch")
  if enemy.is_broken() and not demonstrated:
   demonstrated=true
   tap("chase")
  if t==198:
   tap("ult")
  if t==280:
   assert(demonstrated and enemy.is_broken())
   print("hurt recoil, super armor, evade, charge and boss break recorded")
   quit()
