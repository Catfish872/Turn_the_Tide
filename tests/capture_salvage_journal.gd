extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")

var stage
var age:=0
var seed_value:=1

func _initialize()->void:
 call_deferred("start")

func tap(at:Vector2)->void:
 stage.touch(98,at,true)
 stage.touch(98,at,false)

func quiet_wave()->void:
 for mob in stage.mobs:mob.hp=0
 stage.transition=39
 stage.exit_open=true

func start()->void:
 stage=Level.instantiate()
 root.add_child(stage)
 stage.harbor=P.new("")
 while seed_value<5000 and P.cache_item(seed_value,4,0,true)!="astrolabe":
  seed_value+=1
 assert(seed_value<5000)
 stage.start_adventure("warehouse",seed_value)
 stage.room=stage.route_length()-1
 stage.spawn_wave()
 quiet_wave()
 for key in ["plate","silver","opal","chalice","thread"]:
  assert(P.bag_place(stage.loot_bag,key))
 stage.hero.p=stage.search_point()-Vector2(55,11)
 stage.hero.snapshot()
 physics_frame.connect(sample)

func sample()->void:
 age+=1
 match age:
  24:tap(UI.SEARCH_BUTTON.get_center())
  95:assert(stage.loot_overlay and stage.loot_shows_source)
  205:
   tap(UI.Salvage.LootPanel.TAKE_ALL.get_center())
   tap(UI.BAG_CLOSE.get_center())
   assert(stage.journey_fragments==["warehouse"] and stage.mobs.any(func(m):return m.hp>0))
  237:tap(UI.BAG_BUTTON.get_center())
  276:
   tap(UI.BAG_CLOSE.get_center())
   while stage.room<stage.route_length():stage.next_room()
   quiet_wave()
   stage.finish_run()
   assert(stage.journey_result.fragments==["warehouse"])
  307:
   stage.confirm()
   tap(UI.STREET_JOURNAL.get_center())
   assert(stage.journal_page>=0)
  368:
   stage.queue_free()
   await process_frame
   print("SALVAGE JOURNAL CAPTURE PASS")
   quit(0)
