extends RefCounted
## Dual pane search: hidden finds reserve their exact cells; only inspected objects can move.
const Grid=preload("res://world/loot_grid.gd")
const Progress=preload("res://world/harbor_progress.gd")
const HUD=preload("res://world/battle_hud.gd")
const CLOSE:=Rect2(1015,127,112,45)
const SORT:=Rect2(847,563,156,48)
const TAKE_ALL:=Rect2(236,563,216,48)
const SOURCE_ORIGIN:=Vector2(183,252)
const BAG_ORIGIN:=Vector2(668,204)
const STRIDE:=44
const HUES:=[Color("#e9dcc9"),Color("#80cbdd"),Color("#bba0ed"),Color("#e994b8"),Color("#ffc275"),Color("#ff8269")]
const SEARCH_BASE:=23
static var satchel:Texture2D

static func rect_at(origin:Vector2,box:Rect2i)->Rect2:
 return Rect2(origin+Vector2(box.position)*STRIDE,Vector2(box.size)*STRIDE-Vector2.ONE*2.0)

static func duration(entry:Dictionary)->int:
 # Read paced by occupied volume, not rarity: the cover doesn't spoil the find.
 return SEARCH_BASE+clampi(Grid.area(entry)-1,0,7)*4

static func next_id(entries:Array)->int:
 var chosen:=-1
 var best:=1<<30
 for entry in entries:
  if bool(entry.get("discovered",false)):continue
  var r:Rect2i=entry.rect
  var order:=r.position.y*Grid.SOURCE_SIZE.x+r.position.x
  if order<best:
   best=order
   chosen=int(entry.id)
 return chosen

static func tick(s)->void:
 if not s.loot_shows_source:return
 for entry in s.loot_source:
  var flash:=int(entry.get("reveal_flash",0))
  if flash>0:entry["reveal_flash"]=flash-1
 if s.loot_reveal_id<0:
  var id:=next_id(s.loot_source)
  if id<0:return
  for entry in s.loot_source:
   if int(entry.id)==id:
    s.loot_reveal_id=id
    s.loot_reveal_left=duration(entry)
    return
 s.loot_reveal_left=maxi(0,s.loot_reveal_left-1)
 if s.loot_reveal_left>0:return
 for entry in s.loot_source:
  if int(entry.id)!=int(s.loot_reveal_id):continue
  if not bool(entry.get("discovered",false)):
   entry["discovered"]=true
   entry["reveal_flash"]=12
   var tier:=int(entry.get("rarity",0))
   var cue:="extract_red" if tier>=5 else ("extract_gold" if tier>=4 else ("extract_purple" if tier>=2 else "extract_common"))
   s.play(cue)
  break
 s.loot_reveal_id=-1

static func eligible_ids(entries:Array)->Array[int]:
 var picks:Array=[]
 for entry in entries:
  if bool(entry.get("discovered",false)):picks.append(entry)
 picks.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
  var ac:bool=str(a.get("kind","cargo")) in ["coin","fragment"]
  var bc:bool=str(b.get("kind","cargo")) in ["coin","fragment"]
  if ac!=bc:return ac  # Currency immediately frees its source cell and takes no bag space.
  var av:=int(a.get("value",0))*Grid.area(b)
  var bv:=int(b.get("value",0))*Grid.area(a)
  if av!=bv:return av>bv
  var ar:=int(a.get("rarity",0))
  var br:=int(b.get("rarity",0))
  if ar!=br:return ar>br
  return int(a.id)<int(b.id))
 var ids:Array[int]=[]
 for entry in picks:ids.append(int(entry.id))
 return ids

static func label_for(entry:Dictionary)->String:
 var key:String=str(entry.get("key",""))
 if not str(entry.get("name","")).is_empty():return str(entry.name)
 if Progress.CARGO.has(key):return str(Progress.CARGO[key].name)
 if Progress.ITEMS.has(key):return str(Progress.ITEMS[key].name)
 return {"coin":"金币","material":"材料","fragment":"手记残页"}.get(str(entry.get("kind","cargo")),"物资")

static func touch(s,at:Vector2)->void:
 if CLOSE.has_point(at):
  s.close_loot()
  return
 if SORT.has_point(at):
  s.loot_message="行囊已整理" if Grid.sort_bag(s.loot_bag) else "当前排布已保留"
  return
 if s.loot_shows_source:
  if TAKE_ALL.has_point(at):
   var ids:=eligible_ids(s.loot_source)
   if ids.is_empty():
    s.loot_message="等待逐格搜查" if not s.loot_source.is_empty() else "已取完"
    return
   var count:=0
   for id in ids:
    if s.take_loot(id):count+=1
   if count==ids.size():
    s.loot_message="已收取 %d 项物资"%count
   else:
    s.loot_message="收取 %d 项，%d 项仍留在容器"%[count,ids.size()-count]
   return
  for entry in s.loot_source:
   if not rect_at(SOURCE_ORIGIN,entry.rect).has_point(at):continue
   if not bool(entry.get("discovered",false)):
    s.loot_message="这件物资尚未搜明"
    return
   s.loot_selected=int(entry.id)
   s.take_loot(s.loot_selected)
   return
 for entry in s.loot_bag:
  if rect_at(BAG_ORIGIN,entry.rect).has_point(at):
   var dims:=Grid.size_of(entry)
   s.loot_message="%s  ·  %d × %d 格"%[label_for(entry),dims.x,dims.y]
   return

static func frame(s,r:Rect2,ink:Color,line:Color)->void:
 HUD.bevel(s,r,12,ink,line,1.15)
 HUD.bevel(s,r.grow(-5),9,Color.TRANSPARENT,Color(line,.34),.9)

static func grid(s,origin:Vector2,extents:Vector2i)->void:
 var outer:=Rect2(origin-Vector2(8,8),Vector2(extents)*STRIDE+Vector2(14,14))
 frame(s,outer,Color("#100f16"),Color("#7d624a"))
 for y in extents.y:
  for x in extents.x:
   var r:=rect_at(origin,Rect2i(x,y,1,1))
   s.draw_rect(r,Color("#1a2630") if (x+y)%2==0 else Color("#18232c"))
   s.draw_rect(r,Color("#674f41"),false,.8)
   s.draw_line(r.position+Vector2(3,2),r.position+Vector2(39,2),Color("#805f453e"),.95,true)

static func coin_icon(s,r:Rect2,amount:int)->void:
 var pos:=r.get_center()-Vector2(0,4)
 var radius:=minf(11.5,r.size.y*.28)
 s.draw_circle(pos+Vector2(2,2),radius,Color("#2d1816"),true,-1,true)
 s.draw_circle(pos,radius,Color("#dda95d"),true,-1,true)
 s.draw_arc(pos,radius-2.0,0,TAU,24,Color("#754522"),1.25,true)
 HUD.badge(s,pos,maxf(3.5,radius*.48),Color("#a16f30"),Color("#fde5ac"))
 if amount>=0:
  HUD.write(s,Vector2(r.position.x,r.end.y-3),str(amount),10,HUD.GOLD,r.size.x,HORIZONTAL_ALIGNMENT_CENTER,2)

static func embedded_item(s,ui:Script,r:Rect2,entry:Dictionary)->void:
 var key:String=str(entry.get("key",""))
 var kind:String=str(entry.get("kind","cargo"))
 var tier:=clampi(int(entry.get("rarity",Progress.CARGO.get(key,{}).get("rarity",0))),0,HUES.size()-1)
 var tint:Color=HUES[tier]
 if kind=="coin":tint=HUD.GOLD
 HUD.bevel(s,r,5,Color("#20242c").lerp(tint,.20),tint,1.35)
 var flash:=clampf(float(entry.get("reveal_flash",0))/12.0,0.0,1.0)
 if flash>0.0:
  HUD.bevel(s,r.grow(3),6,Color(tint,.16*flash),Color(tint,.79*flash),2.2)
  s.draw_line(r.position+Vector2(4,3),Vector2(r.end.x-4,r.position.y+3),Color("#fff6da",.85*flash),2.2,true)
 var icon_r:=r.grow(-4.0)
 match kind:
  "coin":
   coin_icon(s,icon_r,int(entry.get("amount",0)))
  "gear":
   if Progress.ITEMS.has(key):
    var item:Dictionary=Progress.ITEMS[key]
    var extent:=minf(icon_r.size.x,icon_r.size.y)
    ui.gear_icon(s,item.slot,Rect2(icon_r.get_center()-Vector2.ONE*extent*.5,Vector2.ONE*extent),int(item.rarity),key)
  "fragment":
   var paper:=Rect2(icon_r.get_center()-Vector2(7,11),Vector2(14,22))
   s.draw_rect(paper,Color("#d9b889"))
   s.draw_rect(paper,Color("#856049"),false,1.0)
   for i in 3:
    s.draw_line(paper.position+Vector2(3,5+i*5),paper.position+Vector2(11,5+i*5),Color("#8c5544"),1.0,true)
  "material":
   if not ui.cache_icon(s,str(entry.get("icon",key)),icon_r):
    ui.cache_icon(s,"plate",icon_r)
   if int(entry.get("amount",1))>1:
    HUD.write(s,r.end-Vector2(22,5),"×%d"%int(entry.amount),12,HUD.IVORY)
  _:
   ui.cache_icon(s,str(entry.get("icon",key)),icon_r)

static func cover(s,r:Rect2,progress:float)->void:
 var active:=progress>=0.0
 var edge:=Color("#d7b681") if active else Color("#746c68")
 HUD.bevel(s,r,5,Color("#30313bcc"),edge,1.28)
 var center:=r.get_center()
 HUD.write(s,Vector2(r.position.x,center.y-1),"? ",17,HUD.GOLD if active else HUD.BONE,r.size.x,HORIZONTAL_ALIGNMENT_CENTER,2)
 if active:
  var y:=r.position.y+clampf(progress,0.0,1.0)*maxf(0.0,r.size.y-5.0)
  s.draw_line(Vector2(r.position.x+4,y),Vector2(r.end.x-4,y),Color("#f6d490ab"),2.0,true)
  s.draw_rect(Rect2(r.position+Vector2(4,r.size.y-6),Vector2(r.size.x-8,3)),Color("#0c1118"))
  s.draw_rect(Rect2(r.position+Vector2(4,r.size.y-6),Vector2((r.size.x-8)*progress,3)),HUD.GOLD)
  HUD.write(s,Vector2(r.position.x,center.y+12),"%d%%"%floori(progress*100.0),10,HUD.IVORY,r.size.x,HORIZONTAL_ALIGNMENT_CENTER,2)

static func focus_item(entries:Array,selected:int=-1)->Dictionary:
 var latest:Dictionary={}
 var max_order:=-1
 for entry in entries:
  if not bool(entry.get("discovered",false)):continue
  if int(entry.id)==selected:return entry
  var r:Rect2i=entry.rect
  var order:=r.position.y*Grid.SOURCE_SIZE.x+r.position.x
  if order>max_order:
   max_order=order
   latest=entry
 return latest

static func detail(s,ui:Script,entry:Dictionary)->void:
 var shell:=Rect2(429,252,163,215)
 frame(s,shell,Color("#23202a"),Color("#8f7457"))
 HUD.write(s,Vector2(444,282),"已辨认",16,HUD.BONE)
 if entry.is_empty():
  HUD.write(s,Vector2(444,346),"物资已收齐" if s.loot_source.is_empty() else "等待搜查",19,HUD.BONE)
  return
 var kind:String=str(entry.get("kind","cargo"))
 var tier:=clampi(int(entry.get("rarity",0)),0,HUES.size()-1)
 var tint:Color=HUES[tier]
 if kind=="coin":tint=HUD.GOLD
 var box:=Rect2(445,297,60,60)
 embedded_item(s,ui,box,entry)
 HUD.write(s,Vector2(443,389),label_for(entry),18,tint,143)
 var size:=Grid.size_of(entry)
 HUD.write(s,Vector2(443,420),"%d × %d 格"%[size.x,size.y],16,HUD.BONE)
 var last:String="金币 +%d"%int(entry.get("amount",0)) if kind=="coin" else ("通关后记入手记" if kind=="fragment" else "参考估值  %d"%int(entry.get("value",0)))
 HUD.write(s,Vector2(443,448),last,15,HUD.BONE)

static func bag_summary(s)->Vector2i:
 var used:=0
 var worth:=0
 for entry in s.loot_bag:
  used+=Grid.area(entry)
  worth+=int(entry.get("value",Progress.CARGO.get(str(entry.get("key","")),{}).get("price",0)))
 return Vector2i(used,worth)

static func paint(s,ui:Script)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#070a13e2"))
 frame(s,Rect2(122,108,1036,520),Color("#151b24f8"),Color("#ac875b"))
 s.draw_line(Vector2(619,193),Vector2(619,599),Color("#6a503f"),1.0,true)
 HUD.write(s,Vector2(155,156),"搜刮物资" if s.loot_shows_source else "随身行囊",31,HUD.IVORY)
 HUD.write(s,Vector2(333,154),"逐格辨认   ·   点击拾取" if s.loot_shows_source else "物资清点   ·   通关带回",17,HUD.BONE)
 ui.action(s,CLOSE,"返回")
 HUD.write(s,Vector2(668,182),"行囊",24,HUD.IVORY)
 var totals:=bag_summary(s)
 HUD.write(s,Vector2(756,182),"%d / 56 格"%totals.x,17,HUD.BONE)
 grid(s,BAG_ORIGIN,Grid.BAG_SIZE)
 for entry in s.loot_bag:
  embedded_item(s,ui,rect_at(BAG_ORIGIN,entry.rect),entry)
 ui.action(s,SORT,"整理行囊",not s.loot_bag.is_empty())
 HUD.write(s,Vector2(1016,224),"估值",17,HUD.BONE)
 HUD.write(s,Vector2(1016,258),str(totals.y),25,HUD.GOLD)
 HUD.write(s,Vector2(1016,291),"金币",15,HUD.BONE)
 HUD.write(s,Vector2(1016,335),"手记",17,HUD.BONE)
 HUD.write(s,Vector2(1016,367),str(s.journey_fragments.size()),25,HUD.GOLD)
 if s.loot_shows_source:
  var found:=eligible_ids(s.loot_source)
  HUD.write(s,Vector2(183,227),"首领奖匣" if s.boss_cache() else "来源容器",24,HUD.IVORY)
  HUD.write(s,Vector2(320,227),"已辨认 %d"%found.size(),17,HUD.BONE)
  grid(s,SOURCE_ORIGIN,Grid.SOURCE_SIZE)
  for entry in s.loot_source:
   var r:=rect_at(SOURCE_ORIGIN,entry.rect)
   if bool(entry.get("discovered",false)):
    embedded_item(s,ui,r,entry)
   else:
    var progress:float=clampf(1.0-float(s.loot_reveal_left)/duration(entry),0.0,1.0) if int(entry.id)==int(s.loot_reveal_id) else -1.0
    cover(s,r,progress)
  detail(s,ui,focus_item(s.loot_source,s.loot_selected))
  if s.loot_source.is_empty():
   HUD.write(s,SOURCE_ORIGIN+Vector2(0,115),"已取完",20,HUD.BONE,Grid.SOURCE_SIZE.x*STRIDE,HORIZONTAL_ALIGNMENT_CENTER)
  ui.action(s,TAKE_ALL,"收取已辨认物资",not found.is_empty(),not found.is_empty())
  HUD.write(s,Vector2(174,511),"金币拾取后直接入账，不占行囊。",16,HUD.BONE)
  var rule:Dictionary=Progress.Catalog.tier(s.journey_difficulty)
  var gear_chance:int=Progress.chest_drop_odds(s.journey_difficulty)+(15 if s.boss_cache() else 0)
  HUD.write(s,Vector2(174,539),"%s  ·  金币系数 %.2f 倍  ·  装备判定 %d%%"%[rule.name,rule.gold,gear_chance],16,HUD.GOLD)
 else:
  if satchel==null:
   satchel=load("res://assets/salvage/cutout_satchel.webp")
  if satchel!=null:
   var dims:=Vector2(satchel.get_size())*minf(280.0/satchel.get_width(),192.0/satchel.get_height())
   s.draw_texture_rect(satchel,Rect2(Vector2(361,352)-dims*.5,dims),false)
  HUD.write(s,Vector2(206,512),"通关后收藏品和装备才会带回。",21,HUD.IVORY)
 if not s.loot_message.is_empty():
  HUD.write(s,Vector2(465,593),s.loot_message,16,HUD.GOLD,370,HORIZONTAL_ALIGNMENT_LEFT,2)
