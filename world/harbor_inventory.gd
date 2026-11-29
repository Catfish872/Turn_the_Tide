extends RefCounted
## One view for equipped slots, stored gear, collectible stacks and sale. Only
## explicit action buttons may mutate the profile; slots always select.
const P=preload("res://world/harbor_progress.gd")
const Stats=preload("res://world/character_stats.gd")
const InventorySkin=preload("res://world/inventory_skin.gd")
const HUD=preload("res://world/battle_hud.gd")
const Forged=preload("res://world/forged_ui.gd")
const HERO=preload("res://assets/crew/hero1.png")
const PANEL:=Rect2(57,49,1166,621)
const CLOSE:=Rect2(1138,67,62,49)
const EQUIP:=Rect2(878,504,141,48)
const SELL_ONE:=Rect2(1026,504,169,48)
const DISMANTLE:=Rect2(1061,433,134,43)
const COMPARE:=Rect2(878,559,317,47)
const PART:=Rect2(1073,120,122,38)
const CLEAR_PART:=Rect2(666,162,179,42)
const SORT_PANEL:=Rect2(667,157,180,174)
const SELL_STACK:=Rect2(878,559,317,47)
const BATCH:=Rect2(418,600,157,42)
const PREVIEW_SALE:=Rect2(591,600,254,42)
const VAULT:=Rect2(81,613,295,41)
const SELL_UNWORN:=PREVIEW_SALE
const FORGE_SELL:=Rect2(591,600,120,42)
const DISMANTLE_UNWORN:=Rect2(721,600,124,42)
const VAULT_BACK:=Rect2(1000,67,124,49)
const VAULT_DEPOSIT:=Rect2(878,462,317,49)
const VAULT_TAKE:=Rect2(878,518,317,49)
const VAULT_COLS:=5
const VAULT_PAGE_SIZE:=VAULT_COLS*4
const VAULT_CELL_SIZE:=66.0
const VAULT_STEP:=70.0
const BETTER:=Color("#cfe569")
const WORSE:=Color("#ff6866")
const SALE_PANEL:=Rect2(407,219,466,282)
const SALE_CONFIRM:=Rect2(652,423,182,49)
const SALE_CANCEL:=Rect2(446,423,182,49)
const STATS:=Rect2(81,561,137,46)
const SUPPLIES:=Rect2(226,561,150,46)
const PREV:=Rect2(418,531,115,47)
const NEXT:=Rect2(730,531,115,47)
const SORT:=Rect2(668,108,177,45)
const ORDER:=["稀有度","等级","部位","售价"]
const TABS:=["全部","装备","收藏品"]
const GRID_COLS:=5
const PAGE_ITEMS:=GRID_COLS*4
const CELL_SIZE:=74.0
const STEP:=Vector2(80,78)
static var hero_region:=Rect2()

static func state(s)->Dictionary:
 if not s.has_meta("town_inventory"):
  s.set_meta("town_inventory",{"tab":0,"sort":0,"slot":-1,"sort_popup":false,"page":0,"selected":"","basket":{},"batch":false,"offer":{},"quick_offer":false,"notice":"","rows":[],"key":[],"vault_open":false,"vault_page":[0,0],"vault_side":-1,"vault_key":[],"vault_rows":[[],[]]})
 return s.get_meta("town_inventory")

static func reset(s)->void:
 var v:=state(s)
 v.selected=""
 v.sort_popup=false
 v.offer={}
 v["dismantle"]=""
 v["dismantle_offer"]={}
 v.quick_offer=false
 v.basket={}
 v.batch=false
 v.notice=""
 v.vault_open=false
 v.vault_page=[0,0]
 v.vault_side=-1

static func open(s)->void:
 s.clear_combat_input()
 s.harbor_compare=""
 s.harbor_owned=true
 reset(s)
 if s.harbor_tab==1:
  var v:=state(s)
  v.tab=0
  v.slot=-1
  v.page=0

static func close(s)->void:
 reset(s)
 s.harbor_owned=false
 s.harbor_compare=""
 if s.harbor_tab==3:s.harbor_tab=-1
 s.harbor_notice=""

static func item_grid(p,category:int,sort:int,slot:=-1,stored:=false)->Array[Dictionary]:
 var items:Array[Dictionary]=[]
 if category!=2:
  for key:String in p.state.owned:
   var count:int=p.stored_gear_amount(key) if stored else p.carried_gear_amount(key)
   if count==0:continue
   var item:Dictionary=P.ITEMS[key]
   if slot!=-1 and P.SLOTS.find(item.slot)!=slot:continue
   items.append({"id":"gear:"+key,"key":key,"kind":"gear","name":item.name,"level":int(item.get("level",1)),"rarity":int(item.rarity),"slot":P.SLOTS.find(item.slot),"price":P.gear_sale_price(key),"count":count,"sellable":0 if stored else p.sellable_gear_amount(key),"worn":not stored and p.state.equipped.get(item.slot,"")==key})
 if category!=1 and slot==-1:
  var cargo:Dictionary=p.vault_contents().cargo if stored else p.state.cargo
  for key:String in cargo:
   var n:=int(cargo[key])
   if n<1:continue
   var item:=P.cargo_info(key)
   items.append({"id":"cargo:"+key,"key":key,"kind":"cargo","name":item.name,"level":maxi(1,int(key.get_slice("@",1))),"rarity":int(item.rarity),"slot":P.SLOTS.size(),"price":int(item.price),"count":n,"sellable":0 if stored else n,"worn":false})
 var by:String=["rarity","level","slot","price"][sort]
 items.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
  if a[by]!=b[by]:return int(a[by])<int(b[by]) if by=="slot" else int(a[by])>int(b[by])
  if a.rarity!=b.rarity:return a.rarity>b.rarity
  if a.level!=b.level:return a.level>b.level
  if a.slot!=b.slot:return a.slot<b.slot
  return String(a.id)<String(b.id))
 return items

static func rows(s,v:Dictionary)->Array:
 # commit() replaces the profile dictionary; comparing the actual collections
 # also handles a caller editing a test fixture or reloading a save.
 var p=s.harbor
 var signature:=[int(v.tab),int(v.sort),int(v.slot),p.state.owned,p.state.get("gearCopies",{}),p.state.cargo,p.state.equipped,p.vault_contents().gear]
 if signature!=v.key:
  v.rows=item_grid(p,v.tab,v.sort,v.slot)
  v.key=signature.duplicate(true)
 return v.rows

static func pages(items:Array)->int:
 return maxi(1,ceili(float(items.size())/PAGE_ITEMS))

static func grid_rect(i:int)->Rect2:
 return Rect2(Vector2(432+(i%GRID_COLS)*STEP.x,214+floori(float(i)/GRID_COLS)*STEP.y),Vector2.ONE*CELL_SIZE)

static func slot_rect(i:int)->Rect2:
 var left:=i<5
 return Rect2(75 if left else 315,167+(i if left else i-5)*76.0,66,66)

static func tab_rect(i:int)->Rect2:
 return Rect2(418+i*79,108,75,45)

static func sort_rect(i:int)->Rect2:
 return Rect2(670,158+i*43,174,42)

static func chosen(s,v:Dictionary)->Dictionary:
 if str(v.selected).is_empty():return {}
 for row in rows(s,v):
  if row.id==v.selected:return row
 # Equipped slots always work even while looking at the collectibles tab.
 if str(v.selected).begins_with("gear:"):
  for row in item_grid(s.harbor,1,v.sort):
   if row.id==v.selected:return row
 return {}

static func draw_cell(s,ui:Script,r:Rect2,row:Dictionary,selected:bool,marked:=false)->void:
 var rarity:int=row.get("rarity",-1)
 var hue:Color=ui.CARGO_COLORS[rarity] if rarity>=0 else Color("#384153")
 InventorySkin.socket(s,r,hue,selected)
 if row.get("kind","")=="gear":
  var slot:String=P.SLOTS[int(row.slot)]
  ui.gear_icon(s,slot,r.grow(-5),rarity,str(row.get("key","")))
 elif row.get("kind","")=="cargo":
  ui.cache_icon(s,str(row.key).get_slice("@",0),r.grow(-6))
 if bool(row.get("worn",false)):
  s.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(18,18)),Color("#143331"))
  HUD.write(s,r.position+Vector2(5,17),"已",13,HUD.JADE)
 if int(row.get("count",1))>1:
  HUD.write(s,Vector2(r.position.x+2,r.end.y-5),"×%d"%int(row.count),13,HUD.GOLD,r.size.x-6,HORIZONTAL_ALIGNMENT_RIGHT,2)
 if marked:
  var badge:=Vector2(r.end.x-21,r.position.y+3)
  s.draw_rect(Rect2(badge,Vector2(18,18)),Color("#784e31"))
  HUD.write(s,badge+Vector2(4,15),"✓",14,HUD.IVORY)

static func enhanced_weapon_panel(profile,key:String)->Dictionary:
 var item:Dictionary=P.ITEMS.get(key,{})
 if item.get("slot","")!="weapon" or profile.state.equipped.get("weapon","")!=key:return {}
 var grade:int=profile.enhancement_level("weapon")
 if grade<=0:return {}
 var bonus:=P.Enhance.bonus("weapon",int(item.get("level",1)),grade)
 var affixes:Dictionary=Stats.item_affixes(key,item).get("stats",{})
 var attack:=4.5*float(item.get("atk",0))+float(bonus.attack)
 var values:={"grade":grade,"physical_attack":attack+float(affixes.get("physical_attack",0)),
  "magical_attack":attack+float(affixes.get("magical_attack",0))}
 for attribute in ["strength","intelligence","vitality","spirit"]:
  values[attribute]=float(bonus.four)+float(affixes.get(attribute,0))
 return values

static func draw(s,ui:Script)->void:
 var v:=state(s)
 if v.vault_open:
  draw_vault(s,ui,v)
  return
 var p=s.harbor
 var all:=rows(s,v)
 var page_count:=pages(all)
 v.page=clampi(int(v.page),0,page_count-1)
 InventorySkin.window(s,PANEL)
 HUD.write(s,Vector2(82,93),"物品栏",30,HUD.GOLD)
 ui.draw_wallet(s,Vector2(772,79),168,18)
 ui.action(s,CLOSE,"关闭")
 for x in [398,860]:
  s.draw_line(Vector2(x,108),Vector2(x,641),Color("#544c45"),1,true)
 HUD.write(s,Vector2(81,144),"已穿戴",21,HUD.IVORY)
 HUD.write(s,Vector2(230,144),("铁脊 · %d 级" if p.class_id==1 else "赤翎 · %d 级")%p.level(),17,HUD.BONE,144,HORIZONTAL_ALIGNMENT_RIGHT)
 var figure:=Rect2(143,179,170,320)
 var mid:=figure.get_center()
 HUD.bevel(s,figure,11,Color("#211e2b"),Color("#5d4c43"))
 s.draw_circle(mid,71,Color("#302831"),true,-1,true)
 s.draw_arc(mid,69,0,TAU,64,Color("#796049"),1.0,true)
 if not hero_region.has_area():hero_region=Forged.visible_source(HERO)
 if p.class_id==1:
  var portrait:Texture2D=preload("res://assets/knight/portrait.webp")
  s.draw_texture_rect(portrait,Rect2(figure.get_center()-Vector2(80,120),Vector2(160,240)),false)
 else:
  s.draw_texture_rect_region(HERO,Forged.fit_figure(figure.grow(-6),hero_region,242),hero_region,Color.WHITE,false,true)
 for i in P.SLOTS.size():
  var id:String=p.state.equipped.get(P.SLOTS[i],"")
  var r:=slot_rect(i)
  var cell:Dictionary={"kind":"gear","key":id,"slot":i}
  if id!="":cell["rarity"]=P.ITEMS[id].rarity
  draw_cell(s,ui,r,cell,id!="" and "gear:"+id==v.selected)
  HUD.write(s,Vector2(r.position.x,r.end.y+11),P.SLOT_NAMES[i],11,HUD.BONE,r.size.x,HORIZONTAL_ALIGNMENT_CENTER,1)
 ui.action(s,STATS,"人物属性")
 ui.action(s,SUPPLIES,"消耗品")
 ui.action(s,VAULT,"仓库")
 for i in TABS.size():ui.action(s,tab_rect(i),TABS[i],true,int(v.tab)==i)
 ui.action(s,SORT,"排序 · "+ORDER[int(v.sort)])
 HUD.write(s,Vector2(420,192),"%d 项"%all.size(),16,HUD.BONE)
 if int(v.slot)>=0:ui.action(s,CLEAR_PART,P.SLOT_NAMES[int(v.slot)]+" · 清除")
 var start:=int(v.page)*PAGE_ITEMS
 for i in PAGE_ITEMS:
  var row:Dictionary=all[start+i] if start+i<all.size() else {}
  draw_cell(s,ui,grid_rect(i),row,not row.is_empty() and row.id==v.selected,v.basket.has(row.get("id","")))
 ui.action(s,PREV,"上一页",int(v.page)>0)
 ui.action(s,NEXT,"下一页",int(v.page)<page_count-1)
 HUD.write(s,Vector2(544,562),"%d / %d"%[int(v.page)+1,page_count],19,HUD.BONE,175,HORIZONTAL_ALIGNMENT_CENTER)
 ui.action(s,BATCH,"退出批量" if v.batch else "批量出售",true,v.batch)
 if v.batch:
  ui.action(s,PREVIEW_SALE,"结算 %d 项 · %d 金币"%[v.basket.size(),p.inventory_sale_quote(v.basket)],not v.basket.is_empty(),true)
 elif s.harbor_tab==2:
  ui.action(s,FORGE_SELL,"一键出售",not p.quick_sale().is_empty())
  ui.action(s,DISMANTLE_UNWORN,"一键分解",not p.quick_dismantle().is_empty())
 else:
  ui.action(s,SELL_UNWORN,"一键出售",not p.quick_sale().is_empty(),false)
 draw_detail(s,ui,v)
 if not str(v.notice).is_empty():HUD.write(s,Vector2(878,637),v.notice,16,HUD.GOLD,317)
 if v.sort_popup:
  HUD.bevel(s,SORT_PANEL,7,Color("#263040"),HUD.BRASS)
  for i in ORDER.size():ui.action(s,sort_rect(i),ORDER[i],true,int(v.sort)==i)
 if not v.offer.is_empty():draw_sale(s,ui,v)
 var dismantle_offer:Dictionary=v.get("dismantle_offer",{})
 if not dismantle_offer.is_empty():draw_dismantle(s,ui,dismantle_offer)
 elif not str(v.get("dismantle","")).is_empty():draw_dismantle(s,ui,{str(v.dismantle):1},str(v.dismantle))

static func draw_detail(s,ui:Script,v:Dictionary)->void:
 var p=s.harbor
 HUD.write(s,Vector2(878,142),"物品详情",21,HUD.IVORY)
 var row:=chosen(s,v)
 if row.is_empty():
  HUD.write(s,Vector2(878,196),"点选格子查看物品",17,HUD.BONE)
  return
 var hue:Color=ui.CARGO_COLORS[row.rarity]
 draw_cell(s,ui,Rect2(878,167,62,62),row,false)
 var enhanced:=enhanced_weapon_panel(p,row.key) if row.kind=="gear" else {}
 var label:String=row.name if enhanced.is_empty() else "+%d %s"%[enhanced.grade,row.name]
 HUD.write(s,Vector2(953,192),label,23,hue,242)
 if row.kind=="gear":
  ui.action(s,PART,"同部位",true,int(v.slot)==int(row.slot))
  var item:Dictionary=P.ITEMS[row.key]
  HUD.write(s,Vector2(953,217),"%d 级 · %s"%[row.level,P.item_category(row.key)],16,HUD.BONE,242)
  var now:String=p.state.equipped.get(item.slot,"")
  var current:String=P.ITEMS[now].name if now!="" else "空"
  HUD.write(s,Vector2(878,268),"当前穿戴：%s"%current,17,HUD.BONE,317)
  var accessory:=P.Armory.ACCESSORY_RESISTANCES.has(item.slot)
  if accessory:
   var stats:Dictionary=Stats.item_affixes(row.key,item).get("stats",{})
   var old_stats:Dictionary=Stats.item_affixes(now,P.ITEMS.get(now,{})).get("stats",{}) if now!="" else {}
   var fields:Array=[["max_mp","魔力"],["magical_defense","魔法防御"]]
   for stat in P.Armory.ACCESSORY_RESISTANCES[item.slot]:
    for field in Stats.FIELDS:
     if field[0]==stat:fields.append([field[0],field[1]])
   for i in range(fields.size()):
    var key:String=fields[i][0]
    var amount:=float(stats.get(key,0.0))
    var delta:=amount-float(old_stats.get(key,0.0))
    var color:=HUD.IVORY if is_zero_approx(delta) else (BETTER if delta>0 else WORSE)
    HUD.write(s,Vector2(878,303+i*25),"%s +%s"%[fields[i][1],Stats.format_value(key,amount)],17,color,196)
    if not is_zero_approx(delta):HUD.write(s,Vector2(1090,303+i*25),("+" if delta>0 else "−")+Stats.format_value(key,absf(delta)),16,color,105,HORIZONTAL_ALIGNMENT_RIGHT)
  elif not enhanced.is_empty():
   HUD.write(s,Vector2(878,303),"物理攻击 +%.1f"%enhanced.physical_attack,16,HUD.IVORY,153)
   HUD.write(s,Vector2(1038,303),"魔法攻击 +%.1f"%enhanced.magical_attack,16,HUD.IVORY,157)
   HUD.write(s,Vector2(878,329),"力量 +%.1f"%enhanced.strength,16,HUD.IVORY,153)
   HUD.write(s,Vector2(1038,329),"智力 +%.1f"%enhanced.intelligence,16,HUD.IVORY,157)
   HUD.write(s,Vector2(878,355),"体力 +%.1f"%enhanced.vitality,16,HUD.IVORY,153)
   HUD.write(s,Vector2(1038,355),"精神 +%.1f"%enhanced.spirit,16,HUD.IVORY,157)
   if item.get("hp",0)>0:HUD.write(s,Vector2(878,381),"生命 +%d"%int(item.hp),16,HUD.IVORY,153)
   if item.get("guard",0)>0:HUD.write(s,Vector2(1038,381),"减伤 +%d"%int(item.guard),16,HUD.IVORY,157)
  else:
   var y:=306
   for field in [["atk","基础攻击",4.5],["hp","生命",1.0],["guard","减伤",1.0]]:
    var amount:=int(item.get(field[0],0))
    var old:int=P.ITEMS.get(now,{}).get(field[0],0)
    if amount==0 and old==0:continue
    var change:=roundi(float(amount-old)*float(field[2]))
    HUD.write(s,Vector2(878,y),"%s +%d"%[field[1],roundi(float(amount)*float(field[2]))],17,HUD.IVORY if change==0 else (BETTER if change>0 else WORSE))
    if change!=0:HUD.write(s,Vector2(1052,y),"%+d"%change,17,BETTER if change>0 else WORSE)
    y+=28
  if item.slot in P.ARMOR_SLOTS:
   var stats:Dictionary=Stats.item_affixes(row.key,item).get("stats",{})
   var old_stats:Dictionary=Stats.item_affixes(now,P.ITEMS.get(now,{})).get("stats",{}) if now!="" else {}
   var primary:=P.Armory.armor_primary(P.item_category(row.key))
   for i in range(2):
    var key:String="physical_defense" if i==0 else primary
    var amount:=float(stats.get(key,0.0))
    var diff:=amount-float(old_stats.get(key,0.0))
    var color:=HUD.IVORY if is_zero_approx(diff) else (BETTER if diff>0 else WORSE)
    var caption:="物理防御" if i==0 else ("智力" if key=="intelligence" else "力量")
    HUD.write(s,Vector2(878+i*160,386),"%s +%.1f"%[caption,amount],15,color,153)
  var group:=str(item.get("set",""))
  if not group.is_empty():
   HUD.write(s,Vector2(878,416),P.Armory.set_name(group)+" · 套装",15,HUD.JADE,317)
  elif item.get("unexplored",false):
   HUD.write(s,Vector2(878,416),P.Armory.LORE,15,HUD.JADE,317)
  else:
   var effects:=Stats.item_special_lines(row.key,item)
   if not effects.is_empty():HUD.write(s,Vector2(878,416),effects[0],15,HUD.JADE,317)
  var gear_price: String="售价 %d 金币"%row.price
  if row.count>1:gear_price+=" · 可售 %d 件"%row.sellable
  HUD.write(s,Vector2(878,474),gear_price,17,HUD.GOLD)
  if not v.batch and s.harbor_tab==2 and int(row.sellable)>0:ui.action(s,DISMANTLE,"分解")
  if not v.batch:
   ui.action(s,COMPARE,"详细属性")
   ui.action(s,EQUIP,"已穿戴" if row.worn else ("更换" if p.can_wear(row.key) else "无法穿戴"),not row.worn and p.can_wear(row.key),not row.worn)
 else:
  var subtitle:="收藏品 · ×%d"%row.count
  if int(row.level)>1:subtitle+=" · %d 级"%row.level
  HUD.write(s,Vector2(953,217),subtitle,16,HUD.BONE,242)
  HUD.write(s,Vector2(878,268),P.CARGO_NOTES.get(str(row.key).get_slice("@",0),""),16,HUD.BONE,317)
  HUD.write(s,Vector2(878,319),"单件售价  %d 金币"%row.price,17,HUD.IVORY)
  HUD.write(s,Vector2(878,351),"整组售价  %d 金币"%(int(row.price)*int(row.count)),18,HUD.GOLD)
 var sellable:int=row.sellable
 if v.batch:
  ui.action(s,SELL_STACK,"移出出售清单" if v.basket.has(row.id) else "加入出售清单（%d 件）"%sellable,sellable>0 or v.basket.has(row.id),true)
 else:
  ui.action(s,SELL_ONE,"穿戴中" if sellable==0 else ("卖 1 件" if row.count>1 else "出售"),sellable>0)
  if sellable>1:ui.action(s,SELL_STACK,"卖整组 ×%d"%sellable,true,true)

static func draw_dismantle(s,ui:Script,selection:Dictionary,key:String="")->void:
 s.draw_rect(PANEL,Color("#080c14cc"))
 HUD.bevel(s,SALE_PANEL,12,Color("#21232d"),HUD.BRASS,1.5)
 HUD.write(s,Vector2(444,279),"确认分解" if key!="" else "分解未穿戴装备",27,HUD.GOLD)
 var count:=0
 for amount in selection.values():count+=int(amount)
 var caption:String="%d 件装备"%count if key=="" else P.ITEMS[key].name+" ×1"
 HUD.write(s,Vector2(444,321),caption,21,HUD.IVORY,390)
 var yields:Dictionary=s.harbor.dismantle_quote(selection)
 var lines:=P.Materials.names(yields)
 for i in range(0,lines.size(),2):
  HUD.write(s,Vector2(444,350+int(i/2)*22),"  ·  ".join(lines.slice(i,i+2)),17,HUD.GOLD,390)
 if key=="":HUD.write(s,Vector2(444,403),"已穿戴装备、仓库物品和收藏品保留",15,HUD.BONE)
 ui.action(s,SALE_CANCEL,"取消")
 ui.action(s,SALE_CONFIRM,"分解 %d 件"%count,not yields.is_empty(),true)

static func draw_sale(s,ui:Script,v:Dictionary)->void:
 s.draw_rect(PANEL,Color("#080c14cc"))
 HUD.bevel(s,SALE_PANEL,12,Color("#21232d"),HUD.BRASS,1.5)
 HUD.write(s,Vector2(444,279),"确认出售",27,HUD.GOLD)
 var gear:=0
 var cargo:=0
 for id:String in v.offer:
  if id.begins_with("gear:"):gear+=int(v.offer[id])
  else:cargo+=int(v.offer[id])
 var amount:=gear+cargo
 var value:int=s.harbor.inventory_sale_quote(v.offer)
 var line:="%d 项物品 · 共 %d 件"%[v.offer.size(),amount]
 if v.quick_offer:
  line="未穿戴装备 %d 件 · 收藏品 %d 件"%[gear,cargo]
 elif v.offer.size()==1:
  var token:String=v.offer.keys()[0]
  var key:=token.get_slice(":",1)
  var item:Dictionary=P.ITEMS[key] if token.begins_with("gear:") else P.cargo_info(key)
  line="%s ×%d"%[item.name,amount]
 HUD.write(s,Vector2(444,335),line,20,HUD.IVORY,390)
 HUD.write(s,Vector2(444,376),"将获得 %d 金币"%value,19,HUD.GOLD)
 if v.quick_offer:
  HUD.write(s,Vector2(444,402),"已穿戴装备和仓库物品保留",15,HUD.BONE)
 ui.action(s,SALE_CANCEL,"取消")
 ui.action(s,SALE_CONFIRM,"确认出售",value>0,true)

static func touch(s,at:Vector2)->void:
 var v:=state(s)
 var p=s.harbor
 if not PANEL.has_point(at) or CLOSE.has_point(at):
  close(s)
  return
 if v.vault_open:
  touch_vault(s,v,at)
  return
 var dismantle_offer:Dictionary=v.get("dismantle_offer",{})
 if not dismantle_offer.is_empty():
  if SALE_CONFIRM.has_point(at):
   v.notice=p.dismantle_inventory(dismantle_offer)
   v["dismantle_offer"]={}
  elif SALE_CANCEL.has_point(at) or not SALE_PANEL.has_point(at):v["dismantle_offer"]={}
  return
 var dismantle:=str(v.get("dismantle",""))
 if not dismantle.is_empty():
  if SALE_CONFIRM.has_point(at):
   v.notice=p.dismantle_gear(dismantle)
   v["dismantle"]=""
  elif SALE_CANCEL.has_point(at) or not SALE_PANEL.has_point(at):v["dismantle"]=""
  return
 if not v.offer.is_empty():
  if SALE_CONFIRM.has_point(at):
   var sold:int=p.sell_inventory(v.offer)
   v.notice="售出，获得 %d 金币"%sold if sold>0 else ("保存失败，物品已保留" if sold<0 else "物品已变动，未出售")
   if sold>0:v.basket.clear()
   v.offer={}
   v.quick_offer=false
  elif SALE_CANCEL.has_point(at) or not SALE_PANEL.has_point(at):
   v.offer={}
   v.quick_offer=false
  return
 if v.sort_popup:
  for i in ORDER.size():
   if sort_rect(i).has_point(at):
    v.sort=i
    v.page=0
    v.selected=""
    break
  v.sort_popup=false
  return
 if VAULT.has_point(at):
  v.vault_open=true
  v.vault_side=-1
  v.vault_page=[0,0]
  v.selected=""
  v.notice=""
  v.basket.clear()
  v.batch=false
  return
 if STATS.has_point(at):
  s.stat_page=0
  return
 if SUPPLIES.has_point(at):
  s.supply_menu=true
  return
 for i in P.SLOTS.size():
  if slot_rect(i).has_point(at):
   var id:String=p.state.equipped.get(P.SLOTS[i],"")
   v.selected="gear:"+id if id!="" else ""
   if id=="":
    v.tab=1
    v.slot=i
    v.page=0
   return
 for i in TABS.size():
  if tab_rect(i).has_point(at):
   v.tab=i
   v.slot=-1
   v.page=0
   v.selected=""
   return
 var all:=rows(s,v)
 v.page=clampi(int(v.page),0,pages(all)-1)
 if SORT.has_point(at):
  v.sort_popup=true
  return
 if int(v.slot)>=0 and CLEAR_PART.has_point(at):
  v.slot=-1
  v.page=0
  return
 if PREV.has_point(at) or NEXT.has_point(at):
  var next:=clampi(int(v.page)+(-1 if PREV.has_point(at) else 1),0,pages(all)-1)
  if next!=int(v.page):v.selected=""
  v.page=next
  return
 if BATCH.has_point(at):
  v.batch=not v.batch
  if not v.batch:v.basket.clear()
  return
 if not v.batch and s.harbor_tab==2 and DISMANTLE_UNWORN.has_point(at):
  v["dismantle_offer"]=p.quick_dismantle()
  return
 var sale_button:=FORGE_SELL if not v.batch and s.harbor_tab==2 else PREVIEW_SALE
 if sale_button.has_point(at):
  var selection:Dictionary=v.basket if v.batch else p.quick_sale()
  if p.inventory_sale_quote(selection)>0:
   v.offer=selection.duplicate()
   v.quick_offer=not v.batch
  return
 for i in mini(PAGE_ITEMS,all.size()-int(v.page)*PAGE_ITEMS):
  if grid_rect(i).has_point(at):
   v.selected=all[int(v.page)*PAGE_ITEMS+i].id
   return
 var row:=chosen(s,v)
 if row.is_empty():return
 if row.kind=="gear" and PART.has_point(at):
  v.tab=1
  v.slot=-1 if int(v.slot)==int(row.slot) else int(row.slot)
  v.page=0
  return
 if not v.batch and s.harbor_tab==2 and row.kind=="gear" and int(row.sellable)>0 and DISMANTLE.has_point(at):
  v["dismantle"]=row.key
  return
 if not v.batch and row.kind=="gear" and COMPARE.has_point(at):
  s.harbor_compare=row.key
  return
 if v.batch:
  if SELL_STACK.has_point(at):
   if v.basket.has(row.id):v.basket.erase(row.id)
   elif int(row.sellable)>0:v.basket[row.id]=row.sellable
 elif row.kind=="gear" and not row.worn and EQUIP.has_point(at):
  if p.can_wear(row.key):v.notice=p.equip(row.key)
 elif int(row.sellable)>0 and SELL_ONE.has_point(at):v.offer={row.id:1}
 elif int(row.sellable)>1 and SELL_STACK.has_point(at):v.offer={row.id:row.sellable}


static func vault_cell(side:int,index:int)->Rect2:
 return Rect2(Vector2(83+side*395+(index%VAULT_COLS)*VAULT_STEP,222+floori(float(index)/VAULT_COLS)*VAULT_STEP),Vector2.ONE*VAULT_CELL_SIZE)

static func vault_nav(side:int,forward:bool)->Rect2:
 return Rect2(83+side*395+(226 if forward else 0),529,114,44)

static func vault_rows(s,v:Dictionary,side:int)->Array[Dictionary]:
 var p=s.harbor
 var signature:=[int(v.sort),p.state.owned,p.state.get("gearCopies",{}),p.state.cargo,p.state.equipped,p.vault_contents()]
 if signature!=v.vault_key:
  var carried:=item_grid(p,0,int(v.sort))
  var eligible:=carried.filter(func(row):return int(row.sellable)>0)
  for row in eligible:
   row.count=row.sellable
   row.worn=false
  v.vault_rows=[eligible,item_grid(p,0,int(v.sort),-1,true)]
  v.vault_key=signature.duplicate(true)
 var result:Array[Dictionary]=[]
 result.assign(v.vault_rows[side])
 return result

static func vault_selected(s,v:Dictionary)->Dictionary:
 var side:=int(v.vault_side)
 if side<0:return {}
 for row in vault_rows(s,v,side):
  if row.id==v.selected:return row
 return {}

static func draw_vault(s,ui:Script,v:Dictionary)->void:
 InventorySkin.window(s,PANEL)
 HUD.write(s,Vector2(82,99),"城镇仓库",30,HUD.GOLD)
 ui.draw_wallet(s,Vector2(668,82),154,18)
 ui.action(s,VAULT_BACK,"返回物品栏")
 ui.action(s,CLOSE,"关闭")
 for side in range(2):
  var x:=83+side*395
  InventorySkin.tray(s,Rect2(x-13,130,372,482))
  HUD.write(s,Vector2(x,174),"随身物品" if side==0 else "仓库存放",23,HUD.GOLD)
  var all:=vault_rows(s,v,side)
  var count:=maxi(1,ceili(float(all.size())/VAULT_PAGE_SIZE))
  v.vault_page[side]=clampi(int(v.vault_page[side]),0,count-1)
  var stored:Dictionary=s.harbor.vault_contents()
  HUD.write(s,Vector2(x,202),"%d 项可转移"%all.size() if side==0 else "%d / %d 格"%[stored.gear.size()+stored.cargo.size(),P.VAULT_CAPACITY],16,HUD.BONE)
  var start:=int(v.vault_page[side])*VAULT_PAGE_SIZE
  for i in range(VAULT_PAGE_SIZE):
   var row:Dictionary=all[start+i] if start+i<all.size() else {}
   draw_cell(s,ui,vault_cell(side,i),row,int(v.vault_side)==side and not row.is_empty() and v.selected==row.id)
  ui.action(s,vault_nav(side,false),"上一页",int(v.vault_page[side])>0)
  ui.action(s,vault_nav(side,true),"下一页",int(v.vault_page[side])<count-1)
  HUD.write(s,Vector2(x+119,557),"%d / %d"%[int(v.vault_page[side])+1,count],17,HUD.BONE,100,HORIZONTAL_ALIGNMENT_CENTER)
 HUD.write(s,Vector2(878,174),"所选物品",23,HUD.IVORY)
 var row:=vault_selected(s,v)
 if row.is_empty():
  HUD.write(s,Vector2(878,223),"点选物品，再存入或取回",17,HUD.BONE)
 else:
  draw_cell(s,ui,Rect2(878,194,60,60),row,false)
  HUD.write(s,Vector2(952,226),row.name,21,ui.CARGO_COLORS[int(row.rarity)],238)
  HUD.write(s,Vector2(878,296),"%d 级 · %s"%[row.level,P.item_category(row.key)] if row.kind=="gear" else "收藏品 · ×%d"%row.count,18,HUD.BONE,310)
  HUD.write(s,Vector2(878,338),"仓库里的物品不参与出售。",16,HUD.BONE,310)
 ui.action(s,VAULT_DEPOSIT,"存入仓库",not row.is_empty() and int(v.vault_side)==0,true)
 ui.action(s,VAULT_TAKE,"取回物品栏",not row.is_empty() and int(v.vault_side)==1)
 if not str(v.notice).is_empty():HUD.write(s,Vector2(878,609),v.notice,16,HUD.GOLD,317)

static func touch_vault(s,v:Dictionary,at:Vector2)->void:
 if VAULT_BACK.has_point(at):
  v.vault_open=false
  v.selected=""
  v.vault_side=-1
  v.notice=""
  return
 var deposit:=VAULT_DEPOSIT.has_point(at)
 var withdraw:=VAULT_TAKE.has_point(at)
 if deposit or withdraw:
  if (deposit and int(v.vault_side)==0 or withdraw and int(v.vault_side)==1) and not vault_selected(s,v).is_empty():
   v.notice=s.harbor.move_vault(str(v.selected),deposit)
   v.selected=""
   v.vault_side=-1
  return
 for side in range(2):
  var all:=vault_rows(s,v,side)
  var count:=maxi(1,ceili(float(all.size())/VAULT_PAGE_SIZE))
  var page:=clampi(int(v.vault_page[side]),0,count-1)
  var prev:=vault_nav(side,false).has_point(at)
  if prev or vault_nav(side,true).has_point(at):
   v.vault_page[side]=clampi(page+(-1 if prev else 1),0,count-1)
   v.selected=""
   v.vault_side=-1
   return
  var start:=page*VAULT_PAGE_SIZE
  for i in range(mini(VAULT_PAGE_SIZE,all.size()-start)):
   if vault_cell(side,i).has_point(at):
    v.selected=all[start+i].id
    v.vault_side=side
    return
