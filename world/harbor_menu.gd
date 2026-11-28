extends RefCounted
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const Towns=preload("res://world/town_catalog.gd")
const TownNavigation=preload("res://world/town_navigation.gd")
const NAV:=["委托","商人","铁匠","装备","城门","世界地图"]
const Catalog=preload("res://world/adventure_catalog.gd")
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
const FULL_HERO=preload("res://assets/crew/hero1.png")
const ATTRIBUTES_BUTTON:=Rect2(105,504,286,41)
static var hero_source:=Rect2()
static var cache_icons:Texture2D
static var job_copy:Dictionary={}
const CACHE_KEYS:=["seal","silver","relic","stone","thread","plate","compass","mandate","chalice","truce","opal","astrolabe"]

static func cache_icon(s,key:String,r:Rect2,modulate:Color=Color.WHITE)->bool:
 if cache_icons==null:
  var path:="res://assets/equipment/cache_icons.webp"
  if ResourceLoader.exists(path):cache_icons=load(path)
 var index:=CACHE_KEYS.find(key)
 if cache_icons==null or index<0:return false
 var edge:=minf(r.size.x,r.size.y)
 var final:=Rect2(r.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge)
 s.draw_texture_rect_region(cache_icons,final,Rect2(index%4*192,index/4*192,192,192),modulate,false,true)
 return true


static func nav_rect(i: int)->Rect2:
 return Rect2(69+i*144,145,132,48)
static func row_rect(i: int)->Rect2:
 return Rect2(483,239+i*55,664,48)
static func route_rect(i: int)->Rect2:
 return Rect2(483,235+i*88,664,74)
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
  var p:Vector2=STREET_NPC[i]
  if (p.y>s.hero.p.y)!=foreground:continue
  var tex:=npc_portrait(s.harbor_region,i)
  if tex==null:continue
  var h:float=158.0 if (s.harbor_region==2 and i in [0,2]) or (s.harbor_region==0 and i==2) else 190.0
  var w:=h*tex.get_width()/float(tex.get_height())
  s.draw_texture_rect(tex,Rect2(p-Vector2(w*.5,h),Vector2(w,h)),false)

static func backdrop(s)->void:
 var art:=TownNavigation.image_for(s.harbor_region)
 if art!=null:s.draw_texture_rect(art,Rect2(0,0,1280,720),false)
 s.draw_rect(Rect2(0,0,1280,205),Color("#10142170"))
 if s.harbor_tab>=0:s.draw_rect(Rect2(0,205,1280,515),Color("#1014218c"))

static func listed_routes(s)->Array:
 return TownNavigation.route_ids(s.harbor_region)

static func region_rect(i: int)->Rect2:
 return Rect2(87+i%2*164,365+i/2*35,154,30)

const JOB_TOGGLE:=Rect2(105,503,286,34)
const JOB_CLAIM:=Rect2(884,505,221,55)
const STREET_EXIT:=Rect2(1060,145,146,48)
const STREET_NPC:=Towns.POSITIONS

static func street(s)->void:
 backdrop(s)
 display(s,Vector2(69,76),HUB_NAMES[current_hub(s.harbor_region)],48)
 display(s,Vector2(74,114),"赤翎   等级 %d    ·    %d 金币"%[s.harbor.level(),s.harbor.state.gold],21,HUD.GOLD)
 for i in NAV.size():action(s,nav_rect(i),NAV[i])
 action(s,STREET_EXIT,"返回标题")
 TownNavigation.draw_gate_prop(s,Rect2(1047,342,175,187))
 street_people(s,false)
 action(s,TownNavigation.GATE_BUTTON,"城门 · 副本",true,s.hero.p.distance_to(Towns.GATE_POSITION)<160)
 action(s,TownNavigation.MAP_BUTTON,"旅行路标",true)
 action(s,TownNavigation.TRAIN_BUTTON,"自由试招",true)
 display(s,Vector2(277,675),"走近居民按 E 交谈，也可点击入口。",18,HUD.BONE)
 var stick: Vector2=s.stick_at if s.stick_id!=-999 else Vector2(120,600)
 HUD.dial(s,stick,s.stick_now*37.0,s.stick_id!=-999)

static func npc_labels(s)->void:
 for i in STREET_NPC.size():
  var p:Vector2=STREET_NPC[i]
  var near:bool=s.hero.p.distance_to(p)<148.0
  action(s,Rect2(p.x-67,p.y+12,134,39),Towns.short_name(s.harbor_region,i),true,near)
  display(s,p+Vector2(-57,72),["委托事务所","杂货铺","铁匠作坊"][i],16,HUD.GOLD)

static func town(s)->void:
 backdrop(s)
 var p=s.harbor
 var hub:=current_hub(s.harbor_region)
 var town_name:String=HUB_NAMES[hub]
 display(s,Vector2(69,76),town_name,48)
 display(s,Vector2(74,114),"赤翎   等级 %d"%p.level(),21,HUD.GOLD)
 HUD.bevel(s,Rect2(804,45,403,63),12,INK,LINE)
 display(s,Vector2(829,81),"金币  %d     精铁  %d"%[p.state.gold,p.state.iron],24,HUD.GOLD)
 for i in NAV.size():
  action(s,nav_rect(i),NAV[i],true,s.harbor_tab==i)
 action(s,STREET_EXIT,"返回街道")
 if s.harbor_tab==4:
  TownNavigation.gate(s)
  return
 if s.harbor_tab==5:
  TownNavigation.map_page(s)
  return
 HUD.bevel(s,Rect2(65,218,383,391),14,SHELL,LINE,1.5)
 HUD.bevel(s,Rect2(464,218,703,391),14,SHELL,LINE,1.5)
 var headings:=["通行委托" if hub>0 else "渡口差事","杂货铺","铁匠作坊","行装"]
 if s.harbor_tab<3:
  var n: int=s.harbor_tab
  var npc:=npc_portrait(s.harbor_region,n)
  if npc!=null:
   var crop:=Rect2(0,0,npc.get_width(),minf(npc.get_height(),npc.get_width()*1.15))
   s.draw_texture_rect_region(npc,Rect2(88,237,58,66),crop)
  display(s,Vector2(157,260),CREW_LABELS[hub][n],23,HUD.GOLD)
  display(s,Vector2(157,285),headings[n],17,HUD.BONE)
 else:
  display(s,Vector2(88,270),headings[3],29,HUD.GOLD)
 match int(s.harbor_tab):
  0:
   display(s,Vector2(90,327),Catalog.REGION_NAMES[s.harbor_region],24,HUD.GOLD)
   var person:=npc_portrait(s.harbor_region,0)
   if person!=null:
    var h:=226.0
    var w:=h*person.get_width()/float(person.get_height())
    s.draw_texture_rect(person,Rect2(238-w*.5,355,w,h),false)
   var contract:Dictionary=Progress.Jobs.for_region(s.harbor_region)
   job_page(s,contract,p.job_status(contract.id))
  1:
   display(s,Vector2(90,322),"白装、蓝装常备。",22)
   display(s,Vector2(90,363),"买下即装备，可在行装更换。",17,HUD.BONE)
   var cargo_n:=0
   var value:=0
   for key in p.state.cargo:
    cargo_n+=int(p.state.cargo[key])
    value+=int(p.state.cargo[key])*int(Progress.CARGO[key].price)
   display(s,Vector2(90,444),"收藏品 %d 件，值 %d 金币"%[cargo_n,value],19,HUD.GOLD)
   action(s,Rect2(105,507,286,43),"卖出收藏品",cargo_n>0)
   action(s,Rect2(105,459,286,42),"购买消耗品")
   if int(p.state.cargo.get("plate",0))>0:
    action(s,Rect2(105,563,286,35),"拆解精铁锭",true,true)
   var stock: Array=p.available_stock()
   for i in stock.size():
    item_row(s,stock[i],row_rect(i))
  2:
   display(s,Vector2(90,326),"打造和兑换",22)
   if p.level()>=50:
    display(s,Vector2(90,370),"异界徽记 %d    深渊碎片 %d"%[p.state.crest,p.state.shard],18,HUD.GOLD)
    action(s,Rect2(107,428,290,46),"强化武器 +%d"%p.state.forge.get("weapon",0),true,true)
    action(s,Rect2(107,490,290,46),"强化上衣 +%d"%p.state.forge.get("coat",0))
    action(s,Rect2(107,547,290,46),"切换到磐石套" if s.harbor_recipe_page==0 else "切换到裂界套",true,true)
   else:
    display(s,Vector2(90,369),"精铁来自普通副本。",18,HUD.BONE)
    display(s,Vector2(90,404),"配方随主线进度开放。",18,HUD.BONE)
   var recipes: Array=p.available_recipes(s.harbor_recipe_page)
   for i in recipes.size():
    item_row(s,recipes[i],row_rect(i))
  3:
   var panel:=Rect2(105,276,286,199)
   var center:=panel.get_center()
   s.draw_circle(center,86,Color("#251e2b"),true,-1,true)
   s.draw_arc(center,85,0,TAU,72,Color("#665043"),1.2,true)
   if not hero_source.has_area():hero_source=ForgedUI.visible_source(FULL_HERO)
   s.draw_texture_rect_region(FULL_HERO,ForgedUI.fit_figure(panel,hero_source,230),hero_source,Color.WHITE,false,true)
   var group: String="磐石套" if p.set_pieces("bulwark")>p.set_pieces() else "裂界套"
   var fitted: int=maxi(p.set_pieces("bulwark"),p.set_pieces())
   ForgedUI.caption(s,s.FontR,Vector2(105,494),286,"%s  %d / 3"%[group,fitted],17,HUD.BONE)
   action(s,ATTRIBUTES_BUTTON,"人物属性")
   action(s,s.Supply.BUTTON_DEFENSIVE,"消耗品与快捷栏")
   for i in Progress.SLOTS.size():
    var r:=slot_rect(i)
    var id: String=p.state.equipped.get(Progress.SLOTS[i],"")
    HUD.bevel(s,r,7,Color("#21202a"),HUD.BRASS if id!="" else LINE)
    gear_icon(s,Progress.SLOTS[i],Rect2(r.position+Vector2(8,10),Vector2(37,37)),int(Progress.ITEMS[id].rarity) if id!="" else -1,id)
    display(s,r.position+Vector2(53,23),Progress.SLOT_NAMES[i],16,HUD.BONE)
    display(s,r.position+Vector2(53,47),"空" if id=="" else Progress.ITEMS[id].name,18,HUD.IVORY if id!="" else HUD.BONE)
   action(s,Rect2(489,442,645,43),"查看已拥有的装备")
   var shown:=0
   var active_traits:=Stats.snapshot(p).get("_traits",{}) as Dictionary
   if not active_traits.is_empty():
    display(s,Vector2(494,518),"装备效果",18,HUD.GOLD)
    for trait_id in active_traits:
     var copy:String=Stats.TRAIT_NAMES.get(trait_id,"")
     if copy.is_empty():continue
     HUD.write(s,Vector2(494,544+shown*23),copy,16,HUD.BONE,637)
     shown+=1
     if shown>=3:break
   if s.harbor_owned:
    inventory(s)
 if p.blocked:
  display(s,Vector2(71,659),"存档格式异常，原存档已保留。",23,Color("#f8ab9c"))
 elif not s.harbor_notice.is_empty():
  HUD.bevel(s,Rect2(68,633,1096,51),8,INK,LINE)
  display(s,Vector2(94,665),s.harbor_notice,22,HUD.GOLD)
 if not s.harbor_compare.is_empty():
  comparison(s)

static func slot_rect(i: int)->Rect2:
 return Rect2(488+i%3*219,241+i/3*65,209,57)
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

static func item_row(s,key: String,r: Rect2)->void:
 var p=s.harbor
 var item: Dictionary=Progress.ITEMS[key]
 HUD.bevel(s,r,6,Color("#292630"),LINE)
 var color: Color=CARGO_COLORS[item.rarity]
 gear_icon(s,item.slot,Rect2(r.position+Vector2(9,7),Vector2(34,34)),item.rarity,key)
 var p_on_chip:=r.position+Vector2(42,35)
 s.draw_circle(p_on_chip,5.5,Color("#293039"))
 s.draw_circle(p_on_chip,3.0,Color("#e9cc96"),false,1.0,true)
 s.draw_line(p_on_chip+Vector2(2,2),p_on_chip+Vector2(6,6),Color("#e9cc96"),1.5,true)
 display(s,r.position+Vector2(55,31),item.name,20,color)
 var bits: Array[String]=["%d级 %s"%[int(item.get("level",1)),Progress.item_category(key)]]
 for k in ["atk","hp","guard"]:
  if item.has(k):
   if k=="atk":
    bits.append("基础攻击 +%d"%roundi(float(item[k])*4.5))
   else:
    bits.append("%s +%d"%[{"hp":"生命","guard":"减伤"}[k],item[k]])
 if item.has("iron"):
  bits.append("精铁 %d"%item.iron)
 HUD.write(s,r.position+Vector2(207,30),"  ".join(bits),15,HUD.BONE,maxf(75.0,r.size.x-345))
 var owned: bool=p.state.owned.has(key)
 var equipped: bool=p.state.equipped.get(item.slot,"")==key
 var price: String="%d 金币"%item.price
 if item.has("shard"): price="%d 碎片"%item.shard
 elif item.has("crest"): price=("%d徽＋%d金"%[item.crest,item.price]) if item.price>0 else "%d 徽记"%item.crest
 var cost: String="已装备" if equipped else ("更换" if owned else price)
 var affordable: bool=(p.state.gold>=item.price and p.state.iron>=int(item.get("iron",0)) and
  p.state.shard>=int(item.get("shard",0)) and p.state.crest>=int(item.get("crest",0)))
 action(s,Rect2(r.end.x-126,r.position.y+6,116,36),cost,not equipped and (owned or affordable),not owned and affordable)

static func comparison(s)->void:
 var key:String=s.harbor_compare
 var item:Dictionary=Progress.ITEMS[key]
 var delta:Dictionary=s.harbor.compare_gear(key)
 var fingerprint:=key+JSON.stringify(s.harbor.state.equipped)+JSON.stringify(s.harbor.state.forge)
 if compare_key!=fingerprint:
  compare_key=fingerprint
  comparison_page=0
  compare_rows.clear()
  var prev:=Stats.snapshot(s.harbor)
  var next:=Progress.new("","")
  next.state=s.harbor.state.duplicate(true)
  next.state.equipped[item.slot]=key
  var current_sheet:=Stats.snapshot(next)
  for row in Stats.FIELDS:
   var stat:String=row[0]
   if not is_equal_approx(float(prev[stat]),float(current_sheet[stat])):
    compare_rows.append([row[1],Stats.format_value(stat,prev[stat]),Stats.format_value(stat,current_sheet[stat]),float(current_sheet[stat])>float(prev[stat])])
 s.draw_rect(Rect2(0,0,1280,720),Color("#100c18e5"))
 HUD.bevel(s,Rect2(284,156,712,408),16,SHELL,HUD.BRASS,1.5)
 gear_icon(s,item.slot,Rect2(329,181,62,62),item.rarity,key)
 display(s,Vector2(408,210),item.name,31,CARGO_COLORS[item.rarity])
 display(s,Vector2(408,239),"%d 级 · %s"%[int(item.get("level",1)),Progress.item_category(key)],17,HUD.BONE)
 action(s,Rect2(861,171,105,43),"关闭",true)
 var old_id:String=delta.equipped
 display(s,Vector2(331,272),"当前：%s"%Progress.ITEMS.get(old_id,{"name":"该部位为空"}).name,18,HUD.BONE)
 if compare_rows.size()>8:action(s,Rect2(821,246,145,34),"属性 %d/%d"%[comparison_page+1,ceili(compare_rows.size()/8.0)],true,false)
 var start:=comparison_page*8
 for i in mini(8,compare_rows.size()-start):
  var data:Array=compare_rows[start+i]
  var x:=331+(i/4)*319
  var y:=300+(i%4)*28
  s.draw_rect(Rect2(x,y-18,305,26),Color("#2d2533"))
  display(s,Vector2(x+8,y),str(data[0]),16,HUD.BONE)
  HUD.write(s,Vector2(x+105,y),"%s → %s"%[data[1],data[2]],17,HUD.JADE if data[3] else Color("#efa189"),188,HORIZONTAL_ALIGNMENT_RIGHT)
 if compare_rows.is_empty():display(s,Vector2(331,332),"基础属性不变",17,HUD.BONE)
 var traits:Array=Stats.item_affixes(key,item).get("traits",{}).keys()
 if not traits.is_empty():
  HUD.write(s,Vector2(331,427),Stats.TRAIT_NAMES.get(traits[0],""),17,HUD.JADE,612)
 display(s,Vector2(331,469),"裂界套 %d → %d    磐石套 %d → %d"%[delta.rift_before,delta.rift,delta.bulwark_before,delta.bulwark],19,HUD.GOLD)
 var cost:="金币 %d"%item.price
 if item.get("iron",0)>0:cost+=" · 精铁 %d"%item.iron
 if item.get("shard",0)>0:cost+=" · 碎片 %d"%item.shard
 if item.get("crest",0)>0:cost+=" · 徽记 %d"%item.crest
 display(s,Vector2(331,513),cost if not s.harbor.state.owned.has(key) else "已经拥有",17,HUD.BONE)

static func inventory(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#100c18d9"))
 HUD.bevel(s,Rect2(363,95,555,544),14,SHELL,HUD.BRASS)
 display(s,Vector2(393,146),"已拥有的装备",27,HUD.GOLD)
 action(s,Rect2(797,107,96,42),"关闭")
 var start: int=s.harbor_owned_page*8
 if s.harbor.state.owned.size()>8:
  action(s,Rect2(685,107,98,42),"换页")
 for i in range(mini(8,s.harbor.state.owned.size()-start)):
  var key: String=s.harbor.state.owned[start+i]
  item_row(s,key,Rect2(380,168+i*54,520,45))

static func touch_town(s,at: Vector2)->void:
 if not s.harbor_compare.is_empty():
  if compare_rows.size()>8 and Rect2(821,246,145,34).has_point(at):
   comparison_page=(comparison_page+1)%ceili(compare_rows.size()/8.0)
   return
  if Rect2(861,171,105,43).has_point(at) or not Rect2(284,156,712,408).has_point(at):s.harbor_compare=""
  return
 if s.harbor_owned:
  if Rect2(797,107,96,42).has_point(at):
   s.harbor_owned=false
  elif Rect2(685,107,98,42).has_point(at) and s.harbor.state.owned.size()>8:
   s.harbor_owned_page=(s.harbor_owned_page+1)%ceili(s.harbor.state.owned.size()/8.0)
  else:
   var start: int=s.harbor_owned_page*8
   for i in range(mini(8,s.harbor.state.owned.size()-start)):
    var row:=Rect2(380,168+i*54,520,45)
    if detail_rect(row).has_point(at):
     s.harbor_compare=s.harbor.state.owned[start+i]
     return
    if row.has_point(at):
     s.harbor_notice=s.harbor.equip(s.harbor.state.owned[start+i])
     s.harbor_owned=false
     break
  return
 for i in NAV.size():
  if nav_rect(i).has_point(at):
   s.harbor_tab=i
   s.harbor_notice=""
   return
 if STREET_EXIT.has_point(at):
  if s.harbor_tab<0:s.phase="title"
  else:
   s.harbor_tab=-1
   s.harbor_commissions=false
   s.harbor_notice=""
  return
 if s.harbor_tab in [4,5]:
  TownNavigation.touch(s,at)
  return
 if s.harbor_tab<0:
  if TownNavigation.GATE_BUTTON.has_point(at):s.harbor_tab=4;return
  if TownNavigation.MAP_BUTTON.has_point(at):s.harbor_tab=5;return
  if TownNavigation.TRAIN_BUTTON.has_point(at):s.start_run();return
  for i in STREET_NPC.size():
   var p: Vector2=STREET_NPC[i]
   if Rect2(p-Vector2(75,198),Vector2(150,260)).has_point(at):
    s.harbor_tab=i
    return
  return
 match int(s.harbor_tab):
  0:
   if JOB_CLAIM.has_point(at):
    var job:Dictionary=Progress.Jobs.for_region(s.harbor_region)
    s.harbor_notice=s.harbor.claim_job(job.id)
  1:
   if Rect2(105,459,286,42).has_point(at):
    s.supply_menu=true
    s.harbor_notice=""
    return
   var stock: Array=s.harbor.available_stock()
   for i in stock.size():
    if detail_rect(row_rect(i)).has_point(at):
     s.harbor_compare=stock[i]
     return
    if row_rect(i).has_point(at):
     s.harbor_notice=s.harbor.buy(stock[i])
     return
   if Rect2(105,563,286,35).has_point(at) and int(s.harbor.state.cargo.get("plate",0))>0:
    s.harbor_notice=s.harbor.reclaim_iron()
    return
   if Rect2(105,507,286,52).has_point(at):
    var amount: int=s.harbor.sell_cargo()
    s.harbor_notice="卖出收藏品，获得 %d 金币"%amount if amount>0 else ("保存失败" if amount<0 else "没有可卖的收藏品")
  2:
   var recipes: Array=s.harbor.available_recipes(s.harbor_recipe_page)
   for i in recipes.size():
    if detail_rect(row_rect(i)).has_point(at):
     s.harbor_compare=recipes[i]
     return
    if row_rect(i).has_point(at):
     s.harbor_notice=s.harbor.buy(recipes[i])
     return
   if s.harbor.level()>=50:
    if Rect2(107,428,290,46).has_point(at):
     s.harbor_notice=s.harbor.improve("weapon")
    elif Rect2(107,490,290,46).has_point(at):
     s.harbor_notice=s.harbor.improve("coat")
    elif Rect2(107,547,290,46).has_point(at):
     s.harbor_recipe_page=1-s.harbor_recipe_page
  3:
   if s.Supply.BUTTON_DEFENSIVE.has_point(at):
    s.supply_menu=true
    s.harbor_notice=""
   elif ATTRIBUTES_BUTTON.has_point(at):
    s.stat_page=0
   elif Rect2(489,442,645,43).has_point(at):
    s.harbor_owned=true
    s.harbor_owned_page=0

static func job_page(s,row:Dictionary,status:String)->void:
 HUD.bevel(s,Rect2(499,252,632,324),11,Color("#28222a"),HUD.BRASS,1.4)
 display(s,Vector2(531,306),row.name,30,HUD.GOLD)
 var font:Font=s.FontR
 if font!=null:
  var copy_id:String=row.id+"_"+status
  if not job_copy.has(copy_id):
   var paragraph:=TextParagraph.new()
   paragraph.width=560
   paragraph.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
   paragraph.add_string(row.after if status=="claimed" else row.brief,font,23)
   job_copy[copy_id]=paragraph
  job_copy[copy_id].draw(s.get_canvas_item(),Vector2(532,331),HUD.IVORY)
 display(s,Vector2(532,444),row.task,20,HUD.IVORY)
 display(s,Vector2(532,486),"报酬  %d 金币  ·  %d 精铁"%[row.gold,row.iron],20,HUD.BONE)
 action(s,JOB_CLAIM,"交付委托" if status=="ready" else ("已交付" if status=="claimed" else "尚未完成"),status=="ready",status=="ready")

static func search_hud(s)->void:
 if s.journey_route.is_empty():
  return
 action(s,RETURN_BUTTON,"确认放弃" if s.retreat_armed else "放弃回城")
 if s.has_detour():
  action(s,DETOUR_BUTTON,"绕行  +材料",true,true)
 action(s,BAG_BUTTON,"行囊  %d"%s.loot_bag.size(),true,not s.loot_bag.is_empty())
 if s.journey_route=="salvage" and s.exit_open and s.journey_search_ticks==0:
  action(s,EXIT_BUTTON,"撤离",true,not s.loot_bag.is_empty())
 if s.loot_overlay:
  bag(s)
  return
 if s.journey_loot_notice_ticks>0:
  Salvage.reveal(s,s.HarborMenu)
 if not s.exit_open or s.journey_search_index>=s.search_count():
  return
 if s.journey_search_ticks>0:
  Salvage.action(s,true,s.risky_search(),1.0-s.journey_search_ticks/float(s.SEARCH_TICKS))
 elif s.near_search():
  Salvage.action(s,false,s.risky_search())

static func bag(s)->void:
 Salvage.bag(s,s.HarborMenu)

static func result(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#120f19d8"))
 HUD.bevel(s,Rect2(402,188,476,401),17,SHELL,HUD.GOLD)
 var won: bool=s.phase=="journey_clear"
 var epic: bool=won and s.journey_result.get("drop","")=="moon_spear"
 var result_title: String=("史诗装备" if epic else ("安全撤离" if s.journey_route=="salvage" else "委托完成")) if won else ("结算待保存" if s.phase=="journey_retry" else "返回"+HUB_NAMES[current_hub(s.harbor_region)])
 if epic:
  var age: float=float(s.journey_result_ticks)
  var glow:=1.0-smoothstep(21.0,112.0,age)
  for i in range(7):
   var angle:=PI+float(i)*PI/6.0
   var axis:=Vector2.from_angle(angle)
   s.draw_line(Vector2(640,282)+axis*48.0,Vector2(640,282)+axis*(57.0+i%2*17.0+glow*21.0),Color("#ffd883",.23+.56*glow),1.5,true)
 HUD.write(s,Vector2(402,281),result_title,46,Color("#ffe093") if epic else HUD.IVORY,476,HORIZONTAL_ALIGNMENT_CENTER,7)
 var gain: Dictionary=s.journey_result
 if won:
  HUD.write(s,Vector2(402,334),"金币 +%d    精铁 +%d    经验 +%d"%[gain.gold,gain.iron,gain.xp],21,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
  if gain.drop!="":
   HUD.write(s,Vector2(402,377),Progress.ITEMS[gain.drop].name,22,CARGO_COLORS[Progress.ITEMS[gain.drop].rarity],476,HORIZONTAL_ALIGNMENT_CENTER)
  var findings:PackedStringArray=[]
  if gain.cargo>0:
   findings.append("带出收藏品 %d 件"%gain.cargo)
  if not gain.get("fragments",[]).is_empty():
   findings.append("手记收录 1 篇")
  if not findings.is_empty():
   HUD.write(s,Vector2(402,405),"    ·    ".join(findings),19,HUD.IVORY,476,HORIZONTAL_ALIGNMENT_CENTER)
  if gain.get("shard",0)>0 or gain.get("crest",0)>0:
   HUD.write(s,Vector2(402,440),"深渊碎片 +%d    异界徽记 +%d"%[gain.shard,gain.crest],19,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
  elif gain.get("captures",0)>0:
   HUD.write(s,Vector2(402,441),"截获军资 %d 批 · 额外金币 +%d"%[gain.captures,gain.captures*34],19,HUD.GOLD,476,HORIZONTAL_ALIGNMENT_CENTER)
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
