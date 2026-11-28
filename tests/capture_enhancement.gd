extends SceneTree
const Stage=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")

func _initialize()->void:call_deferred("run")

func run()->void:
 var path:=OS.get_environment("TIDE_CAPTURE_DIR")
 if path.is_empty():quit(1);return
 DirAccess.make_dir_recursive_absolute(path)
 var s=Stage.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process(false)
 s.muted=true
 s.enter_harbor()
 s.harbor=P.new("")
 var state:Dictionary=s.harbor.state.duplicate(true)
 state.gold=1280
 assert(s.harbor.commit(state))
 for k in ["dock_spear","watch_coat","dock_boots","brass_ring"]:s.harbor.buy(k)
 var m=s.HarborMenu
 s.hero.p=m.station_position(2,0)
 m.interact(s,2)
 m.touch_town(s,m.ENHANCEMENTS.get_center())
 for label in ["early","late"]:
  if label=="late":
   state=s.harbor.state.duplicate(true)
   state.xp=P.Catalog.xp_floor(50)
   state.gold=8850
   state.forge.weapon=10
   assert(s.harbor.commit(state))
   s.harbor.buy("veteran_spear")
  s.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(path+"/"+label+".png")==OK)
 s.free()
 quit()
