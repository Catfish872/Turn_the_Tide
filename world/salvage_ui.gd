extends RefCounted
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const LootPanel=preload("res://world/loot_panel.gd")
const VoidArt=preload("res://world/void_rift_salvage_art.gd")
const Cell:=272
const SEARCH_BUTTON:=Rect2(460,486,260,56)
const BAG_CLOSE:=LootPanel.CLOSE
const JOURNAL_BUTTON:=Rect2(986,28,105,49)
const JOURNAL_CLOSE:=Rect2(983,135,122,46)
const COLORS:=[Color("#e9dcc5"),Color("#85d3f0"),Color("#cfa5fb"),Color("#ee93b0"),Color("#ffc575"),Color("#ff8062")]
static var chest_atlas:Texture2D

static func chest_state(s,index:int)->int:
 if index<s.journey_search_index or (index==s.journey_search_index and s.loot_has_source):return 2
 return 0

static func chest(s,at:Vector2,kind:int,state:int,extent:float,glow:=0.0,art_key:="")->void:
 var floor_shadow:=PackedVector2Array()
 for i in range(20):
  var a:=TAU*float(i)/20.0
  floor_shadow.append(at+Vector2(cos(a)*extent*.48,sin(a)*extent*.115))
 s.draw_colored_polygon(floor_shadow,Color("#110b16a3"))
 var r:=Rect2(at-Vector2(extent*.5,extent*.973),Vector2.ONE*extent)
 if not VoidArt.draw_chest(s,art_key,r,state>0):
  if chest_atlas==null:chest_atlas=load("res://assets/salvage/chest_atlas.webp")
  if chest_atlas!=null:
   s.draw_texture_rect_region(chest_atlas,r,Rect2(state*Cell,kind*Cell,Cell,Cell),Color.WHITE,false,true)
 if glow>0.0:
  var spark:=at+Vector2(-2,-extent*.39)
  s.draw_line(spark-Vector2(8,0)*glow,spark+Vector2(8,0)*glow,Color("#ffd696",glow),2.0,true)
  s.draw_line(spark-Vector2(0,7)*glow,spark+Vector2(0,7)*glow,Color("#ffd696",glow),2.0,true)

static func world_props(s)->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 for point:Vector2 in s.warehouse_cover():
  out.append({"p":point,"index":-1})
 for i in s.search_count():
  out.append({"p":s.search_point(i),"index":i})
 out.sort_custom(func(a,b):return a.p.y<b.p.y)
 return out

static func draw_prop(s,prop:Dictionary)->void:
 var point:Vector2=prop.p
 var index:int=prop.index
 if index<0:
  chest(s,point,0,0,72.0,0.0,"wooden")
  return
 var state:=chest_state(s,index)
 var pulse:=.75+.25*sin(float(s.tick)*.095)
 var ready:bool=index==s.journey_search_index and s.exit_open
 var risky:bool=s.search_risky_at(index)
 var boss:bool=s.boss_cache()
 var abyss:bool=s.abyss_cache()
 chest(s,point,1 if boss or abyss or risky else 0,state,108.0,pulse if ready and state==0 else 0.0,VoidArt.stage_container_key(s,index))
 if ready and state==0:
  var dh:=sin(float(s.tick)*.095)*3.0
  var p:=point+Vector2(0,-79+dh)
  s.draw_colored_polygon(PackedVector2Array([p+Vector2(0,7),p+Vector2(-6,-1),p-Vector2(0,7),p+Vector2(6,-1)]),Color("#ffe0a8",pulse))

static func frame(s,r:Rect2,ink:Color,tint:Color,a:=1.0)->void:
 HUD.bevel(s,r,12,Color("#060b12",.95*a),Color(tint,.55*a),1.35)
 HUD.bevel(s,r.grow(-5),9,Color(ink,.92*a),Color(tint,.32*a),.85)
 for x in [r.position.x+17,r.end.x-17]:
  for y in [r.position.y+10,r.end.y-10]:
   s.draw_circle(Vector2(x,y),1.4,Color(tint,.73*a),true,-1,true)

static func action(s,active:bool,risky:bool,progress:=0.0)->void:
 var tint:=Color("#ffc38a") if risky else Color("#d9b97e")
 var r:=SEARCH_BUTTON
 frame(s,r,Color("#252120"),tint)
 s.draw_rect(Rect2(r.position+Vector2(13,46),Vector2(r.size.x-26,2)),Color(tint,.22))
 if progress>0.0:
  s.draw_rect(Rect2(r.position+Vector2(13,46),Vector2((r.size.x-26)*progress,2)),tint)
 var lock:=r.position+Vector2(31,25)
 s.draw_arc(lock-Vector2(0,5),6,PI,TAU,12,tint,1.6,true)
 s.draw_rect(Rect2(lock-Vector2(8,5),Vector2(16,12)),tint,false,1.4)
 s.draw_circle(lock+Vector2(0,1),1.3,tint)
 var title: String=("检查封签" if risky else "翻找货箱") if active else ("撬开封柜 · 可能惊动守卫" if risky else "搜查货箱")
 HUD.write(s,r.position+Vector2(54,33),title,17 if risky and not active else 22,HUD.IVORY)

static func bag(s,ui:Script)->void:
 LootPanel.paint(s,ui)

static func grid_touch(s,at:Vector2)->void:
 LootPanel.touch(s,at)

static func reset_grid(s,_source:bool)->void:
 LootPanel.reset(s)

static func tick_grid(s,dt:float=1.0/60.0)->void:
 LootPanel.tick(s,dt)

static func journal_ids(region:int)->Array[String]:
 var out:Array[String]=[]
 for id:String in Progress.Journal.FRAGMENTS:
  if int(Progress.Journal.FRAGMENTS[id][0])==region:
   out.append(id)
 return out

static func journal_tab(n:int)->Rect2:
 return Rect2(212+n*126,202,120,42)

static func journal_row(n:int)->Rect2:
 return Rect2(213,273+n*68,287,55)

static func journal_touch(s,at:Vector2)->void:
 if JOURNAL_CLOSE.has_point(at):
  s.journal_page=-1
  return
 for i in Progress.Catalog.REGION_NAMES.size():
  if journal_tab(i).has_point(at):
   s.journal_page=i
   s.journal_selection=""
   return
 var ids:=journal_ids(s.journal_page)
 var found:Dictionary=s.harbor.state.get("fragments",{})
 for i in ids.size():
  if journal_row(i).has_point(at) and found.has(ids[i]):
   s.journal_selection=ids[i]
   return

static func journal(s)->void:
 var ui:Script=s.HarborMenu
 s.draw_rect(Rect2(0,0,1280,720),Color("#080b14da"))
 frame(s,Rect2(178,110,949,505),Color("#22202a"),Color("#c3a476"))
 var found:Dictionary=s.harbor.state.get("fragments",{})
 HUD.write(s,Vector2(217,165),"行旅手记",33,HUD.IVORY)
 HUD.write(s,Vector2(390,167),"已录入  %d / 21"%found.size(),19,HUD.GOLD)
 ui.action(s,JOURNAL_CLOSE,"返回")
 for i in Progress.Catalog.REGION_NAMES.size():
  ui.action(s,journal_tab(i),Progress.Catalog.REGION_NAMES[i],true,i==s.journal_page)
 var ids:=journal_ids(s.journal_page)
 var selected:String=s.journal_selection
 if not selected in ids or not found.has(selected):
  selected=""
  for id:String in ids:
   if found.has(id):
    selected=id
    break
 for i in ids.size():
  var id:String=ids[i]
  var name:String=Progress.Journal.FRAGMENTS[id][1] if found.has(id) else "未发现 · "+Progress.ROUTES[id].name
  ui.action(s,journal_row(i),name,found.has(id),id==selected)
 var detail:=Rect2(526,266,559,310)
 frame(s,detail,Color("#2b2527"),Color("#9e805c"))
 if selected.is_empty():
  HUD.write(s,Vector2(561,340),"此地尚无手记",26,HUD.IVORY)
  HUD.write(s,Vector2(561,383),"在副本内搜查容器，通关后收录残页。",20,HUD.BONE)
  return
 var row:Array=Progress.Journal.FRAGMENTS[selected]
 HUD.write(s,Vector2(560,321),row[1],28,HUD.GOLD)
 HUD.write(s,Vector2(561,354),Progress.ROUTES[selected].name+" · 安全带回",16,HUD.BONE)
 s.draw_line(Vector2(559,368),Vector2(1047,368),Color("#926e50"),1.0,true)
 var copy:String=row[2]
 for i in range(ceili(float(copy.length())/21.0)):
  HUD.write(s,Vector2(561,406+i*35),copy.substr(i*21,21),21,HUD.IVORY)
