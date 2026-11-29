extends "res://tests/test_adventure.gd"
const Regional=preload("res://world/regional_abyss.gd")
const NormalMap="warehouse"

func check_king_reward_floor()->void:
 var shelf:=P.new("")
 var fractions:=[0,0,0]
 var floors:=true
 var packing:=true
 var levels:=true
 for rank in range(3):
  for route:String in ["warehouse","hunt","rail","bridge","priory","citadel"]:
   var region:int=int(P.ROUTES[route].get("region",0))
   var lv:int=P.ROUTES[route].level
   var regional_key:String=P.Catalog.REGIONAL_DROPS[region]
   for seed in 256:
    var drops:Array=shelf.abyss_chest_loot(route,seed,rank,[])
    fractions[rank]+=int(drops.any(func(row):return row.kind=="gear" and row.rarity>=3))
    if rank==2:
     floors=floors and drops.any(func(row):return row.kind=="gear" and row.rarity>=2)
     packing=packing and s.LootGrid.pack(drops).size()==drops.size()
     levels=levels and not drops.any(func(row):return row.kind=="gear" and row.key!=regional_key and int(P.ITEMS[row.key].get("level",1))>lv+4)
 check(floors and packing and levels,"all six regional King pools guarantee packable equipment at purple or above")
 for rank in range(3):
  var actual:float=float(fractions[rank])*100.0/1536.0
  check(absf(actual-float(P.Catalog.REGIONAL_ODDS[rank]))<5.0,"regional pink-or-better pool matches its listed probability")
 var regional:String=P.Catalog.REGIONAL_DROPS[0]
 var misses:=0
 while P.abyss_loot_roll(NormalMap,misses)<int(P.Catalog.REGIONAL_ODDS[2]):misses+=1
 var fallback:Array=shelf.abyss_chest_loot(NormalMap,misses,2,[])
 check(fallback.any(func(row):return row.kind=="gear" and row.key!=regional and row.rarity>=2),"King regional random miss yields ordinary purple gear when available")
 for key in P.ITEMS:shelf.state.owned.append(key)
 var collector:Array=shelf.abyss_chest_loot(NormalMap,misses,2,fallback)
 check(collector==fallback and not collector.any(func(row):return row.kind=="cargo"),"duplicate gear still drops with the same seed even when owned and carried")
 var terminal:=P.new("")
 var epics:Dictionary={}
 var epic_count:=0
 var no_white:=true
 var terminal_floor:=true
 for seed in 500:
  var drops:Array=terminal.chest_loot("abyss",seed,7,0,false,true,2,[])
  for entry in drops:
   if entry.kind=="gear" and entry.rarity==5:
    epic_count+=1
    epics[entry.key]=true
  no_white=no_white and not drops.any(func(row):return row.kind=="gear" and row.rarity<2)
  terminal_floor=terminal_floor and drops.any(func(row):return row.kind=="gear" and row.rarity>=2) and s.LootGrid.pack(drops).size()==drops.size()
 check(epic_count==100 and no_white and terminal_floor and epics.has("moon_spear") and epics.size()>16,"King Abyss Gate guarantees purple gear and 20% for the entire epic pool")
 terminal.state.owned=["moon_spear"]
 var moon_seed:=0
 while terminal.boss_gear("abyss",moon_seed,2)!="moon_spear":moon_seed+=5
 check(terminal.chest_loot("abyss",moon_seed,7,0,false,true,2,[P.gear_loot("moon_spear")]).any(func(row):return row.key=="moon_spear"),"owned and carried epic can drop on a subsequent eligible roll")
 print("REGIONAL RATE (six routes × 256 seeds) ",fractions,"; King Gate epic ",epic_count,"/500, ",epics.size()," distinct")

func run()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process_input(false)
 var path:="user://saves/abyss_test_%d.json"%Time.get_ticks_usec()
 s.harbor=P.new(path)
 check_king_reward_floor()
 check(not s.harbor.abyss_available(NormalMap),"old/no-ticket profile cannot accidentally spend on launch")
 s.start_adventure(NormalMap,8,0,true)
 check(s.journey_abyss_nonce==0,"no ticket means no challenge")
 check(s.harbor.buy("dock_spear").begins_with("已") and s.harbor.buy("watch_coat").begins_with("已"),"early challenge test uses ordinary starting equipment")
 var normal:Dictionary=LootFixture.recover_terminal(s.harbor,NormalMap,5)
 check(normal.abyss_ticket==1 and normal.abyss_reward.is_empty() and s.harbor.abyss_tickets(0)==1,"ordinary first clear earns a regional ticket without any special rewards")
 var owned_seed:=0
 while P.abyss_loot_roll(NormalMap,owned_seed)>=int(P.Catalog.REGIONAL_ODDS[0]) or Regional.group_for(owned_seed)!=0:owned_seed+=1
 var seed_items:Array=s.harbor.abyss_chest_loot(NormalMap,owned_seed,0,[])
 var expected_key:String=seed_items.filter(func(entry):return entry.kind=="gear")[0].key
 var before:Dictionary=s.harbor.state.duplicate(true)
 s.start_adventure(NormalMap,owned_seed,0,true)
 var nonce:int=s.journey_abyss_nonce
 var goal_index:int=s.route_length()
 check(nonce>0 and s.harbor.abyss_tickets(0)==0 and P.new(path).abyss_tickets(0)==0,"exactly one ticket consumed durably at actual launch")
 check(goal_index==6 and s.is_abyss_room(goal_index-1) and not s.is_abyss_room(goal_index),"original terminal boss kept after special room")
 check(s.Painter.room_plate_path(s,goal_index-1)==Regional.PLATE,"prefetch chooses the special regional room art")
 s.finish_run()
 check(s.phase=="fight" and s.harbor.state.owned==before.owned,"cannot settle before clearing special and terminal rooms")
 var signature:String=JSON.stringify(s.harbor.state)
 check(s.harbor.complete(NormalMap,owned_seed+1,[],false,0,0,nonce).is_empty() and JSON.stringify(s.harbor.state)==signature,"different seed cannot cash reserved reward")
 var saw_special:=false
 var saw_hazard:=false
 var saw_terminal:=false
 var looted_special:=false
 for i in range(10800):
  if s.phase!="fight":break
  if s.abyss_cache() and s.exit_open and s.journey_search_index==0 and not looted_special:
   # Loot is only interactable after the last attack and landing. Don't walk
   # out of the room while the fixture is waiting for that valid input.
   if s.hero.move!="" or s.hero.z>=4.0:
    s.step(Vector2.ZERO)
    continue
   var gold:int=s.harbor.state.gold
   check(not s.harbor.state.owned.has(expected_key),"defeat alone does not award a regional item")
   looted_special=LootFixture.search_all(s)
   check(looted_special and s.harbor.state.gold>gold and not s.harbor.state.owned.has(expected_key),"regional coins bank on pickup; gear is carried before extraction")
  s.autoplay()
  dodge_logic()
  s.step(s.input_vec)
  if s.is_abyss_room() and s.mobs.any(func(e):return e.is_boss() and s.foe_name(e)==Regional.NAME):
   saw_special=true
   saw_hazard=saw_hazard or s.area_warning>0
  if s.room==goal_index and s.mobs.any(func(e):return e.is_boss() and s.foe_name(e)==P.Catalog.BOSSES[NormalMap]):saw_terminal=true
 check(saw_special and saw_hazard and saw_terminal and looted_special,"real run sees distinct attack, named elite and original named boss")
 check(s.phase=="journey_clear" and s.journey_result.get("abyss_reward",{}).get("item","")==expected_key,"real run earns its seeded regional equipment")
 check(s.harbor.state.owned.has(expected_key) and not s.harbor.state.has("abyssEntry"),"special loot and consumed challenge reservation both committed")
 var settled:String=JSON.stringify(s.harbor.state)
 s.finish_run()
 check(JSON.stringify(s.harbor.state)==settled and s.phase=="journey_clear","settlement callback is idempotent")
 check(s.harbor.complete(NormalMap,owned_seed,[],false,0,0,nonce).is_empty(),"spent reservation cannot claim a second time")
 var reopened:=P.new(path)
 check(not reopened.blocked and reopened.state.owned.has(expected_key),"earned item is loaded from disk")
 var reserve:=P.new("")
 var restore:Dictionary=reserve.state.duplicate(true)
 restore.gold=1000
 restore.iron=15
 restore.xp=P.Catalog.xp_floor(50)
 for route in P.ROUTES:restore.clears[route]=1
 check(reserve.commit(restore),"well-formed migrated profile without optional regional fields stays compatible")
 check(reserve.buy_abyss_ticket(2).begins_with("已") and reserve.abyss_tickets(2)==1,"pre-existing character can exchange eligible local ticket")
 check(reserve.state.gold==1000-P.abyss_ticket_price(2) and reserve.state.iron==15-int(P.abyss_ticket_cost(2).iron),"ticket exchange charges stated materials only")
 var ticket_cost:=P.abyss_ticket_cost(5)
 for region in range(1,6):
  check(P.abyss_ticket_cost(region).gold>P.abyss_ticket_cost(region-1).gold and P.abyss_ticket_cost(region).iron>P.abyss_ticket_cost(region-1).iron,"ticket material and gold cost increase by region")
 var underfunded:=P.new("")
 underfunded.state=reserve.state.duplicate(true)
 underfunded.state.gold=int(ticket_cost.gold)-1
 var wallet_before:=underfunded.state.duplicate(true)
 check(not underfunded.buy_abyss_ticket(5).begins_with("已") and underfunded.state==wallet_before,"unaffordable ticket changes no balances")
 check(not reserve.abyss_available("abyss") and not reserve.buy_abyss_ticket(6).begins_with("已"),"regional tickets never gate the separate terminal Abyss")
 var keyset:Dictionary={}
 for id in reserve.available_recipes(-1):keyset[P.ITEMS[id].slot]=true
 check(keyset.size()==P.SLOTS.size(),"forging/exchange offers every equipment slot")
 var visible:Array=[]
 for i in range(reserve.recipe_page_count()):
  var page:=reserve.available_recipes(i)
  check(page.size()<=P.RECIPE_PAGE_SIZE,"all forge pages fit the six-slot panel")
  visible.append_array(page)
 check(visible==reserve.available_recipes(-1) and visible.has("dock_tunic") and visible.has("rail_belt") and visible.has("trail_ring"),"regional armor/accessory pages remain accessible after level 50")
 for id in reserve.recipe_cost("rail_belt"):P.add_material(reserve.state,id,int(reserve.recipe_cost("rail_belt")[id]))
 check(reserve.buy("rail_belt").begins_with("已") and reserve.state.equipped.belt=="rail_belt","actual forged armor is equipped and charged")
 var refused:Dictionary=reserve.state.duplicate(true)
 refused["abyssTickets"]={"6":1}
 check(not reserve.commit(refused),"invalid terminal ticket keys are rejected")
 reserve.buy_abyss_ticket(0)
 var king_miss:=0
 while P.abyss_loot_roll(NormalMap,king_miss)<int(P.Catalog.REGIONAL_ODDS[2]):king_miss+=1
 var repeat_key: String=""
 for candidate in reserve.abyss_chest_loot(NormalMap,king_miss,2,[]):
  if candidate.kind=="gear":repeat_key=candidate.key
 if not repeat_key.is_empty() and not reserve.state.owned.has(repeat_key):reserve.state.owned.append(repeat_key)
 var copies_before:int=reserve.gear_amount(repeat_key)
 s.harbor=reserve
 s.start_adventure(NormalMap,king_miss,2,true)
 s.room=s.journey_abyss_room
 s.spawn_wave()
 for m in s.mobs:m.hp=0
 for i in 40:s.step(Vector2.ZERO)
 var king_recovery:=LootFixture.search_all(s) if s.abyss_cache() else false
 check(king_recovery and s.loot_bag.any(func(row):return row.key==repeat_key and row.kind=="gear" and row.rarity>=2) and reserve.gear_amount(repeat_key)==copies_before,"actual King regional chest yields a repeated purple through the loot grid before extraction")
 s.room=s.route_length()
 s.spawn_wave()
 for m in s.mobs:m.hp=0
 for i in 40:s.step(Vector2.ZERO)
 s.finish_run()
 check(s.phase=="journey_clear" and reserve.gear_amount(repeat_key)==copies_before+1,"actual King settlement saves the extra equipment copy")
 for route:String in ["beacon","priory","supply","citadel","forge"]:
  var selected:int=P.ROUTES[route].region
  reserve.buy_abyss_ticket(selected)
  s.harbor=reserve
  s.start_adventure(route,999_999_999,0,true)
  check(s.journey_abyss_nonce>0,"regional API supports distinct town "+route)
  s.room=s.journey_abyss_room
  s.spawn_wave()
  s.step(Vector2.ZERO)
  check(s.is_abyss_room() and s.search_count()==0 and s.mobs[0].type=="warden","regional fight isolates base-route tasks and loot: "+route)
  s.area_warning=12
  s.area_target=s.hero.p
  s.queue_redraw()
  await process_frame
  await process_frame
  if route=="beacon":
   var hp:int=s.hero.hp
   s.hero.inv=0
   s.area_warning=1
   Regional.tick_room(s)
   check(s.hero.hp<hp and s.area_hit_life==Regional.HIT_TICKS,"floor mark damages the grounded hero on the displayed impact frame")
   hp=s.hero.hp
   s.hero.inv=0
   s.area_target=s.hero.p+Vector2(float(Regional.GROUPS[Regional.group_for(s.journey_seed)].rx)+5,0)
   s.area_warning=1
   Regional.tick_room(s)
   check(s.hero.hp==hp,"one step outside the displayed radius avoids impact")
 var hist:=[0,0,0]
 var group_seeds:=[-1,-1,-1]
 for seed in 300:
  var group:int=Regional.group_for(seed)
  hist[group]+=1
  group_seeds[group]=seed
 check(hist.all(func(n):return n>=70 and n<=130),"independent RNG produces all three variants without a strong distribution bias")
 check(Regional.group_for(94)==Regional.group_for(94),"room composition is reproducible for a run seed")
 for group in [1,2]:
  s.journey_route="warehouse"
  s.journey_seed=group_seeds[group]
  s.journey_abyss_nonce=1
  s.journey_abyss_room=2
  s.journey_rooms=[1,13,2]
  s.room=2
  s.spawn_wave()
  var expected:Dictionary=Regional.GROUPS[group]
  check(s.mobs.size()==2 and s.mobs[0].abyss_species==expected.boss and s.mobs[1].abyss_species==expected.escort,"seeded room instantiates both unique species "+str(group))
  check(s.foe_name(s.mobs[0])==expected.name and s.foe_name(s.mobs[1])==expected.aid,"new roster presents its own names "+str(group))
  for enemy in s.mobs:
   enemy.wait=0
   enemy.ground=10
   s.hero.p=enemy.p-Vector2(125,0)
   s.drive_enemy(enemy)
   check(enemy.move!="" and enemy.move==Regional.intent(enemy.abyss_species,Vector2(-125,0),0),"species chooses its own attack "+enemy.abyss_species)
  for m in s.mobs:m.hp=0
  s.phase="fight"
  s.transition=0
  s.exit_open=false
  for tick in 40:s.step(Vector2.ZERO)
  check(s.abyss_cache(),"both new species are required before the existing reward chest unlocks "+str(group))
 print("REGIONAL ABYSS LIVE seed=",owned_seed," cleared=",saw_terminal," checks=",count," failures=",failures.size())
 for label in failures:printerr("FAIL: ",label)
 DirAccess.remove_absolute(path)
 s.queue_free()
 await process_frame
 quit(int(not failures.is_empty()))
