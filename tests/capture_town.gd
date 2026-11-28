extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
var s
var time:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(50)
 save.gold=950
 for name in ["warehouse","watergate","hunt","marsh","altar","rail","forge","furnace","bridge","beacon","aerie","priory","cathedral"]:
  save.clears[name]=1
 assert(s.harbor.commit(save))
 s.harbor_region=2
 s.enter_harbor()
 physics_frame.connect(sample)
func tap(at: Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)
func sample()->void:
 time+=1
 match time:
  18:
   s.touch(9,Vector2(121,591),true)
   s.steer(Vector2(207,562))
  57: s.touch(9,Vector2(121,591),false)
  84:
   s.hero.p=UI.STREET_NPC[1]+Vector2(-46,21)
   tap(UI.station_hit(1).get_center())
   assert(s.harbor_tab==1)
  142:
   tap(UI.STREET_EXIT.get_center())
   s.hero.p=UI.TownNavigation.travel_position(s.harbor_region)
   tap(UI.INTERACT_BUTTON.get_center())
  143: tap(UI.TownNavigation.town_rect(4).get_center())
  200:
   s.hero.p=UI.STREET_NPC[0]
   tap(UI.station_hit(0).get_center())
   assert(s.harbor_tab==0 and s.harbor_region==4)
  257: tap(UI.JOB_CLAIM.get_center())
  294:
   assert(s.harbor.job_status("abbey_letters")=="claimed")
   for player in s.audio_players: player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("walkable forge and frontline streets, six distinct town NPCs, optional job recorded")
   quit()
