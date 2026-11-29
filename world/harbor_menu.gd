extends RefCounted
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const Towns=preload("res://world/town_catalog.gd")
const TownNavigation=preload("res://world/town_navigation.gd")
const Catalog=preload("res://world/adventure_catalog.gd")
const Inventory=preload("res://world/harbor_inventory.gd")
const MERCHANT_BODY:=Rect2(65,218,383,418)
const LIST_BODY:=Rect2(464,218,703,418)
const RECIPE_PREV:=Rect2(91,532,82,38)
const RECIPE_NEXT:=Rect2(340,532,82,38)
const FORGE_INVENTORY:=Rect2(91,582,331,39)
const STOCK_NEXT:=FORGE_INVENTORY
const TRADER_INVENTORY:=Rect2(91,480,331,40)
const TRADER_SUPPLIES:=Rect2(91,430,331,40)
const TRADER_IRON:=Rect2(91,530,331,38)
const ForgePanel=preload("res://world/enhancement_panel.gd")
const ENHANCEMENTS:=Rect2(91,475,331,43)
const Salvage=preload("res://world/salvage_ui.gd")
const SEARCH_BUTTON:=Salvage.SEARCH_BUTTON
const BAG_BUTTON:=Rect2(747,28,111,42)
const DETOUR_BUTTON:=Rect2(597,28,138,42)
const EXIT_BUTTON:=Rect2(628,28,107,42)
const RETURN_BUTTON:=Rect2(870,28,144,42)
const BAG_CLOSE:=Salvage.BAG_CLOSE
const CARGO_COLORS:=[Color("#e9dcc5"),Color("#85d3f0"),Color("#cfa5fb"),Color("#ef96b7"),Color("#e99a57"),Color("#ffd169")]
const INK:=Color("#161822")
const SHELL:=Color("#1a1b24f4")
const LINE:=Color("#68574d")
static var town_art: Dictionary={}
static var npc_art: Dictionary={}
static var standing_npc:Dictionary={}
static var gear_art: Dictionary={}
const Stats=preload("res://world/character_stats.gd")
static var compare_key:=""
static var compare_rows:Array=[]
static var comparison_page:=0
const GearArt=preload("res://world/gear_art.gd")
const ForgedUI=preload("res://world/forged_ui.gd")
static var cache_icons:Texture2D
static var job_copy:Dictionary={}
const CACHE_KEYS:=["seal","silver","relic","stone","thread","plate","compass","mandate","chalice","truce","opal","astrolabe"]

const VoidRiftSalvageArt=preload("res://world/void_rift_salvage_art.gd")

static func cache_icon(s,key:String,r:Rect2,modulate:Color=Color.WHITE)->bool:
 if VoidRiftSalvageArt.draw_icon(s,key,r,modulate):return true
 if cache_icons==null:
  var path:="res://assets/equipment/cache_icons.webp"
  if ResourceLoader.exists(path):cache_icons=load(path)
 var index:=CACHE_KEYS.find(key)
 if cache_icons==null or index<0:return false
 var edge:=minf(r.size.x,r.size.y)
 var final:=Rect2(r.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge)
 s.draw_texture_rect_region(cache_icons,final,Rect2(index%4*192,index/4*192,192,192),modulate,false,true)
 return true


const COIN_ICON=preload("res://assets/salvage/coin.png")
const IRON_ICON=preload("res://assets/salvage/iron.png")

static func draw_wallet(s,at:Vector2,spacing:float,font_size:int)->void:
 for i in range(2):
  var origin:=at+Vector2(float(i)*spacing,0)
  var icon:Texture2D=COIN_ICON if i==0 else IRON_ICON
  s.draw_texture_rect(icon,Rect2(origin-Vector2(0,16),Vector2(30,30)),false)
  HUD.write(s,origin+Vector2(34,6),str(s.harbor.state.gold if i==0 else s.harbor.state.iron),font_size,HUD.GOLD,spacing-36)

static func row_rect(i: int)->Rect2:
 return Rect2(483,271+i*59,664,52)
static func display(s,p: Vector2,txt: String,size: int,c:=HUD.IVORY)->void:
 HUD.write(s,p,txt,size,c)
static func action(s,r: Rect2,txt: String,enabled:=true,accent:=false)->void:
 var pressed:bool=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and r.has_point(s.get_local_mouse_position())
 ForgedUI.button(s,s.FontR,r,txt,enabled,accent,pressed,false,18)

const HUB_NAMES:=Towns.NAMES
const CREW_LABELS:=Towns.RESIDENTS

static func current_hub(region:int)->int:
 return clampi(region,0,6)

static func npc_portrait(region:int,role:int)->Texture2D:
 var index:=region*3+role
 if not npc_art.is_empty() and int(npc_art.keys()[0])/3!=region:npc_art.clear()
 if not npc_art.has(index):
  var path:=Towns.body_path(region,role)
  npc_art[index]=load(path) if ResourceLoader.exists(path) else null
 return npc_art[index]

static func street_people(s,foreground:bool)->void:
 for i in STREET_NPC.size():
  var p:=station_position(i,s.harbor_region)
  if (p.y>s.hero.p.y)!=foreground:continue
  var tex:=npc_portrait(s.harbor_region,i)
  if tex==null:continue
  var h:float=158.0 if (s.harbor_region==2 and i in [0,2]) or (s.harbor_region==0 and i==2) else 190.0
  var w:=h*tex.get_width()/float(tex.get_height())
  s.draw_texture_rect(tex,Rect2(p-Vector2(w*.5,h),Vector2(w,h)),false)

static func backdrop(s)->void:
 var art:=TownNavigation.image_for(s.harbor_region)
 if art!=null:s.draw_texture_rect(art,Rect2(0,0,1280,720),false)
 if s.harbor_tab>=0:
  s.draw_rect(Rect2(0,0,1280,720),Color("#1114219c"))

static func listed_routes(s)->Array:
 return TownNavigation.route_ids(s.harbor_region)

const REWARD_PANEL:=Rect2(489,234,653,384)
const REWARD_BACK:=Rect2(512,551,140,46)
const REWARD_COMPARE:=Rect2(664,551,224,46)
const REWARD_CONFIRM:=Rect2(901,551,217,46)
const JOB_CLAIM:=Rect2(901,542,229,48)
const JOB_STATUS:={"locked":"未解锁","open":"待完成","ready":"可交付","claimed":"已交付"}
const JOB_PREV:=Rect2(89,594,82,31)
const JOB_NEXT:=Rect2(341,594,82,31)
const JOB_PAGE_SIZE:=3
const JOB_TYPES:={"feat":"行动目标","lore":"寻访档案","kills":"讨伐","materials":"交付材料","clear":"地区委托","fragment":"搜寻残页","rank":"难度挑战"}
const STREET_EXIT:=Rect2(1104,28,105,49)
const STREET_GEAR:=Rect2(750,28,105,49)
const STREET_STATS:=Rect2(868,28,105,49)
const STREET_JOURNAL:=Salvage.JOURNAL_BUTTON
const STREET_NPC:=Towns.POSITIONS
const SERVICES:=["委托事务所","杂货铺","铁匠作坊","城门","旅行路标"]
const INTERACT_BUTTON:=Rect2(1012,623,200,55)
const INTERACT_RADIUS:=109.0

static func station_position(index:int,region:int=0)->Vector2:
 if index<3:return Towns.resident_position(region,index)
 if index==3:return TownNavigation.street_gate_position(region)
 return TownNavigation.travel_position(region)

static func nearest_station(s)->int:
 var result:=-1
 var best:=INTERACT_RADIUS*INTERACT_RADIUS
 for i in SERVICES.size():
  var distance:float=s.hero.p.distance_squared_to(station_position(i,s.harbor_region))
  if distance<=best:
   result=i
   best=distance
 return result

static func station_hit(index:int,region:int=0)->Rect2:
 var p:=station_position(index,region)
 if index<3:return Rect2(p-Vector2(68,201),Vector2(136,254))
 if index==3:return TownNavigation.street_gate_rect(region).merge(TownNavigation.exit_sign_rect(region)).grow(7.0)
 return TownNavigation.travel_sign_rect(region).grow(12.0)

static func interact(s,index:int=-1)->void:
 if s.phase!="harbor" or s.harbor_tab>=0 or s.stat_page>=0 or s.supply_menu or s.journal_page>=0:return
 var near:=nearest_station(s)
 if near<0 or (index>=0 and near!=index):return
 s.clear_combat_input()
 s.hero.locomotion=Vector2.ZERO
 s.harbor_tab=[0,1,2,4,5][near]
 if near==0:
  s.set_meta("commission_selected",0)
  close_commission_reward(s)
 s.harbor_notice=""
 s.play("ui_click")

static func street(s)->void:
 backdrop(s)
 display(s,Vector2(69,70),HUB_NAMES[current_hub(s.harbor_region)],43)
 display(s,Vector2(74,104),"冒险者",19,HUD.GOLD)
 draw_wallet(s,Vector2(74,127),132,18)
 action(s,STREET_GEAR,"物品栏")
 action(s,STREET_STATS,"属性")
 action(s,STREET_JOURNAL,"手记")
 action(s,STREET_EXIT,"退出")
 street_props(s,false)
 street_people(s,false)

static func street_props(s,foreground:bool)->void:
 if (TownNavigation.travel_position(s.harbor_region).y>s.hero.p.y)==foreground:TownNavigation.draw_sign(s)

static func npc_labels(s)->void:
 var near:=nearest_station(s)
 for i in STREET_NPC.size():
  var p:=station_position(i,s.harbor_region)
  HUD.write(s,p+Vector2(-78,30),Towns.short_name(s.harbor_region,i)+" · "+SERVICES[i],17,HUD.GOLD if i==near else HUD.IVORY,156,HORIZONTAL_ALIGNMENT_CENTER)
 TownNavigation.draw_exit_marker(s,near==3)
 if near>=0:
  var station:=station_position(near,s.harbor_region)
  if near!=3:HUD.badge(s,station+Vector2(0,-225 if near<3 else -70),8.0,HUD.GOLD,HUD.INK)
  action(s,INTERACT_BUTTON,("交谈 · "+SERVICES[near] if near<3 else ("前往 · "+Towns.EXIT_NAMES[s.harbor_region] if near==3 else "打开世界地图")),true,true)
  display(s,Vector2(1016,609),"靠近后点按 / E",15,HUD.GOLD)
 else:
  display(s,Vector2(225,673),"走近居民、城门或旅行路标即可互动。",17,HUD.BONE)
 if not s.harbor_notice.is_empty():
  display(s,Vector2(225,637),s.harbor_notice,18,HUD.GOLD)
 var stick:Vector2=s.stick_at if s.stick_id!=-999 else Vector2(120,600)
 HUD.dial(s,stick,s.stick_now*37.0,s.stick_id!=-999)

static func town(s)->void:
 backdrop(s)
 if s.harbor_tab==3:
  Inventory.draw(s,s.HarborMenu)
  if not s.harbor_compare.is_empty():comparison(s)
  return
 var p=s.harbor
 var hub:=current_hub(s.harbor_region)
 var town_name:String=HUB_NAMES[hub]
 display(s,Vector2(69,76),town_name,48)
 display(s,Vector2(74,114),"冒险者",21,HUD.GOLD)
 HUD.bevel(s,Rect2(718,33,360,59),12,INK,LINE)
 draw_wallet(s,Vector2(743,62),164,23)
 var section:String=["委托","杂货铺","铁匠作坊","装备","选择副本","世界地图"][s.harbor_tab]
 display(s,Vector2(72,177),section,28,HUD.GOLD)
 action(s,STREET_EXIT,"返回街道")
 if s.harbor_tab==4:
  TownNavigation.gate(s)
  return
 if s.harbor_tab==5:
  TownNavigation.map_page(s)
  if not s.harbor_notice.is_empty():display(s,Vector2(386,702),s.harbor_notice,17,HUD.GOLD)
  return
 HUD.bevel(s,MERCHANT_BODY,14,SHELL,LINE,1.5)
 HUD.bevel(s,LIST_BODY,14,SHELL,LINE,1.5)
 var headings:=["通行委托" if hub>0 else "渡口差事","杂货铺","铁匠作坊","行装"]
 if s.harbor_tab<3:
  var n: int=s.harbor_tab
  var npc:=npc_portrait(s.harbor_region,n)
  if npc!=null:
   var crop:=Rect2(0,0,npc.get_width(),minf(npc.get_height(),npc.get_width()*1.15))
   s.draw_texture_rect_region(npc,Rect2(91,237,54,60),crop)
  display(s,Vector2(157,260),CREW_LABELS[hub][n],23,HUD.GOLD)
  display(s,Vector2(157,285),headings[n],17,HUD.BONE)
 else:
  display(s,Vector2(88,270),headings[3],29,HUD.GOLD)
 if s.harbor_tab in [1,2]:s.draw_line(Vector2(91,310),Vector2(422,310),LINE,1.0,true)
 match int(s.harbor_tab):
  0:
   commission_board(s)
  1:
   display(s,Vector2(91,343),"白装、蓝装常备。",22)
   display(s,Vector2(91,372),"买下即装备，可在行装更换。",17,HUD.BONE)
   var cargo_n:=0
   var value:=0
   for key in p.state.cargo:
    cargo_n+=int(p.state.cargo[key])
    value+=int(p.state.cargo[key])*int(Progress.cargo_info(key).price)
   display(s,Vector2(91,408),"收藏品 %d 件，值 %d 金币"%[cargo_n,value],19,HUD.GOLD)
   action(s,TRADER_INVENTORY,"物品栏 · 出售")
   action(s,TRADER_SUPPLIES,"购买消耗品")
   if p.iron_cargo_count()>0:
    action(s,TRADER_IRON,"拆解精铁锭",true,true)
   var stock: Array=p.available_stock(s.harbor_stock_page)
   action(s,STOCK_NEXT,"货架 %d/%d"%[posmod(s.harbor_stock_page,p.stock_page_count())+1,p.stock_page_count()])
   list_heading(s,"货架 · 装备")
   for i in stock.size():
    item_row(s,stock[i],row_rect(i))
  2:
   display(s,Vector2(91,340),"打造材料",22,HUD.GOLD)
   var materials:Array=["fittings","essence","heart"] if p.level()>=50 else ["fittings","essence"]
   for i in materials.size():
    var material:String=materials[i]
    var y:=351+i*24
    cache_icon(s,Progress.Materials.BOOK[material].icon,Rect2(91,y,24,24))
    display(s,Vector2(125,y+18),Progress.Materials.label(material),17)
    HUD.write(s,Vector2(280,y+18),str(p.material_amount(material)),17,HUD.GOLD,142,HORIZONTAL_ALIGNMENT_RIGHT)
   if p.level()>=50:
    display(s,Vector2(91,428),"异界徽记 %d    深渊碎片 %d"%[p.state.crest,p.state.shard],17,HUD.GOLD)
   else:
    display(s,Vector2(91,431),"副本奖匣与装备分解产出材料。",17,HUD.BONE)
   action(s,ENHANCEMENTS,"装备强化",true,true)
   var pages:Array=p.recipe_pages()
   s.harbor_recipe_page=clampi(s.harbor_recipe_page,0,pages.size()-1)
   var page:Dictionary=pages[s.harbor_recipe_page]
   action(s,RECIPE_PREV,"上一页",s.harbor_recipe_page>0)
   action(s,RECIPE_NEXT,"下一页",s.harbor_recipe_page<pages.size()-1)
   HUD.write(s,Vector2(174,557),"%d / %d"%[s.harbor_recipe_page+1,pages.size()],18,HUD.GOLD,158,HORIZONTAL_ALIGNMENT_CENTER)
   action(s,FORGE_INVENTORY,"物品栏 · 分解装备")
   list_heading(s,page.label)
   var recipes:Array=page["keys"]
   for i in recipes.size():item_row(s,recipes[i],row_rect(i),true)
 if p.blocked:
  display(s,Vector2(71,659),"存档格式异常，原存档已保留。",23,Color("#f8ab9c"))
 elif not s.harbor_notice.is_empty():
  var y:=651 if s.harbor_tab==2 else 646
  HUD.bevel(s,Rect2(68,y,1096,44),8,INK,LINE)
  HUD.write(s,Vector2(94,y+29),s.harbor_notice,19,HUD.GOLD,1040)
 if s.harbor_owned:
  Inventory.draw(s,s.HarborMenu)
 if not s.harbor_compare.is_empty():
  comparison(s)
 if ForgePanel.show(s):ForgePanel.draw(s)
static func list_heading(s,label:String)->void:
 HUD.write(s,Vector2(484,249),label,20,HUD.GOLD,662)
 s.draw_line(Vector2(483,259),Vector2(1147,259),LINE,1.0,true)

static func gear_icon(s,slot: String,r: Rect2,rarity: int,item_id: String="")->void:
 if not item_id.is_empty() and GearArt.draw(s,item_id,r.grow(-2.0)):
  HUD.bevel(s,r,5,Color.TRANSPARENT,CARGO_COLORS[rarity],.9)
  return
 if not gear_art.has(slot):
  var gear_path: String="res://assets/equipment/%s.svg"%slot
  gear_art[slot]=load(gear_path) if ResourceLoader.exists(gear_path) else null
 HUD.bevel(s,r,5,Color("#211c27"),CARGO_COLORS[rarity] if rarity>=0 else LINE,.85)
 var tex: Texture2D=gear_art[slot]
 if tex!=null:
  s.draw_texture_rect(tex,r.grow(-4.0),false,Color.WHITE if rarity>=0 else Color(1,1,1,.35))

static func detail_rect(r:Rect2)->Rect2:
 return Rect2(r.position+Vector2(5,4),Vector2(43,r.size.y-8.0))

static func row_action(r:Rect2)->Rect2:
 return Rect2(r.end.x-126,r.position.y+6,116,36)

static func item_row(s,key: String,r: Rect2,recipe:=false)->void:
 var p=s.harbor
 var item: Dictionary=Progress.ITEMS[key]
 HUD.bevel(s,r,6,Color("#292630"),LINE)
 var color: Color=CARGO_COLORS[item.rarity]
 gear_icon(s,item.slot,Rect2(r.position+Vector2(9,7),Vector2(34,34)),item.rarity,key)
 var p_on_chip:=r.position+Vector2(42,35)
 s.draw_circle(p_on_chip,5.5,Color("#293039"))
 s.draw_circle(p_on_chip,3.0,Color("#e9cc96"),false,1.0,true)
 s.draw_line(p_on_chip+Vector2(2,2),p_on_chip+Vector2(6,6),Color("#e9cc96"),1.5,true)
 HUD.write(s,r.position+Vector2(55,18),item.name,18,color,475,HORIZONTAL_ALIGNMENT_LEFT,2)
 if recipe:
  var quote:Dictionary=p.recipe_cost(key)
  var owned:bool=p.carried_gear_amount(key)>0
  var equipped:bool=p.state.equipped.get(item.slot,"")==key
  var affordable:bool=p.can_pay(quote)
  var rows:=recipe_lines(quote)
  for i in rows.size():
   HUD.write(s,r.position+Vector2(55,(40 if rows.size()==1 else 33+14*i)),rows[i],13,HUD.BONE,475,HORIZONTAL_ALIGNMENT_LEFT,1)
  action(s,row_action(r),"已装备" if equipped else ("更换" if owned else "制作"),not equipped and p.can_wear(key) and (owned or affordable),not owned and affordable)
  return
 var bits:PackedStringArray=["%d级 %s"%[int(item.get("level",1)),Progress.item_category(key)]]
 bits.append_array(Progress.gear_core_fields(key).slice(0,3))
 HUD.write(s,r.position+Vector2(55,40),"  ·  ".join(bits),14,HUD.BONE,475,HORIZONTAL_ALIGNMENT_LEFT,1)
 var owned:bool=p.carried_gear_amount(key)>0
 var equipped:bool=p.state.equipped.get(item.slot,"")==key
 var price:int=p.stock_price(key)
 var affordable:bool=p.state.gold>=price
 var cost:String="已装备" if equipped else ("更换" if owned else "%d 金币"%price)
 action(s,row_action(r),cost,not equipped and (owned or affordable) and p.can_wear(key),not owned and affordable and p.can_wear(key))

static func recipe_lines(quote:Dictionary)->Array[String]:
 var fields:=Progress.Materials.names(quote)
 if fields.size()<=4:return ["  ·  ".join(fields)]
 return ["  ·  ".join(fields.slice(0,4)),"  ·  ".join(fields.slice(4))]

static func refresh_comparison(s,key:String)->void:
 var item:Dictionary=Progress.ITEMS[key]
 var fingerprint:=JSON.stringify([key,s.harbor.class_id,s.harbor.state.equipped,s.harbor.state.forge,s.harbor.state.get("enhancements",{})])
 if compare_key!=fingerprint:
  compare_key=fingerprint
  comparison_page=0
  compare_rows.clear()
  var prev:=Stats.snapshot(s.harbor)
  var next:=Progress.new("","",s.harbor.class_id)
  next.state=s.harbor.state.duplicate(true)
  next.state.equipped[item.slot]=key
  var current_sheet:=Stats.snapshot(next)
  for row in Stats.FIELDS:
   var stat:String=row[0]
   if not is_equal_approx(float(prev[stat]),float(current_sheet[stat])):
    compare_rows.append([row[1],Stats.format_value(stat,prev[stat]),Stats.format_value(stat,current_sheet[stat]),float(current_sheet[stat])>float(prev[stat])])
static func comparison(s)->void:
 var key:String=s.harbor_compare
 var item:Dictionary=Progress.ITEMS[key]
 var delta:Dictionary=s.harbor.compare_gear(key)
 refresh_comparison(s,key)
 s.draw_rect(Rect2(0,0,1280,720),Color("#100c18e5"))
 HUD.bevel(s,Rect2(284,156,712,408),16,SHELL,HUD.BRASS,1.5)
 gear_icon(s,item.slot,Rect2(329,181,62,62),item.rarity,key)
 display(s,Vector2(408,210),item.name,31,CARGO_COLORS[item.rarity])
 display(s,Vector2(408,239),"%d 级 · %s"%[int(item.get("level",1)),Progress.item_category(key)],17,HUD.BONE)
 action(s,Rect2(861,171,105,43),"关闭",true)
 var old_id:String=delta.equipped
 display(s,Vector2(331,272),"当前：%s"%Progress.ITEMS.get(old_id,{"name":"该部位为空"}).name,18,HUD.BONE)
 var detail:=comparison_effects(s,key)
 var stat_pages:=maxi(1,ceili(compare_rows.size()/8.0))
 var pages:=stat_pages+ceili(detail.size()/6.0)
 if pages>1:action(s,Rect2(821,246,145,34),"详情 %d/%d"%[comparison_page+1,pages],true,false)
 var start:=comparison_page*8
 if comparison_page>=stat_pages:
  var detail_at:=(comparison_page-stat_pages)*6
  for i in mini(6,detail.size()-detail_at):
   HUD.write(s,Vector2(331,308+i*28),detail[detail_at+i],17,HUD.JADE,612)
 else:
  for i in mini(8,compare_rows.size()-start):
   var data:Array=compare_rows[start+i]
   var x:=331+(i/4)*319
   var y:=300+(i%4)*28
   s.draw_rect(Rect2(x,y-18,305,26),Color("#2d2533"))
   display(s,Vector2(x+8,y),str(data[0]),16,Inventory.BETTER if data[3] else Inventory.WORSE)
   HUD.write(s,Vector2(x+105,y),"%s → %s"%[data[1],data[2]],17,Inventory.BETTER if data[3] else Inventory.WORSE,188,HORIZONTAL_ALIGNMENT_RIGHT)
  if compare_rows.is_empty():display(s,Vector2(331,332),"基础属性不变",17,HUD.BONE)
 var group:=str(item.get("set",""))
 if not group.is_empty():
  var pieces:int=s.harbor.set_pieces(group)
  var old_group:=str(Progress.ITEMS.get(old_id,{}).get("set",""))
  var after:=pieces+int(old_group!=group)
  display(s,Vector2(331,483),"%s · %d → %d 件"%[Progress.Armory.set_name(group),pieces,after],19,HUD.GOLD)
 if s.harbor_tab==0 and not str(s.get_meta("commission_reward","")).is_empty():return
 if s.harbor_tab==2 and not s.harbor_owned:
  var quote:Dictionary=s.harbor.recipe_cost(key)
  var display_fields:Array[String]=[]
  for id in quote:
   if int(quote[id])>0:
    display_fields.append("%s %d/%d"%[Progress.Materials.label(id),s.harbor.material_amount(id),quote[id]])
  for i in range(0,display_fields.size(),4):
   HUD.write(s,Vector2(331,512+int(i/4)*22),"  ·  ".join(display_fields.slice(i,i+4)),15,HUD.BONE,620)
 else:
  var cost:="金币 %d"%(s.harbor.stock_price(key) if s.harbor_tab==1 and not s.harbor_owned else int(item.price))
  if item.get("iron",0)>0:cost+=" · 精铁 %d"%item.iron
  if item.get("shard",0)>0:cost+=" · 碎片 %d"%item.shard
  if item.get("crest",0)>0:cost+=" · 徽记 %d"%item.crest
  display(s,Vector2(331,513),cost if not s.harbor.state.owned.has(key) else "已经拥有",17,HUD.BONE)

static func comparison_effects(s,key:String)->Array[String]:
 var item:Dictionary=Progress.ITEMS[key]
 var out:=Stats.item_affix_lines(key,item)
 if item.slot=="weapon" and not s.harbor.class_rule().weapons.has(Progress.item_category(key)):
  out.append("当前职业无法使用该类武器。")
 elif item.slot in Progress.ARMOR_SLOTS and Progress.item_category(key)==s.harbor.class_rule().mastery:
  var mastery:String=s.harbor.class_rule().mastery
  out.append("%s精通：穿戴时额外获得%s与物理防御。"%[mastery,"智力" if Progress.Armory.armor_primary(mastery)=="intelligence" else "力量"])
 var group:=str(item.get("set",""))
 if not group.is_empty():out.append_array(Progress.Armory.set_lines(group))
 var old_id:String=s.harbor.state.equipped.get(item.slot,"")
 var old_group:=str(Progress.ITEMS.get(old_id,{}).get("set",""))
 if not old_group.is_empty() and old_group!=group:
  var prior:int=s.harbor.set_pieces(old_group)
  out.append("更换后：%s %d → %d 件"%[Progress.Armory.set_name(old_group),prior,prior-1])
 var wrapped:Array[String]=[]
 for line in out:
  for part in preload("res://world/loot_panel.gd").description_lines(s.FontR,line,600):
   wrapped.append(part)
 return wrapped

static func touch_town(s,at: Vector2)->void:
 if ForgePanel.show(s):
  ForgePanel.touch(s,at)
  return
 if not s.harbor_compare.is_empty():
  if (s.harbor_owned or s.harbor_tab==3) and not Inventory.PANEL.has_point(at):
   Inventory.close(s)
   return
  if Rect2(821,246,145,34).has_point(at):
   var pages:=maxi(1,ceili(compare_rows.size()/8.0))+ceili(comparison_effects(s,s.harbor_compare).size()/6.0)
   if pages>1:comparison_page=(comparison_page+1)%pages
   return
  if Rect2(861,171,105,43).has_point(at) or not Rect2(284,156,712,408).has_point(at):
   s.harbor_compare=""
  return
 if s.harbor_owned or s.harbor_tab==3:
  Inventory.touch(s,at)
  return
 if STREET_EXIT.has_point(at):
  if s.harbor_tab<0:s.leave_harbor()
  else:
   s.harbor_tab=-1
   close_commission_reward(s)
   s.harbor_commissions=false
   s.harbor_notice=""
  return
 if s.harbor_tab in [4,5]:
  TownNavigation.touch(s,at)
  return
 if s.harbor_tab<0:
  if STREET_GEAR.has_point(at):
   s.clear_combat_input()
   s.harbor_tab=3
   s.harbor_notice=""
   Inventory.open(s)
  elif STREET_STATS.has_point(at):
   s.clear_combat_input()
   s.stat_page=0
  elif STREET_JOURNAL.has_point(at):
   s.clear_combat_input()
   s.journal_page=clampi(s.harbor_region,0,Catalog.REGION_NAMES.size()-1)
   s.journal_selection=""
  elif INTERACT_BUTTON.has_point(at):interact(s)
  else:
   var near:=nearest_station(s)
   if near>=0 and station_hit(near,s.harbor_region).has_point(at):interact(s,near)
  return
 match int(s.harbor_tab):
  0:
   var jobs:=Progress.Jobs.list_for(s.harbor_region)
   if not str(s.get_meta("commission_reward","")).is_empty():
    touch_commission_reward(s,at)
    return
   var index:=commission_index(s,jobs.size())
   var first:=index/JOB_PAGE_SIZE*JOB_PAGE_SIZE
   if JOB_PREV.has_point(at) or JOB_NEXT.has_point(at):
    var target:=clampi(first+(-JOB_PAGE_SIZE if JOB_PREV.has_point(at) else JOB_PAGE_SIZE),0,(jobs.size()-1)/JOB_PAGE_SIZE*JOB_PAGE_SIZE)
    s.set_meta("commission_selected",target)
    s.harbor_notice=""
    return
   for i in mini(JOB_PAGE_SIZE,jobs.size()-first):
    if job_row(i).has_point(at):
     s.set_meta("commission_selected",first+i)
     s.harbor_notice=""
     return
   if not jobs.is_empty() and JOB_CLAIM.has_point(at):
    var job:Dictionary=jobs[commission_index(s,jobs.size())]
    if s.harbor.job_status(job.id)=="ready":
     if job.has("reward_choices"):
      s.set_meta("commission_reward",job.id)
      s.set_meta("commission_choice","")
      s.harbor_notice=""
     else:s.harbor_notice=s.harbor.claim_job(job.id)
  1:
   if TRADER_SUPPLIES.has_point(at):
    s.supply_menu=true
    s.harbor_notice=""
    return
   if STOCK_NEXT.has_point(at):
    s.harbor_stock_page=(s.harbor_stock_page+1)%s.harbor.stock_page_count()
    return
   var stock: Array=s.harbor.available_stock(s.harbor_stock_page)
   for i in stock.size():
    var item_rect:=row_rect(i)
    if row_action(item_rect).has_point(at):
     s.harbor_notice=s.harbor.buy(stock[i])
     return
    if item_rect.has_point(at):
     s.harbor_compare=stock[i]
     return
   if TRADER_IRON.has_point(at) and s.harbor.iron_cargo_count()>0:
    s.harbor_notice=s.harbor.reclaim_iron()
    return
   if TRADER_INVENTORY.has_point(at):
    Inventory.open(s)
    return
  2:
   var recipes: Array=s.harbor.available_recipes(s.harbor_recipe_page)
   for i in recipes.size():
    var item_rect:=row_rect(i)
    if row_action(item_rect).has_point(at):
     s.harbor_notice=s.harbor.craft(recipes[i])
     return
    if item_rect.has_point(at):
     s.harbor_compare=recipes[i]
     return
   if FORGE_INVENTORY.has_point(at):
    Inventory.open(s)
    return
   if ENHANCEMENTS.has_point(at):
    ForgePanel.open(s)
    return
   var pages:int=s.harbor.recipe_page_count()
   if RECIPE_PREV.has_point(at):s.harbor_recipe_page=maxi(0,s.harbor_recipe_page-1)
   elif RECIPE_NEXT.has_point(at):s.harbor_recipe_page=mini(pages-1,s.harbor_recipe_page+1)

static func job_row(index:int)->Rect2:
 return Rect2(89,355+index*80,334,67)

static func commission_index(s,count:int)->int:
 return clampi(int(s.get_meta("commission_selected",0)),0,maxi(0,count-1))

static func commission_hue(status:String)->Color:
 return HUD.JADE if status=="ready" else (HUD.BONE if status in ["claimed","locked"] else HUD.GOLD)

static func commission_board(s)->void:
 var jobs:=Progress.Jobs.list_for(s.harbor_region)
 if jobs.is_empty():return
 var index:=commission_index(s,jobs.size())
 var finished:=0
 for row in jobs:
  if s.harbor.job_status(row.id)=="claimed":finished+=1
 s.draw_line(Vector2(89,309),Vector2(423,309),LINE,1.0,true)
 HUD.write(s,Vector2(90,336),"当地委托",19,HUD.GOLD,148)
 HUD.write(s,Vector2(265,336),"%d / %d 已交付"%[finished,jobs.size()],16,HUD.BONE,156,HORIZONTAL_ALIGNMENT_RIGHT)
 var first:=index/JOB_PAGE_SIZE*JOB_PAGE_SIZE
 for i in mini(JOB_PAGE_SIZE,jobs.size()-first):
  var job:Dictionary=jobs[first+i]
  var status:String=s.harbor.job_status(job.id)
  var hue:=commission_hue(status)
  var r:=job_row(i)
  HUD.bevel(s,r,8,Color("#302738") if first+i==index else Color("#191a25"),HUD.BRASS if first+i==index else LINE,1.2)
  if first+i==index:s.draw_line(r.position+Vector2(4,12),r.position+Vector2(4,r.size.y-12),HUD.GOLD,2.0,true)
  HUD.write(s,r.position+Vector2(15,27),job.name,18,HUD.IVORY,303)
  HUD.write(s,r.position+Vector2(15,51),str(job.chain)+" · "+str(job.step) if job.has("chain") else JOB_TYPES[job.get("kind","clear")],15,HUD.BONE,200)
  HUD.write(s,r.position+Vector2(220,51),JOB_STATUS[status],15,hue,98,HORIZONTAL_ALIGNMENT_RIGHT)
 if jobs.size()>JOB_PAGE_SIZE:
  action(s,JOB_PREV,"上一页",first>0)
  action(s,JOB_NEXT,"下一页",first+JOB_PAGE_SIZE<jobs.size())
  HUD.write(s,Vector2(180,616),"%d / %d"%[first/JOB_PAGE_SIZE+1,ceili(float(jobs.size())/JOB_PAGE_SIZE)],16,HUD.BONE,151,HORIZONTAL_ALIGNMENT_CENTER)
 var row:Dictionary=s.harbor.commission_job(jobs[index].id)
 var status:String=s.harbor.job_status(row.id)
 var hue:=commission_hue(status)
 var tag:=Rect2(1010,241,121,31)
 HUD.bevel(s,tag,7,Color("#302738"),hue,1.0)
 HUD.write(s,tag.position+Vector2(0,21),JOB_STATUS[status],16,hue,tag.size.x,HORIZONTAL_ALIGNMENT_CENTER)
 HUD.write(s,Vector2(503,266),row.name,28,HUD.GOLD,490)
 s.draw_line(Vector2(503,284),Vector2(1130,284),LINE,1.0,true)
 var copy_id:String=row.id+("_after" if status=="claimed" else "_brief")
 if not job_copy.has(copy_id):
  var paragraph:=TextParagraph.new()
  paragraph.width=624
  paragraph.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
  paragraph.add_string(row.after if status=="claimed" else row.brief,s.FontR,20)
  job_copy[copy_id]=paragraph
 HUD.write(s,Vector2(503,308),row.speaker,15,HUD.GOLD,200)
 job_copy[copy_id].draw(s.get_canvas_item(),Vector2(503,316),HUD.IVORY)
 HUD.bevel(s,Rect2(501,408,631,83),8,Color("#211e2b"),LINE)
 HUD.write(s,Vector2(518,434),"委托目标" if status!="locked" else "前置委托",16,HUD.GOLD,300)
 HUD.badge(s,Vector2(523,465),5,hue,LINE)
 var detail:String=Progress.job_goal(row)
 if status=="locked":detail="先交付「%s」"%Progress.Jobs.by_id(str(row.requires)).name
 HUD.write(s,Vector2(539,462),detail,18,HUD.IVORY,566)
 if status!="locked":HUD.write(s,Vector2(539,483),s.harbor.job_progress(row),14,hue,566)
 HUD.write(s,Vector2(503,533),"委托报酬",16,HUD.BONE,200)
 s.draw_texture_rect(COIN_ICON,Rect2(503,550,28,28),false)
 HUD.write(s,Vector2(539,571),str(row.gold),20,HUD.GOLD,99)
 s.draw_texture_rect(IRON_ICON,Rect2(650,550,28,28),false)
 HUD.write(s,Vector2(686,571),str(row.iron),20,HUD.GOLD,99)
 if row.has("unlock_route"):HUD.write(s,Vector2(503,608),"开放副本 · "+str(Progress.ROUTES[row.unlock_route].name),16,HUD.JADE,626)
 elif row.has("reward_gear"):HUD.write(s,Vector2(503,608),"紫装 · "+str(Progress.ITEMS[row.reward_gear].name),16,CARGO_COLORS[2],626)
 if row.has("reward_choices"):
  var chosen:String=s.harbor.state.get("commissionRewards",{}).get(row.id,"")
  var item_rank:int=Progress.ITEMS[row.reward_choices[0]].rarity
  var slots:Array[String]=[]
  for key in row.reward_choices:
   var slot:String=Progress.ITEMS[key].slot
   slots.append("护靴" if slot=="boots" else Progress.SLOT_NAMES[Progress.SLOTS.find(slot)])
  var reward_text:=commission_reward_tier(item_rank)+"自选 · "+" / ".join(slots) if chosen.is_empty() else "已领取 · "+str(Progress.ITEMS[chosen].name)
  HUD.write(s,Vector2(503,608),reward_text,16,CARGO_COLORS[item_rank],626)
 action(s,JOB_CLAIM,("选择奖励" if row.has("reward_choices") else "交付委托") if status=="ready" else JOB_STATUS[status],status=="ready",status=="ready")
 var reward_job:=str(s.get_meta("commission_reward",""))
 if not reward_job.is_empty():draw_commission_reward(s,s.harbor.commission_job(reward_job))

static func close_commission_reward(s)->void:
 s.set_meta("commission_reward","")
 s.set_meta("commission_choice","")

static func reward_row(i:int)->Rect2:
 return Rect2(512,326+i*68,606,58)

static func touch_commission_reward(s,at:Vector2)->void:
 var job:Dictionary=s.harbor.commission_job(str(s.get_meta("commission_reward","")))
 if REWARD_BACK.has_point(at) or not REWARD_PANEL.has_point(at):
  close_commission_reward(s)
  return
 for i in job.get("reward_choices",[]).size():
  if reward_row(i).has_point(at):
   s.set_meta("commission_choice",job.reward_choices[i])
   return
 var selected:=str(s.get_meta("commission_choice",""))
 if selected.is_empty() or selected not in job.get("reward_choices",[]):return
 if REWARD_COMPARE.has_point(at):
  s.harbor_compare=selected
  refresh_comparison(s,selected)
  comparison_page=0
 elif REWARD_CONFIRM.has_point(at):
  s.harbor_notice=s.harbor.claim_job(job.id,selected)
  if s.harbor.job_status(job.id)=="claimed":close_commission_reward(s)

static func commission_reward_tier(rank:int)->String:
 return "遗珍" if rank==4 else "粉装"

static func draw_commission_reward(s,job:Dictionary)->void:
 if job.is_empty():return
 HUD.bevel(s,REWARD_PANEL,11,Color("#211c29"),HUD.BRASS,1.6)
 HUD.write(s,Vector2(512,274),"委托报酬 · "+commission_reward_tier(Progress.ITEMS[job.reward_choices[0]].rarity)+"三选一",26,HUD.GOLD,595)
 HUD.write(s,Vector2(512,304),"选定后才会交付委托。装备放入物品栏，不会自动穿戴。",15,HUD.BONE,595)
 var selected:=str(s.get_meta("commission_choice",""))
 for i in job.reward_choices.size():
  var key:String=job.reward_choices[i]
  var item:Dictionary=Progress.ITEMS[key]
  var r:=reward_row(i)
  var active:=selected==key
  var owned:bool=s.harbor.state.owned.has(key)
  HUD.bevel(s,r,7,Color("#392a36") if active else Color("#292534"),HUD.GOLD if active else LINE)
  gear_icon(s,item.slot,Rect2(r.position+Vector2(9,7),Vector2(44,44)),item.rarity,key)
  HUD.write(s,r.position+Vector2(65,24),item.name,19,CARGO_COLORS[item.rarity],426)
  var stats:="等级 %d  ·  %s"%[item.level,Progress.SLOT_NAMES[Progress.SLOTS.find(item.slot)]]
  var core:=Progress.gear_core_fields(key)
  if not core.is_empty():stats+="  ·  "+"  ·  ".join(core.slice(0,2))
  var effects:=Progress.equip_effect_lines(key)
  if not effects.is_empty():stats+="  ·  "+effects[0]
  HUD.write(s,r.position+Vector2(65,45),stats,14,HUD.BONE,440)
  HUD.write(s,r.position+Vector2(498,34),"已有" if owned else "未拥有",16,HUD.BONE if owned else HUD.JADE,91,HORIZONTAL_ALIGNMENT_RIGHT)
 action(s,REWARD_BACK,"返回")
 action(s,REWARD_COMPARE,"对比当前装备",not selected.is_empty())
 action(s,REWARD_CONFIRM,"确认领取",not selected.is_empty(),true)

static func search_hud(s)->void:
 if s.journey_route.is_empty():
  return
 action(s,RETURN_BUTTON,"确认放弃" if s.retreat_armed else "放弃回城")
 if s.has_detour():
  action(s,DETOUR_BUTTON,"绕行  +材料",true,true)
 action(s,BAG_BUTTON,"行囊  %d"%s.loot_bag.size(),true,not s.loot_bag.is_empty())
 if s.journey_route=="salvage" and s.exit_open:
  action(s,EXIT_BUTTON,"撤离",true,not s.loot_bag.is_empty())
 if s.loot_overlay:
  bag(s)
  return
 if not s.exit_open or s.journey_search_index>=s.search_count():
  return
 if s.near_search():
  Salvage.action(s,false,s.risky_search())

static func bag(s)->void:
 Salvage.bag(s,s.HarborMenu)

static func result(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#120f19d8"))
 HUD.bevel(s,Rect2(402,188,476,401),17,SHELL,HUD.GOLD)
 var won: bool=s.phase=="journey_clear"
 var deep_reward:Dictionary=s.journey_result.get("abyss_reward",{})
 var result_title: String=("深渊挑战完成" if not deep_reward.is_empty() else ("安全撤离" if s.journey_route=="salvage" else "委托完成")) if won else ("结算待保存" if s.phase=="journey_retry" else "返回"+HUB_NAMES[current_hub(s.harbor_region)])
 HUD.write(s,Vector2(402,281),result_title,46,HUD.IVORY,476,HORIZONTAL_ALIGNMENT_CENTER,7)
 var gain: Dictionary=s.journey_result
 if won:
  HUD.write(s,Vector2(402,334),"金币 +%d    精铁 +%d    经验 +%d"%[gain.gold,gain.iron,gain.xp],21,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
  var findings:PackedStringArray=[]
  if int(gain.get("abyss_ticket",0))>0:
   findings.append("当地深渊挑战书 +1")
  if int(deep_reward.get("iron",0))>0:
   findings.append("深渊精铁 %d"%deep_reward.iron)
  if gain.cargo>0:
   findings.append("收藏品 %d 件"%gain.cargo)
  if not gain.get("fragments",[]).is_empty():
   findings.append("手记收录 1 篇")
  if not findings.is_empty():
   HUD.write(s,Vector2(414,383),"  ·  ".join(findings.slice(0,3)),16,HUD.IVORY,452,HORIZONTAL_ALIGNMENT_CENTER)
  if findings.size()>3:
   HUD.write(s,Vector2(414,410),"  ·  ".join(findings.slice(3)),15,HUD.IVORY,452,HORIZONTAL_ALIGNMENT_CENTER)
  if gain.get("shard",0)>0 or gain.get("crest",0)>0:
   HUD.write(s,Vector2(402,440),"深渊碎片 +%d    异界徽记 +%d"%[gain.shard,gain.crest],19,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
  elif gain.get("captures",0)>0:
   HUD.write(s,Vector2(402,441),"截获军资 %d 批"%gain.captures,19,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
  elif gain.xp>0:
   var unlocks:PackedStringArray=[]
   for key in gain.get("skills",[]):
    if HUD.SKILL_NAMES.has(key):unlocks.append(HUD.SKILL_NAMES[key])
   var level_notice:="等级 %d · 学会 %s"%[s.harbor.level(),"、".join(unlocks)] if not unlocks.is_empty() else "当前等级 %d"%s.harbor.level()
   HUD.write(s,Vector2(402,441),level_notice,19,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
 elif s.phase=="journey_retry":
  HUD.write(s,Vector2(402,359),"当前存档未写入，可以重试。",20,HUD.BONE,476,HORIZONTAL_ALIGNMENT_CENTER)
 else:
  HUD.write(s,Vector2(402,359),"行囊未带出；已拥有的装备和金币保留。",18,HUD.BONE,476,HORIZONTAL_ALIGNMENT_CENTER)
 action(s,Rect2(465,482,350,61),"重试保存" if s.phase=="journey_retry" else "回城",true,true)
