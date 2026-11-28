extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Forge=preload("res://world/forge_rework.gd")
var s
var checks:=0
var failures:=0
func _initialize()->void:
 call_deferred("run")
func check(value: bool,label: String)->void:
 checks+=1
 if not value:
  failures+=1
  printerr("FAIL: ",label)
func prepare(level: int)->void:
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(level)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
func run()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 prepare(25)
 var plates: Dictionary={}
 for route in ["rail","forge","furnace"]:
  s.start_adventure(route,2)
  var path:=Forge.plate_for(s)
  check(not plates.has(path),"unique entrance scenery for "+route)
  plates[path]=true
  var plate: Texture2D=load(path)
  check(plate!=null and plate.get_size()==Vector2(1280,720),"authored environment imports "+route)
 s.start_adventure("rail",4)
 var ore: Dictionary=s.forge_props.cart
 s.area_tick=96
 s.hero.p=Vector2(602,510)
 Forge.update_cart(s)
 check(s.area_warning==51 and not ore.active,"cart first shows a lane and arrow")
 for step in 51:
  Forge.update_cart(s)
 check(ore.active and (ore.x==-44.0 or ore.x==1324.0),"physical cart spawns outside the camera at warning completion")
 var foe:F=s.mobs[0]
 s.hero.p=Vector2(626,ore.y)
 foe.p=Vector2(634,ore.y)
 var p0:int=s.hero.hp
 var e0:int=foe.hp
 for step in 25: Forge.update_cart(s)
 check(s.hero.hp<p0 and foe.hp==e0-35,"same cart collides with both hero and creature")
 var spent:int=s.hero.hp
 Forge.update_cart(s)
 check(s.hero.hp==spent and ore.touched.has(s.hero.id),"the same pass cannot repeat a hit")
 s.hero.z=54
 ore.touched={}
 ore.dir=1
 ore.x=s.hero.p.x-26
 ore.active=true
 Forge.update_cart(s)
 check(s.hero.hp==spent and not ore.touched.has(s.hero.id),"jump stays safe above the cart")
 s.hero.z=0
 s.start_adventure("forge",2)
 var caster:F=null
 var golem:F=null
 for e in s.mobs:
  if e.type=="sentry":caster=e
  elif e.type=="crusher":golem=e
 caster.p=golem.p+Vector2(106,16)
 check(Forge.protected_target(s,golem),"smith supplies a protective link to the golem")
 s.hero.p=s.forge_props.valve-Vector2(68,0)
 s.hero.start("")
 check(Forge.near_valve(s),"valve is reachable without interacting from across the room")
 s.touch(5,Forge.VALVE_BUTTON.get_center(),true)
 s.touch(5,Forge.VALVE_BUTTON.get_center(),false)
 check(s.forge_props.vented and not Forge.protected_target(s,golem),"touch action cancels support while the caster is alive")
 Forge.pull_valve(s)
 check(s.trace.filter(func(ev):return ev.event=="forge_vent").size()==1,"cooling can only be used once per room")
 s.start_adventure("furnace",2)
 s.room=s.route_length()
 s.spawn_wave()
 var boss:F=s.mobs[0]
 var kiln:=Forge.lit_kiln(s)
 boss.p=kiln.p+Vector2(100,0)
 check(Forge.protected_target(s,boss),"furnace boss benefits only near the lit kiln")
 var prior_poise:=boss.poise
 s.hero.p=kiln.p-Vector2(65,0)
 s.hero.face=1
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 Forge.hit_kiln(s,s.hero)
 Forge.hit_kiln(s,s.hero)
 check(kiln.hp==1,"one pulse cannot consume both kiln hits")
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 Forge.hit_kiln(s,s.hero)
 check(kiln.hp==0 and not Forge.protected_target(s,boss) and boss.poise<prior_poise,"breaking a lit furnace ends the armor link and damages poise")
 s.area_tick=162
 Forge.update(s)
 check(not Forge.lit_kiln(s).is_empty() and Forge.lit_kiln(s).id!=kiln.id,"remaining furnace can become active without restoring the old furnace")
 s.queue_free()
 await process_frame
 print("FORGE ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
