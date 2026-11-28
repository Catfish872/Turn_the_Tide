extends SceneTree
const Stage=preload("res://main.tscn")
const Progress=preload("res://world/harbor_progress.gd")
const Nav=preload("res://world/town_navigation.gd")
var s
func _initialize()->void:call_deferred("capture")
func shot(name:String)->void:
 s.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 get_root().get_texture().get_image().save_png("res://build/town-validation/"+name+".png")
func capture()->void:
 s=Stage.instantiate()
 root.add_child(s)
 s.harbor=Progress.new("")
 var state:Dictionary=s.harbor.state.duplicate(true)
 state.xp=Progress.Catalog.xp_floor(50)
 for route in Progress.ROUTES:state.clears[route]=1
 s.harbor.commit(state)
 for region in range(7):
  Nav.travel(s,region)
  await shot("town-%d"%region)
 s.harbor_tab=5
 await shot("world-map")
 s.harbor_tab=4
 await shot("regional-gate")
 s.harbor_tab=0
 await shot("commission")
 print("TOWN_CAPTURE_COMPLETE 10 actual stage images")
 s.queue_free()
 await process_frame
 quit()
