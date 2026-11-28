extends SceneTree
const Level=preload("res://main.tscn")
const Progress=preload("res://world/harbor_progress.gd")
const Menu=preload("res://world/harbor_menu.gd")
const LootView=preload("res://world/loot_panel.gd")
const VoidArt=preload("res://world/void_rift_salvage_art.gd")
const Grid=preload("res://world/loot_grid.gd")

func _initialize()->void:
 call_deferred("run")

func tap(s,at:Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)

func capture(path:String)->void:
 await process_frame
 await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(path)==OK)

func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.harbor=Progress.new("")
 s.set_physics_process(false)
 s.set_process(false)
 var save_path:=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
 var visual:=not save_path.is_empty() and DisplayServer.get_name()!="headless"
 var seed_value:=42
 if visual:
  # Capture an actual roll of a newly ported collectible, not a staged item.
  for candidate in range(100):
   var drop:Dictionary=s.harbor.chest_loot("warehouse",candidate,5,0,false,true,2,[])[0]
   if int(drop.rarity)>=2 and not VoidArt.extra_record("items",str(drop.icon)).is_empty():
    seed_value=candidate
    break
 s.soundtrack.browserless=true
 s.start_adventure("warehouse",seed_value,2)
 while s.room<s.route_length():s.next_room()
 for enemy in s.mobs:enemy.hp=0
 for i in 40:s.step(Vector2.ZERO)
 assert(s.exit_open and s.boss_cache() and s.search_count()==1)
 s.hero.p=s.search_point()-Vector2(48,14)
 s.hero.snapshot()
 if visual:
  s.queue_redraw()
  await capture(save_path.get_basename()+"-chest.png")
 tap(s,Menu.SEARCH_BUTTON.get_center())
 assert(s.loot_overlay and s.loot_shows_source and not s.loot_source.is_empty())
 s.set_meta("loot_auto",false)
 for i in 900:LootView.tick(s)
 assert(s.loot_source.all(func(entry):return entry.discovered))
 var cargo:Dictionary=s.loot_source[0]
 tap(s,LootView.rect_at(LootView.SOURCE_ORIGIN,cargo.rect).get_center())
 # Populate the bag by taking items through the same touch path as the player.
 tap(s,LootView.PICK.get_center())
 for id in LootView.eligible_ids(s.loot_source).slice(0,1):
  for row in s.loot_source:
   if int(row.id)==id:
    tap(s,LootView.rect_at(LootView.SOURCE_ORIGIN,row.rect).get_center())
    tap(s,LootView.PICK.get_center())
    break
 for i in 40:LootView.tick(s)
 assert(Grid.valid_cells(s.loot_bag,Grid.BAG_SIZE) and not s.loot_bag.is_empty())
 var selected:Dictionary=s.loot_bag[0]
 tap(s,LootView.bag_rect(LootView.state(s),selected).get_center())
 assert(LootView.state(s).selected.get("scope","")=="bag")
 if visual:
  s.queue_redraw()
  await capture(save_path)
  for row in s.loot_source:
   if not LootView.uses_bag(row):continue
   tap(s,LootView.rect_at(LootView.SOURCE_ORIGIN,row.rect).get_center())
   assert(LootView.state(s).selected.get("scope","")=="source")
   s.queue_redraw()
   await capture(save_path.get_basename()+"-source.png")
   break
 s.soundtrack.stop_effects()
 for voice in s.soundtrack.music:voice.stop()
 await create_timer(.15).timeout
 s.queue_free()
 await process_frame
 await process_frame
 print("SALVAGE UI: chest interaction, timed reveal, transfers and item detail passed")
 quit()
