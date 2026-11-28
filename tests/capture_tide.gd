extends SceneTree
const Level=preload("res://main.tscn")
var s
var frame:=0
var output:=OS.get_environment("KAI_CAPTURE_DIR")
func _initialize()->void:
 call_deferred("run")
func row(ticks: int,motion:=Vector2.ZERO,action: String="")->void:
 if not action.is_empty():
  s.queue_action(action)
 for n in ticks:
  s.input_vec=motion
  s.step(motion)
  if n%2==0:
   s.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_jpg(output+"/frame-%04d.jpg"%frame,.88)==OK)
   frame+=1
func arena(pos: Vector2, others: Array, frozen: bool)->void:
 s.start_run()
 s.mobs.clear()
 s.hero.p=pos
 s.hero.snapshot()
 for i in others.size():
  var h=s.add_mob(["raider","guard","warden"][i%3],others[i],310)
  if frozen:
   h.lock=1200
   h.wait=1200
  else:
   h.wait=120
func run()->void:
 assert(DirAccess.make_dir_recursive_absolute(output)==OK)
 s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process_input(false)
 s.muted=true
 arena(Vector2(308,530),[Vector2(725,480),Vector2(850,556),Vector2(950,514)],false)
 await row(19,Vector2(1,-.22))
 await row(14,Vector2(.75,1))
 await row(19,Vector2.ZERO)
 await row(28,Vector2(.9,-.33),"rush")
 await row(14,Vector2(0,1))
 await row(38,Vector2(-.30,-.58),"skill")
 arena(Vector2(372,520),[Vector2(531,528),Vector2(652,550),Vector2(810,497)],true)
 await row(23,Vector2.ZERO,"eddy")
 s.held_attack_key=true
 await row(69,Vector2.ZERO)
 s.held_attack_key=false
 await row(18,Vector2(1,0))
 arena(Vector2(373,514),[Vector2(561,497),Vector2(664,544),Vector2(771,520)],true)
 s.hero.energy=100
 await row(53,Vector2.ZERO,"ult")
 await row(62,Vector2(-.7,1))
 await row(67,Vector2.ZERO)
 print("TIDE_FRAMES ",frame)
 quit(0)
