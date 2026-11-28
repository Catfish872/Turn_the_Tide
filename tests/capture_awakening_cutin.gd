extends SceneTree
const Stage=preload("res://world/stage.gd")
func _initialize()->void:
 call_deferred("capture")
func capture()->void:
 root.size=Vector2i(1280,720)
 root.borderless=true
 var s=Stage.new()
 root.add_child(s)
 s.set_physics_process(false)
 s.start_run()
 s.muted=true
 assert(s.consume(s.hero,"ult",Vector2.RIGHT))
 for i in 32:
  s.step(Vector2.ZERO)
  s.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  if i in [8,17,30]:
   assert(root.get_texture().get_image().save_png("res://build/feedback/awakening-%02d.png"%i)==OK)
 print("AWAKENING_CAPTURE PASS")
 quit()
