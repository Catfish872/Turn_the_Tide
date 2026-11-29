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
func press_e()->void:
 var e:=InputEventKey.new()
 e.keycode=KEY_E
 e.pressed=true
 s._input(e)
func run_checks()->void:
 s=Stage.instantiate()
 root.add_child(s)
 s.harbor=Progress.new("")
 s.roster.profiles[1]=s.harbor
 s.enter_harbor()
 check(s.phase=="harbor" and s.harbor_tab==-1,"stage opens real town street")
 for station in Menu.SERVICES.size():
  tap(Menu.station_hit(station).get_center())
  check(s.harbor_tab==-1,"far station does not open: "+Menu.SERVICES[station])
 tap(Vector2(165,309))
 check(s.phase=="harbor" and s.harbor_tab<0,"old free-test entrance no longer launches combat")
 press_e()
 check(s.harbor_tab<0,"far keyboard interaction does nothing")
 for i in range(6):
  tap(Vector2(100+i*144,167))
  check(s.harbor_tab<0 and s.phase=="harbor","old direct tabs cannot bypass proximity")
 tap(Menu.STREET_GEAR.get_center())
 check(s.harbor_tab==3,"gear HUD opens equipment")
 tap(Menu.Inventory.CLOSE.get_center())
 check(s.phase=="harbor" and s.harbor_tab<0,"panel back returns to same street")
 tap(Menu.STREET_STATS.get_center())
 check(s.stat_page==0,"stats HUD opens attributes")
 tap(s.StatsPanel.CLOSE.get_center())
 tap(Menu.STREET_JOURNAL.get_center())
 check(s.journal_page==0,"journal HUD opens travel journal")
 tap(Menu.Salvage.JOURNAL_CLOSE.get_center())
 s.stick_id=11
 s.stick_now=Vector2.RIGHT
 s.exit_fade=12
 var snapshot:String=JSON.stringify(s.harbor.state)
 tap(Menu.STREET_EXIT.get_center())
 check(s.phase=="select_character" and s.exit_fade==0 and s.stick_id==-999 and s.stick_now==Vector2.ZERO,"street exit cancels old transition and held joystick")
 check(JSON.stringify(s.harbor.state)==snapshot,"exit does not modify save")
 tap(s.CharacterSelect.PRIMARY.get_center())
 check(s.phase=="harbor" and s.harbor_tab<0,"selected character returns cleanly to town")
 s.start_run()
 tap(Menu.RETURN_BUTTON.get_center())
 check(s.phase=="harbor" and s.harbor_tab<0,"deliberate developer sandbox still has a touch exit")
 check(not Nav.travel(s,6) and s.harbor_region==0,"locked destination keeps original town")
 var state:Dictionary=s.harbor.state.duplicate(true)
 state.xp=Progress.Catalog.xp_floor(50)
 for route in Progress.ROUTES:state.clears[route]=1
 check(s.harbor.commit(state),"unlocked travel fixture")
 var names:Dictionary={}
 for region in range(7):
  s.hero.p=Nav.travel_position(s.harbor_region)
  press_e()
  check(s.harbor_tab==5,"near travel sign opens map %d"%region)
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
   s.hero.p=Towns.resident_position(region,role)+Vector2(22,33)
   if role==1:press_e()
   else:tap(Menu.station_hit(role,region).get_center())
   check(s.harbor_tab==role,"street resident opens service %d/%d"%[region,role])
   tap(Menu.STREET_EXIT.get_center())
  check(Menu.npc_art.size()<=3 and Nav.images.size()==1,"only current town textures retained")
  check(Progress.valid(s.harbor.state),"travel remains save-compatible")
  var gate:=Nav.street_gate_position(region)
  var door:=Nav.street_gate_rect(region)
  var sign:=Nav.exit_sign_rect(region)
  var viewport:=Rect2(0,0,1280,720)
  check(viewport.encloses(door) and viewport.encloses(sign),"gate targets lie within painted scene")
  check(gate==gate.clamp(Vector2(186,476),Vector2(1160,608)),"gate near point is within walkable strip")
  check(Menu.station_hit(3,region).has_point(door.get_center()),"tap target contains the actual painted approach")
  s.hero.p=Nav.travel_position(region)
  tap(Nav.travel_sign_rect(region).get_center())
  check(s.harbor_tab==5,"painted street travel sign is touchable %d"%region)
  tap(Menu.STREET_EXIT.get_center())
  s.hero.p=Vector2(1150,585) if gate.x<690.0 else Vector2(240,585)
  tap(door.get_center())
  check(s.harbor_tab<0,"remote painted entrance stays closed %d"%region)
  s.hero.p=gate
  tap(door.get_center())
  check(s.harbor_tab==4,"tap the painted opening to open its dungeon map %d"%region)
  var routes:=Nav.route_ids(region)
  check(not routes.is_empty() and not routes.has("salvage"),"regular dungeon-only gate %d"%region)
  for index in routes.size():
   tap(Nav.route_rect(index,region).get_center())
   check(s.town_route==routes[index],"each regional map node is individually touchable")
  tap(Nav.route_rect(0,region).get_center())
  for tier in range(3):
   tap(Nav.tier_rect(tier).get_center())
   check(s.town_difficulty==tier,"difficulty selected %d"%tier)
  if region==0:
   tap(Nav.ABYSS_TOGGLE.get_center())
   check(s.town_abyss,"Abyss can be selected independently of difficulty")
   tap(Nav.ENTER_BUTTON.get_center())
   check(s.phase=="harbor" and s.harbor_tab==4,"Abyss without ticket does not launch ordinary dungeon")
   var wallet:Dictionary=s.harbor.state.duplicate(true)
   wallet.gold=1000
   wallet.iron=10
   check(s.harbor.commit(wallet),"Abyss ticket exchange fixture")
   tap(Nav.ABYSS_BUY.get_center())
   check(s.harbor.abyss_tickets(0)==1 and s.harbor.state.gold==1000-Progress.abyss_ticket_price(0) and s.harbor.state.iron==10-int(Progress.abyss_ticket_cost(0).iron),
    "regional gate ticket purchase persists once")
   tap(Nav.ENTER_BUTTON.get_center())
   check(s.phase=="fight" and s.journey_abyss_nonce>0 and s.journey_difficulty==2 and s.harbor.abyss_tickets(0)==0,
    "toggle launches selected Abyss rank and consumes one ticket")
   s.enter_harbor()
   s.hero.p=Towns.GATE_POSITION
   tap(Menu.INTERACT_BUTTON.get_center())
   check(s.town_abyss,"regional Abyss preference persists when revisiting same gate")
   tap(Nav.ABYSS_TOGGLE.get_center())
  tap(Nav.ENTER_BUTTON.get_center())
  check(s.phase=="fight" and s.journey_route==routes[0] and s.journey_difficulty==2,"gate starts actual selected dungeon/difficulty")
  s.enter_harbor()
 check(ResourceLoader.exists("res://assets/rooms/world_map_v012.webp"),"original parchment map loaded")
 check(names.size()==21,"twenty-one original residents")
 print("TOWNS_V012 passed=",passed," failed=",failed)
 s.queue_free()
 await process_frame
 quit(1 if failed else 0)
