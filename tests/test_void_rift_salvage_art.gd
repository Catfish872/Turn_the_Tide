extends SceneTree

const Art=preload("res://world/void_rift_salvage_art.gd")
const Menu=preload("res://world/harbor_menu.gd")
const Catalog=preload("res://world/collectible_catalog.gd")
const Profile=preload("res://world/harbor_progress.gd")
const Stage=preload("res://main.tscn")

class Capture:
 var calls:Array=[]
 func draw_texture_rect_region(texture:Texture2D,target:Rect2,src:Rect2,tint:Color,_transpose:bool,clipped:bool)->void:
  calls.append({"texture":texture,"target":target,"src":src,"tint":tint,"clipped":clipped})

func _initialize()->void:
 call_deferred("run")

func run()->void:
 var errors:PackedStringArray=[]
 var capture:=Capture.new()
 var item_box:=Rect2(20,10,82,61)
 var chest_box:=Rect2(20,-90,106,106)
 var distinct:Dictionary={}
 var textures:Dictionary={}
 for key:String in Art.all_items():
  if not Menu.cache_icon(capture,key,item_box):
   errors.append("cargo alias is missing: "+key)
   continue
  var draw:Dictionary=capture.calls[-1]
  if not textures.has(draw.texture):textures[draw.texture]=draw.texture.get_image()
  var cel:Image=textures[draw.texture].get_region(Rect2i(draw.src))
  if not draw.clipped or draw.target.get_center()!=item_box.get_center() or (not cel.get_used_rect().has_area()):
   errors.append("invalid cargo crop: "+key)
  distinct[hash(cel.get_data())]=true
 if distinct.size()!=222:errors.append("duplicate or empty cargo sprites, got "+str(distinct.size()))
 var shipped_items:=Art.all_items()
 for line:Array in Catalog.ENTRIES:
  if str(line[0]) not in shipped_items:errors.append("routable collectible without art: "+str(line[0]))
 if Catalog.ENTRIES.size()+Art.ITEMS.size()!=shipped_items.size():
  errors.append("expansion item catalog and art index disagree")
 if not Menu.cache_icon(capture,"silver",item_box):errors.append("legacy cargo fallback broken")
 if Art.draw_icon(capture,"",item_box):errors.append("unmapped icon should request fallback")
 distinct.clear()
 for key:String in Art.all_containers():
  if not Art.draw_chest(capture,key,chest_box) or not Art.draw_chest(capture,key,chest_box,true):
   errors.append("container is missing: "+key)
   continue
  var closed:Dictionary=capture.calls[-2]
  var opened:Dictionary=capture.calls[-1]
  if not textures.has(closed.texture):textures[closed.texture]=closed.texture.get_image()
  var cel:Image=textures[closed.texture].get_region(Rect2i(closed.src))
  var bbox:=cel.get_used_rect()
  distinct[hash(cel.get_data())]=true
  if not bbox.has_area() or cel.get_height()-bbox.end.y not in [7,8]:
   errors.append("container ground registration is out of range: "+key)
  if closed.src!=opened.src or closed.target!=opened.target or opened.tint.a>=closed.tint.a:
   errors.append("searched container moves or fails to dim: "+key)
 if distinct.size()!=36:errors.append("duplicate or empty container sprites, got "+str(distinct.size()))
 if Art.draw_chest(capture,"",chest_box):errors.append("unmapped container should request fallback")
 if Art.container_key(false,false,false)!="wooden" or Art.container_key(true,false,false)!="iron" or Art.container_key(true,true,false)!="treasury" or Art.container_key(true,true,true)!="vault":
  errors.append("wrong asset for container role")
 # Actual Stage route/room/search methods, not a hand-written RNG stand-in.
 var stage=Stage.instantiate()
 var selections:Dictionary={}
 for route in ["warehouse","hunt","rail","bridge","priory","citadel","rift"]:
  stage.journey_route=route
  stage.journey_rooms=Profile.ROUTES[route].rooms[0]
  for role in 4:
   stage.journey_abyss_nonce=1 if role==3 else 0
   stage.journey_abyss_room=2 if role==3 else 0
   stage.journey_abyss_defeated=role==3
   stage.room=[2,stage.route_length()-1,stage.route_length(),2][role]
   if stage.search_count()!=1:
    errors.append("missing loot container role: %s/%d"%[route,role])
    continue
   var possible:Dictionary={}
   for seed_value in 64:
    stage.journey_seed=seed_value
    stage.loot_has_source=false
    var key:=Art.stage_container_key(stage,0)
    stage.loot_has_source=true
    if key!=Art.stage_container_key(stage,0):errors.append("container changes on reopen: "+key)
    selections[key]=true
    possible[key]=true
   var region:int=Profile.ROUTES[route].get("region",0)
   if possible.size()!=Art.REGION_CONTAINERS[region][role].size():
    errors.append("unreachable regional container choices: %s/%d"%[route,role])
 for key:String in Art.all_containers():
  if not selections.has(key):errors.append("packed art with no reachable stage container: "+key)
 if Art.stage_container_key(stage,-1)!="wooden":errors.append("scenery crate became a loot container")
 stage.free()
 for err in errors:printerr(err)
 print("VOID RIFT SALVAGE ART ", Art.all_items().size()," items, ",Art.all_containers().size()," containers; ",errors.size()," failures")
 quit(int(not errors.is_empty()))
