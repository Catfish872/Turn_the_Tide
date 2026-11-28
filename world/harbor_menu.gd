extends RefCounted
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const NAV:=["渡口","商人","铁匠","装备"]
const Catalog=preload("res://world/adventure_catalog.gd")
const SEARCH_BUTTON:=Rect2(461,600,263,55)
const BAG_BUTTON:=Rect2(678,33,138,43)
const EXIT_BUTTON:=Rect2(829,33,104,43)
const RETURN_BUTTON:=Rect2(941,33,106,43)
const BAG_CLOSE:=Rect2(785,189,115,44)
const CARGO_COLORS:=[Color("#e9dcc5"),Color("#85d3f0"),Color("#cfa5fb"),Color("#ef96b7"),Color("#e99a57"),Color("#ffd169")]
const INK:=Color("#161822")
const SHELL:=Color("#1a1b24f4")
const LINE:=Color("#68574d")
static var town_art: Dictionary={}
static var npc_art: Dictionary={}
static var standing_npc:Dictionary={}
static var gear_art: Dictionary={}
static var cache_icons:Texture2D
static var job_copy:Dictionary={}
const CACHE_KEYS:=["seal","silver","relic","stone","thread","plate","compass","mandate","chalice","truce","opal","astrolabe"]

static func cache_icon(s,key:String,r:Rect2)->bool:
 if cache_icons==null:
  var path:="res://assets/equipment/cache_icons.webp"
  if ResourceLoader.exists(path):cache_icons=load(path)
 var index:=CACHE_KEYS.find(key)
 if cache_icons==null or index<0:return false
 var edge:=minf(r.size.x,r.size.y)
 var final:=Rect2(r.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge)
 s.draw_texture_rect_region(cache_icons,final,Rect2(index%4*192,index/4*192,192,192),Color.WHITE,false,true)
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
 HUD.bevel(s,r,8,Color("#393039") if accent else Color("#211e27"),HUD.GOLD if accent else LINE,1.25)
 HUD.write(s,Vector2(r.position.x,r.position.y+r.size.y*.5+6),txt,18,HUD.IVORY if enabled else Color("#938783"),r.size.x,HORIZONTAL_ALIGNMENT_CENTER,3)

const HUB_NAMES:=["灰鹭港","矮人铸城","前线要塞"]
const CREW_LABELS:=[
 ["港务官  巴伦","商人  米拉","铁匠  杜林"],
 ["工头  哈罗克","行商  奈瑟","铸匠  蕾雅"],
 ["队长  塞芙伦","古物商  奎恩","军械师  托兰"]
]
const CREW_SHORT:=[
 ["巴伦","米拉","杜林"],["哈罗克","奈瑟","蕾雅"],["塞芙伦","奎恩","托兰"]
]

static func current_hub(region:int)->int:
 return 0 if region<2 else (1 if region<4 else 2)

static func npc_portrait(region:int,role:int)->Texture2D:
 var hub:=current_hub(region)
 var index:=hub*3+role
 if not npc_art.has(index):
  var path:="res://assets/crew/%s%d.webp"%["harbor_npc_" if hub==0 else "town_portrait_",index]
  npc_art[index]=load(path) if ResourceLoader.exists(path) else null
 return npc_art[index]

static func street_people(s,foreground:bool)->void:
 var hub:=current_hub(s.harbor_region)
 if hub<=0:return
 for i in STREET_NPC.size():
  var p:Vector2=STREET_NPC[i]
  if (p.y>s.hero.p.y)!=foreground:continue
  var u:=hub*3+i
  if not standing_npc.has(u):
   var file:="res://assets/crew/town_npc_%d.webp"%u
   standing_npc[u]=load(file) if ResourceLoader.exists(file) else null
  var tex:Texture2D=standing_npc[u]
  if tex==null:continue
  var h:float=158.0 if u in [3,5] else 185.0
  var w:=h*tex.get_width()/float(tex.get_height())
  s.draw_set_transform(p,0.0,Vector2(-1,1) if s.hero.p.x>p.x else Vector2.ONE)
  var box:=Rect2(-w*.5,-h,w,h)
  for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
   s.draw_texture_rect(tex,Rect2(box.position+d*1.3,box.size),false,Color("#1a141ab0"))
  s.draw_texture_rect(tex,box,false)
  s.draw_set_transform(Vector2.ZERO)

static func backdrop(s)->void:
 var hub:=current_hub(s.harbor_region)
 if not town_art.has(hub):
  var path: String=["res://assets/rooms/harbor_town.webp","res://assets/rooms/forge_town.webp","res://assets/rooms/front_town.webp"][hub]
  if not ResourceLoader.exists(path):
   path="res://assets/rooms/harbor_town.webp"
  town_art[hub]=load(path) if ResourceLoader.exists(path) else null
 var art: Texture2D=town_art[hub]
 if art!=null:
  s.draw_texture_rect(art,Rect2(0,0,1280,720),false)
 s.draw_rect(Rect2(0,0,1280,720),Color("#10142172"))
 for i in 18:
  s.draw_rect(Rect2(0,i*9,1280,9),Color("#15111d",(1.0-i/18.0)*.50))

static func listed_routes(s)->Array:
 if s.harbor_region==0:
  return ["warehouse","watergate","salvage"]
 var out: Array=[]
 for key in Progress.ROUTES:
  if int(Progress.ROUTES[key].get("region",0))==s.harbor_region:
   out.append(key)
 return out

static func region_rect(i: int)->Rect2:
 return Rect2(87+i%2*164,365+i/2*35,154,30)

const JOB_TOGGLE:=Rect2(105,503,286,34)
const JOB_CLAIM:=Rect2(884,505,221,55)
const STREET_EXIT:=Rect2(1060,145,146,48)
const STREET_NPC:=[Vector2(336,486),Vector2(723,490),Vector2(938,469)]

static func street(s)->void:
 backdrop(s)
 var hub:=current_hub(s.harbor_region)
 var town_name:String=HUB_NAMES[hub]
 display(s,Vector2(69,76),town_name,48)
 display(s,Vector2(74,114),"赤翎   等级 %d    ·    %d 金币"%[s.harbor.level(),s.harbor.state.gold],21,HUD.GOLD)
 for i in NAV.size():
  action(s,nav_rect(i),NAV[i])
 action(s,STREET_EXIT,"返回标题")
 street_people(s,false)
 if hub==0:
  npc_labels(s)
 display(s,Vector2(69,684),"点击摊位交谈",16,HUD.BONE)
 var stick: Vector2=s.stick_at if s.stick_id!=-999 else Vector2(120,600)
 HUD.dial(s,stick,s.stick_now*37.0,s.stick_id!=-999)

static func npc_labels(s)->void:
 var hub:=current_hub(s.harbor_region)
 for i in STREET_NPC.size():
  var p:Vector2=STREET_NPC[i]
  var near:bool=s.hero.p.distance_to(p)<148.0
  var y:float=p.y-94.0 if hub==0 else p.y+13.0
  action(s,Rect2(p.x-50,y,100,34),CREW_SHORT[hub][i],true,near)
  if hub==0:
   var tex:=npc_portrait(s.harbor_region,i)
   if tex!=null:
    HUD.bevel(s,Rect2(p.x-25,p.y-57,50,50),6,INK,HUD.BRASS)
    s.draw_texture_rect(tex,Rect2(p.x-22,p.y-54,44,44),false)
   HUD.badge(s,p,5,Color("#3f3532"),HUD.BRASS)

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
 HUD.bevel(s,Rect2(65,218,383,391),14,SHELL,LINE,1.5)
 HUD.bevel(s,Rect2(464,218,703,391),14,SHELL,LINE,1.5)
 var headings:=["通行委托" if hub>0 else "渡口差事","杂货铺","铁匠作坊","行装"]
 if s.harbor_tab<3:
  var n: int=s.harbor_tab
  var npc:=npc_portrait(s.harbor_region,n)
  if npc!=null:
   HUD.bevel(s,Rect2(87,235,59,59),8,INK,HUD.BRASS)
   s.draw_texture_rect(npc,Rect2(90,238,53,53),false)
  display(s,Vector2(157,260),CREW_LABELS[hub][n],23,HUD.GOLD)
  display(s,Vector2(157,285),headings[n],17,HUD.BONE)
 else:
  display(s,Vector2(88,270),headings[3],29,HUD.GOLD)
 match int(s.harbor_tab):
  0:
   display(s,Vector2(90,320),Catalog.REGION_NAMES[s.harbor_region],24)
   var line: String="东仓的货单是假的。别从正门进去。" if not p.cleared("warehouse") else ("闸没开，今晚谁也回不了家。" if not p.cleared("watergate") else "商路通了。去森林的话，留心路标。")
   if s.harbor_region>=2:
    line=["","","别挡轨道。矮人的矿车不等人。","风里没钟声。看脚下的影子。","灯还亮着，修士却不见了。","斥候来报，敌人正等补给。","裂隙另一头，还有东西醒着。"][s.harbor_region]
   display(s,Vector2(90,346),line,16,HUD.BONE)
   for i in Catalog.REGION_NAMES.size():
    action(s,region_rect(i),Catalog.REGION_NAMES[i],p.level()>=Catalog.REGION_LEVELS[i],s.harbor_region==i)
   action(s,Rect2(105,547,286,46),"自由试招  /  七间房")
   var contract:Dictionary=Progress.Jobs.for_region(s.harbor_region)
   var job_status:String=p.job_status(contract.id)
   action(s,JOB_TOGGLE,"回到副本列表" if s.harbor_commissions else ("支线委托 · 可交付" if job_status=="ready" else "支线委托"),true,s.harbor_commissions or job_status=="ready")
   if s.harbor_commissions:
    job_page(s,contract,job_status)
    if not s.harbor_notice.is_empty():
     display(s,Vector2(94,645),s.harbor_notice,20,HUD.GOLD)
    return
   var options:=listed_routes(s)
   for i in options.size():
    var key: String=options[i]
    var route: Dictionary=Progress.ROUTES[key]
    var card:=route_rect(i)
    var enabled: bool=p.eligible(key)
    HUD.bevel(s,card,9,Color("#2b2530"),HUD.BRASS if enabled else LINE,1.1)
    display(s,card.position+Vector2(23,31),route.name,25,HUD.IVORY if enabled else HUD.BONE)
    var kind: String={"hunt":"猎夹可困住猎犬","marsh":"破坏毒囊清出空地","altar":"拆掉根须供能","wolf_den":"首次击倒猎王可得手镯","rail":"矿车会撞伤双方","forge":"冷却阀可以切断护甲供能","furnace":"击碎点亮的炉心削减架势","bridge":"离开迎风桥面","beacon":"重新点燃火盆，抵御暴雪","aerie":"霜牙落地前躲开冰面裂纹","avalanche":"利用背风石避开雪浪","priory":"占住灯阵，切断敌人的治疗","cathedral":"跳过沿地面扩散的钟声","citadel":"毁掉号角，阻止增援","supply":"截下试图逃跑的辎重信使","tomb":"古墓咒纹交替苏醒","salvage":"带收藏品撤离","rift":"击打棱镜反制 · 每趟 6 徽记","abyss":"每趟 7 碎片 · 史诗","ordeal":"高危 · 徽记与碎片"}.get(key,"区域支线" if route.get("optional",false) else "主线委托")
    var hint: String=("等级 %d  ·  "%route.level)+kind+("  ·  已通关" if p.cleared(key) else "")
    display(s,card.position+Vector2(23,57),hint,17,HUD.BONE)
    action(s,Rect2(card.end.x-147,card.position.y+15,128,44),"出发" if enabled else "尚未开放",enabled,enabled)
  1:
   display(s,Vector2(90,322),"白装、蓝装常备。",22)
   display(s,Vector2(90,363),"买下即装备，可在行装更换。",17,HUD.BONE)
   var cargo_n:=0
   var value:=0
   for key in p.state.cargo:
    cargo_n+=int(p.state.cargo[key])
    value+=int(p.state.cargo[key])*int(Progress.CARGO[key].price)
   display(s,Vector2(90,444),"收藏品 %d 件，值 %d 金币"%[cargo_n,value],19,HUD.GOLD)
   action(s,Rect2(105,507,286,52),"卖出收藏品",cargo_n>0)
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
   var portrait: Texture2D=load("res://assets/crew/hero1.png")
   if portrait!=null:
    var w:=float(portrait.get_width())
    var h:=float(portrait.get_height())
    s.draw_texture_rect_region(portrait,Rect2(167,279,156,176),Rect2(w*.23,0,w*.54,h*.56),Color.WHITE)
   display(s,Vector2(90,499),"攻击增幅   %d%%    生命   %d"%[roundi(float(p.stat("atk"))*4.5),200+p.stat("hp")],20,HUD.GOLD)
   var group: String="磐石套" if p.set_pieces("bulwark")>p.set_pieces() else "裂界套"
   var fitted: int=maxi(p.set_pieces("bulwark"),p.set_pieces())
   display(s,Vector2(90,538),"减伤 %d    %s %d / 3"%[p.stat("guard"),group,fitted],19,HUD.BONE)
   if p.set_pieces()>=2:
    display(s,Vector2(90,570),"两件：击破增伤；三件：贯阵收枪增强",16,HUD.GOLD)
   elif p.set_pieces("bulwark")>=2:
    display(s,Vector2(90,570),"两件：减伤；三件：稳步增伤与续航",16,HUD.GOLD)
   for i in Progress.SLOTS.size():
    var r:=slot_rect(i)
    var id: String=p.state.equipped.get(Progress.SLOTS[i],"")
    HUD.bevel(s,r,7,Color("#21202a"),HUD.BRASS if id!="" else LINE)
    gear_icon(s,Progress.SLOTS[i],Rect2(r.position+Vector2(8,10),Vector2(37,37)),int(Progress.ITEMS[id].rarity) if id!="" else -1)
    display(s,r.position+Vector2(53,23),Progress.SLOT_NAMES[i],16,HUD.BONE)
    display(s,r.position+Vector2(53,47),"空" if id=="" else Progress.ITEMS[id].name,18,HUD.IVORY if id!="" else HUD.BONE)
   action(s,Rect2(489,442,645,43),"查看已拥有的装备")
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
static func gear_icon(s,slot: String,r: Rect2,rarity: int)->void:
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
 gear_icon(s,item.slot,Rect2(r.position+Vector2(9,7),Vector2(34,34)),item.rarity)
 var p_on_chip:=r.position+Vector2(42,35)
 s.draw_circle(p_on_chip,5.5,Color("#293039"))
 s.draw_circle(p_on_chip,3.0,Color("#e9cc96"),false,1.0,true)
 s.draw_line(p_on_chip+Vector2(2,2),p_on_chip+Vector2(6,6),Color("#e9cc96"),1.5,true)
 display(s,r.position+Vector2(55,31),item.name,20,color)
 var bits: Array[String]=["%d级 %s"%[int(item.get("level",1)),Progress.item_category(key)]]
 for k in ["atk","hp","guard"]:
  if item.has(k):
   if k=="atk":
    bits.append("增伤 +%d%%"%roundi(float(item[k])*4.5))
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
 s.draw_rect(Rect2(0,0,1280,720),Color("#100c18e5"))
 HUD.bevel(s,Rect2(284,156,712,408),16,SHELL,HUD.BRASS,1.5)
 gear_icon(s,item.slot,Rect2(329,194,69,69),item.rarity)
 display(s,Vector2(426,222),item.name,37,CARGO_COLORS[item.rarity])
 display(s,Vector2(429,257),"%d 级 · %s"%[int(item.get("level",1)),Progress.item_category(key)],19,HUD.BONE)
 action(s,Rect2(861,171,105,43),"关闭",true)
 var current:String=delta.equipped
 display(s,Vector2(331,304),"与当前装备比较：%s"%Progress.ITEMS.get(current,{"name":"该部位为空"}).name,22,HUD.IVORY)
 for i in 3:
  var row:=Rect2(331+i*205,336,189,68)
  var n:int=delta[["attack","hp","guard"][i]]
  var title:String=["增伤百分点","最大生命","每次减伤"][i]
  var color:=HUD.JADE if n>0 else (Color("#efa189") if n<0 else HUD.BONE)
  HUD.bevel(s,row,6,Color("#292632"),LINE)
  display(s,row.position+Vector2(15,26),title,16,HUD.BONE)
  display(s,row.position+Vector2(15,54),str(n) if n<=0 else "+%d"%n,25,color)
 display(s,Vector2(331,445),"裂界套 %d → %d    磐石套 %d → %d"%[delta.rift_before,delta.rift,delta.bulwark_before,delta.bulwark],22,HUD.GOLD)
 var cost:="金币 %d"%item.price
 if item.get("iron",0)>0:cost+=" · 精铁 %d"%item.iron
 if item.get("shard",0)>0:cost+=" · 碎片 %d"%item.shard
 if item.get("crest",0)>0:cost+=" · 徽记 %d"%item.crest
 display(s,Vector2(331,489),cost if not s.harbor.state.owned.has(key) else "已经拥有",18,HUD.BONE)
 display(s,Vector2(331,528),"只试算属性，不会购买或更换装备。",17,HUD.BONE)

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
  if s.harbor_tab<0:
   s.phase="title"
  else:
   s.harbor_tab=-1
   s.harbor_commissions=false
   s.harbor_notice=""
  return
 if s.harbor_tab<0:
  for i in STREET_NPC.size():
   var p: Vector2=STREET_NPC[i]
   var bounds:=Rect2(p.x-56,p.y-97,112,112) if current_hub(s.harbor_region)==0 else Rect2(p.x-65,p.y-184,130,234)
   if bounds.has_point(at):
    s.harbor_tab=i
    return
  if at.x<205 and at.y>440 and s.stick_id==-999:
   return
  return
 match int(s.harbor_tab):
  0:
   for i in Catalog.REGION_NAMES.size():
    if region_rect(i).has_point(at):
     if s.harbor.level()>=Catalog.REGION_LEVELS[i]:
      s.harbor_region=i
      s.harbor_notice=""
     return
   if JOB_TOGGLE.has_point(at):
    s.harbor_commissions=not s.harbor_commissions
    s.harbor_notice=""
    return
   if s.harbor_commissions:
    if JOB_CLAIM.has_point(at):
     var job:Dictionary=Progress.Jobs.for_region(s.harbor_region)
     s.harbor_notice=s.harbor.claim_job(job.id)
    return
   var options:=listed_routes(s)
   for i in options.size():
    if route_rect(i).has_point(at):
     s.start_adventure(options[i])
     return
   if Rect2(105,547,286,46).has_point(at):
    s.start_run()
  1:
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
   if Rect2(489,442,645,43).has_point(at):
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
 if s.journey_route!="salvage":
  if s.has_detour():
   action(s,BAG_BUTTON,"绕行  +材料",true,true)
  return
 action(s,BAG_BUTTON,"行囊  %d"%s.loot_bag.size(),true,true)
 if s.exit_open and s.journey_search_ticks<=0:
  action(s,EXIT_BUTTON,"撤离",true,not s.loot_bag.is_empty())
 if s.loot_overlay:
  bag(s)
  return
 if s.journey_loot_notice_ticks>0:
  if not s.journey_loot_key.is_empty():
   var item:Dictionary=Progress.CARGO[s.journey_loot_key]
   var tint:Color=CARGO_COLORS[item.rarity]
   HUD.bevel(s,Rect2(458,514,360,72),8,Color("#181823dc"),tint,1.35)
   cache_icon(s,s.journey_loot_key,Rect2(466,518,59,59))
   display(s,Vector2(535,548),item.name,22,tint)
   display(s,Vector2(536,574),"出售可得 %d 金币"%item.price,15,HUD.BONE)
  else:
   display(s,Vector2(469,570),s.journey_loot_notice,23,HUD.GOLD)
 if not s.exit_open or s.journey_search_index>=s.search_count():
  return
 var point: Vector2=s.search_point()
 HUD.bevel(s,Rect2(point.x-27,point.y-42,54,41),4,Color("#5a4031"),HUD.GOLD,2)
 s.draw_line(point+Vector2(-25,-23),point+Vector2(25,-23),HUD.BRASS,2)
 HUD.badge(s,point-Vector2(0,20),7,INK,HUD.GOLD)
 if s.journey_search_ticks>0:
  HUD.bevel(s,SEARCH_BUTTON,9,INK,LINE)
  s.draw_rect(Rect2(SEARCH_BUTTON.position+Vector2(4,4),Vector2((SEARCH_BUTTON.size.x-8)*(1.0-s.journey_search_ticks/float(s.SEARCH_TICKS)),5)),HUD.GOLD)
  display(s,SEARCH_BUTTON.position+Vector2(75,36),"正在搜索",20)
 elif s.near_search():
  action(s,SEARCH_BUTTON,"打开海关封柜" if s.risky_search() else "搜索货箱",true,true)

static func bag(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#0e101adc"))
 HUD.bevel(s,Rect2(371,173,545,433),15,SHELL,HUD.BRASS)
 display(s,Vector2(402,225),"撤离行囊",28,HUD.GOLD)
 action(s,BAG_CLOSE,"关闭")
 var at:=Vector2(404,249)
 for i in range(56):
  s.draw_rect(Rect2(at+Vector2(i%7*40,i/7*40),Vector2(39,39)),Color("#2a2a37"))
 for entry in s.loot_bag:
  var data: Dictionary=Progress.CARGO[entry.key]
  var rect:=Rect2(at+Vector2(entry.rect.position)*40,Vector2(entry.rect.size)*40-Vector2.ONE)
  HUD.bevel(s,rect,5,Color("#42344d"),CARGO_COLORS[data.rarity])
  if not cache_icon(s,entry.key,rect.grow(-2.0)):
   display(s,rect.position+Vector2(6,26),data.name.substr(0,1),21,CARGO_COLORS[data.rarity])
 for i in range(mini(s.loot_bag.size(),8)):
  var item: Dictionary=Progress.CARGO[s.loot_bag[i].key]
  display(s,Vector2(707,274+31*i),"%s  %d"%[item.name,item.price],17,CARGO_COLORS[item.rarity])
 if s.loot_bag.is_empty():
  display(s,Vector2(708,274),"尚未携带物资",18,HUD.BONE)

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
  if gain.cargo>0:
   HUD.write(s,Vector2(402,405),"带出收藏品 %d 件"%gain.cargo,20,HUD.IVORY,476,HORIZONTAL_ALIGNMENT_CENTER)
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
