extends SceneTree
const Stage=preload("res://main.tscn")
const Progress=preload("res://world/harbor_progress.gd")
const Nav=preload("res://world/town_navigation.gd")
const Menu=preload("res://world/harbor_menu.gd")
var s
func _initialize()->void:call_deferred("capture")
func shot(name:String)->void:
 s.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 get_root().get_texture().get_image().save_png("res://build/town-v014/"+name+".png")
func capture()->void:
 s=Stage.instantiate()
 root.add_child(s)
 s.harbor=Progress.new("")
 var state:Dictionary=s.harbor.state.duplicate(true)
 state.xp=Progress.Catalog.xp_floor(50)
 for route in Progress.ROUTES:state.clears[route]=1
 var locked:Dictionary=s.harbor.state.duplicate(true)
 locked.xp=Progress.Catalog.xp_floor(5)
 s.harbor.commit(locked)
 s.enter_harbor()
 s.hero.p=Nav.travel_position(s.harbor_region)+Vector2(0,31)
 await shot("near-travel-sign")
 Menu.interact(s)
 await shot("world-map-locked")
 state.abyssTickets={"0":1}
 s.harbor.commit(state)
 for region in range(7):
  Nav.travel(s,region)
  await shot("town-%d"%region)
 s.hero.p=Nav.travel_position(s.harbor_region)
 Menu.interact(s)
 await shot("world-map")
 Nav.travel(s,1)
 s.hero.p=Menu.station_position(3,s.harbor_region)+Vector2(30,21)
 await shot("near-forest-gate")
 Menu.interact(s)
 await shot("gate-forest")
 Nav.travel(s,0)
 s.hero.p=Menu.station_position(3)
 Menu.interact(s)
 await shot("gate-harbor")
 s.town_abyss=true
 s.town_difficulty=2
 await shot("gate-abyss-selected")
 s.harbor_tab=-1
 s.hero.p=Menu.station_position(0,s.harbor_region)+Vector2(45,27)
 await shot("near-resident")
 Menu.interact(s)
 await shot("commission")
 s.leave_harbor()
 await shot("title-after-exit")
 print("TOWN_CAPTURE_COMPLETE 17 actual stage images")
 s.queue_free()
 await process_frame
 quit()
