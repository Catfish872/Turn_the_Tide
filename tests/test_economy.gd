extends SceneTree
const P=preload("res://world/harbor_progress.gd")
const LootFixture=preload("res://tests/loot_fixture.gd")
const Level=preload("res://main.tscn")
const UI=preload("res://world/harbor_menu.gd")
const MAIN=["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory","cathedral","citadel"]
var checks:=0
var failures:=0
func _initialize()->void:
 call_deferred("run")
func check(condition:bool,label:String)->void:
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL: ",label)
func run()->void:
 var profile:=P.new("")
 var old:=profile.state.duplicate(true)
 old.erase("claimed")
 check(P.valid(old),"pre-commission profile needs no reset")
 check(profile.commit(old),"save migration preserves old profile")
 var before:int=profile.state.gold
 check(profile.claim_job("port_lights").contains("还不能") and profile.state.gold==before,"claim before route clear changes nothing")
 var spear:Dictionary=P.ITEMS.dock_spear
 spear.weapon_type="战戟"
 check(profile.buy("dock_spear").contains("职业") and profile.state.gold==before,"buy does not bypass the same weapon restriction as equipping")
 spear.erase("weapon_type")
 check(profile.buy("dock_spear").begins_with("已") and profile.buy("watch_coat").begins_with("已"),"two pre-dungeon pieces affordable")
 for i in MAIN.size():
  var route:String=MAIN[i]
  var gold:int=profile.state.gold
  var lv:=profile.level()
  var cost:=0
  for merchant in P.Catalog.SHOP_TIERS:
   if merchant[5]==lv:
    cost+=profile.stock_price(merchant[0])
    check(profile.buy(merchant[0]).begins_with("已"),"region transition buys "+merchant[0]+" without drops and side jobs")
  var result:Dictionary={}
  var milestone:=int(P.ROUTES[route].get("goal",0))
  for r in 10:
   result=LootFixture.recover_terminal(profile,route,3)
   if profile.level()>=milestone:break
  check(not result.is_empty(),"route unlocks through normal chain "+route)
  if route=="watergate": check(result.skills==["lift"],"level five results announce rapid thrust")
  if route=="forge": check(result.skills==["ult"],"level twenty-five results announce the ultimate")
  print("WALLET | ",route," | level ",lv,"→",profile.level()," | prior ",gold," | gear ",cost," | clear +",result.get("gold",0)," | after ",profile.state.gold)
 check(profile.level()==50,"mainline caps exactly at 50")
 check(profile.state.gold>=729,"campaign without drops or side quests can afford both level-50 upgrades")
 check(profile.buy("veteran_spear").begins_with("已") and profile.buy("veteran_coat").begins_with("已"),"both level 50 blue pieces before first endgame run, no lotto or side content")
 var repeat:=profile.complete("citadel",1,[])
 check(repeat.gold==0 and repeat.iron==0 and repeat.loot_gear.is_empty(),"unopened cache cannot grant coins, iron, or gear on clear")
 var safe:Dictionary={}
 var risky:Dictionary={}
 var gold_safe:=0
 var gold_risky:=0
 for seed in 512:
  var common:=P.cache_item(seed,1,0,false)
  var rare:=P.cache_item(seed,2,1,true)
  safe[common]=true
  risky[rare]=true
  gold_safe+=P.CARGO[common].price
  gold_risky+=P.CARGO[rare].price
 check(safe.size()==8 and risky.size()==10,"early and risky chest have distinct varied pools")
 check(not safe.has("astrolabe") and risky.has("astrolabe") and gold_risky>gold_safe*1.40,"danger compartment can yield chase collectibles and meaningfully higher payout")
 print("CACHE sample=",512," safe_mean=",float(gold_safe)/512.0," danger_mean=",float(gold_risky)/512.0)
 var stage=Level.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.phase="harbor"
 stage.harbor=profile
 stage.harbor_tab=-1
 stage.harbor_region=0
 stage.hero.p=UI.STREET_NPC[0]
 stage.touch(8,UI.STREET_NPC[0]-Vector2(0,90),true)
 stage.touch(8,UI.STREET_NPC[0]-Vector2(0,90),false)
 check(stage.harbor_tab==0 and profile.job_status("port_lights")=="ready","street quest NPC opens a ready commission")
 before=profile.state.gold
 stage.touch(8,UI.JOB_CLAIM.get_center(),true)
 stage.touch(8,UI.JOB_CLAIM.get_center(),false)
 check(profile.state.gold==before+64 and profile.job_status("port_lights")=="claimed","claim adds reward exactly once")
 stage.touch(8,UI.JOB_CLAIM.get_center(),true)
 stage.touch(8,UI.JOB_CLAIM.get_center(),false)
 check(profile.state.gold==before+64,"repeated touch does not duplicate compensation")
 stage.harbor_commissions=false
 stage.harbor_tab=1
 var stock:Array=profile.available_stock()
 var item:String=stock[0]
 var prior_equip:Dictionary=profile.state.equipped.duplicate()
 var prior_balance:int=profile.state.gold
 stage.touch(8,UI.detail_rect(UI.row_rect(0)).get_center(),true)
 stage.touch(8,UI.detail_rect(UI.row_rect(0)).get_center(),false)
 check(stage.harbor_compare==item and prior_equip==profile.state.equipped and prior_balance==profile.state.gold,"magnifier previews an item without buying or equipping")
 check(profile.compare_gear(item).attack<0,"comparison reports the old weapon as weaker")
 stage.touch(8,Vector2(913,193),true)
 stage.touch(8,Vector2(913,193),false)
 check(stage.harbor_compare.is_empty(),"comparison modal closes on touch")

 for i in range(5):
  LootFixture.recover_terminal(profile,"abyss",1)
 check(not profile.state.owned.has("moon_spear") and profile.state.shard==35 and profile.buy("moon_spear").contains("不足"),"five unlucky clears preview near guarantee, not a hidden roll")
 LootFixture.recover_terminal(profile,"abyss",1)
 check(profile.state.shard==42 and profile.buy("moon_spear").begins_with("已"),"six unlucky clears can exchange the epic")
 for i in range(6):
  LootFixture.recover_terminal(profile,"rift",1)
 check(profile.state.crest==36 and profile.buy("rift_cuirass").begins_with("已") and profile.buy("rift_ring").begins_with("已") and profile.buy("rift_belt").contains("不足"),"two endgame pieces arrive before three")
 LootFixture.recover_terminal(profile,"rift",1)
 check(profile.buy("rift_belt").begins_with("已") and profile.set_pieces()==3,"seven deterministic clears supply the full three-piece set")
 before=profile.state.gold
 var costs:=0
 for i in range(6):
  costs+=int(profile.enhancement_quote("weapon").fee)
  check(profile.improve("weapon",0).begins_with("强化成功"),"fixture attempt succeeds at +%d"%(i+1))
 check(before-profile.state.gold==costs,"fees charged match the quotes through +6")
 check(profile.improve("weapon",99).contains("保留") and profile.enhancement_level("weapon")==6,"failure at +6 preserves the grade")
 stage.queue_free()
 await process_frame
 print("ECONOMY ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
