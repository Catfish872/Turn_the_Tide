extends RefCounted
const Towns=preload("res://world/town_catalog.gd")
const Catalog=preload("res://world/adventure_catalog.gd")
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const GATE_BUTTON:=Rect2(1042,536,162,46)
const MAP_BUTTON:=Rect2(78,236,166,44)
const ENTER_BUTTON:=Rect2(906,551,249,51)
const TRAIN_BUTTON:=Rect2(78,288,166,40)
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
static func route_rect(index:int)->Rect2:return Rect2(80,238+index*85,372,73)
static func tier_rect(index:int)->Rect2:return Rect2(501+index*218,458,205,57)
static func town_center(index:int)->Vector2:
 var positions:=[Vector2(279,397),Vector2(524,390),Vector2(797,398),Vector2(1043,393),Vector2(1043,607),Vector2(792,607),Vector2(520,600)]
 return positions[index]
static func town_rect(index:int)->Rect2:
 return Rect2(town_center(index)-Vector2(98,128),Vector2(196,160))
static func draw_gate_prop(s,rect:Rect2)->void:
 if gate_region!=s.harbor_region:
  gate_region=s.harbor_region
  var path:String="res://assets/rooms/gate_%s_v012.webp"%Towns.KEYS[gate_region]
  gate_art=load(path) if ResourceLoader.exists(path) else null
 if gate_art!=null:
  var scale:float=minf(rect.size.x/gate_art.get_width(),rect.size.y/gate_art.get_height())
  var size:Vector2=gate_art.get_size()*scale
  s.draw_texture_rect(gate_art,Rect2(Vector2(rect.get_center().x-size.x*.5,rect.end.y-size.y),size),false)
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
 s.enter_harbor()
 s.harbor_notice="抵达"+Towns.NAMES[region]
 return true
static func gate(s)->void:
 var u=ui()
 var id:=selected(s)
 if id.is_empty():return
 var route:Dictionary=Progress.ROUTES[id]
 for i in route_ids(s.harbor_region).size():
  var key:String=route_ids(s.harbor_region)[i]
  var r:=route_rect(i)
  u.action(s,r,Progress.ROUTES[key].name,s.harbor.eligible(key),key==id)
  u.display(s,r.position+Vector2(15,62),"等级 %d · %s"%[Progress.ROUTES[key].level,"支线" if Progress.ROUTES[key].get("optional",false) else "主线"],15,HUD.BONE)
 HUD.bevel(s,Rect2(477,221,700,399),13,Color("#171c28ee"),HUD.BRASS,1.3)
 draw_gate_prop(s,Rect2(1009,235,143,153))
 u.display(s,Vector2(501,271),route.name,35,HUD.GOLD)
 var goal:int=int(route.get("goal",0))
 var level_text:String="等级 %d–%d"%[int(route.level),goal] if goal>int(route.level) else "等级 %d"%int(route.level)
 u.display(s,Vector2(503,310),("支线探索" if route.get("optional",false) else "主线探索")+" · "+level_text,21)
 var count:int=route.rooms[0].size()
 u.display(s,Vector2(503,348),"%d 个连续房间 · 首领：%s"%[count,Catalog.BOSSES.get(id,"未知守卫")],21)
 var tier:Dictionary=Catalog.tier(s.town_difficulty)
 u.display(s,Vector2(503,386),"通关经验 %d · %s"%[roundi(float(route.xp)*float(tier.xp)),["标准掉率","掉率提高","掉率最高"][s.town_difficulty]],21,HUD.GOLD)
 u.display(s,Vector2(503,423),"选择难度后，从城门出发。",18,HUD.BONE)
 for i in Catalog.DIFFICULTIES.size():u.action(s,tier_rect(i),Catalog.DIFFICULTIES[i].name,true,s.town_difficulty==i)
 var eligible:bool=s.harbor.eligible(id)
 u.action(s,ENTER_BUTTON,"出发" if eligible else "尚未开放",eligible,eligible)
 if not eligible:u.display(s,Vector2(501,582),"先完成前置路线并达到所需等级。",17,HUD.BONE)
 else:u.display(s,Vector2(501,582),"准备好装备与随身药水。",18,HUD.BONE)
static func map_page(s)->void:
 var u=ui()
 if map_art==null and ResourceLoader.exists("res://assets/rooms/world_map_v012.webp"):
  map_art=load("res://assets/rooms/world_map_v012.webp")
 if map_art!=null:s.draw_texture_rect(map_art,Rect2(65,204,1135,482),false)
 for i in Towns.NAMES.size():
  var p:=town_center(i)
  var open:bool=s.harbor.level()>=Catalog.REGION_LEVELS[i]
  if i==s.harbor_region:
   s.draw_arc(p-Vector2(0,77),52,0,TAU,48,HUD.GOLD,3,true)
   s.draw_circle(p-Vector2(0,138),7,HUD.GOLD)
  if not open:s.draw_rect(town_rect(i),Color("#17202a55"))
  HUD.write(s,Vector2(p.x-71,p.y+6),Towns.NAMES[i],21,Color("#332319"),142,HORIZONTAL_ALIGNMENT_CENTER)
  var label:String="所在城镇" if i==s.harbor_region else ("前往此地" if open else "等级 %d 开放"%Catalog.REGION_LEVELS[i])
  HUD.bevel(s,Rect2(p+Vector2(-71,15),Vector2(142,25)),4,Color("#302b25eb"),HUD.BRASS,1)
  HUD.write(s,Vector2(p.x-70,p.y+33),label,15,HUD.GOLD if open else HUD.BONE,140,HORIZONTAL_ALIGNMENT_CENTER)
 u.display(s,Vector2(93,664),"选择目的地前往街道",16,Color("#392b22"))
static func touch(s,at:Vector2)->void:
 if s.harbor_tab==5:
  for i in Towns.NAMES.size():
   if town_rect(i).has_point(at):travel(s,i);return
 elif s.harbor_tab==4:
  var choices:=route_ids(s.harbor_region)
  for i in choices.size():
   if route_rect(i).has_point(at):s.town_route=choices[i];return
  for i in Catalog.DIFFICULTIES.size():
   if tier_rect(i).has_point(at):s.town_difficulty=i;return
  if ENTER_BUTTON.has_point(at):
   var id:=selected(s)
   if not id.is_empty() and s.harbor.eligible(id):s.start_adventure(id,-1,s.town_difficulty)
