extends SceneTree
const Stage=preload("res://world/stage.gd")
const Motion=preload("res://world/solo_motion.gd")

func _initialize()->void:
 call_deferred("capture")

func capture()->void:
 root.size=Vector2i(1280,720)
 root.borderless=true
 var s=Stage.new()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process(false)
 var directory:=OS.get_environment("KAI_MOTION_CAPTURE_DIR")
 if directory.is_empty():
  directory=ProjectSettings.globalize_path("res://build/locomotion")
 assert(DirAccess.make_dir_recursive_absolute(directory)==OK)
 for face in [1,-1]:
  s.start_run()
  s.muted=true
  s.mobs.clear()
  s.hero.p=Vector2(200 if face==1 else 1080,512)
  s.hero.face=face
  s.hero.snapshot()
  var facing:="right" if face==1 else "left"
  for i in 145:
   # Idle, four launch exposures, at least two continuous wraps, then brake.
   var command:=Vector2(face,0.0) if i>=5 and i<130 else Vector2.ZERO
   if i==139:
    s.begin_player("pikeheavy",Vector2(face,0.0))
   s.step(command)
   s.render_fraction=1.0
   s.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   if i%2==0:
    var img:=root.get_texture().get_image()
    var cropped:=img.get_region(Rect2i(clampi(roundi(s.hero.p.x)-190,0,900),267,380,331))
    assert(cropped.save_png(directory.path_join("%s-%03d.png"%[facing,i]))==OK)
 print("FULL_BODY_CAPTURE PASS")
 quit(0)
