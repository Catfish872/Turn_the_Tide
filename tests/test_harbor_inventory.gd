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
 stage=Level.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.set_process_input(false)
 var path:="user://saves/inventory_%d.json"%Time.get_ticks_usec()
 stage.harbor=P.new(path)
 stage.enter_harbor()
 var p:P=stage.harbor
 var base:=p.state.duplicate(true)
 base.owned.assign(P.ITEMS.keys())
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
 DirAccess.remove_absolute(path)
 stage.queue_free()
 await process_frame
 print("HARBOR INVENTORY ",checks," checks; ",failures," failures")
 quit(int(failures>0))
