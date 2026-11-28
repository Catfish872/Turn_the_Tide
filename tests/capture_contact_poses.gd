extends SceneTree
const Level=preload("res://main.tscn")
const Fighter=preload("res://world/fighter.gd")
var s
var target: Fighter
var t:=0
var part:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 scenario(0)
 physics_frame.connect(sample)
func scenario(which: int)->void:
 part=which
 t=0
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(430,514)
 s.hero.snapshot()
 target=s.add_mob("guard",Vector2(663,514),444)
 target.wait=800
 target.lock=800
func tap(key: String)->void:
 s.touch(8,s.Pad[key],true)
 s.touch(8,s.Pad[key],false)
func sample()->void:
 t+=1
 if part==0:
  if t==30:
   tap("skill")
  if t==120:
   assert(target.hp==388)
   scenario(1)
 elif part==1:
  if t==30:
   tap("lift")
  if t==125:
   assert(s.trace.filter(func(r):return r.event=="hit" and r.move=="rapid_thrust").size()==3)
   scenario(2)
 else:
  if t==30:
   tap("launch")
  if t==107:
   assert(s.trace.any(func(r):return r.event=="hit" and r.move=="spear_lift"))
   print("heavy contact, three thrusts and launcher recorded")
   quit()
