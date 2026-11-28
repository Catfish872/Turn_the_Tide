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
 s.mobs.clear()
 for i in 120:
  var command:=Vector2.RIGHT if i<61 else (Vector2.LEFT if i<85 else Vector2.ZERO)
  if i==92:
   s.begin_player("pikeheavy",Vector2.RIGHT)
  s.step(command)
  s.render_fraction=1.0
  s.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  if i%4==0:
   var img:=root.get_texture().get_image()
   var cropped:=img.get_region(Rect2i(clampi(roundi(s.hero.p.x)-230,0,820),254,460,303))
   assert(cropped.save_png("res://build/locomotion/frame-%03d.png"%i)==OK)
 print("FULL_BODY_CAPTURE PASS")
 quit(0)
