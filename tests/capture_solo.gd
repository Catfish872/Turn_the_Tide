extends SceneTree
## Deterministic in-engine recording; advances the real input/combat simulation.
const Scene=preload("res://main.tscn")
var stage
var frame:=0
var output_dir:=OS.get_environment("KAI_CAPTURE_DIR")
func _initialize()->void:
 call_deferred("run")

func snapshot()->void:
 stage.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var view:=root.get_texture().get_image()
 var err:=view.save_jpg(output_dir+"/frame-%04d.jpg"%frame,.88)
 assert(err==OK)
 frame+=1

func play(ticks: int,motion: Vector2=Vector2.ZERO, action: String="")->void:
 if not action.is_empty():
  stage.queue_action(action)
 for index in ticks:
  stage.input_vec=motion
  stage.step(motion)
  if index%2==0:
   await snapshot()

func arena(positions: Array, at: Vector2)->void:
 stage.start_run()
 stage.mobs.clear()
 stage.hero.p=at
 for i in positions.size():
  var enemy=stage.add_mob("guard" if i%2==0 else "raider",positions[i],170)
  enemy.wait=9999
  enemy.lock=9999

func run()->void:
 assert(not output_dir.is_empty())
 assert(DirAccess.make_dir_recursive_absolute(output_dir)==OK)
 stage=Scene.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.set_process_input(false)
 arena([Vector2(697,515),Vector2(739,547),Vector2(914,484)],Vector2(357,518))
 await play(44,Vector2.RIGHT)
 await play(17,Vector2.ZERO,"attack")
 await play(22,Vector2.ZERO,"attack")
 await play(35,Vector2.ZERO,"attack")
 await play(35,Vector2.ZERO,"skill")
 arena([Vector2(667,516),Vector2(747,509),Vector2(855,526)],Vector2(418,516))
 await play(11)
 await play(19,Vector2.ZERO,"lift")
 await play(21,Vector2.ZERO,"lift")
 await play(46,Vector2.ZERO,"lift")
 arena([Vector2(581,516),Vector2(786,545)],Vector2(407,516))
 await play(17,Vector2.ZERO,"launch")
 await play(10,Vector2.ZERO,"jump")
 await play(25,Vector2.ZERO,"attack")
 await play(33,Vector2.ZERO,"skill")
 arena([Vector2(664,527),Vector2(779,573),Vector2(867,480)],Vector2(405,522))
 stage.hero.energy=100
 await play(12)
 await play(72,Vector2.ZERO,"ult")
 print("SOLO_CAPTURE ",frame)
 stage.queue_free()
 await process_frame
 quit()
