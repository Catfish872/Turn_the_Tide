extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
const I=preload("res://world/harbor_inventory.gd")
var stage
var checks:=0
var failures:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,message:String)->void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",message)

func tap(point:Vector2)->void:
 stage.touch(4,point,true)
 stage.touch(4,point,false)

func select(id:String,at_corner:=false)->void:
 var v:=I.state(stage)
 var all:=I.rows(stage,v)
 var index:int=all.find_custom(func(row):return row.id==id)
 assert(index>=0)
 v.page=floori(float(index)/I.PAGE_ITEMS)
 var r:=I.grid_rect(index%I.PAGE_ITEMS)
 tap(r.end-Vector2(2,2) if at_corner else r.get_center())

func run()->void:
 var item_lane:=Rect2(398,205,462,320)
 var bag_cells:Array[Rect2]=[]
 for i in I.PAGE_ITEMS:
  var cell:=I.grid_rect(i)
  check(item_lane.encloses(cell) and cell.size.x>=72 and not bag_cells.any(func(other):return other.intersects(cell)), "large backpack grid fits the item lane: %d"%i)
  bag_cells.append(cell)
 for side in range(2):
  var lane:=Rect2(70+side*395,210,372,312)
  var vault_cells:Array[Rect2]=[]
  for i in I.VAULT_PAGE_SIZE:
   var cell:=I.vault_cell(side,i)
   check(lane.encloses(cell) and cell.size.x>=64 and not vault_cells.any(func(other):return other.intersects(cell)), "large vault grid fits side %d cell %d"%[side,i])
   vault_cells.append(cell)
 stage=Level.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.set_process_input(false)
 var path:="user://saves/inventory_%d.json"%Time.get_ticks_usec()
 stage.harbor=P.new(path)
 stage.enter_harbor()
 var p:P=stage.harbor
 var base:=p.state.duplicate(true)
 base.owned.assign(P.Catalog.item_book(P.BASE_ITEMS).keys())
 base.equipped={"weapon":"watch_spear","coat":"watch_coat"}
 base.cargo={"seal":2,"seal@25":3,"compass@15":2}
 check(p.commit(base),"existing equipment and old/leveled collectibles load with no migration")
 tap(UI.STREET_GEAR.get_center())
 check(stage.harbor_tab==3 and stage.harbor_owned,"street opens unified inventory")
 var v:=I.state(stage)
 select("gear:dock_spear",true)
 check(v.selected=="gear:dock_spear" and p.state.equipped.weapon=="watch_spear","corner of the whole item cell opens detail without wearing")
 select("gear:dock_spear")
 tap(I.COMPARE.get_center())
 check(stage.harbor_compare=="dock_spear" and p.state.equipped.weapon=="watch_spear","full comparison is read only")
 tap(Vector2(913,192))
 tap(I.EQUIP.get_center())
 check(p.state.equipped.weapon=="dock_spear" and p.state.owned.has("watch_spear"),"only explicit replacement changes equipped; old gear remains")
 var prior_grade=p.state.get("enhancements",{}).duplicate()
 p.state.enhancements={"weapon":10}
 var shown:=I.enhanced_weapon_panel(p,"dock_spear")
 var bonus:Dictionary=p.enhancement_quote("weapon").bonus
 var base_attack:=4.5*float(P.ITEMS.dock_spear.atk)
 check(shown.grade==10 and is_equal_approx(float(shown.physical_attack),base_attack+bonus.attack) and is_equal_approx(float(shown.magical_attack),base_attack+bonus.attack),"physical and magical item attack include the bonus directly")
 check(is_equal_approx(float(shown.strength),float(bonus.four)+2.0) and is_equal_approx(float(shown.vitality),float(bonus.four)),"item attributes combine the existing affix and enhancement")
 check(I.enhanced_weapon_panel(p,"watch_spear").is_empty() and p.state.equipped.weapon=="dock_spear","spare item does not appear upgraded")
 check(stage.FontR.get_string_size("魔法攻击 +1234.5",HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<153,"enhanced attack fits its stats column")
 p.state.enhancements=prior_grade
 tap(I.slot_rect(0).get_center())
 check(v.selected=="gear:dock_spear","equipped slots also open details")
 tap(I.PART.get_center())
 check(v.slot==0 and I.rows(stage,v).all(func(row):return row.slot==0),"same-part filter finds previous gear")
 select("gear:watch_spear")
 tap(I.EQUIP.get_center())
 check(p.state.equipped.weapon=="watch_spear","can find and put previous gear back")
 tap(I.tab_rect(0).get_center())
 tap(I.SORT.get_center())
 tap(I.sort_rect(3).get_center())
 var sorted:=I.rows(stage,v)
 check(v.sort==3 and sorted[0].price>=sorted[1].price and sorted[1].price>=sorted[-1].price,"direct sort menu orders by coin per item")
 tap(I.NEXT.get_center())
 check(v.page==1,"explicit next page from many items")
 tap(I.PREV.get_center())
 check(v.page==0,"previous page does not wrap")
 tap(I.tab_rect(2).get_center())
 check(I.rows(stage,v).size()==3,"legacy and leveled collectibles remain separately visible")
 select("cargo:seal@25",true)
 check(v.selected=="cargo:seal@25" and p.state.cargo["seal@25"]==3,"collectible hit box selects without selling")
 var price:=int(P.cargo_info("seal@25").price)
 var gold:int=p.state.gold
 tap(I.SELL_ONE.get_center())
 check(p.state.gold==gold and v.offer=={"cargo:seal@25":1},"single-item sale must be confirmed")
 tap(I.SALE_CANCEL.get_center())
 check(p.state.gold==gold and v.offer.is_empty(),"cancelled sale keeps item and money")
 tap(I.SELL_ONE.get_center())
 tap(I.SALE_CONFIRM.get_center())
 check(p.state.gold==gold+price and p.state.cargo["seal@25"]==2 and p.state.cargo.seal==2,"only the chosen stack is partially sold")
 tap(I.tab_rect(0).get_center())
 tap(I.BATCH.get_center())
 select("cargo:seal")
 tap(I.SELL_STACK.get_center())
 select("gear:dock_spear")
 tap(I.SELL_STACK.get_center())
 select("gear:watch_spear")
 tap(I.SELL_STACK.get_center())
 check(v.basket=={"cargo:seal":2,"gear:dock_spear":1},"same basket mixes collectibles and old equipment; excludes worn gear")
 tap(I.PREVIEW_SALE.get_center())
 var gross:=2*int(P.CARGO.seal.price)+P.gear_sale_price("dock_spear")
 tap(I.SALE_CONFIRM.get_center())
 check(p.state.gold==gold+price+gross and not p.state.cargo.has("seal") and not p.state.owned.has("dock_spear"),"mixed sale produces one persisted wallet credit")
 var saved:=P.new(path)
 check(saved.state.gold==p.state.gold and saved.state.equipped.weapon=="watch_spear" and saved.state.cargo["seal@25"]==2,"reload sees the complete transaction")
 check(p.sell_inventory({"gear:watch_spear":1,"cargo:seal@25":2})==0 and p.state.cargo["seal@25"]==2,"equipped item rejects entire mixed sale")
 check(p.sell_inventory({"gear:leather_coat":1,"cargo:seal@25":3})==0 and p.state.owned.has("leather_coat"),"stale stack rejects entire mixed sale")
 p.blocked=true
 var immutable:=JSON.stringify(p.state)
 check(p.sell_inventory({"gear:leather_coat":1,"cargo:seal@25":1})==-1 and JSON.stringify(p.state)==immutable,"failed persistence keeps both item classes and wallet unchanged")
 p.blocked=false
 tap(I.tab_rect(2).get_center())
 select("cargo:seal@25")
 tap(I.SELL_STACK.get_center())
 tap(I.PREVIEW_SALE.get_center())
 check(not v.offer.is_empty(),"mixed mode presents a preview")
 tap(Vector2(26,28))
 check(JSON.stringify(p.state)==immutable and v.offer.is_empty(),"outside tap cancels a pending sale without click-through")
 check(stage.harbor_tab==-1 and not stage.harbor_owned,"outside tap closes the equipment page")
 stage.harbor_tab=1
 tap(UI.TRADER_INVENTORY.get_center())
 check(stage.harbor_owned and stage.harbor_tab==1,"merchant opens the same gear and collectibles sale view")
 tap(Vector2(26,28))
 check(not stage.harbor_owned and stage.harbor_tab==1,"outside tap returns to the shop with no click-through")
 var shop_slot:=UI.row_rect(0)
 var prior:Dictionary=p.state.equipped.duplicate()
 tap(shop_slot.get_center())
 check(not stage.harbor_compare.is_empty() and p.state.equipped==prior,"shop item row also previews except on its action button")
 tap(Vector2(913,192))
 stage.harbor_tab=-1
 tap(UI.STREET_GEAR.get_center())
 tap(I.VAULT.get_center())
 check(v.vault_open and I.vault_rows(stage,v,0).all(func(row):return not row.worn),"warehouse side-by-side split excludes worn gear from transfers")
 for token in ["gear:leather_coat","cargo:seal@25"]:
  var bag:=I.vault_rows(stage,v,0)
  var position:=bag.find_custom(func(row):return row.id==token)
  check(position>=0,"can locate "+token+" in carried grid")
  v.vault_page[0]=floori(float(position)/I.VAULT_PAGE_SIZE)
  tap(I.vault_cell(0,position%I.VAULT_PAGE_SIZE).get_center())
  tap(I.VAULT_DEPOSIT.get_center())
 check(p.is_stored("leather_coat") and p.state.owned.has("leather_coat") and p.vault_contents().cargo["seal@25"]==2 and not p.state.cargo.has("seal@25"),"gear and stack moved safely while preserving ownership")
 check(p.sell_inventory({"gear:leather_coat":1})==0 and not p.can_wear("leather_coat"),"stored gear cannot be sold or equipped through any normal entry point")
 check(P.new(path).is_stored("leather_coat") and P.new(path).vault_contents().cargo["seal@25"]==2,"warehouse survives reload")
 check(not p.move_vault("gear:watch_spear",true).is_empty() and not p.is_stored("watch_spear"),"equipped item stays out of warehouse")
 tap(I.VAULT_BACK.get_center())
 var quick_gold:int=p.state.gold
 var offer:=p.quick_sale()
 var quick_price:=p.inventory_sale_quote(offer)
 tap(I.SELL_UNWORN.get_center())
 check(v.offer==offer and p.state.gold==quick_gold and quick_price>0,"one-tap previews spare equipment and carried collectibles")
 check(not v.offer.has("gear:leather_coat") and not v.offer.has("gear:watch_spear") and not v.offer.has("cargo:seal@25") and v.offer.get("cargo:compass@15")==2 and v.quick_offer,"one-tap includes carried collectibles but excludes the warehouse and worn gear")
 tap(I.SALE_CONFIRM.get_center())
 check(p.state.gold==quick_gold+quick_price and p.state.owned.size()==3 and p.state.cargo.is_empty() and p.vault_contents().cargo["seal@25"]==2,"mixed quote pays exactly once and leaves stored collectibles intact")
 tap(I.VAULT.get_center())
 var held:=I.vault_rows(stage,v,1)
 var stored_position:=held.find_custom(func(row):return row.id=="gear:leather_coat")
 tap(I.vault_cell(1,stored_position).get_center())
 tap(I.VAULT_TAKE.get_center())
 check(not p.is_stored("leather_coat") and p.quick_sale().has("gear:leather_coat"),"withdrawal returns gear to editable and sellable bag")
 var stored_cargo_position:=I.vault_rows(stage,v,1).find_custom(func(row):return row.id=="cargo:seal@25")
 tap(I.vault_cell(1,stored_cargo_position).get_center())
 p.blocked=true
 tap(I.VAULT_TAKE.get_center())
 check(not p.state.cargo.has("seal@25") and p.vault_contents().cargo["seal@25"]==2,"failed save never removes stored stack")
 p.blocked=false
 var bad:=p.state.duplicate(true)
 bad.vault.gear=["watch_spear"]
 check(not P.valid(bad),"save validator rejects inconsistent equipped-and-stored data")
 var stale:=p.quick_sale()
 check(stale.has("gear:leather_coat"),"withdrawn gear can enter a new quote")
 check(p.move_vault("gear:leather_coat",true)=="已存入仓库","gear can return to warehouse")
 check(p.sell_inventory(stale)==0 and p.is_stored("leather_coat"),"an obsolete quote cannot sell newly protected gear")
 var duplicate_key:="watch_spear"
 var duplicate_token:="gear:"+duplicate_key
 var recovered:=p.complete("warehouse",117,[P.gear_loot(duplicate_key),P.gear_loot(duplicate_key)])
 check(recovered.get("loot_gear",[]).count(duplicate_key)==2 and p.gear_amount(duplicate_key)==3,"extraction saves both duplicate copies alongside the equipped one")
 var counted:=I.vault_rows(stage,v,0).filter(func(row):return row.id==duplicate_token)
 check(counted.size()==1 and counted[0].count==2,"warehouse grid groups only the two movable spare copies")
 var spare_index:=I.vault_rows(stage,v,0).find_custom(func(row):return row.id==duplicate_token)
 if spare_index>=0:
  v.vault_page[0]=floori(float(spare_index)/I.VAULT_PAGE_SIZE)
  tap(I.vault_cell(0,spare_index%I.VAULT_PAGE_SIZE).get_center())
  tap(I.VAULT_DEPOSIT.get_center())
 check(p.stored_gear_amount(duplicate_key)==1 and p.sellable_gear_amount(duplicate_key)==1 and p.state.equipped.weapon==duplicate_key,"deposit moves one spare and keeps the equipped copy")
 tap(I.VAULT_BACK.get_center())
 tap(I.SELL_UNWORN.get_center())
 check(v.offer.get(duplicate_token,0)==1 and p.inventory_sale_quote({duplicate_token:2})==0,"quick-sale selects exactly one loose copy, not the worn or stored copies")
 tap(I.SALE_CONFIRM.get_center())
 var reloaded:=P.new(path)
 check(not reloaded.blocked and reloaded.gear_amount(duplicate_key)==2 and reloaded.stored_gear_amount(duplicate_key)==1 and reloaded.state.equipped.weapon==duplicate_key,"reload after sale retains one equipped copy and one separately stored")
 check(p.move_vault(duplicate_token,false)=="已取回物品栏" and p.sellable_gear_amount(duplicate_key)==1,"withdrawal restores the spare, still protecting the equipped copy")
 var cargo_only:=p.state.duplicate(true)
 cargo_only.cargo["compass@15"]=2
 # Add a collectible-only preview without touching the active loadout.
 check(p.commit(cargo_only),"set up a carried collectible stack")
 var cash_before:int=p.state.gold
 var mixed:=p.quick_sale()
 check(mixed.has("cargo:compass@15"),"collectible stack is visible to the quote")
 check(p.move_vault("cargo:compass@15",true)=="已存入仓库","a quoted collectible stack can be protected before confirmation")
 check(p.sell_inventory(mixed)==0 and p.state.gold==cash_before and p.vault_contents().cargo["compass@15"]==2,"stale mixed quote preserves both collectible stack and spare gear")
 check(p.move_vault("cargo:compass@15",false)=="已取回物品栏","withdraw collectible stack")
 for key in p.state.owned:
  while p.sellable_gear_amount(key)>0:
   if p.move_vault("gear:"+key,true)!="已存入仓库":break
 tap(I.SELL_UNWORN.get_center())
 check(v.offer=={"cargo:compass@15":2} and v.quick_offer,"quick-sale works when only collectibles are sellable")
 tap(I.SALE_CANCEL.get_center())
 check(not v.quick_offer and p.state.cargo.get("compass@15")==2,"cancelling collectible-only preview changes nothing")
 var capacity:=p.state.duplicate(true)
 capacity.vault.cargo.clear()
 for key in P.CARGO:
  for lv in range(5,51):
   if P.cargo_key(key,lv)!="compass@15" and capacity.vault.gear.size()+capacity.vault.cargo.size()<P.VAULT_CAPACITY:
    capacity.vault.cargo[P.cargo_key(key,lv)]=1
 check(p.commit(capacity),"warehouse persists a full grid")
 check(p.move_vault("cargo:compass@15",true)=="仓库已满" and p.state.cargo["compass@15"]==2,"warehouse overflow preserves carried stack")
 DirAccess.remove_absolute(path)
 stage.queue_free()
 await process_frame
 print("HARBOR INVENTORY ",checks," checks; ",failures," failures")
 quit(int(failures>0))
