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
 game.start_character_trial()
 game.mobs.clear()
 game.spawn_mob("crusher",Vector2(1120,621),4000)
 game.mobs[0].wait=1200
 await segment(62,Vector2.RIGHT)
 await segment(17,Vector2.ZERO)
 await segment(35,Vector2.LEFT)
 await segment(16,Vector2.ZERO)
 game.start_run()
 game.hero.p=Vector2(483,514)
 game.mobs.clear()
 game.spawn_mob("guard",Vector2(590,514),3000)
 game.spawn_mob("crusher",Vector2(726,558),2500)
 game.spawn_mob("raider",Vector2(712,448),1500)
 game.mobs[0].start("guard")
 game.mobs[0].age=13
 game.mobs[1].wait=1200
 game.mobs[2].wait=1200
 await segment(17,Vector2.ZERO)
 game.queue_action("dodge")
 await segment(17,Vector2.ZERO)
 game.queue_action("dodge")
 await segment(47,Vector2.ZERO)
 game.leave_character_trial()
 await shot("returned")
 game.free()
 quit()
