extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const UI=preload("res://world/harbor_menu.gd")
const End=preload("res://world/end_rework.gd")
const Front=preload("res://world/front_rework.gd")
var s
var time:=0
func _initialize()->void:
 call_deferred("start")
func map(route:String,last:bool=false)->void:
 s.start_adventure(route,3)
 if last:
  s.room=s.route_length()
  s.spawn_wave()
 for enemy in s.mobs: enemy.lock=1500
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(50)
 save.gold=s.harbor.stock_price("veteran_spear")+s.harbor.stock_price("veteran_coat")+190
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory","cathedral","citadel","rift"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 assert(s.harbor.buy("veteran_spear").begins_with("已"))
 assert(s.harbor.buy("veteran_coat").begins_with("已"))
 s.harbor_region=4
 s.enter_harbor()
 physics_frame.connect(sample)
func tap(at: Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)
func sample()->void:
 time+=1
 match time:
  12:
   s.hero.p=UI.STREET_NPC[0]
   tap(UI.station_hit(0).get_center())
  64:
   tap(UI.JOB_CLAIM.get_center())
   assert(s.harbor.job_status("abbey_letters")=="claimed")
  94:
   tap(UI.STREET_EXIT.get_center())
   s.hero.p=UI.STREET_NPC[1]
   tap(UI.station_hit(1).get_center())
   tap(UI.detail_rect(UI.row_rect(0)).get_center())
   assert(s.harbor_compare=="dock_spear")
  170:
   tap(Vector2(916,190))
   map("citadel")
   s.hero.p=s.front_props.horn-Vector2(81,0)
   s.hero.face=1
   s.hero.snapshot()
  187,225: tap(s.Pad.attack)
  280:
   assert(s.front_props.horn_hp==0)
   map("rift",true)
   var prism:Vector2=End.PRISMS[0]
   s.area_tick=92
   s.hero.p=prism-Vector2(86,0)
   s.hero.face=1
   s.hero.snapshot()
   s.mobs[0].p=prism+Vector2(240,4)
   s.mobs[0].snapshot()
  330: tap(s.Pad.attack)
  390:
   assert(s.trace.any(func(e):return e.event=="prism_hit"))
   map("aerie",true)
   s.hero.p=Vector2(643,550)
   s.hero.snapshot()
   var dragon:F=s.mobs[0]
   dragon.p=Vector2(833,451)
   dragon.snapshot()
   dragon.face=-1
   dragon.start("warden_sky")
  493:
   for player in s.audio_players: player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("commission, comparison, siege horn, prism reflection, and frost dive recorded")
   quit()
