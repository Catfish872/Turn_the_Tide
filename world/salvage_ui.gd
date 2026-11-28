extends RefCounted
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const Cell:=272
const REVEAL_TICKS:=115
const SEARCH_BUTTON:=Rect2(460,486,260,56)
const BAG_CLOSE:=Rect2(785,189,115,44)
const JOURNAL_BUTTON:=Rect2(1024,647,182,43)
const JOURNAL_CLOSE:=Rect2(983,135,122,46)
const COLORS:=[Color("#e9dcc5"),Color("#85d3f0"),Color("#cfa5fb"),Color("#ee93b0"),Color("#ffc575"),Color("#ff8062")]
const RANKS:=["寻常","优良","稀有","珍稀","珍品","至宝"]
static var chest_atlas:Texture2D
static var bag_art:Texture2D

static func chest_state(s,index:int)->int:
 if index<s.journey_search_index:return 2
 if index!=s.journey_search_index or s.journey_search_ticks==0:return 0
 var progress:=1.0-float(s.journey_search_ticks)/float(s.SEARCH_TICKS)
 return 1 if progress>.62 else 0

static func chest(s,at:Vector2,kind:int,state:int,extent:float,glow:=0.0,tween:=0.0)->void:
 if chest_atlas==null:
  chest_atlas=load("res://assets/salvage/chest_atlas.webp")
 if chest_atlas==null:return
 var floor_shadow:=PackedVector2Array()
 for i in range(20):
  var a:=TAU*float(i)/20.0
  floor_shadow.append(at+Vector2(cos(a)*extent*.48,sin(a)*extent*.115))
 s.draw_colored_polygon(floor_shadow,Color("#110b16a3"))
 var r:=Rect2(at-Vector2(extent*.5,extent*.973),Vector2.ONE*extent)
 if tween>0.0 and state>0:
  s.draw_texture_rect_region(chest_atlas,r,Rect2((state-1)*Cell,kind*Cell,Cell,Cell),Color(1,1,1,1.0-tween),false,true)
 s.draw_texture_rect_region(chest_atlas,r,Rect2(state*Cell,kind*Cell,Cell,Cell),Color(1,1,1,tween if tween>0.0 and state>0 else 1.0),false,true)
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
  chest(s,point,0,0,72.0)
  return
 var state:=chest_state(s,index)
 var pulse:=.75+.25*sin(float(s.tick)*.095)
 var ready:bool=index==s.journey_search_index and s.exit_open
 var tween:=0.0
 if state==1:
  var progress:=1.0-float(s.journey_search_ticks)/float(s.SEARCH_TICKS)
  tween=clampf(smoothstep(.62,.76,progress),.01,1.0)
 elif state==2 and index==s.journey_search_index-1 and s.journey_loot_notice_ticks>REVEAL_TICKS-7:
  tween=clampf(smoothstep(0.0,7.0,float(REVEAL_TICKS-s.journey_loot_notice_ticks)),.01,1.0)
 chest(s,point,1 if s.search_risky_at(index) else 0,state,108.0,pulse if ready else 0.0,tween)
 if ready and s.journey_search_ticks==0:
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

static func reveal(s,ui:Script)->void:
 var age:int=REVEAL_TICKS-s.journey_loot_notice_ticks
 var fragment:String=s.journey_fragment_notice
 if s.journey_loot_key.is_empty():
  var title:String=s.journey_loot_notice if fragment.is_empty() else "找到手记残页 · 行囊已满"
  frame(s,Rect2(430,124,420,67),Color("#25212b"),HUD.GOLD)
  HUD.write(s,Vector2(430,165),title,24,HUD.GOLD,420,HORIZONTAL_ALIGNMENT_CENTER)
  return
 var item:Dictionary=Progress.CARGO[s.journey_loot_key]
 var tier:int=item.rarity
 var tint:Color=COLORS[tier]
 var a:=minf(smoothstep(0.0,5.0,float(age)),smoothstep(0.0,19.0,float(s.journey_loot_notice_ticks)))
 var slide:=lerpf(16.0,0.0,smoothstep(0.0,13.0,float(age)))
 var r:=Rect2(431,126+slide,418,135 if fragment.is_empty() else 163)
 var burst:=1.0-smoothstep(2.0,31.0,float(age))
 if tier>=2:
  for i in (15 if tier>=4 else 8):
   var theta:=i*2.399963
   var axis:=Vector2.from_angle(theta)
   var at:=r.get_center()+axis*(140.0+(i%5)*13.0+float(age)*1.4)*Vector2(1,.64)
   s.draw_line(at-axis*(4.0+float(i%5)),at+axis*9.0,Color(tint,burst*(.37+.12*(i%4))),1.5,true)
 frame(s,r,Color("#25212b"),tint,a)
 var socket:=Rect2(r.position+Vector2(17,17),Vector2(101,101))
 HUD.bevel(s,socket,9,Color("#111723",a),Color(tint,.8*a),1.5)
 ui.cache_icon(s,s.journey_loot_key,socket.grow(-10.0),Color(1,1,1,a))
 var tx:=r.position+Vector2(136,0)
 HUD.write(s,tx+Vector2(0,32),RANKS[tier]+"  ·  收藏品",15,Color(tint,a))
 HUD.write(s,tx+Vector2(0,68),item.name,26,Color("#ffefd5",a))
 HUD.write(s,tx+Vector2(0,103),"%d × %d 格  ·  %d 金币"%[item.size.x,item.size.y,item.price],17,Color("#dfd1bb",a))
 if not fragment.is_empty():
  var row:Array=Progress.Journal.FRAGMENTS[fragment]
  s.draw_line(r.position+Vector2(18,124),r.position+Vector2(398,124),Color(HUD.BRASS,.7*a),1.1,true)
  HUD.write(s,r.position+Vector2(27,147),"手记残页：%s"%row[1],17,Color(HUD.GOLD,a))
 if burst>0.0:
  s.draw_line(r.position+Vector2(20,1),r.position+Vector2(r.size.x-20,1),Color(tint,.85*burst),2.5,true)
  if tier>=4:
   s.draw_circle(socket.get_center(),70.0*float(age)/31.0,Color(tint,burst*.35),false,2.0,true)

static func bag(s,ui:Script)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#080b14e7"))
 frame(s,Rect2(348,160,584,461),Color("#191c26"),Color("#c9a977"))
 HUD.write(s,Vector2(383,221),"撤离行囊",29,HUD.IVORY)
 ui.action(s,BAG_CLOSE,"返回")
 var at:=Vector2(388,256)
 var estimate:=0
 var occupied:=0
 for i in range(56):
  var cell:=Rect2(at+Vector2(i%7*43,(i/7)*43),Vector2(42,42))
  s.draw_rect(cell,Color("#101722"))
  s.draw_rect(cell,Color("#625345"),false,.9)
 for entry in s.loot_bag:
  var data:Dictionary=Progress.CARGO[entry.key]
  var r:=Rect2(at+Vector2(entry.rect.position)*43,Vector2(entry.rect.size)*43-Vector2.ONE)
  var tint:Color=COLORS[data.rarity]
  HUD.bevel(s,r,5,Color("#1e2131").lerp(tint,.21),tint,1.2)
  ui.cache_icon(s,entry.key,r.grow(-3.0))
  occupied+=entry.rect.size.x*entry.rect.size.y
  estimate+=data.price
 s.draw_line(Vector2(710,252),Vector2(710,595),Color("#675347"),1.0,true)
 var portrait:=Rect2(734,254,157,148)
 HUD.bevel(s,portrait,11,Color("#201d24"),Color("#745d4b"),1.0)
 s.draw_arc(portrait.get_center(),61.0,PI*.06,TAU*.97,42,Color("#9c775659"),1.15,true)
 s.draw_arc(portrait.get_center(),55.0,PI*.16,TAU*.89,42,Color("#9c775637"),.8,true)
 if bag_art==null:
  bag_art=load("res://assets/salvage/cutout_satchel.webp")
 if bag_art!=null:
  var tex_size:=Vector2(bag_art.get_size())*minf(139.0/bag_art.get_width(),115.0/bag_art.get_height())
  s.draw_texture_rect(bag_art,Rect2(portrait.get_center()-tex_size*.5,tex_size),false)
 HUD.write(s,Vector2(734,432),"占用  %d / 56 格"%occupied,17,HUD.BONE)
 var cap:=Rect2(734,444,157,4)
 s.draw_rect(cap,Color("#0c111a"))
 s.draw_rect(Rect2(cap.position,Vector2(cap.size.x*float(occupied)/56.0,cap.size.y)),Color("#ab875d"))
 HUD.write(s,Vector2(734,474),"带出后估值",17,HUD.BONE)
 HUD.write(s,Vector2(734,506),"%s 金币"%str(estimate),25,HUD.GOLD)
 s.draw_line(Vector2(734,520),Vector2(891,520),Color("#735c47"),1.0,true)
 HUD.write(s,Vector2(734,546),"手记残页：%d"%s.journey_fragments.size(),17,HUD.BONE)
 HUD.write(s,Vector2(734,572),"安全通关后入库",16,Color("#dca694"))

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
