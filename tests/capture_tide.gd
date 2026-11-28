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
 arena(Vector2(332,523),[Vector2(598,520),Vector2(726,541),Vector2(858,495)],true)
 await row(10)
 await row(49,Vector2.ZERO,"lift")
 arena(Vector2(361,514),[Vector2(422,514),Vector2(810,551)],false)
 s.mobs[0].hp=840
 s.mobs[0].max_hp=840
 s.mobs[0].wait=0
 s.mobs[0].ground=24
 s.held_attack_key=true
 await row(110)
 s.held_attack_key=false
 arena(Vector2(369,523),[Vector2(545,543),Vector2(649,515),Vector2(814,507)],true)
 s.room=4
 await row(43,Vector2.ZERO,"eddy")
 await row(72,Vector2(-1,0),"skill")
 arena(Vector2(373,514),[Vector2(561,497),Vector2(664,544),Vector2(771,520)],true)
 s.room=s.ROOM_NAMES.size()
 s.mobs[0].type="warden"
 s.hero.ult_cd=0
 await row(54,Vector2.ZERO,"ult")
 await row(63,Vector2(-.7,1))
 await row(67,Vector2.ZERO)
 print("TIDE_FRAMES ",frame)
 quit(0)
