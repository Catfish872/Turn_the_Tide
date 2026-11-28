extends SceneTree
const Stage=preload("res://world/stage.gd")
const Profile=preload("res://world/harbor_progress.gd")
const Supply=preload("res://world/quick_supply.gd")
var suffix:=""
func _initialize()->void:
 call_deferred("preview")

func render(s,key:String)->void:
 s.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 assert(img!=null)
 assert(img.save_png("res://build/view-"+key+suffix+".png")==OK)

func preview()->void:
 var compact:bool="--compact" in OS.get_cmdline_user_args()
 suffix="-compact" if compact else ""
 root.size=Vector2i(854,480) if compact else Vector2i(1280,720)
 root.borderless=true
 var s=Stage.new()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=Profile.new("","")
 s.harbor.state.xp=Profile.Catalog.xp_floor(50)
 s.harbor.state.owned=["veteran_spear","veteran_coat","dock_boots"]
 s.harbor.state.equipped={"weapon":"veteran_spear","coat":"veteran_coat","boots":"dock_boots"}
 s.harbor.state.supplies={"items":{"hp3":3,"mp3":4,"ward":2,"antidote":2},"slots":["hp3","mp3","ward","antidote"]}
 s.enter_harbor()
 s.harbor_tab=3
 await render(s,"gear")
 s.touch(0,Supply.BUTTON_DEFENSIVE.get_center(),true)
 await render(s,"consumables")
 s.supply_menu=false
 s.harbor.state.clears.warehouse=1
 s.start_adventure("watergate",19)
 await process_frame
 await process_frame
 s.hero.hp-=119
 s.hero.update_hp_display()
 s.current_mp=68
 s.supply_cooldowns.ward=240
 await render(s,"fight")
 s.hero.add_stat_buff("ward_tonic",{"physical_defense":14.0,"magical_defense":14.0},306)
 s.stat_page=0
 await render(s,"stats")
 quit()
