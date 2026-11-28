extends SceneTree
const Main=preload("res://main.tscn")
const Regional=preload("res://world/regional_abyss.gd")
const Progress=preload("res://world/harbor_progress.gd")
var scene
var output:=""
var frame:=0

func _initialize()->void:call_deferred("run")

func save_image(filename:String)->void:
 scene.room_plates.poll()
 scene.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 img.resize(960,540,Image.INTERPOLATE_LANCZOS)
 assert(img.save_png(output+"/"+filename+".png")==OK)

func seed_for(group:int)->int:
 for n in 300:
  if Regional.group_for(n)==group:return n
 return -1

func run()->void:
 output=OS.get_environment("TIDE_CAPTURE_DIR")
 if output.is_empty():quit(2);return
 DirAccess.make_dir_recursive_absolute(output)
 scene=Main.instantiate()
 root.add_child(scene)
 scene.set_physics_process(false)
 scene.set_process(false)
 scene.muted=true
 scene.render_fraction=1.0
 for group in [1,2]:
  scene.harbor=Progress.new("")
  scene.journey_seed=seed_for(group)
  scene.journey_rooms=[1,13,2]
  scene.start_run("warehouse",0,1,2)
  scene.room=2
  scene.spawn_wave()
  scene.hero.p=Vector2(349,519)
  scene.mobs[0].p=Vector2(632,518)
  scene.mobs[1].p=Vector2(805,571)
  for actor in scene.mobs:
   actor.wait=300
   actor.snapshot()
  scene.hero.snapshot()
  for i in range(12):
   scene.room_plates.poll()
   await process_frame
   await RenderingServer.frame_post_draw
  for age in 83:
   var boss=scene.mobs[0]
   var escort=scene.mobs[1]
   if age==0:
    boss.face=-1
    boss.start("abyss_maul" if group==1 else "abyss_glass_cross")
    escort.face=-1
    escort.start("abyss_cinder_claw" if group==1 else "abyss_shard_lunge")
   boss.age=age
   escort.age=mini(age,escort.total()-1)
   boss.snapshot()
   escort.snapshot()
   if age==43:await save_image("abyss-"+str(group))
   if age%2==0:
    await save_image("%04d"%frame)
    frame+=1
 scene.free()
 quit()
