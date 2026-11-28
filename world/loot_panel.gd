extends RefCounted
## Extraction modal adapted from Void Rift's extraction_view / inventory_grid.
const Grid=preload("res://world/loot_grid.gd")
const Progress=preload("res://world/harbor_progress.gd")
const GearArt=preload("res://world/gear_art.gd")
const HUD=preload("res://world/battle_hud.gd")
const CLOSE:=Rect2(1146,54,65,44)
const AUTO:=Rect2(78,104,153,42)
const TAKE_ALL:=Rect2(82,448,147,42)
const SORT:=Rect2(425,600,142,42)
const MOVE:=Rect2(900,462,156,43)
const ROTATE:=Rect2(900,462,115,43)
const CANCEL_MOVE:=Rect2(1025,462,157,43)
const PICK:=Rect2(900,407,156,45)
const SOURCE_ORIGIN:=Vector2(82,190)
const BAG_ORIGIN:=Vector2(425,190)
const STRIDE:=49
const HUES:=[Color("9ca7b5"),Color("74bc9a"),Color("68ade8"),Color("bc8be8"),Color("efc774"),Color("ed7884")]
const CYAN:=Color("9ce4e3")
const RARITIES:=["普通","优良","稀有","史诗","传说","至臻"]
const SEARCH_SECONDS:=[0.45,0.65,0.95,1.35,2.0,2.8]
const DWELL_SECONDS:=0.38
const FLIGHT_SECONDS:=0.28
const FLIGHT_FADE:=0.10
const SORT_SECONDS:=0.25
const REVEAL_SECONDS:=0.55
const ARRIVAL_SECONDS:=0.65
static var textures:Dictionary={}

static func state(s)->Dictionary:
 if not s.has_meta("loot_panel"):reset(s)
 return s.get_meta("loot_panel")

static func reset(s)->void:
 s.set_meta("loot_panel",{"selected":{},"manual":false,"flights":[],"moves":{},"arrivals":{},"history":[],"status":"","status_color":HUD.BONE,"placement":{}})

static func rect_at(origin:Vector2,box:Rect2i)->Rect2:
 return Rect2(origin+Vector2(box.position)*STRIDE+Vector2(2,2),Vector2(box.size)*STRIDE-Vector2(4,4))

static func duration(entry:Dictionary)->int:
 return roundi(SEARCH_SECONDS[tier_of(entry)]*60.0)

static func tier_of(entry:Dictionary)->int:
 return clampi(int(entry.get("rarity",0)),0,5)

static func identity(entry:Dictionary)->String:
 return str(entry.get("_panel_uid",""))

static func tick(s,dt:float=1.0/60.0)->void:
 var st:=state(s)
 for flight in st.flights:
  flight.elapsed+=dt
  if float(flight.elapsed)>=FLIGHT_SECONDS and not flight.landed:
   flight.landed=true
   st.arrivals[flight.uid]=ARRIVAL_SECONDS
 st.flights=st.flights.filter(func(f):return f.elapsed<FLIGHT_SECONDS+FLIGHT_FADE)
 for field in ["arrivals","moves"]:
  var animation:Dictionary=st[field]
  for uid in animation.keys():
   if field=="arrivals":
    animation[uid]-=dt
    if animation[uid]<=0:animation.erase(uid)
   else:
    animation[uid].elapsed+=dt
    if animation[uid].elapsed>=SORT_SECONDS:animation.erase(uid)
 if not s.loot_shows_source:return
 if not st.placement.is_empty():return
 var pending: Array[int]=[]
 var searching:=false
 for entry in s.loot_source:
  var remaining:=maxf(0.0,float(entry.get("reveal_flash",0))-dt)
  entry.reveal_flash=remaining
  if entry.get("discovered",false):
   if entry.has("auto_dwell"):
    entry.auto_dwell-=dt
    if entry.auto_dwell<=0.0:
     entry.erase("auto_dwell")
     if bool(s.get_meta("loot_auto",false)):pending.append(int(entry.id))
   continue
  if searching:continue
  searching=true
  s.loot_reveal_id=int(entry.id)
  var length:float=SEARCH_SECONDS[tier_of(entry)]
  entry.scan_elapsed=minf(length,float(entry.get("scan_elapsed",0.0))+minf(0.05,dt))
  s.loot_reveal_left=ceili((length-float(entry.scan_elapsed))*60.0-0.00001)
  if length-float(entry.scan_elapsed)>0.00001:continue
  entry.discovered=true
  entry.reveal_flash=REVEAL_SECONDS
  if bool(s.get_meta("loot_auto",false)):entry.auto_dwell=DWELL_SECONDS
  s.loot_reveal_id=-1
  var tier:=tier_of(entry)
  st.status="发现 · "+label_for(entry)
  st.status_color=HUES[tier]
  s.play("extract_red" if tier==5 else ("extract_gold" if tier==4 else ("extract_purple" if tier==3 else "extract_common")))
  if not st.manual:st.selected={"scope":"source","id":int(entry.id)}
 if s.has_method("stop_scan_audio"):
  var active:bool=searching and s.loot_reveal_id>=0
  if active and DisplayServer.get_name()!="headless" and not s.muted and is_instance_valid(s.scanner) and s.scanner.stream!=null and not s.scanner.playing:s.scanner.play()
  elif not searching or s.muted:s.stop_scan_audio()
 for id in pending:collect(s,id,false)

static func eligible_ids(entries:Array)->Array[int]:
 var picks:Array=[]
 for entry in entries:
  if bool(entry.get("discovered",false)):picks.append(entry)
 picks.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
  var ac:bool=str(a.get("kind","cargo")) in ["coin","fragment"]
  var bc:bool=str(b.get("kind","cargo")) in ["coin","fragment"]
  if ac!=bc:return ac
  var av:=int(a.get("value",0))*Grid.area(b)
  var bv:=int(b.get("value",0))*Grid.area(a)
  if av!=bv:return av>bv
  if tier_of(a)!=tier_of(b):return tier_of(a)>tier_of(b)
  return int(a.id)<int(b.id))
 var ids:Array[int]=[]
 for entry in picks:ids.append(int(entry.id))
 return ids

static func ensure_bag_ids(s)->void:
 for row in s.loot_bag:
  if not identity(row).is_empty():continue
  var n:=int(s.get_meta("loot_uid_counter",0))+1
  s.set_meta("loot_uid_counter",n)
  row["_panel_uid"]=str(n)

static func bag_rect(st:Dictionary,row:Dictionary)->Rect2:
 var target:=rect_at(BAG_ORIGIN,row.rect)
 var uid:=identity(row)
 if not st.moves.has(uid):return target
 var move:Dictionary=st.moves[uid]
 var t:=clampf(float(move.elapsed)/SORT_SECONDS,0.0,1.0)
 t=1.0-pow(1.0-t,3)
 var origin:Rect2=move.from
 return Rect2(origin.position.lerp(target.position,t),origin.size.lerp(target.size,t))

static func bag_positions(s)->Dictionary:
 ensure_bag_ids(s)
 var prior:Dictionary={}
 var st:=state(s)
 for row in s.loot_bag:prior[identity(row)]=bag_rect(st,row)
 return prior

static func start_sort(s,prior:Dictionary)->void:
 var st:=state(s)
 for row in s.loot_bag:
  var uid:=identity(row)
  if prior.has(uid) and prior[uid]!=rect_at(BAG_ORIGIN,row.rect):
   st.moves[uid]={"from":prior[uid],"elapsed":0.0}

static func collect(s,id:int,manual:bool,target:=Rect2i())->bool:
 var source:Dictionary={}
 for row in s.loot_source:
  if int(row.id)==id:
   source=row
   break
 if source.is_empty() or not source.get("discovered",false):return false
 var prior:=bag_positions(s)
 var st:=state(s)
 var n:=int(s.get_meta("loot_uid_counter",0))+1
 s.set_meta("loot_uid_counter",n)
 var uid:=str(n)
 source["_panel_uid"]=uid
 if target.has_area():
  if not s.take_loot(id,target):return false
 elif not s.take_loot(id):return false
 start_sort(s,prior)
 var origin:=rect_at(SOURCE_ORIGIN,source.rect)
 for row in s.loot_bag:
  if identity(row)!=uid:continue
  var side:=minf(52.0,minf(origin.size.x,origin.size.y))
  st.flights.append({"uid":uid,"from":origin.get_center(),"to":rect_at(BAG_ORIGIN,row.rect).get_center(),"side":side,"entry":source.duplicate(true),"elapsed":0.0,"landed":false})
  if manual or not st.manual:st.selected={"scope":"bag","id":uid}
  break
 if st.selected.get("scope","")=="source" and int(st.selected.get("id",-1))==id:
  st.selected={}
  st.manual=false
 if st.history.size()>=5:
  st.history.pop_front()
  if st.selected.get("scope","")=="history":
   var previous:=int(st.selected.get("id",-1))
   st.selected={} if previous<=0 else {"scope":"history","id":previous-1}
 st.history.append(source.duplicate(true))
 return true

static func label_for(entry:Dictionary)->String:
 var key:String=str(entry.get("key",""))
 if not str(entry.get("name","")).is_empty():return str(entry.name)
 if Progress.CARGO.has(key):return str(Progress.CARGO[key].name)
 if Progress.ITEMS.has(key):return str(Progress.ITEMS[key].name)
 return {"coin":"金币","material":"材料","fragment":"手记残页"}.get(str(entry.get("kind","cargo")),"物资")


static func selected_source(s,st:Dictionary)->Dictionary:
 if not s.loot_shows_source or st.selected.get("scope","")!="source":return {}
 for row in s.loot_source:
  if int(row.id)==int(st.selected.get("id",-1)) and row.get("discovered",false):return row
 return {}

static func uses_bag(obj:Dictionary)->bool:
 return str(obj.get("kind","")) not in ["coin","fragment"]

static func selected_bag(s,st:Dictionary)->Dictionary:
 ensure_bag_ids(s)
 if st.selected.get("scope","")!="bag":return {}
 for row in s.loot_bag:
  if identity(row)==str(st.selected.get("id","")):return row
 return {}

static func has_bag_point(at:Vector2)->bool:
 return Rect2(BAG_ORIGIN,Vector2(Grid.BAG_SIZE)*STRIDE).has_point(at)

static func placement_valid(bag:Array,target:Rect2i,uid:String)->bool:
 if not Rect2i(Vector2i.ZERO,Grid.BAG_SIZE).encloses(target):return false
 return not bag.any(func(row):return identity(row)!=uid and row.rect.intersects(target))

static func touch(s,at:Vector2)->void:
 var st:=state(s)
 if CLOSE.has_point(at):
  s.close_loot()
  return
 if not st.placement.is_empty():
  if CANCEL_MOVE.has_point(at):
   st.placement={}
   return
  if ROTATE.has_point(at):
   var old:Rect2i=st.placement.rect
   old.size=Vector2i(old.size.y,old.size.x)
   st.placement.rect=old
   return
  if has_bag_point(at):
   var source:bool=st.placement.is_source
   var obj:=selected_source(s,st) if source else selected_bag(s,st)
   if obj.is_empty():
    st.placement={}
    return
   var target:Rect2i=st.placement.rect
   target.position=Vector2i((at-BAG_ORIGIN)/STRIDE)
   st.placement.rect=target
   if placement_valid(s.loot_bag,target,"" if source else identity(obj)):
    if source:
     if collect(s,int(obj.id),true,target):st.placement={}
     return
    var prior:=bag_positions(s)
    Grid._set_rect(obj,target)
    st.placement={}
    start_sort(s,prior)
   return
  st.placement={}
 if MOVE.has_point(at):
  var source:bool=st.selected.get("scope","")=="source"
  var obj:=selected_source(s,st) if source else selected_bag(s,st)
  if not obj.is_empty() and (not source or uses_bag(obj)):
   var starting:Rect2i=obj.rect
   if source:starting.position=Vector2i.ZERO
   st.placement={"rect":starting,"is_source":source}
   if s.has_method("stop_scan_audio"):s.stop_scan_audio()
   return
 if s.loot_shows_source and AUTO.has_point(at):
  s.set_meta("loot_auto",not bool(s.get_meta("loot_auto",false)))
  return
 if SORT.has_point(at):
  var prior:=bag_positions(s)
  if Grid.sort_bag(s.loot_bag):start_sort(s,prior)
  return
 if s.loot_shows_source:
  if TAKE_ALL.has_point(at):
   for id in eligible_ids(s.loot_source):collect(s,id,false)
   return
  if PICK.has_point(at) and st.selected.get("scope","")=="source":
   collect(s,int(st.selected.get("id",-1)),true)
   return
  for entry in s.loot_source:
   if not rect_at(SOURCE_ORIGIN,entry.rect).has_point(at):continue
   if not entry.get("discovered",false):return
   st.manual=true
   st.selected={"scope":"source","id":int(entry.id)}
   return
 ensure_bag_ids(s)
 for i in st.history.size():
  if history_rect(i).has_point(at):
   st.manual=true
   st.selected={"scope":"history","id":i}
   return
 for entry in s.loot_bag:
  if bag_rect(st,entry).has_point(at):
   st.manual=true
   st.selected={"scope":"bag","id":identity(entry)}
   return

static func history_rect(i:int)->Rect2:
 return Rect2(425+i*35,650,28,28)

static func grid(s,origin:Vector2,extents:Vector2i)->void:
 for y in extents.y:
  for x in extents.x:
   var r:=Rect2(origin+Vector2(x,y)*STRIDE+Vector2.ONE,Vector2.ONE*(STRIDE-2))
   s.draw_rect(r,Color("101c29"))
   s.draw_rect(r,Color("263747"),false,1)

static func icon(s,ui:Script,r:Rect2,entry:Dictionary,color:Color=Color.WHITE)->void:
 var key:=str(entry.get("key",""))
 var kind:=str(entry.get("kind","cargo"))
 var atlas_key:=str(entry.get("icon","mandate" if kind=="fragment" else key))
 var asset: String={"coin":"coin","shard":"crest","crest":"crest"}.get(kind,"")
 if kind=="material" or atlas_key=="iron":asset="iron"
 if not asset.is_empty():
  if not textures.has(asset):textures[asset]=load("res://assets/salvage/%s.png"%asset)
  var tex:Texture2D=textures[asset]
  if tex!=null:
   s.draw_texture_rect(tex,r,false,color)
   return
 if kind=="gear":
  var slot:=str(entry.get("slot",""))
  if slot.is_empty():slot=str(Progress.ITEMS.get(key,{}).get("slot","weapon"))
  if GearArt.draw(s,key,r,color):return
  var path:="res://assets/equipment/%s.svg"%slot
  if not textures.has(path):textures[path]=load(path) if ResourceLoader.exists(path) else null
  var gear_texture:Texture2D=textures[path]
  if gear_texture!=null:s.draw_texture_rect(gear_texture,r,false,color)
  else:s.draw_circle(r.get_center(),5,Color(HUES[tier_of(entry)],color.a))
 elif not ui.cache_icon(s,atlas_key,r,color):
  s.draw_circle(r.get_center(),5,Color(HUES[tier_of(entry)],color.a))

static func cell_item(s,ui:Script,r:Rect2,entry:Dictionary,selected:bool,unknown:bool,ratio:float,arrival:float=0.0)->void:
 var color:Color=HUES[0 if unknown else tier_of(entry)]
 s.draw_rect(r,color.darkened(0.86))
 s.draw_rect(r,Color.WHITE if selected else color.darkened(0.35),false,2 if selected else 1)
 if unknown:
  var c:=r.get_center()
  s.draw_arc(c,7,0,TAU,24,Color("5e7182"),1.5,true)
  s.draw_line(c+Vector2(5,5),c+Vector2(10,10),Color("5e7182"),2,true)
 else:
  s.draw_rect(Rect2(r.position,Vector2(3,r.size.y)),color)
  var icon_rect:=r.grow(-5)
  if r.size.y>=70:icon_rect.size.y-=17
  var side:=minf(icon_rect.size.x,icon_rect.size.y)
  icon(s,ui,Rect2(icon_rect.get_center()-Vector2.ONE*side/2,Vector2.ONE*side),entry)
  if r.size.y>=70:
   s.draw_rect(Rect2(r.position.x,r.end.y-18,r.size.x,18),Color(0.025,0.04,0.065,0.85))
   HUD.write(s,Vector2(r.position.x+4,r.end.y-5),label_for(entry),11,color.lightened(0.2),r.size.x-8)
 if unknown and ratio>=0:
  for stripe in range(-int(r.size.y),int(r.size.x),12):
   var a:=Vector2(r.position.x+maxi(0,stripe),r.position.y+maxi(0,-stripe))
   var extent:=minf(r.end.x-a.x,r.end.y-a.y)
   s.draw_line(a,a+Vector2(extent,extent),Color(0.4,0.7,0.75,0.16),1,true)
  var y:=r.position.y+r.size.y*ratio
  s.draw_rect(Rect2(r.position,Vector2(r.size.x,r.size.y*ratio)),Color(0.35,0.85,0.9,0.10))
  s.draw_line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("9ce4e3"),2,true)
 if not unknown and float(entry.get("reveal_flash",0.0))>0.0:
  var power:=float(entry.reveal_flash)/REVEAL_SECONDS
  s.draw_rect(r,Color(color,power*0.28))
  s.draw_rect(r.grow(1),Color(color,power),false,2)
 if arrival>0:
  var power:=arrival/ARRIVAL_SECONDS
  s.draw_rect(r,Color(color,power*0.18))
  s.draw_rect(r.grow(2+4*(1-power)),Color(color,power),false,2)
  for y in int(entry.rect.size.y):
   for x in int(entry.rect.size.x):
    var pos:=r.position+Vector2(x,y)*STRIDE-Vector2.ONE
    s.draw_rect(Rect2(pos,Vector2.ONE*(STRIDE-2)),Color(color,power*0.6),false,1)

static func detail(s,ui:Script,st:Dictionary)->void:
 var selected:Dictionary=st.selected
 var entry:Dictionary={}
 var scope:=str(selected.get("scope",""))
 var id:Variant=selected.get("id",-1)
 if scope=="history" and int(id)<st.history.size():entry=st.history[int(id)]
 elif scope=="source" or scope=="bag":
  for row in s.loot_source if scope=="source" else s.loot_bag:
   if (scope=="source" and int(row.id)==int(id)) or (scope=="bag" and identity(row)==str(id)):
    entry=row
    break
 if entry.is_empty():
  HUD.write(s,Vector2(900,230),"点选物资查看详情",15,HUD.BONE)
  return
 var rarity:=tier_of(entry)
 var tint:Color=HUES[rarity]
 icon(s,ui,Rect2(900,202,53,53),entry)
 HUD.write(s,Vector2(966,225),label_for(entry),21,tint,205)
 HUD.write(s,Vector2(966,249),RARITIES[rarity],15,tint)
 var span:=Grid.size_of(entry)
 HUD.write(s,Vector2(900,293),"%d × %d 格"%[span.x,span.y],16,HUD.BONE)
 var kind:=str(entry.get("kind","cargo"))
 if kind=="coin":
  HUD.write(s,Vector2(900,321),"金币 +%d"%int(entry.get("amount",0)),16,HUD.GOLD)
 elif kind=="fragment":
  HUD.write(s,Vector2(900,321),"通关后记入手记",16,HUD.BONE)
 elif kind in ["material","shard","crest","ticket"]:
  HUD.write(s,Vector2(900,321),"数量 ×%d"%int(entry.get("amount",1)),16,HUD.GOLD)
 else:
  HUD.write(s,Vector2(900,321),"价值 %d 金币"%int(entry.get("value",0)),16,HUD.GOLD)
 var desc:=str(entry.get("description",""))
 for i in desc.split("\n",false).size():
  HUD.write(s,Vector2(900,365+i*23),desc.get_slice("\n",i),14,HUD.BONE,286)
 if scope in ["source","bag"]:
  if st.placement.is_empty():
   if scope=="source":
    ui.action(s,PICK,"收下",true,true)
    if uses_bag(entry):ui.action(s,MOVE,"指定位置收下")
   else:ui.action(s,MOVE,"移动 / 旋转")
  else:
   HUD.write(s,Vector2(900,442),"点选目标格放置",15,CYAN)
   ui.action(s,ROTATE,"旋转")
   ui.action(s,CANCEL_MOVE,"取消移动")
 elif scope=="history":HUD.write(s,Vector2(900,400),"金币已入账" if kind=="coin" else ("已收下" if kind=="fragment" else "已收入背包"),15,CYAN)

static func paint(s,ui:Script)->void:
 var st:=state(s)
 s.draw_rect(Rect2(0,0,1280,720),Color("#070a13e2"))
 HUD.bevel(s,Rect2(58,43,1170,643),12,Color("#111b27"),Color("#685735"),1.1)
 HUD.write(s,Vector2(81,85),"深渊奖匣" if s.loot_shows_source and s.abyss_cache() else ("首领奖匣" if s.loot_shows_source and s.boss_cache() else ("搜寻物资" if s.loot_shows_source else "背包")),22,HUD.GOLD)
 ui.action(s,CLOSE,"×")
 if s.loot_shows_source:
  var auto:=bool(s.get_meta("loot_auto",false))
  ui.action(s,AUTO,"自动收下  ✓" if auto else "自动收下",true,auto)
  var unknown:bool=s.loot_source.any(func(row):return not row.get("discovered",false))
  var line:String=st.status if unknown and not str(st.status).is_empty() else ("搜索中…" if unknown else ("已取空" if s.loot_source.is_empty() else "已搜完 · 仍有物资"))
  HUD.write(s,Vector2(245,132),line,15,st.status_color,545)
  HUD.write(s,Vector2(82,176),"容器",18,CYAN)
  grid(s,SOURCE_ORIGIN,Grid.SOURCE_SIZE)
  var progress:=0.0
  for row in s.loot_source:
   var unrevealed:=not bool(row.get("discovered",false))
   var active:=unrevealed and int(row.id)==int(s.loot_reveal_id)
   if active:progress=clampf(float(row.get("scan_elapsed",0.0))/SEARCH_SECONDS[tier_of(row)],0.0,1.0)
   var selected:bool=st.selected.get("scope","")=="source" and int(st.selected.get("id",-1))==int(row.id)
   cell_item(s,ui,rect_at(SOURCE_ORIGIN,row.rect),row,selected,unrevealed,progress if active else -1.0)
  ui.action(s,TAKE_ALL,"收下全部",not eligible_ids(s.loot_source).is_empty(),true)
  s.draw_rect(Rect2(82,499,Grid.SOURCE_SIZE.x*STRIDE,3),Color("263747"))
  s.draw_rect(Rect2(82,499,Grid.SOURCE_SIZE.x*STRIDE*progress,3),Color("9ce4e3"))
 var total:=0
 var value:=0
 for row in s.loot_bag:
  total+=Grid.area(row)
  value+=int(row.get("value",0))
 HUD.write(s,Vector2(425,176),"背包 %d / %d 格 · %d 金币"%[total,Grid.BAG_SIZE.x*Grid.BAG_SIZE.y,value],18,HUD.GOLD)
 grid(s,BAG_ORIGIN,Grid.BAG_SIZE)
 for row in s.loot_bag:
  var uid:=identity(row)
  if st.flights.any(func(f):return f.uid==uid and not f.landed):continue
  var selected:bool=st.selected.get("scope","")=="bag" and str(st.selected.get("id",""))==uid
  cell_item(s,ui,bag_rect(st,row),row,selected,false,-1.0,float(st.arrivals.get(uid,0.0)))
 if not st.placement.is_empty():
  var target:Rect2i=st.placement.rect
  var preview:=Rect2(BAG_ORIGIN+Vector2(target.position)*STRIDE+Vector2.ONE,Vector2(target.size)*STRIDE-Vector2.ONE*2)
  var tint:=Color("8be6ee") if placement_valid(s.loot_bag,target,"" if st.placement.is_source else str(st.selected.get("id",""))) else Color("e98c8a")
  s.draw_rect(preview,Color(tint,.2))
  s.draw_rect(preview,tint,false,2)
 ui.action(s,SORT,"整理",not s.loot_bag.is_empty())
 for i in st.history.size():icon(s,ui,history_rect(i),st.history[i])
 HUD.write(s,Vector2(900,176),"物资详情",18,CYAN)
 s.draw_line(Vector2(880,155),Vector2(880,655),Color("263747"),1,true)
 detail(s,ui,st)
 for f in st.flights:
  var linear:=clampf(float(f.elapsed)/FLIGHT_SECONDS,0.0,1.0)
  var cubic:=4.0*linear*linear*linear if linear<0.5 else 1.0-pow(-2.0*linear+2.0,3.0)/2.0
  var top_left:Vector2=f.from.lerp(f.to,cubic)-Vector2.ONE*float(f.side)/2.0
  var side:=float(f.side)*lerpf(1.0,0.8,linear)
  var alpha:=1.0-clampf((float(f.elapsed)-FLIGHT_SECONDS)/FLIGHT_FADE,0.0,1.0)
  icon(s,ui,Rect2(top_left,Vector2.ONE*side),f.entry,Color(1,1,1,alpha))
 if not s.loot_message.is_empty():
  HUD.write(s,Vector2(900,645),s.loot_message,15,HUD.GOLD,298)
