extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
var s
var time:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(5)
 save.clears.warehouse=1
 save.clears.watergate=1
 assert(s.harbor.commit(save))
 var seed_value:=0
 while seed_value<5000 and P.cache_item(seed_value,2,1,true)!="astrolabe":
  seed_value+=1
 assert(seed_value<5000)
 s.start_adventure("salvage",seed_value)
 s.room=2
 s.spawn_wave()
 for mob in s.mobs:mob.hp=0
 s.exit_open=true
 s.transition=39
 for key in ["plate","silver","opal","chalice","thread"]:
  assert(P.bag_place(s.loot_bag,key))
 s.journey_search_index=1
 s.hero.p=s.search_point()-Vector2(52,17)
 s.hero.snapshot()
 physics_frame.connect(sample)
func tap(at:Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)
func sample()->void:
 time+=1
 match time:
  20: tap(UI.SEARCH_BUTTON.get_center())
  78:
   assert(s.journey_loot_key=="astrolabe")
   assert(s.mobs.any(func(m):return m.hp>0))
  124: tap(UI.BAG_BUTTON.get_center())
  190:
   for player in s.audio_players:player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("salvage distinct icon artwork, high grade reveal and bag recorded")
   quit()
