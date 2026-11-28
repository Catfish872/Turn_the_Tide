extends SceneTree
const Level=preload("res://main.tscn")
const Progress=preload("res://world/harbor_progress.gd")
const SearchUI=preload("res://world/loot_panel.gd")

var stage
var age:=0
var bag_count:=0
var wallet:=0

func _initialize()->void:
 call_deferred("start")

func press(at:Vector2)->void:
 stage.touch(97,at,true)
 stage.touch(97,at,false)

func start()->void:
 stage=Level.instantiate()
 root.add_child(stage)
 stage.harbor=Progress.new("")
 stage.start_adventure("warehouse",14,2)
 while stage.room<stage.route_length():stage.next_room()
 for mob in stage.mobs:mob.hp=0
 stage.transition=39
 stage.exit_open=true
 stage.hero.p=stage.search_point()-Vector2(38,9)
 stage.hero.snapshot()
 bag_count=stage.loot_bag.size()
 wallet=int(stage.harbor.state.gold)
 physics_frame.connect(sample)

func sample()->void:
 age+=1
 match age:
  16:press(stage.HarborMenu.SEARCH_BUTTON.get_center())
  17:assert(stage.loot_overlay and stage.loot_shows_source)
  460:
   assert(not stage.loot_source.is_empty() and stage.loot_source.all(func(s):return s.discovered))
   for row in stage.loot_source:
    if row.kind=="coin":
     press(SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,row.rect).get_center())
     press(SearchUI.PICK.get_center())
     break
   assert(int(stage.harbor.state.gold)>wallet and stage.loot_bag.size()==bag_count)
  480:
   press(SearchUI.TAKE_ALL.get_center())
   assert(stage.loot_bag.size()>bag_count and stage.loot_source.is_empty())
  520:press(SearchUI.SORT.get_center())
  572:
   press(SearchUI.CLOSE.get_center())
   assert(not stage.loot_overlay and not stage.loot_has_source)
   stage.queue_free()
   await process_frame
   print("LOOT GRID CAPTURE PASS")
   quit(0)
