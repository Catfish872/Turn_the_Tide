extends SceneTree
const Stage=preload("res://main.tscn")
const Progress=preload("res://world/harbor_progress.gd")
const Towns=preload("res://world/town_catalog.gd")
const Nav=preload("res://world/town_navigation.gd")
const Menu=preload("res://world/harbor_menu.gd")
var passed:=0
var failed:=0
var s
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1;printerr("FAIL: ",label)
func _initialize()->void:call_deferred("run_checks")
func tap(point:Vector2)->void:
 s.touch(24,point,true)
 s.touch(24,point,false)
func run_checks()->void:
 s=Stage.instantiate()
 root.add_child(s)
 s.harbor=Progress.new("")
 s.enter_harbor()
 check(s.phase=="harbor" and s.harbor_tab==-1,"stage opens real town street")
 check(not Nav.travel(s,6) and s.harbor_region==0,"locked destination keeps original town")
 var state:Dictionary=s.harbor.state.duplicate(true)
 state.xp=Progress.Catalog.xp_floor(50)
 for route in Progress.ROUTES:state.clears[route]=1
 check(s.harbor.commit(state),"unlocked travel fixture")
 var names:Dictionary={}
 for region in range(7):
  s.harbor_tab=5
  tap(Nav.town_rect(region).get_center())
  check(s.phase=="harbor" and s.harbor_tab==-1 and s.harbor_region==region,"map travels to street %d"%region)
  check(int(s.harbor.state.get("lastTown",-1))==region,"travel arrival persisted")
  check(s.hero.p==Vector2(470,540),"travel arrival position %d"%region)
  check(Menu.current_hub(region)==region,"distinct town identity %d"%region)
  check(Nav.image_for(region)!=null,"original background loaded %d"%region)
  for role in range(3):
   var name:String=Towns.RESIDENTS[region][role]
   check(not names.has(name),"unique resident "+name)
   names[name]=true
   check(Menu.npc_portrait(region,role)!=null,"full-body resident loaded "+name)
   tap(Towns.POSITIONS[role]-Vector2(0,80))
   check(s.harbor_tab==role,"street resident opens service %d/%d"%[region,role])
   tap(Menu.STREET_EXIT.get_center())
  check(Menu.npc_art.size()<=3 and Nav.images.size()==1,"only current town textures retained")
  check(Progress.valid(s.harbor.state),"travel remains save-compatible")
  check(ResourceLoader.exists("res://assets/rooms/gate_%s_v012.webp"%Towns.KEYS[region]),"original regional gate asset")
  tap(Nav.GATE_BUTTON.get_center())
  check(s.harbor_tab==4,"physical gate entrance %d"%region)
  var routes:=Nav.route_ids(region)
  check(not routes.is_empty() and not routes.has("salvage"),"regular dungeon-only gate %d"%region)
  tap(Nav.route_rect(0).get_center())
  for tier in range(3):
   tap(Nav.tier_rect(tier).get_center())
   check(s.town_difficulty==tier,"difficulty selected %d"%tier)
  tap(Nav.ENTER_BUTTON.get_center())
  check(s.phase=="fight" and s.journey_route==routes[0] and s.journey_difficulty==2,"gate starts actual selected dungeon/difficulty")
  s.enter_harbor()
 check(ResourceLoader.exists("res://assets/rooms/world_map_v012.webp"),"original parchment map loaded")
 check(names.size()==21,"twenty-one original residents")
 print("TOWNS_V012 passed=",passed," failed=",failed)
 s.queue_free()
 await process_frame
 quit(1 if failed else 0)
