extends SceneTree

const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
const Main=preload("res://main.tscn")
var failures:Array[String]=[]
var checks:=0

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures.append(label)

func _initialize()->void:call_deferred("run")

func run()->void:
 var profile:=P.new("")
 var old:=profile.state.duplicate(true)
 old.erase("materials")
 check(P.valid(old),"existing 0.1.17 save needs no preexisting crafting materials")
 for lv in [1,5,10,15,25,35,45,50]:
  profile.state.xp=P.Catalog.xp_floor(lv)
  for rank in ([2,4,5] if lv==50 else [2]):
   var options:=profile.recipes_for(rank)
   check(options.size()==9,"all nine slots at level %d quality %d"%[lv,rank])
   for key in options:
    check(P.ITEMS[key].level<=lv and profile.available_recipes().has(key),"recipe uses current grade")
    var price:=profile.recipe_cost(key)
    var yield_one:=P.Materials.salvage(P.ITEMS[key])
    check(price.has("essence") and yield_one.keys().all(func(id):return int(price[id])==3*int(yield_one[id])),"recipe needs exactly three same-band same-rarity equipment yields")
    for count in [2,3]:
     var wallet:=P.new("")
     wallet.state.gold=int(price.gold)
     wallet.state.crest=int(price.get("crest",0))
     wallet.state.shard=int(price.get("shard",0))
     for id in yield_one:P.add_material(wallet.state,id,count*int(yield_one[id]))
     check(wallet.can_pay(price)==(count==3),"two same-tier drops are short; three cover dismantling materials")
    if lv==15 and rank==2:
     var id_lower:=P.Armory.key(0,2,"weapon","spear")
     check(P.Materials.salvage(P.ITEMS[id_lower]).essence<yield_one.essence,"higher-level purple yields more essence")
    if lv==50 and rank==5:
     var same_level_gold:String=profile.recipes_for(4)[0]
     check(P.Materials.salvage(P.ITEMS[same_level_gold]).heart<yield_one.heart,"higher-rarity endgame gear yields more crystals")
 var shopper:=P.new("")
 check(shopper.stock_price("dock_spear")==34 and shopper.stock_price("watch_coat")==52,"named starter kit retains its prices")
 shopper.state.xp=P.Catalog.xp_floor(10)
 shopper.state.gold=5753
 var early_blue_total:=0
 check(shopper.recipes_for(1).is_empty() and shopper.available_recipes().all(func(key):return P.ITEMS[key].rarity>=2),"the forge shows only purple or higher")
 for key in blue_stock(shopper):
  early_blue_total+=shopper.stock_price(key)
  check(shopper.recipe_cost(key).is_empty() and shopper.craft(key).contains("尚未开放"),"blue gear cannot be crafted through direct calls either")
  check(shopper.stock_price(key)>P.ITEMS[key].price*4,"stock quote is meaningfully higher than 0.1.17")
  var balance:=int(shopper.state.gold)
  var iron:=int(shopper.state.iron)
  check(shopper.buy(key).begins_with("已装备") and shopper.state.gold==balance-shopper.stock_price(key) and shopper.state.iron==iron,"merchant charges displayed gold only")
 check(early_blue_total==2194,"removing blue recipes leaves the agreed retail price unchanged")

 var weapon:String=profile.recipes_for(5)[0]
 var epic:=profile.recipe_cost(weapon)
 check(epic.heart>0 and epic.crest>0 and epic.shard>0,"endgame recipes combine several distinct endgame sources")
 var next:=profile.state.duplicate(true)
 for key in epic:P.add_material(next,key,epic[key])
 check(profile.commit(next) and profile.craft(weapon).begins_with("已制作"),"endgame recipe accepts displayed exact cost")
 for key in epic:check(profile.material_amount(key)==0 if key!="gold" else profile.material_amount(key)==110,"craft charges exactly once")
 check(not profile.dismantle_gear(weapon).begins_with("获得"),"equipped item may not be dismantled")

 var band:=P.Armory.band_for(5)
 var spare:=P.Armory.key(band,2,"weapon","staff")
 var sample:=P.new("")
 sample.state.xp=P.Catalog.xp_floor(5)
 sample.state.clears={"warehouse":1,"watergate":1}
 sample.state.owned=[spare]
 sample.state.gearCopies={spare:1}
 check(sample.move_vault("gear:"+spare,true)=="已存入仓库","spare duplicate deposited")
 var stage=Main.instantiate()
 root.add_child(stage)
 stage.harbor=sample
 stage.enter_harbor()
 stage.harbor_tab=2
 var first_row:=UI.row_rect(0)
 var last_row:=UI.row_rect(P.RECIPE_PAGE_SIZE-1)
 check(UI.LIST_BODY.encloses(first_row) and UI.LIST_BODY.encloses(last_row) and first_row.position.y>259,"heading and six equipment rows fit the card with padding")
 check(UI.MERCHANT_BODY.grow(-10).encloses(UI.FORGE_INVENTORY) and UI.MERCHANT_BODY.grow(-10).encloses(UI.STOCK_NEXT),"pagination and inventory buttons stay inside their panel")
 for key in profile.available_recipes():
  for price_line in UI.recipe_lines(profile.recipe_cost(key)):
   check(stage.FontR.get_string_size(price_line,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x<=475.0,"all material quotes fit without touching the action button")
 UI.touch_town(stage,UI.FORGE_INVENTORY.get_center())
 var v:=UI.Inventory.state(stage)
 var items:=UI.Inventory.rows(stage,v)
 check(stage.harbor_owned and items.size()==1,"blacksmith opens inventory with carried duplicate")
 UI.touch_town(stage,UI.Inventory.grid_rect(0).get_center())
 UI.touch_town(stage,UI.Inventory.DISMANTLE.get_center())
 check(sample.gear_amount(spare)==2 and v.get("dismantle","")==spare,"dismantle previews without consuming gear")
 UI.touch_town(stage,UI.Inventory.SALE_CONFIRM.get_center())
 check(sample.gear_amount(spare)==1 and sample.stored_gear_amount(spare)==1 and sample.material_amount("essence")==2,"dismantle only consumes the carried gear and yields crystal")
 check(not sample.dismantle_gear(spare).begins_with("获得"),"vault copy remains protected")
 UI.Inventory.close(stage)
 var result:Dictionary=sample.complete("warehouse",22,[P.crafting_loot("fittings",3),P.resource_loot("iron","精铁","material",13,1,"iron")])
 check(not result.is_empty() and sample.material_amount("fittings")==7 and sample.state.iron==17,"loot and dismantle enter distinct balances")
 sample.state.gold=1000
 sample.state.materials.fittings=13
 sample.state.materials.essence=7
 var recipe:String=sample.recipes_for(2)[0]
 UI.touch_town(stage,UI.row_action(UI.row_rect(0)).get_center())
 check(sample.state.equipped.get("weapon","")==recipe and sample.material_amount("fittings")==1,"forge page action spends recipe materials and equips")
 sample.state.iron=30
 sample.state.materials.fittings=13
 sample.state.materials.essence=7
 var failed:=sample.state.duplicate(true)
 sample.blocked=true
 check(sample.craft(sample.recipes_for(2)[1]).begins_with("保存失败") and failed==sample.state,"failed save leaves all materials intact")
 stage.queue_redraw()
 await process_frame
 for player in stage.audio_players:player.stop()
 stage.queue_free()
 await process_frame
 await process_frame

 var terminal:=profile.chest_loot("abyss",39,4,0,true,true,2,[])
 check(terminal.any(func(e):return e.key=="heart"),"king terminal boss chest contains its forging material")
 check(not profile.chest_loot("warehouse",39,4,0,true,true,0,[]).any(func(e):return e.key=="heart"),"endgame material does not drop from early routes")
 var untouched:=P.new("")
 var before:=untouched.state.duplicate(true)
 untouched.complete("warehouse",33,[])
 check(untouched.state.materials==before.materials,"ignoring prize chest yields no materials")
 var starter:=P.new("")
 for i in 30:
  var route:="warehouse" if starter.level()<3 else ("watergate" if starter.level()<5 else ("hunt" if starter.level()<8 else "marsh"))
  var chest:=starter.chest_loot(route,1337+i,4,0,true,true,0,[])
  for row in chest:
   if row.kind=="coin":check(starter.collect_coins(row.amount),"coin picked up through chest")
  starter.complete(route,1337+i,chest)
  if starter.level()>=10:break
 var fitted:=0
 for key in blue_stock(starter):
  starter.buy(key)
  if starter.state.equipped.values().has(key):fitted+=1
 check(starter.level()>=10 and fitted==9,"normal early boss rewards finance a full blue set by level ten without rarer equipment drops")
 var save_path:="user://forge-materials-test.json"
 var writer:=P.new(save_path)
 var payload:=starter.state.duplicate(true)
 P.add_material(payload,"heart",2)
 check(writer.commit(payload),"persist the new material balances")
 var reloaded:=P.new(save_path)
 check(not reloaded.blocked and reloaded.state.materials==payload.materials,"materials survive restart")
 DirAccess.remove_absolute(save_path)
 var batch_profile:=P.new("")
 batch_profile.state.owned=["dock_spear","leather_coat"]
 batch_profile.state.gearCopies={"dock_spear":2}
 batch_profile.state.equipped={"weapon":"dock_spear"}
 batch_profile.state.vault={"gear":["dock_spear"],"cargo":{"compass@15":1}}
 batch_profile.state.cargo={"compass@15":2}
 stage=Main.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.harbor=batch_profile
 stage.enter_harbor()
 stage.harbor_tab=2
 UI.touch_town(stage,UI.FORGE_INVENTORY.get_center())
 v=UI.Inventory.state(stage)
 var footer:=[UI.Inventory.BATCH,UI.Inventory.FORGE_SELL,UI.Inventory.DISMANTLE_UNWORN]
 for i in range(footer.size()):
  var button:Rect2=footer[i]
  check(UI.Inventory.PANEL.grow(-12).encloses(button),"forge footer stays inside the panel")
  check(stage.FontR.get_string_size(["批量出售","一键出售","一键分解"][i],HORIZONTAL_ALIGNMENT_CENTER,-1,18).x<=button.size.x-32,"forge footer label clears corner ornaments")
  for j in range(i):
   check(not button.grow(4).intersects(footer[j].grow(4)),"forge footer touch areas leave a clear gap")
 var unmodified:=batch_profile.state.duplicate(true)
 var expected:={"dock_spear":1,"leather_coat":1}
 var proceeds:=batch_profile.dismantle_quote(expected)
 UI.touch_town(stage,UI.Inventory.DISMANTLE_UNWORN.get_center())
 check(v.dismantle_offer==expected and batch_profile.state==unmodified and not proceeds.is_empty(),"one-tap batches only eligible copies and previews without changing saves")
 UI.touch_town(stage,UI.Inventory.SALE_CANCEL.get_center())
 check(v.dismantle_offer.is_empty() and batch_profile.state==unmodified,"cancelling consumes no copies")
 UI.touch_town(stage,UI.Inventory.DISMANTLE_UNWORN.get_center())
 check(batch_profile.move_vault("gear:leather_coat",true)=="已存入仓库","simulate stale offer")
 var moved:=batch_profile.state.duplicate(true)
 UI.touch_town(stage,UI.Inventory.SALE_CONFIRM.get_center())
 check(batch_profile.state==moved,"any ineligible copy aborts the whole quoted batch")
 check(batch_profile.move_vault("gear:leather_coat",false)=="已取回物品栏","restore loose coat")
 UI.touch_town(stage,UI.Inventory.DISMANTLE_UNWORN.get_center())
 UI.touch_town(stage,UI.Inventory.SALE_CONFIRM.get_center())
 check(batch_profile.gear_amount("dock_spear")==2 and batch_profile.carried_gear_amount("dock_spear")==1 and batch_profile.gear_amount("leather_coat")==0,"batch consumes one loose duplicate and all other unowned-by-loadout gear")
 check(batch_profile.state.equipped==unmodified.equipped and batch_profile.state.vault==unmodified.vault and batch_profile.state.cargo==unmodified.cargo,"batch protects wearables, storage and collectibles")
 for id in proceeds:
  check(batch_profile.material_amount(id)==int(proceeds[id]),"batch pays displayed salvage amount: "+id)
 check(batch_profile.quick_dismantle().is_empty() and v.dismantle_offer.is_empty(),"empty selection cannot split again")
 stage.free()
 print("SHOP Lv. 5 blue set: retail %d gold"%early_blue_total)
 print("STARTER reached Lv. %d, equipped %d/9, gold %d, iron %d"%[starter.level(),fitted,starter.state.gold,starter.state.iron])
 for label in failures:push_error(label)
 print("FORGE MATERIALS: %d checks, %d failures"%[checks,failures.size()])
 quit(int(not failures.is_empty()))

func blue_stock(profile:P)->Array:
 var band:=P.Armory.band_for(profile.level())
 var out:Array=[]
 for slot in P.SLOTS:
  var kind:="spear" if slot=="weapon" else ("light" if slot in P.ARMOR_SLOTS else "accessory")
  out.append(P.Armory.key(band,1,slot,kind))
 return out
