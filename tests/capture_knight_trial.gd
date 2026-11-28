extends SceneTree

const Scene=preload("res://main.tscn")
var game
var folder: String
var file_index:=0

func _initialize()->void:
 call_deferred("run")

func shot(name:String)->void:
 game.room_plates.poll()
 game.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 image.resize(960,540,Image.INTERPOLATE_LANCZOS)
 image.save_png(folder+"/"+name+".png")

func segment(ticks:int,motion:Vector2)->void:
 for i in ticks:
  game.step(motion)
  if i%2==0:
   await shot("%04d"%file_index)
   file_index+=1

func run()->void:
 folder=OS.get_environment("TIDE_CAPTURE_DIR")
 if folder.is_empty():quit(2);return
 DirAccess.make_dir_recursive_absolute(folder)
 game=Scene.instantiate()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 game.render_fraction=1.0
 game.muted=true
 game.confirm()
 game.open_creation()
 await shot("creation")
 for i in 18:
  await shot("%04d"%file_index);file_index+=1
 game.start_character_trial()
 game.mobs.clear()
 game.spawn_mob("crusher",Vector2(1120,621),4000)
 game.mobs[0].wait=1200
 await segment(91,Vector2.RIGHT)
 await segment(16,Vector2.ZERO)
 game.start_run()
 game.hero.p=Vector2(385,513)
 game.mobs.clear()
 game.spawn_mob("guard",Vector2(700,518),1100)
 game.spawn_mob("raider",Vector2(814,488),1100)
 game.spawn_mob("crusher",Vector2(1040,520),1350)
 for m in game.mobs:m.wait=1200;m.lock=0
 game.mobs[0].start("guard")
 game.mobs[0].age=1
 await segment(16,Vector2.RIGHT)
 game.queue_action("launch")
 await segment(27,Vector2.RIGHT)
 game.queue_action("lift")
 await segment(31,Vector2.ZERO)
 game.queue_action("skill")
 await segment(56,Vector2.ZERO)
 await shot("combat")
 # Use repositioning only between rehearsed encounters, never during an action.
 game.start_run()
 game.hero.p=Vector2(483,514)
 game.mobs.clear()
 game.spawn_mob("guard",Vector2(590,514),3000)
 game.spawn_mob("crusher",Vector2(811,535),2500)
 game.mobs[0].start("guard")
 game.mobs[0].age=13
 game.mobs[1].wait=1200
 await segment(17,Vector2.ZERO)
 game.queue_action("dodge")
 await segment(17,Vector2.ZERO)
 game.queue_action("dodge")
 await segment(34,Vector2.ZERO)
 game.queue_action("ult")
 await segment(86,Vector2.ZERO)
 game.leave_character_trial()
 await shot("returned")
 game.free()
 quit()
