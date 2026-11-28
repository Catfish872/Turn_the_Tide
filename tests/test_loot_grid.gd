extends SceneTree
const Grid=preload("res://world/loot_grid.gd")
const Progress=preload("res://world/harbor_progress.gd")
const SearchUI=preload("res://world/loot_panel.gd")

class Probe:
 extends RefCounted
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
 func take_loot(id:int,target:=Rect2i())->bool:
  for i in loot_source.size():
   var row:Dictionary=loot_source[i]
   if int(row.id)!=id or not bool(row.discovered):continue
   if row.kind=="coin":
    cash+=int(row.amount)
   elif target.has_area():
    var moved:=row.duplicate(true)
    Grid._set_rect(moved,target)
    loot_bag.append(moved)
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
 var trays:=[SearchUI.SOURCE_TRAY,SearchUI.BAG_TRAY,SearchUI.DETAIL_TRAY]
 for i in range(trays.size()):
  assert(trays[i].position.y==SearchUI.TRAY_TOP and trays[i].end.y==SearchUI.TRAY_TOP+SearchUI.TRAY_HEIGHT)
  assert(SearchUI.PANEL.encloses(trays[i]))
  if i>0:assert(trays[i].position.x-trays[i-1].end.x==SearchUI.COLUMN_GAP)
 assert(SearchUI.STRIDE>=56)
 assert(Grid.SOURCE_SIZE==Vector2i(6,5) and Grid.BAG_SIZE==Vector2i(7,8))
 for entry in [[SearchUI.SOURCE_TRAY,SearchUI.SOURCE_ORIGIN,Grid.SOURCE_SIZE],[SearchUI.BAG_TRAY,SearchUI.BAG_ORIGIN,Grid.BAG_SIZE]]:
  var tray:Rect2=entry[0]
  var origin:Vector2=entry[1]
  var size:Vector2i=entry[2]
  var last:=SearchUI.rect_at(origin,Rect2i(size-Vector2i.ONE,Vector2i.ONE))
  assert(tray.grow(-SearchUI.TRAY_PAD).encloses(last) and last.end.y<SearchUI.FOOTER_Y)
 assert(SearchUI.SOURCE_ORIGIN.x-SearchUI.SOURCE_TRAY.position.x==SearchUI.TRAY_PAD)
 assert(SearchUI.BAG_TRAY.end.x-(SearchUI.BAG_ORIGIN.x+Grid.BAG_SIZE.x*SearchUI.STRIDE)==SearchUI.TRAY_PAD)
 assert(SearchUI.BAG_ORIGIN.y+Grid.BAG_SIZE.y*SearchUI.STRIDE+SearchUI.TRAY_PAD==SearchUI.SORT.position.y)
 for hit:Rect2 in [SearchUI.TAKE_ALL,SearchUI.SORT,SearchUI.PICK,SearchUI.MOVE]:
  assert(hit.position.y==SearchUI.FOOTER_Y and hit.size.y>=44 and hit.end.y+SearchUI.TRAY_PAD==SearchUI.DETAIL_TRAY.end.y)
 assert(not SearchUI.PICK.intersects(SearchUI.MOVE) and not SearchUI.AUTO.intersects(SearchUI.CLOSE))
 var font:=preload("res://assets/ui.otf")
 var long_desc:="观测所从一棵遭雷击的古树上取下了这块木样。年轮里留着分叉焦痕，外层涂有透明保护树脂。"
 var lines:=SearchUI.description_lines(font,long_desc,SearchUI.DETAILS_RIGHT-SearchUI.DETAILS_X)
 assert(lines.size()>1 and lines.size()<=4 and "".join(lines)==long_desc)
 for line in lines:
  assert(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=SearchUI.DETAILS_RIGHT-SearchUI.DETAILS_X)
 for id:String in Progress.CARGO_NOTES:
  var item_lines:=SearchUI.description_lines(font,Progress.CARGO_NOTES[id],SearchUI.DETAILS_RIGHT-SearchUI.DETAILS_X)
  assert(item_lines.size()<=4,"description fits detail pane: "+id)
  assert(font.get_string_size(Progress.CARGO[id].name,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=SearchUI.DETAILS_RIGHT-SearchUI.DETAILS_X,"collectible name fits detail heading: "+id)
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
 assert(probe.accepted.is_empty())
 for ticks in [27,39,57,81,120,168]:
  assert(SearchUI.duration({"rarity":[27,39,57,81,120,168].find(ticks)})==ticks)
 for n in 26:SearchUI.tick(probe)
 assert(probe.loot_reveal_id==10 and probe.loot_reveal_left==1 and probe.sounds.is_empty())
 SearchUI.reset(probe) # Closing / reopening does not reset the item's scan.
 SearchUI.tick(probe)
 assert(probe.loot_source[0].discovered and probe.loot_source[0].reveal_flash==SearchUI.REVEAL_SECONDS)
 assert(probe.sounds==["extract_common"])
 SearchUI.touch(probe,SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,probe.loot_source[0].rect).get_center())
 assert(probe.accepted.is_empty() and SearchUI.state(probe).selected.scope=="source")
 SearchUI.touch(probe,SearchUI.PICK.get_center())
 var ui:=SearchUI.state(probe)
 assert(probe.accepted==[10] and probe.loot_source[0].rect==initial_coin_cell and probe.cash==0)
 assert(ui.selected.scope=="bag" and ui.flights.size()==1 and not ui.flights[0].landed)
 for n in 17:SearchUI.tick(probe)
 assert(ui.flights[0].landed and ui.arrivals.has(ui.flights[0].uid))
 for n in 240:SearchUI.tick(probe)
 assert(probe.sounds==["extract_common","loot_pickup","extract_common","extract_red","extract_common"])
 assert(SearchUI.eligible_ids(probe.loot_source)==[11,12,13])
 SearchUI.touch(probe,SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,initial_coin_cell).get_center())
 assert(probe.cash==0)
 SearchUI.touch(probe,SearchUI.PICK.get_center())
 assert(probe.cash==16 and probe.loot_bag.size()==1 and probe.loot_source.size()==2 and ui.flights.is_empty())
 SearchUI.touch(probe,SearchUI.TAKE_ALL.get_center())
 assert(probe.accepted==[10,11,12,13] and probe.loot_source.is_empty() and probe.loot_bag.size()==3)
 for n in 23:SearchUI.tick(probe)
 SearchUI.touch(probe,SearchUI.rect_at(SearchUI.BAG_ORIGIN,probe.loot_bag[0].rect).get_center())
 assert(ui.selected.scope=="bag")
 SearchUI.touch(probe,SearchUI.MOVE_BAG.get_center())
 SearchUI.touch(probe,SearchUI.ROTATE.get_center())
 SearchUI.touch(probe,SearchUI.BAG_ORIGIN+Vector2(5.5,4.5)*SearchUI.STRIDE)
 assert(probe.loot_bag[0].rect==Rect2i(5,4,1,2) and ui.moves.size()==1)
 assert(probe.sounds.back()=="loot_move")
 SearchUI.touch(probe,SearchUI.CLOSE.get_center())
 assert(probe.closed)
 var precise:=Probe.new()
 precise.loot_source=Grid.pack([item(1,"cargo",Vector2i(1,2),1)])
 precise.loot_source[0].discovered=true
 SearchUI.touch(precise,SearchUI.rect_at(SearchUI.SOURCE_ORIGIN,precise.loot_source[0].rect).get_center())
 SearchUI.touch(precise,SearchUI.MOVE.get_center())
 SearchUI.touch(precise,SearchUI.ROTATE.get_center())
 SearchUI.touch(precise,SearchUI.BAG_ORIGIN+Vector2(6.5,7.5)*SearchUI.STRIDE)
 assert(precise.accepted.is_empty()) # Rotated item would extend beyond the right edge.
 SearchUI.touch(precise,SearchUI.BAG_ORIGIN+Vector2(5.5,7.5)*SearchUI.STRIDE)
 assert(precise.accepted==[1] and precise.loot_bag[0].rect==Rect2i(5,7,2,1))
 var auto_probe:=Probe.new()
 auto_probe.loot_source=Grid.pack([item(1,"cargo",Vector2i.ONE,1),item(2,"cargo",Vector2i.ONE,1)])
 SearchUI.touch(auto_probe,SearchUI.AUTO.get_center())
 for n in 49:SearchUI.tick(auto_probe)
 assert(auto_probe.accepted.is_empty() and auto_probe.loot_source[0].discovered)
 SearchUI.tick(auto_probe)
 assert(auto_probe.accepted==[1] and auto_probe.loot_reveal_id==2)
 assert(auto_probe.sounds==["extract_common","loot_pickup"])
 print("LOOT GRID: exact Void timings, overlapping scans, resume, fixed detail selection, transfer and arrival, coin accounting, move and rotate PASS")
 quit(0)
