extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
const SAVE:="user://saves/test_salvage_journal.json"

func _initialize()->void:
 call_deferred("run")

func clear_wave(s)->void:
 for mob in s.mobs:mob.hp=0
 s.transition=39
 s.exit_open=true

func press(s,point:Vector2)->void:
 s.touch(91,point,true)
 s.touch(91,point,false)

func search(s)->void:
 s.hero.p=s.search_point()
 press(s,UI.SEARCH_BUTTON.get_center())
 assert(s.loot_overlay and UI.Salvage.chest_state(s,s.journey_search_index)==2)
 for i in 1200:UI.Salvage.tick_grid(s)
 for entry in s.loot_source.duplicate():
  if entry.kind in ["cargo","fragment"]:s.take_loot(entry.id)
 s.close_loot()

func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 if FileAccess.file_exists(SAVE):DirAccess.remove_absolute(SAVE)
 s.harbor=P.new(SAVE)
 assert(P.Journal.FRAGMENTS.size()==21)
 for id:String in P.Journal.FRAGMENTS:
  assert(P.ROUTES.has(id) and id!="salvage" and P.Journal.FRAGMENTS[id].size()==3)
 s.start_adventure("warehouse",0)
 assert(s.search_count()==0)
 s.next_room()
 assert(s.search_count()==1 and not s.risky_search())
 s.hero.p=s.search_point()
 s.begin_search()
 assert(not s.loot_overlay)
 clear_wave(s)
 s.hero.p=s.search_point()+Vector2(-200,0)
 press(s,UI.SEARCH_BUTTON.get_center())
 assert(not s.loot_overlay and s.journey_fragments.is_empty())
 search(s)
 assert(UI.Salvage.chest_state(s,0)==2 and s.loot_bag.size()==1 and s.journey_fragments==["warehouse"])
 assert(s.harbor.state.fragments.is_empty())
 press(s,UI.BAG_BUTTON.get_center())
 assert(s.loot_overlay)
 press(s,UI.BAG_CLOSE.get_center())
 assert(not s.loot_overlay)
 press(s,UI.RETURN_BUTTON.get_center())
 press(s,UI.RETURN_BUTTON.get_center())
 assert(s.phase=="journey_lost" and P.new(SAVE).state.fragments.is_empty())
 s.confirm()
 s.start_adventure("warehouse",0)
 assert(s.journey_fragments.is_empty())
 s.next_room()
 clear_wave(s)
 # Story fragments are papers, not trade cargo. A full grid cannot lose a unique page.
 for i in range(56): assert(P.bag_place(s.loot_bag,"stone"))
 search(s)
 assert(s.loot_bag.size()==56 and s.journey_fragments==["warehouse"])
 while s.room<s.route_length()-1:s.next_room()
 assert(s.search_count()==1 and s.risky_search())
 clear_wave(s)
 search(s)
 assert(not s.exit_open and s.mobs.any(func(m):return m.hp>0))
 assert(s.journey_fragments==["warehouse"])
 s.next_room()
 clear_wave(s)
 s.finish_run()
 assert(s.phase=="journey_clear" and s.journey_result.fragments==["warehouse"] and s.journey_result.cargo==56)
 var saved:=P.new(SAVE)
 assert(saved.state.fragments=={"warehouse":true} and int(saved.state.cargo.stone)==56)
 var next:=saved.complete("warehouse",0,[{"key":"","fragment":"warehouse"},{"key":"","fragment":"watergate"}])
 assert(next.fragments.is_empty() and next.cargo==0 and saved.state.fragments.size()==1)
 s.confirm()
 press(s,UI.STREET_JOURNAL.get_center())
 assert(s.journal_page==0)
 press(s,UI.Salvage.journal_row(0).get_center())
 assert(s.journal_selection=="warehouse")
 press(s,UI.Salvage.journal_tab(3).get_center())
 assert(s.journal_page==3 and s.journal_selection.is_empty())
 press(s,UI.Salvage.JOURNAL_CLOSE.get_center())
 assert(s.journal_page<0)
 assert(not UI.listed_routes(s).has("salvage"))
 assert(ResourceLoader.exists("res://assets/salvage/chest_atlas.webp"))
 assert(ResourceLoader.exists("res://assets/salvage/cutout_satchel.webp"))
 DirAccess.remove_absolute(SAVE)
 s.queue_free()
 await process_frame
 print("SALVAGE JOURNAL: standard rooms, instant open, reach, pause, ambush, safe-clear persistence, dedupe, 21 pages, and overlay PASS")
 quit(0)
