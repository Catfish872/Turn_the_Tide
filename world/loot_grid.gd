extends RefCounted
## Inventory geometry. Contents are never evicted or partially moved when fitting fails.
const SOURCE_SIZE:=Vector2i(6,5)
const BAG_SIZE:=Vector2i(7,8)

static func size_of(entry:Dictionary)->Vector2i:
 var size:Variant=entry.get("size",null)
 if size is Vector2i:return size
 var rect:Variant=entry.get("rect",null)
 return rect.size if rect is Rect2i else Vector2i.ONE

static func area(entry:Dictionary)->int:
 var dims:=size_of(entry)
 return dims.x*dims.y

static func valid_cells(entries:Array, dimensions:Vector2i)->bool:
 var occupied:Array[Rect2i]=[]
 var bounds:=Rect2i(Vector2i.ZERO,dimensions)
 for entry in entries:
  if not entry is Dictionary or not entry.get("rect",null) is Rect2i:return false
  var r:Rect2i=entry.rect
  if r.size.x<1 or r.size.y<1 or r.size!=size_of(entry) or not bounds.encloses(r):return false
  if occupied.any(func(box:Rect2i)->bool:return box.intersects(r)):return false
  occupied.append(r)
 return true

static func first_fit(occupied:Array,dims:Vector2i,dimensions:Vector2i)->Rect2i:
 if dims.x<1 or dims.y<1:return Rect2i()
 for y in range(dimensions.y-dims.y+1):
  for x in range(dimensions.x-dims.x+1):
   var r:=Rect2i(Vector2i(x,y),dims)
   if not occupied.any(func(entry:Dictionary)->bool:return entry.rect.intersects(r)):
    return r
 return Rect2i()

static func fit_or_rotate(occupied:Array,dims:Vector2i,dimensions:Vector2i)->Rect2i:
 var direct:=first_fit(occupied,dims,dimensions)
 if direct.has_area() or dims.x==dims.y:return direct
 return first_fit(occupied,Vector2i(dims.y,dims.x),dimensions)

static func _set_rect(entry:Dictionary,rect:Rect2i)->void:
 var old_dims:=size_of(entry)
 if old_dims!=rect.size:
  entry["rotated"]=not bool(entry.get("rotated",false))
 entry["size"]=rect.size
 entry["rect"]=rect

static func _pass(entries:Array,dimensions:Vector2i,order:Array)->Array:
 var out:Array=[]
 for i in order:
  var entry:Dictionary=entries[i].duplicate(true)
  var dims:=size_of(entry)
  var r:=fit_or_rotate(out,dims,dimensions)
  if not r.has_area():return []
  _set_rect(entry,r)
  out.append(entry)
 return out

static func pack(entries:Array,dimensions:Vector2i=SOURCE_SIZE)->Array:
 var order:Array=range(entries.size())
 for entry in entries:
  if not entry is Dictionary:return []
 # Prefer wide/heavy finds first when routing doesn't fit in supplied order.
 var placed:=_pass(entries,dimensions,order)
 if placed.size()==entries.size():return placed
 for strategy in range(3):
  order.sort_custom(func(a:int,b:int)->bool:
   var va:=size_of(entries[a])
   var vb:=size_of(entries[b])
   var primary_a:=va.x*va.y if strategy==0 else (va.x if strategy==1 else va.y)
   var primary_b:=vb.x*vb.y if strategy==0 else (vb.x if strategy==1 else vb.y)
   if primary_a!=primary_b:return primary_a>primary_b
   if va.y!=vb.y:return va.y>vb.y
   if va.x!=vb.x:return va.x>vb.x
   return a<b)
  placed=_pass(entries,dimensions,order)
  if placed.size()==entries.size():return placed
 return []

static func sort_bag(bag:Array)->bool:
 var ordered:=bag.duplicate()
 # Stable tie breaker so repeated sorting does not shuffle identical objects.
 var order:Array=range(ordered.size())
 order.sort_custom(func(a:int,b:int)->bool:
  var aa:=area(ordered[a])
  var ab:=area(ordered[b])
  if aa!=ab:return aa>ab
  var ra:=int(ordered[a].get("rarity",0))
  var rb:=int(ordered[b].get("rarity",0))
  if ra!=rb:return ra>rb
  return a<b)
 var sorted:Array=[]
 for i in order:sorted.append(ordered[i])
 var layout:=pack(sorted,BAG_SIZE)
 if layout.size()!=bag.size():return false
 bag.assign(layout)
 return true

static func auto_place(bag:Array,entry:Dictionary)->bool:
 var dims:=size_of(entry)
 var box:=fit_or_rotate(bag,dims,BAG_SIZE)
 var added:=entry.duplicate(true)
 added.erase("reveal_flash")
 if box.has_area():
  _set_rect(added,box)
  bag.append(added)
  return true
 var all:=bag.duplicate()
 all.append(added)
 if not sort_bag(all):return false
 bag.assign(all)
 return true
