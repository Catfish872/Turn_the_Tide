extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
const LootFixture=preload("res://tests/loot_fixture.gd")
const F=preload("res://world/fighter.gd")
var s
var failures:=PackedStringArray()
var count:=0
const MAIN=["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory","cathedral","citadel"]
const LEVELS=[3,5,8,11,15,20,25,28,31,35,40,45,50]
func _initialize()->void:
 call_deferred("run")
func check(value: bool,message: String)->void:
 count+=1
 if not value: failures.append(message)
func tap(at: Vector2)->void:
 s.touch(7,at,true)
 s.touch(7,at,false)

func dodge_logic()->void:
 if s.exit_open:return
 if s.area_warning>0 and s.area_warning<29:
  s.buffer.clear()
  var away: float=1.0 if s.hero.p.y>=s.area_target.y else -1.0
  if s.hero.p.y>546: away=-1.0
  if s.hero.p.y<463: away=1.0
  s.input_vec=Vector2(0,away)
  if s.area_warning<13 and s.hero.dodge_cd==0:
   s.queue_action("dodge")
  return
 for foe in s.mobs:
  if foe.hp<=0 or foe.move not in F.Action:
   continue
  var row: Array=F.Action[foe.move]
  var during: int=int(row[0])-foe.age
  var delta: Vector2=s.hero.p-foe.p
  if absf(delta.x)>float(row[3])+45 or absf(delta.y)>float(row[4])+20 or during>28 or during<0:
   continue
  if foe.type=="warden" and foe.move!="warden_banner":
   s.buffer.clear()
   var lane:=1.0 if delta.y>=0.0 else -1.0
   if s.hero.p.y>554: lane=-1.0
   if s.hero.p.y<459: lane=1.0
   s.input_vec=Vector2(0,lane)
   if foe.move in ["sweep","warden_stomp","warden_bell"] and during<=18 and during>=8:
    s.queue_action("jump")
   if during<=11 and s.hero.dodge_cd==0 and (foe.move not in ["sweep","warden_stomp","warden_bell"] or s.hero.z<30):
    s.queue_action("dodge")
  elif during<=7 and s.hero.dodge_cd==0:
   s.queue_action("dodge")
  return

func play_route(route: String,seed_value: int,difficulty: int=0)->bool:
 var prior: int=s.harbor.level()
 s.start_adventure(route,seed_value,difficulty)
 if s.recommended_gear==route:
  s.start_adventure(route,seed_value,difficulty)
 if s.phase!="fight" or s.journey_route!=route:
  return false
 for _i in range(12800):
  if s.phase!="fight":
   break
  if s.exit_open and s.boss_cache() and s.journey_search_index==0:
   LootFixture.search_all(s)
  s.autoplay()
  dodge_logic()
  s.step(s.input_vec)
 print("ADVENTURE ",route," before=",prior," after=",s.harbor.level()," difficulty=",difficulty," state=",s.phase," hp=",s.hero.hp," ticks=",s.tick)
 if s.phase!="journey_clear": print("STUCK room=",s.room," hero=",s.hero.p," move=",s.hero.move," exit=",s.exit_open," mobs=",s.mobs.map(func(m):return [m.type,m.hp,m.p,m.move]))
 return s.phase=="journey_clear"

func run()->void:
 var save_path: String="user://saves/adventure_test_%d.json"%Time.get_ticks_usec()
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.set_physics_process(false)
 s.harbor=P.new(save_path)
 s.roster.profiles[1]=s.harbor
 tap(Vector2(640,515))
 tap(s.CharacterSelect.PRIMARY.get_center())
 check(s.phase=="harbor" and s.harbor.level()==1,"title reaches town without combat")
 check(s.harbor.available_stock().has("dock_spear") and s.harbor.available_stock().has("watch_coat"),"white and blue stock independent of clears")
 check(not s.harbor.eligible("watergate") and not s.harbor.eligible("abyss"),"content is gated by milestones, not a circular gear drop")
 s.start_adventure("warehouse",1)
 # Observe a real AFK defeat, with the same save. No reward or fee is committed.
 for i in range(5200):
  if s.phase!="fight":break
  s.step(Vector2.ZERO)
 check(s.phase=="journey_lost" and s.harbor.state.gold==110 and s.harbor.level()==1,"a failed attempt leaves pre-dungeon gear affordable")
 tap(Vector2(640,516))
 s.hero.p=UI.STREET_NPC[1]
 tap(UI.station_hit(1).get_center())
 tap(UI.row_action(UI.row_rect(0)).get_center())
 tap(UI.row_action(UI.row_rect(3)).get_center())
 check(s.harbor.state.gold==24 and s.harbor.stat("atk")==4 and s.harbor.stat("hp")==24,"initial wallet covers both transition items")
 var reopened:=P.new(save_path)
 check(not reopened.blocked and JSON.stringify(reopened.state)==JSON.stringify(s.harbor.state),"merchant persists after reload")
 s.start_adventure("warehouse",0)
 check(s.hero.max_hp==228 and s.mobs[0].max_hp==84 and not s.action_unlocked("lift") and not s.action_unlocked("ult"),"real campaign equips bonuses, early health raised 50% from prior chapter baseline and enforces skill gates")
 s.start_adventure("warehouse",1)
 check(s.journey_rooms==[2,1,4,3,5],"alternate authored port path with fixed start and boss")
 for i in MAIN.size():
  var route: String=MAIN[i]
  for row in P.Catalog.SHOP_TIERS:
   if row[5]==s.harbor.level() and s.harbor.available_stock().has(row[0]):
    check(s.harbor.buy(row[0]).begins_with("已"),"guaranteed prior gold pays for "+str(row[0]))
  var won:=play_route(route,1+2*i)
  check(won,"normal combat completes "+route)
  if not won:
   break
  if i==0:
   check(not s.harbor.eligible("watergate") and s.harbor.state.xp==P.ROUTES.warehouse.xp,"first clear does not bypass the new XP pace")
   check(play_route(route,5),"real repeat clear from starter gear")
  # First clear of each route runs live; test replays use the same reward contract.
  for n in range(10):
   if s.harbor.level()>=LEVELS[i]:break
   LootFixture.recover_terminal(s.harbor,route,3)
  check(s.harbor.level()==LEVELS[i],"repeated clears reach intended campaign level "+str(LEVELS[i]))
 if s.harbor.level()==50:
  check(s.action_unlocked("ult") and s.harbor.eligible("rift") and s.harbor.eligible("abyss"),"left progression and open both endgame routes")
  for key in ["veteran_spear","veteran_coat"]:
   s.harbor.buy(key)
  check(play_route("rift",12),"live rift boss kill")
  check(play_route("abyss",14),"live abyss boss kill")
  check(s.harbor.state.owned.has("moon_spear") and s.harbor.state.shard==7 and s.harbor.state.crest==6,"rare roll and predictable currencies coexist")
  var settlement:=P.new(save_path)
  var settled_gold: int=s.harbor.state.gold
  s.confirm()
  check(settlement.state.gold==settled_gold and s.harbor.state.gold==settled_gold,"reopening and leaving the settlement does not double-credit")
  s.harbor.equip("moon_spear")
  var stats=preload("res://world/character_stats.gd")
  var attack:float=stats.snapshot(s.harbor).physical_attack
  check(s.harbor.improve("weapon",98).begins_with("强化成功") and float(stats.snapshot(s.harbor).physical_attack)>attack,"enhancement changes actual attack")
  for r in ["wolf_den","furnace","avalanche","supply","tomb"]:
   check(play_route(r,9),"complete optional route "+r)
  var old_profile: Dictionary=s.harbor.state.duplicate(true)
  # Compare controlled late gear stat bands and actual trial clear using the intended route.
  check(s.harbor.buy("veteran_spear").begins_with("已"),"transitional level 50 weapon sold before hard challenge")
  var shop_power: int=s.harbor.stat("atk")
  var poor_profile: Dictionary=s.harbor.state.duplicate(true)
  s.harbor.equip("dock_spear")
  s.harbor.equip("watch_coat")
  var low_cleared:=play_route("ordeal",4)
  var low_ticks: int=s.tick
  check(s.harbor.commit(poor_profile),"benchmark restores pretrial progression")
  for i in 5:
   check(not LootFixture.recover_terminal(s.harbor,"rift",12).is_empty(),"rift currency grows on every full clear")
  for key in ["rift_cuirass","rift_ring","rift_belt"]:
   check(s.harbor.buy(key).begins_with("已"),"targeted set exchange "+key)
  s.harbor.equip("moon_spear")
  while s.harbor.enhancement_level("weapon")<6:
   var raised: String=s.harbor.improve("weapon",0)
   check(raised.begins_with("强化成功"),"weapon reaches +6 on successful draws")
   if not raised.begins_with("强化成功"):break
  check(s.harbor.stat("atk")>=shop_power+12 and s.harbor.set_pieces()==3,"late strength visibly exceeds shop gear")
  check(s.harbor.improve("weapon",99).contains("保留") and s.harbor.enhancement_level("weapon")==6,"failed low enhancement keeps prior level")
  check(s.harbor.improve("weapon",0).begins_with("强化成功") and s.harbor.enhancement_level("weapon")==7,"successful attempt advances to +7")
  check(s.harbor.improve("weapon",99).contains("降至") and s.harbor.enhancement_level("weapon")==6,"failure attempting +8 lowers one grade")
  check(play_route("ordeal",4),"live final trial clear with formed gear")
  check(not low_cleared or low_ticks>int(float(s.tick)*1.20),"same driver needs longer or loses with starter gear at endgame")
  print("POWER_GATE starter_success=",low_cleared," starter_ticks=",low_ticks," formed_ticks=",s.tick)
  var set_save: Dictionary=s.harbor.state.duplicate(true)
  for i in 7:
   LootFixture.recover_terminal(s.harbor,"rift",13)
  for key in ["bulwark_coat","bulwark_ring","bulwark_belt"]:
   check(s.harbor.buy(key).begins_with("已"),"alternative generalist set exchange "+key)
  var bulwark_sheet:Dictionary=stats.snapshot(s.harbor)
  var bulwark_ring:Dictionary=stats.item_affixes("bulwark_ring",P.ITEMS.bulwark_ring).stats
  check(s.harbor.set_pieces()==0 and s.harbor.set_pieces("bulwark")==3 and s.harbor.stat("guard")==10 and bulwark_sheet.magical_defense>=float(bulwark_ring.magical_defense) and float(bulwark_ring.magical_defense)>10.0,"generalist defense includes armor's flat guard and jewelry's magical defense")
  check(play_route("ordeal",4),"same trial can be cleared with formed generalist build")
  check(s.harbor.commit(set_save),"alternative benchmark restores main profile")
  check(int(s.harbor.state.xp)==int(old_profile.xp),"endgame does not silently add levels above cap")
 # Verify alternate door adds a meaningful optional room, without touching boss order.
 s.start_adventure("warehouse",0)
 for m in s.mobs:
  m.hp=0
 for i in 42:
  s.step(Vector2.ZERO)
 var final_plate: int=s.journey_rooms[-1]
 tap(UI.DETOUR_BUTTON.get_center())
 check(s.journey_detour and s.route_length()==6 and s.journey_rooms[-1]==final_plate,"detour extends the route while preserving the planned boss")
 for i in 15:
  s.step(Vector2.ZERO)
 check(s.room==2 and s.mobs[0].type=="crusher" and not s.has_detour(),"detour activates a distinct elite room and cannot repeat")
 # Independent economy test validates salvage storage and failure semantics with the actual search countdown.
 s.start_adventure("salvage",0)
 for m in s.mobs:
  m.hp=0
 for i in 42:
  s.step(Vector2.ZERO)
 s.hero.p=s.search_point()
 s.hero.snapshot()
 tap(UI.SEARCH_BUTTON.get_center())
 check(s.loot_overlay and s.loot_shows_source,"chest opens on same touch in range")
 for i in 1200:UI.Salvage.tick_grid(s)
 for entry in s.loot_source.duplicate():
  if entry.kind=="cargo":s.take_loot(entry.id)
 s.close_loot()
 check(s.loot_bag.size()==1 and not s.loot_bag[0].rect.intersects(Rect2i(6,7,1,1)),"real search places revealed cargo into the 7x8 bag")
 var key: String=s.loot_bag[0].key
 tap(UI.EXIT_BUTTON.get_center())
 check(s.phase=="journey_clear" and s.harbor.state.cargo[key]>0,"cargo only credits profile on extraction")
 var price:=0
 for item in s.harbor.state.cargo:price+=int(P.cargo_info(item).price)*int(s.harbor.state.cargo[item])
 check(s.harbor.sell_cargo()==price and s.harbor.state.cargo.is_empty(),"merchant liquidates at displayed price")
 s.start_adventure("salvage",1)
 P.bag_place(s.loot_bag,"relic")
 tap(UI.RETURN_BUTTON.get_center())
 check(s.phase=="fight" and s.retreat_armed,"a single tap cannot abandon a run")
 tap(UI.RETURN_BUTTON.get_center())
 check(s.phase=="journey_lost" and s.harbor.state.cargo.is_empty(),"abandonment does not pay cargo")
 var broken_path:=save_path+".broken"
 var corrupt:=FileAccess.open(broken_path,FileAccess.WRITE)
 corrupt.store_string("not json")
 corrupt.close()
 var invalid:=P.new(broken_path)
 check(invalid.blocked and not invalid.eligible("warehouse") and not invalid.buy("dock_spear").begins_with("已"),"corrupt saves are never overwritten")
 check(FileAccess.get_file_as_string(broken_path)=="not json","bad file preserved")
 DirAccess.remove_absolute(save_path)
 DirAccess.remove_absolute(broken_path)
 s.queue_free()
 await process_frame
 for e in failures: printerr("FAIL: ",e)
 print("adventure checks=",count," failures=",failures.size())
 quit(1 if failures.size()>0 else 0)
