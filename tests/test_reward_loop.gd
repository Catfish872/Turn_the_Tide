extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
const LootPanel=preload("res://world/loot_panel.gd")
const Grid=preload("res://world/loot_grid.gd")
var checks:=0
var failures:=0

func _initialize()->void:
 call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)
func touch(s,point:Vector2)->void:
 s.touch(34,point,true)
 s.touch(34,point,false)
func reveal_all(s)->void:
 for i in 1200: UI.Salvage.tick_grid(s)

func verify_collectible_pools(p:P)->void:
 var rules:Dictionary={}
 for entry:Array in P.CollectibleCatalog.ENTRIES:
  check(not rules.has(entry[0]),"new art IDs are unique")
  rules[entry[0]]=entry
 var seen:Dictionary={}
 var preserves_roll:=true
 var tight_economy:=true
 var higher_match:=true
 var global_drift:=0.0
 for route:String in ["warehouse","hunt","rail","bridge","priory","citadel","abyss"]:
  var spec:Dictionary=P.ROUTES[route]
  var level:int=spec.level
  var region:=int(spec.get("region",0))
  for risky:bool in [false,true]:
   var base_sum:=0
   var actual_sum:=0
   var associated:=0
   var ported:=0
   for seed_value in 4096:
    var base_key:=P.cache_item(seed_value,2,0,risky,2)
    var chest:=p.chest_loot(route,seed_value,2,0,risky,false,2,[])
    var rolled:Dictionary=chest[0]
    var key:String=rolled.key.get_slice("@",0)
    var base:=P.cargo_info(P.cargo_key(base_key,level))
    preserves_roll=preserves_roll and (key==base_key or P.CARGO_FAMILIES.get(base_key,[]).has(key)) and rolled.rarity==base.rarity and rolled.size==base.size
    preserves_roll=preserves_roll and P.valid_cargo_key(P.cargo_key(key,25)) and rolled.icon==key and not str(rolled.description).is_empty()
    base_sum+=int(base.price)
    actual_sum+=int(rolled.value)
    if key!=base_key:seen[key]=true
    if rules.has(key):
     ported+=1
     if int(rules[key][5]) & (1<<region):associated+=1
   var drift:=absf(float(actual_sum-base_sum)/maxf(1.0,float(base_sum)))
   global_drift=maxf(global_drift,drift)
   tight_economy=tight_economy and drift<.025
   higher_match=higher_match and associated>ported*.60
 var missing:=[]
 for key in rules:
  if not seen.has(key):missing.append(key)
 check(preserves_roll,"actual chest rolls keep rarity, shape and persisted keys for every item")
 check(tight_economy and higher_match,"themed items have a majority local preference and mean sale value stays near the original")
 check(missing.is_empty() and seen.size()==rules.size()+12,"every new and legacy variant is reachable through actual chest rolls: "+str(missing))
 print("COLLECTIBLES: ",seen.size()," variants; maximum regional/open/sealed mean value shift ",snappedf(global_drift*100.0,.01),"%")

func run()->void:
 var p:=P.new("")
 var old:=1550
 var migrated:=P.Catalog.upgrade_legacy_xp(old)
 check(P.level_for(migrated)==4 and migrated>P.Catalog.xp_floor(4),"old fractional progress retains the same visible level")
 var reward_levels:=["warehouse","hunt","rail","bridge","priory","citadel"]
 var last_gold:=0
 var last_xp:=0
 for route in reward_levels:
  var lv:int=P.ROUTES[route].level
  p.state.xp=P.Catalog.xp_floor(lv)
  var xp:=p.clear_xp(route,0)
  var gold:=p.clear_gold(route,0)
  check(xp>last_xp and gold>last_gold,route+" has higher level-appropriate rewards")
  check(p.clear_xp(route,2)==3*xp and p.clear_gold(route,2)>p.clear_gold(route,1) and p.clear_gold(route,1)>gold,route+" rank yields more actual XP and gold")
  last_xp=xp
  last_gold=gold
 p.state.xp=P.Catalog.xp_floor(45)
 check(p.clear_xp("warehouse",2)<P.ROUTES.warehouse.xp*.07,"overleveled King starter farming awards under 7% of the original normal XP")
 check(P.gear_sale_price("veteran_spear")>P.gear_sale_price("watch_spear") and P.cargo_info("compass@45").price>2*P.cargo_info("compass").price,"equipment and similar collectible value scale with level")
 check(P.valid_cargo_key("compass@45") and not P.valid_cargo_key("compass@045") and not P.valid_cargo_key("compass@999"),"only valid legacy and leveled collectibles load")
 verify_collectible_pools(p)
 var drops:=[0,0,0]
 for rank in range(3):
  for seed in 512:
   var rows:=p.chest_loot("citadel",seed,7,0,false,true,rank,[])
   drops[rank]+=int(rows.any(func(row):return row.kind=="gear"))
 check(drops[0]<drops[1] and drops[1]<drops[2],"higher rank increases useful boss equipment draws")
 print("BOSS_CHEST 512 seeds per rank: ",drops)
 var stage=Scene.instantiate()
 root.add_child(stage)
 var save_path:="user://saves/expanded_collectible_test_%d.json"%Time.get_ticks_usec()
 stage.harbor=P.new(save_path)
 stage.set_physics_process(false)
 var ignored:=P.new("")
 var untouched:Dictionary=ignored.state.duplicate(true)
 var no_loot:=ignored.complete("warehouse",7,[])
 check(ignored.state.gold==untouched.gold and ignored.state.iron==untouched.iron and ignored.state.owned.is_empty() and ignored.abyss_tickets(0)==0 and no_loot.xp>0,"clearing while skipping every chest grants XP only")
 ignored.state.xp=P.Catalog.xp_floor(50)
 for route in P.ROUTES:ignored.state.clears[route]=1
 for route in ["abyss","ordeal","rift","supply"]:
  var old_state:Dictionary=ignored.state.duplicate(true)
  var bare:=ignored.complete(route,0,[],true,5,2)
  check(bare.shard==0 and bare.crest==0 and bare.loot_gear.is_empty() and ignored.state.gold==old_state.gold and ignored.state.iron==old_state.iron and ignored.state.owned==old_state.owned,"skipping every loot UI grants no terminal gear, materials or coins: "+route)
 ignored.state["abyssTickets"]={"0":1}
 var nonce:=ignored.begin_abyss("warehouse",0,0)
 var ignored_depth:=ignored.complete("warehouse",0,[],false,0,0,nonce)
 check(nonce>0 and ignored_depth.abyss_reward.item.is_empty() and ignored_depth.abyss_reward.iron==0 and not ignored.state.has("abyssEntry"),"skipping a regional Abyss chest consumes the run without granting its equipment or iron")
 stage.start_adventure("warehouse",7,2)
 stage.journey_guard=24
 var hp:int=stage.hero.hp
 stage.hurt_hero(10,1,false,0.0,"physical","",false,true)
 check(hp-stage.hero.hp>=roundi(float(stage.hero.max_hp)*.0375),"King mob hit cannot be fully erased by flat guard")
 var reuse_seed:=7
 var expanded:Dictionary={}
 for entry:Array in P.CollectibleCatalog.ENTRIES:expanded[entry[0]]=true
 while reuse_seed<100 and not expanded.has(stage.harbor.chest_loot("warehouse",reuse_seed,5,0,false,true,0,[])[0].key):reuse_seed+=1
 stage.start_adventure("warehouse",reuse_seed)
 while stage.room<stage.route_length():stage.next_room()
 check(stage.boss_cache() and stage.search_count()==1,"each terminal fight has a recoverable boss chest")
 for m in stage.mobs:m.hp=0
 for i in 40:stage.step(Vector2.ZERO)
 stage.hero.p=stage.search_point()
 stage.hero.snapshot()
 touch(stage,UI.SEARCH_BUTTON.get_center())
 check(stage.loot_overlay and stage.loot_shows_source and Grid.valid_cells(stage.loot_source,Grid.SOURCE_SIZE),"actual chest touch opens a packed source grid")
 var coins:Dictionary={}
 var cargo:Dictionary={}
 for row in stage.loot_source:
  if row.kind=="coin":coins=row
  if row.kind=="cargo":cargo=row
 check(not coins.is_empty() and not cargo.is_empty(),"boss chest guarantees a coin purse and a collectible")
 if coins.is_empty() or cargo.is_empty():
  quit(1)
  return
 var coin_at:=LootPanel.rect_at(LootPanel.SOURCE_ORIGIN,coins.rect).get_center()
 var gold_before:int=stage.harbor.state.gold
 touch(stage,coin_at)
 check(stage.harbor.state.gold==gold_before and stage.loot_bag.is_empty(),"hidden gear/coins cannot be picked up")
 reveal_all(stage)
 touch(stage,coin_at)
 stage.take_loot(coins.id)
 var after:int=stage.harbor.state.gold
 check(after==gold_before+int(coins.amount) and stage.loot_bag.is_empty(),"discovered coins save immediately without using bag space")
 touch(stage,coin_at)
 check(stage.harbor.state.gold==after,"same coin cell cannot pay twice")
 touch(stage,LootPanel.CLOSE.get_center())
 touch(stage,UI.SEARCH_BUTTON.get_center())
 check(stage.loot_overlay and stage.loot_source.any(func(row):return row.kind=="cargo" and row.discovered),"reopening preserves remaining cells without rerolling")
 touch(stage,LootPanel.TAKE_ALL.get_center())
 for i in 1200:UI.Salvage.tick_grid(stage)
 touch(stage,LootPanel.CLOSE.get_center())
 check(Grid.valid_cells(stage.loot_bag,Grid.BAG_SIZE) and stage.harbor.state.cargo.is_empty(),"auto pickup packs valid shapes; cargo still needs extraction")
 stage.finish_run()
 check(stage.phase=="journey_clear" and stage.harbor.state.cargo.has(cargo.key) and stage.journey_result.coin_pickups==coins.amount,"successful clear banks cargo and records already paid coins")
 var reloaded:=P.new(save_path)
 check(expanded.has(cargo.key) and int(reloaded.state.cargo.get(cargo.key,0))==1,"ported collectible survives actual pickup, extraction and save reload")
 var cargo_token:String="cargo:"+str(cargo.key)
 check(reloaded.move_vault(cargo_token,true)=="已存入仓库" and not reloaded.state.cargo.has(cargo.key) and int(P.new(save_path).vault_contents().cargo.get(cargo.key,0))==1 and reloaded.inventory_sale_quote({cargo_token:1})==0,"ported collectible survives a persisted warehouse transfer and is protected from sale")
 check(reloaded.move_vault(cargo_token,false)=="已取回物品栏" and reloaded.inventory_sale_quote({cargo_token:1})==int(cargo.value),"returned collectible retains its exact displayed sale value")
 stage.harbor=reloaded
 var credited:int=stage.harbor.state.gold
 stage.finish_run()
 check(stage.harbor.state.gold==credited,"cleared run cannot be settled twice")
 stage.confirm()
 stage.harbor.state.owned=["dock_spear","watch_spear"]
 stage.harbor.state.equipped={"weapon":"watch_spear"}
 touch(stage,UI.STREET_GEAR.get_center())
 var inv=UI.Inventory
 var v:Dictionary=inv.state(stage)
 var gear_index:int=inv.rows(stage,v).find_custom(func(row):return row.id=="gear:dock_spear")
 var initial:int=stage.harbor.state.gold
 touch(stage,inv.grid_rect(gear_index).get_center())
 touch(stage,inv.SELL_ONE.get_center())
 check(stage.harbor.state.owned.has("dock_spear"),"listing gear requires deliberate second tap")
 touch(stage,inv.SALE_CONFIRM.get_center())
 check(not stage.harbor.state.owned.has("dock_spear") and stage.harbor.state.gold==initial+P.gear_sale_price("dock_spear"),"sold gear is removed and wallet paid")
 touch(stage,inv.slot_rect(0).get_center())
 touch(stage,inv.SELL_ONE.get_center())
 check(v.offer.is_empty() and stage.harbor.state.owned.has("watch_spear") and stage.harbor.state.equipped.weapon=="watch_spear","equipped items cannot be sold")
 DirAccess.remove_absolute(save_path)
 stage.queue_free()
 await process_frame
 print("REWARD LOOP ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
