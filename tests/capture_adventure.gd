extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
var s
var t:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 s.set_process_input(false)
 physics_frame.connect(sample)
func tap(at: Vector2)->void:
 s.touch(7,at,true)
 s.touch(7,at,false)
func sample()->void:
 t+=1
 match t:
  21: tap(Vector2(640,515))
  112:
   s.hero.p=UI.STREET_NPC[1]
   tap(UI.station_hit(1).get_center())
  157: tap(UI.row_action(UI.row_rect(0)).get_center())
  202: tap(UI.row_action(UI.row_rect(3)).get_center())
  248:
   tap(UI.STREET_EXIT.get_center())
   tap(UI.STREET_GEAR.get_center())
  330:
   tap(UI.STREET_EXIT.get_center())
   s.hero.p=UI.station_position(3)
   tap(UI.INTERACT_BUTTON.get_center())
   tap(UI.TownNavigation.ENTER_BUTTON.get_center())
  420:
   for r in ["warehouse","watergate","hunt"]:
    for _repeat in range(P.Catalog.XP_SCALE):
     assert(not s.harbor.complete(r,1,[]).is_empty())
   s.start_adventure("marsh",9)
   s.hero.p=Vector2(598,473)
   s.hero.snapshot()
   tap(s.Pad.lift)
  518:
   for r in ["marsh","altar","rail","forge","bridge","beacon","aerie","priory","cathedral","citadel"]:
    for _repeat in range(P.Catalog.XP_SCALE):
     assert(not s.harbor.complete(r,1,[]).is_empty())
   s.enter_harbor()
   s.hero.p=UI.TownNavigation.travel_position(s.harbor_region)
   tap(UI.INTERACT_BUTTON.get_center())
   tap(UI.TownNavigation.town_rect(6).get_center())
  596:
   s.hero.p=UI.STREET_NPC[2]
   tap(UI.station_hit(2).get_center())
  682:
   s.start_adventure("abyss",14)
   s.room=s.route_length()
   s.spawn_wave()
   s.hero.p=Vector2(634,511)
   s.hero.snapshot()
   tap(s.Pad.ult)
  780:
   s.finish_run()
   assert(s.journey_result.drop=="moon_spear")
  922:
   for player in s.audio_players:
    player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("adventure showcase recorded")
   quit()
