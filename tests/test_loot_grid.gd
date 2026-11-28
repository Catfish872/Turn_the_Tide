extends SceneTree
const Grid=preload("res://world/loot_grid.gd")
const SearchUI=preload("res://world/loot_panel.gd")

class Probe:
 var loot_shows_source:=true
 var loot_reveal_id:=-1
 var loot_reveal_left:=0
 var loot_message:=""
 var loot_selected:=-1
 var loot_source:Array=[]
 var loot_bag:Array=[]
 var sounds:Array[String]=[]
 var accepted:Array[int]=[]
 var cash:=0
 var closed:=false
 func play(cue:String)->void:sounds.append(cue)
 func close_loot()->void:closed=true
 func take_loot(id:int)->bool:
  for i in loot_source.size():
   var row:Dictionary=loot_source[i]
   if int(row.id)!=id or not bool(row.discovered):continue
   if row.kind=="coin":
    cash+=int(row.amount)
   elif not Grid.auto_place(loot_bag,row):
    return false
   accepted.append(id)
   loot_source.remove_at(i)
   return true
  return false

func item(id:int,kind:String,dims:Vector2i,worth:int,tier:int=0)->Dictionary:
 return {"id":id,"key":"stone","kind":kind,"size":dims,"value":worth,"rarity":tier,"discovered":false}

func _initialize()->void:
 call_deferred("run")

func run()->void:
 var source:=[item(10,"cargo",Vector2i(2,1),40),item(11,"coin",Vector2i.ONE,16),item(12,"gear",Vector2i(2,2),82,5),item(13,"cargo",Vector2i.ONE,8)]
 source[1]["amount"]=16
 var packed:=Grid.pack(source)
 assert(packed.size()==4 and Grid.valid_cells(packed,Grid.SOURCE_SIZE))
 assert(not source[0].has("rect") and packed!=source)
 assert(Grid.pack([item(1,"cargo",Vector2i(7,7),1)]).is_empty())
 var stood:=Grid.pack([item(1,"gear",Vector2i(2,1),1)],Vector2i(1,2))
 assert(stood.size()==1 and stood[0].rect.size==Vector2i(1,2) and stood[0].rotated)
 var bag:Array=[]
 for y in 8:
  for x in 7:
   if x==0 and y%2==0:continue
   var one:=item(y*7+x,"cargo",Vector2i.ONE,2)
   one.rect=Rect2i(x,y,1,1)
   bag.append(one)
 assert(not Grid.fit_or_rotate(bag,Vector2i(2,2),Grid.BAG_SIZE).has_area())
 assert(Grid.auto_place(bag,item(100,"gear",Vector2i(2,2),80)))
 assert(bag.size()==53 and Grid.valid_cells(bag,Grid.BAG_SIZE))
 var full:=bag.duplicate(true)
 assert(not Grid.auto_place(bag,item(110,"cargo",Vector2i.ONE,1)) and bag==full)
 assert(Grid.sort_bag(bag) and Grid.valid_cells(bag,Grid.BAG_SIZE) and bag[0].id==100)
 var probe:=Probe.new()
 probe.loot_source=packed
 var initial_coin_cell:Rect2i=probe.loot_source[1].rect
 SearchUI.touch(probe,SearchUI.TAKE_ALL.get_center())
 assert(probe.accepted.is_empty() and "逐格" in probe.loot_message)
 var first_id:=SearchUI.next_id(probe.loot_source)
 SearchUI.tick(probe)
 assert(probe.loot_reveal_id==first_id and probe.loot_reveal_left==SearchUI.duration(probe.loot_source[0]))
 SearchUI.touch(probe,SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,probe.loot_source[0].rect).get_center())
 assert(probe.accepted.is_empty() and "尚未" in probe.loot_message)
 for i in SearchUI.duration(probe.loot_source[0]):SearchUI.tick(probe)
 assert(probe.loot_source[0].discovered and probe.loot_source[0].reveal_flash==12)
 assert(probe.sounds==["extract_common"] and SearchUI.eligible_ids(probe.loot_source)==[10])
 SearchUI.touch(probe,SearchUI.TAKE_ALL.get_center())
 assert(probe.accepted==[10] and probe.loot_source[0].rect==initial_coin_cell and probe.cash==0)
 for i in 140:SearchUI.tick(probe)
 assert(probe.sounds==["extract_common","extract_common","extract_red","extract_common"])
 assert(SearchUI.eligible_ids(probe.loot_source)==[11,12,13])
 SearchUI.touch(probe,SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,initial_coin_cell).get_center())
 assert(probe.cash==16 and probe.loot_bag.size()==1 and probe.loot_source.size()==2)
 SearchUI.touch(probe,SearchUI.TAKE_ALL.get_center())
 assert(probe.accepted==[10,11,12,13] and probe.loot_source.is_empty() and probe.loot_bag.size()==3)
 SearchUI.touch(probe,SearchUI.CLOSE.get_center())
 assert(probe.closed)
 print("LOOT GRID: reserved footprints, auto-rotation, repack capacity, no eviction, timed reads, per-tier cue, coin accounting and take-all priority PASS")
 quit(0)
