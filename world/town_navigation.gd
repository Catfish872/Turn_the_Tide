extends RefCounted
const Towns=preload("res://world/town_catalog.gd")
const Catalog=preload("res://world/adventure_catalog.gd")
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const MAP_POSITION:=Vector2(206,555)
const MAP_SIGN:=Rect2(135,487,142,39)
const ENTER_BUTTON:=Rect2(1009,597,185,57)
const EXIT_MAP:=Rect2(69,200,733,362)
const DETAILS:=Rect2(818,200,380,362)
const ABYSS_TOGGLE:=Rect2(523,597,219,57)
const ABYSS_BUY:=Rect2(937,491,239,43)
const MAP_HOTSPOTS:=[
 Vector2(264,197),Vector2(553,188),Vector2(879,187),Vector2(1204,189),
 Vector2(1210,466),Vector2(885,468),Vector2(557,456)]
const NODE_OFFSETS:=[
 [Vector2(178,226),Vector2(535,116)],
 [Vector2(144,229),Vector2(346,160),Vector2(562,91),Vector2(574,252)],
 [Vector2(167,221),Vector2(450,121),Vector2(609,239)],
 [Vector2(130,243),Vector2(331,187),Vector2(573,89),Vector2(598,253)],
 [Vector2(164,211),Vector2(520,122)],
 [Vector2(132,217),Vector2(545,98),Vector2(574,253)],
 [Vector2(132,220),Vector2(542,106),Vector2(539,252)]]
static var images:Dictionary={}
static var map_art:Texture2D
static var gate_art:Texture2D
static var gate_region:=-1
static func ui():return load("res://world/harbor_menu.gd")
static func route_ids(region:int)->Array:
 var result:Array=[]
 for key in Progress.ROUTES:
  if key!="salvage" and int(Progress.ROUTES[key].get("region",0))==region:result.append(key)
 return result
static func image_for(region:int)->Texture2D:
 if not images.has(region):
  images.clear()
  var path:String="res://assets/rooms/"+Towns.ART[region]
  images[region]=load(path) if ResourceLoader.exists(path) else null
 return images[region]
static func selected(s)->String:
 var choices:=route_ids(s.harbor_region)
 if not choices.has(s.town_route):s.town_route=choices[0] if not choices.is_empty() else ""
 return s.town_route
static func node_center(region:int,index:int)->Vector2:
 return EXIT_MAP.position+NODE_OFFSETS[region][index]
static func route_rect(index:int,region:int=0)->Rect2:
 return Rect2(node_center(region,index)-Vector2(81,29),Vector2(162,81))
static func tier_rect(index:int)->Rect2:return Rect2(69+index*139,597,126,57)
static func town_center(index:int)->Vector2:
 var positions:=[Vector2(279,397),Vector2(524,390),Vector2(797,398),Vector2(1043,393),Vector2(1043,607),Vector2(792,607),Vector2(520,600)]
 return positions[index]
static func town_rect(index:int)->Rect2:
 return Rect2(town_center(index)-Vector2(98,128),Vector2(196,160))
static func street_gate_position(region:int)->Vector2:
 # The forge storefront extends across the old position. Put its gate on
 # the walkable ground in front of the display, not over the counter.
 return Vector2(1117,583) if region==2 else Towns.GATE_POSITION

static func street_gate_rect(region:int)->Rect2:
 var base:=street_gate_position(region)
 return Rect2(base-Vector2(87.5,181),Vector2(175,181))

static func draw_street_gate(s)->void:
 var base:=street_gate_position(s.harbor_region)
 for i in range(4):
  var edge:=float(i)/3.0
  var oval:=PackedVector2Array()
  for j in range(36):
   var unit:=Vector2.from_angle(float(j)*TAU/36.0)
   oval.append(base+unit*Vector2(lerpf(83,61,edge),lerpf(13,7,edge)))
  s.draw_colored_polygon(oval,Color(.055,.035,.03,.091+edge*.04))
 draw_gate_prop(s,street_gate_rect(s.harbor_region))

static func draw_gate_prop(s,rect:Rect2)->void:
 if gate_region!=s.harbor_region:
  gate_region=s.harbor_region
  var path:String="res://assets/rooms/gate_%s_v012.webp"%Towns.KEYS[gate_region]
  gate_art=load(path) if ResourceLoader.exists(path) else null
 if gate_art!=null:
  var scale:float=minf(rect.size.x/gate_art.get_width(),rect.size.y/gate_art.get_height())
  var size:Vector2=gate_art.get_size()*scale
  s.draw_texture_rect(gate_art,Rect2(Vector2(rect.get_center().x-size.x*.5,rect.end.y-size.y),size),false)
static func draw_sign(s)->void:
 var foot:=MAP_POSITION
 s.draw_line(foot,MAP_SIGN.get_center(),Color("#382520"),9,true)
 s.draw_line(foot+Vector2(-2,0),MAP_SIGN.get_center()+Vector2(-2,0),Color("#79583d"),2,true)
 HUD.bevel(s,MAP_SIGN,9,Color("#593d2e"),Color("#c09563"),2)
 HUD.write(s,MAP_SIGN.position+Vector2(0,27),"旅行路标",18,HUD.IVORY,MAP_SIGN.size.x,HORIZONTAL_ALIGNMENT_CENTER)

static func travel(s,region:int)->bool:
 if region<0 or region>=Towns.NAMES.size():return false
 if s.harbor.level()<Catalog.REGION_LEVELS[region]:
  s.harbor_notice="抵达此地需要等级 %d"%Catalog.REGION_LEVELS[region]
  return false
 var next_state:Dictionary=s.harbor.state.duplicate(true)
 next_state.lastTown=region
 if not s.harbor.commit(next_state):
  s.harbor_notice="旅程保存失败，请重试。"
  return false
 s.harbor_region=region
 s.town_route=""
 s.town_difficulty=0
 s.town_abyss=false
 s.enter_harbor()
 s.harbor_notice="抵达"+Towns.NAMES[region]
 return true
static func parchment()->Texture2D:
 if map_art==null and ResourceLoader.exists("res://assets/rooms/world_map_v012.webp"):
  map_art=load("res://assets/rooms/world_map_v012.webp")
 return map_art

static func connect_nodes(s,from:Vector2,to:Vector2,open:bool)->void:
 var steps:=maxi(1,ceili(from.distance_to(to)/16))
 var mid:=(from+to)/2+Vector2(0,28)
 for i in range(1,steps):
  var t:=float(i)/steps
  var p:=from.lerp(mid,t).lerp(mid.lerp(to,t),t)
  s.draw_circle(p,4,Color("#3c2921"),true,-1,true)
  s.draw_circle(p,2.4,Color("#eec885") if open else Color("#a99a88"),true,-1,true)

static func gate(s)->void:
 var u=ui()
 var id:=selected(s)
 if id.is_empty():return
 var region:int=s.harbor_region
 var choices:=route_ids(region)
 var route:Dictionary=Progress.ROUTES[id]
 var tier:Dictionary=Catalog.tier(s.town_difficulty)
 var eligible:bool=s.harbor.eligible(id)
 var supports_abyss:bool=Progress.abyss_route_supported(id)
 var tickets:int=s.harbor.abyss_tickets(region)
 var abyss_ready:bool=s.harbor.abyss_available(id)
 var enabled:bool=eligible and (not s.town_abyss or abyss_ready)
 var art:=parchment()
 HUD.bevel(s,EXIT_MAP,9,Color("#33282b"),HUD.BRASS,2)
 if art!=null:
  var crop_size:=Vector2(448,221)
  var top_left:Vector2=(MAP_HOTSPOTS[region]-crop_size*.5-Vector2(0,42)).clamp(Vector2(32,27),art.get_size()-crop_size-Vector2(32,27))
  s.draw_texture_rect_region(art,EXIT_MAP.grow(-3),Rect2(top_left,crop_size),Color("#d5c2a4"))
 s.draw_rect(Rect2(EXIT_MAP.position+Vector2(3,3),Vector2(EXIT_MAP.size.x-6,47)),Color("#292029c9"))
 u.display(s,EXIT_MAP.position+Vector2(18,32),Catalog.REGION_NAMES[region]+" · 副本地图",23,HUD.GOLD)
 for i in range(1,choices.size()):
  var prev:int=choices.find(Progress.ROUTES[choices[i]].get("requires",""))
  if prev<0:prev=i-1
  connect_nodes(s,node_center(region,prev),node_center(region,i),s.harbor.eligible(choices[i]))
 for i in choices.size():
  var key:String=choices[i]
  var node:=node_center(region,i)
  var open:bool=s.harbor.eligible(key)
  var active:=key==id
  var edge:Color=Color("#f0d39d") if active else (Color("#dac298") if open else Color("#b5aa9a"))
  var plate:=Rect2(node+Vector2(-79,17),Vector2(158,34))
  s.draw_circle(node,19,Color("#221921"),true,-1,true)
  s.draw_arc(node,18,0,TAU,40,edge,2.0,true)
  HUD.badge(s,node,9,Color("#a86bea") if s.town_abyss and active else (HUD.GOLD if open else Color("#625e5c")),edge)
  if active:s.draw_arc(node,26,0,TAU,48,HUD.GOLD,1.5,true)
  HUD.bevel(s,plate,7,Color("#38262aef") if active else Color("#23202aeb"),edge,1)
  HUD.write(s,plate.position+Vector2(0,23),Progress.ROUTES[key].name,19,HUD.IVORY if open else HUD.BONE,plate.size.x,HORIZONTAL_ALIGNMENT_CENTER)
 HUD.bevel(s,DETAILS,12,Color("#22202aea"),HUD.BRASS,1.4)
 u.display(s,Vector2(846,247),route.name,30,HUD.GOLD)
 var goal:int=int(route.get("goal",0))
 var level_text:String="等级 %d–%d"%[int(route.level),goal] if goal>int(route.level) else "等级 %d"%int(route.level)
 u.display(s,Vector2(847,281),level_text+"  ·  "+("支线" if route.get("optional",false) else "主线"),20,HUD.BONE)
 s.draw_line(Vector2(846,299),Vector2(1171,299),Color("#7b6451"),1,true)
 var min_rooms:int=route.rooms[0].size()
 var max_rooms:=min_rooms
 for variant in route.rooms:
  min_rooms=mini(min_rooms,variant.size())
  max_rooms=maxi(max_rooms,variant.size())
 if s.town_abyss and supports_abyss:
  min_rooms+=1
  max_rooms+=1
 var rooms_text: String=str(min_rooms) if min_rooms==max_rooms else "%d–%d"%[min_rooms,max_rooms]
 var xp:int=s.harbor.clear_xp(id,s.town_difficulty)
 var gold:int=s.harbor.clear_gold(id,s.town_difficulty)
 var rank_note:String=["","  ·  小怪 +50%","  ·  小怪 ×2"][s.town_difficulty]
 u.display(s,Vector2(847,324),"%s 个房间  ·  敌人生命 ×%d%s"%[rooms_text,int(tier.hp),rank_note],17,HUD.BONE)
 u.display(s,Vector2(847,359),"经验 %d  ·  奖匣金币至少 %d"%[xp,gold],20,HUD.IVORY)
 var king_abyss:bool=id=="abyss" and s.town_difficulty==2
 var odds:int=Progress.chest_drop_odds(s.town_difficulty)
 var chances: String="货箱装备 %d%%  ·  首领保底紫装"%odds if king_abyss else "装备抽取  货箱 %d%%  ·  首领奖匣 %d%%"%[odds,odds+15]
 u.display(s,Vector2(847,395),chances,16,HUD.BONE)
 if supports_abyss:
  s.draw_line(Vector2(846,411),Vector2(1171,411),Color("#66516c"),1,true)
  var special:String=Catalog.REGIONAL_DROPS[region]
  u.display(s,Vector2(847,437),"地区深渊券  %d 张"%tickets,20,Color("#d4afea"))
  if s.town_abyss:
   var drop:String=Progress.ITEMS[special].name
   u.display(s,Vector2(847,466),drop+"  %d%%"%Catalog.REGIONAL_ODDS[s.town_difficulty],18,Color("#d4afea"))
  else:
   u.display(s,Vector2(847,466),"开启深渊模式会增加 1 个挑战房。",17,HUD.BONE)
  if tickets==0:
   u.action(s,ABYSS_BUY,"购券 · %d 金币 + 2 精铁"%Progress.abyss_ticket_price(region),eligible,false)
  elif s.town_abyss:
   u.display(s,Vector2(847,504),"出发时消耗 1 张地区深渊券。",17,HUD.BONE)
  if s.town_abyss and s.town_difficulty==2:
   u.display(s,Vector2(847,550),"未获专属时，随机掉落紫装。",17,Color("#d4afea"))
 elif id=="abyss":
  u.display(s,Vector2(847,455),"独立深渊副本 · 无需地区深渊券",18,Color("#d4afea"))
  var moon_odds:float=100.0/float(Catalog.ABYSS_EPIC_ONE_IN[s.town_difficulty])
  var moon_note: String="长夜之誓 · %.1f%%"%moon_odds
  u.display(s,Vector2(847,487),moon_note,17,Color("#d4afea"))
 else:
  u.display(s,Vector2(847,455),"这处副本不支持地区深渊挑战。",18,HUD.BONE)
 for i in Catalog.DIFFICULTIES.size():u.action(s,tier_rect(i),Catalog.DIFFICULTIES[i].name,true,s.town_difficulty==i)
 u.action(s,ABYSS_TOGGLE,"深渊模式 · "+("开" if s.town_abyss else "关"),supports_abyss,s.town_abyss)
 u.action(s,ENTER_BUTTON,("进入深渊" if s.town_abyss else "进入副本") if enabled else ("尚未开放" if not eligible else "需要深渊券"),enabled,enabled)
 var status:String=s.harbor_notice
 if status.is_empty():
  status="选择地图中的副本与难度。" if eligible else "尚未开放：需达到等级并完成前置副本。"
 u.display(s,Vector2(73,691),status,18,HUD.GOLD)

static func map_page(s)->void:
 var u=ui()
 var art:=parchment()
 if art!=null:s.draw_texture_rect(art,Rect2(65,195,1135,477),false)
 for i in Towns.NAMES.size():
  var p:=town_center(i)
  var open:bool=s.harbor.level()>=Catalog.REGION_LEVELS[i]
  if i==s.harbor_region:
   s.draw_arc(p-Vector2(0,77),52,0,TAU,48,HUD.GOLD,3,true)
   s.draw_circle(p-Vector2(0,138),7,HUD.GOLD)
  HUD.write(s,Vector2(p.x-71,p.y+6),Towns.NAMES[i],21,Color("#332319"),142,HORIZONTAL_ALIGNMENT_CENTER)
  var label:String="所在城镇" if i==s.harbor_region else ("前往此地" if open else "等级 %d 开放"%Catalog.REGION_LEVELS[i])
  HUD.bevel(s,Rect2(p+Vector2(-71,15),Vector2(142,25)),4,Color("#302b25eb"),HUD.BRASS,1)
  HUD.write(s,Vector2(p.x-70,p.y+33),label,15,HUD.GOLD if open else HUD.BONE,140,HORIZONTAL_ALIGNMENT_CENTER)
 u.display(s,Vector2(75,702),"选择目的地前往对应城镇。",17,HUD.GOLD)
static func touch(s,at:Vector2)->void:
 if s.harbor_tab==5:
  for i in Towns.NAMES.size():
   if town_rect(i).has_point(at):travel(s,i);return
 elif s.harbor_tab==4:
  var choices:=route_ids(s.harbor_region)
  for i in choices.size():
   if route_rect(i,s.harbor_region).has_point(at):
    s.town_route=choices[i]
    s.harbor_notice=""
    if not Progress.abyss_route_supported(s.town_route):s.town_abyss=false
    return
  for i in Catalog.DIFFICULTIES.size():
   if tier_rect(i).has_point(at):s.town_difficulty=i;return
  var id:=selected(s)
  if id.is_empty():return
  if ABYSS_TOGGLE.has_point(at) and Progress.abyss_route_supported(id):
   s.town_abyss=not s.town_abyss
   s.harbor_notice=""
   return
  if ABYSS_BUY.has_point(at) and Progress.abyss_route_supported(id) and s.harbor.eligible(id) and s.harbor.abyss_tickets(s.harbor_region)==0:
   s.harbor_notice=s.harbor.buy_abyss_ticket(s.harbor_region)
   return
  if ENTER_BUTTON.has_point(at) and s.harbor.eligible(id) and (not s.town_abyss or s.harbor.abyss_available(id)):
   s.start_adventure(id,-1,s.town_difficulty,s.town_abyss)
