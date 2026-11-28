extends SceneTree
const Level=preload("res://main.tscn")
const F=preload("res://world/fighter.gd")
const Motion=preload("res://world/solo_motion.gd")
var failures:=0
var checks:=0
func _initialize()->void:
 call_deferred("run")
func check(value: bool,label: String)->void:
 checks+=1
 if not value:
  failures+=1
  printerr("FAIL: ",label)
func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 var spec: Array=F.Action.abyss_lance
 var seen: Dictionary={}
 var prior: int=-1
 for t in range(int(spec[2])):
  var pose:=Motion.abyss_lance_pose(float(t))
  check(pose>=prior and pose<=20,"unique forward motion at %d"%t)
  seen[pose]=true
  prior=pose
 assert(seen.size()==21)
 check(Motion.abyss_lance_pose(spec[0]-1)==10 and Motion.abyss_lance_pose(spec[0])==11,"full spear extension matches first active hit")
 Motion.load_packs()
 var tex:Texture2D=Motion.clip_frame("abyss_lance",11)
 check(tex!=null and tex.get_size()==Vector2(384,256),"committed sprite frame imports at full size")
 var boss:=F.new(4,"warden",Vector2(768,500),1600)
 boss.start("abyss_lance")
 boss.face=-1
 var player:=F.new(0,"hero",Vector2(768-spec[3],500),200)
 boss.age=41
 check(not boss.live(),"windup does not hit")
 boss.age=42
 check(boss.live() and boss.intersects(player),"active tip reaches exact shown distance")
 player.p.y=500.0+spec[4]+1.0
 check(not boss.intersects(player),"one unit outside paper lane avoids hit")
 player.p=Vector2(786,500)
 check(not boss.intersects(player),"behind the boss is safe")
 boss.age=49
 check(not boss.live(),"fading effect does not create extra hits")
 s.queue_free()
 await process_frame
 print("ABYSS ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
