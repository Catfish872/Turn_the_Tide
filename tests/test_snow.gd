extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Motion=preload("res://world/solo_motion.gd")
const Snow=preload("res://world/snow_rework.gd")
var s
var checks:=0
var failures:=0
func _initialize()->void:
 call_deferred("run")
func check(condition:bool,label:String)->void:
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL: ",label)
func run()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(35)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 Motion.warm_region(10)
 check(Motion.frames.get("stone_walk",[]).size()==16 and Motion.frames.get("stone_stoop",[]).size()==21,"gargoyle has its own registered walk and stoop")
 check(Motion.stone_stoop_pose(27.99)==10 and Motion.stone_stoop_pose(28.0)==11,"gargoyle reaches with talons at actual hit onset")
 check(Motion.frames.get("frost_dive",[]).size()==22,"frost dive has 22 distinct rendered time slots")
 check(Motion.frost_dive_pose(41.99)==14 and Motion.frost_dive_pose(42.0)==15,"the talon strike frame appears on the lethal simulation tick")
 Motion.warm_region(9)
 check(not Motion.frames.has("frost_dive"),"leaving the mountain evicts unused dragon textures")
 check(Motion.frost_dive_pose(74.0)==21,"the finished move forces the recovery graphics even after frame map end")
 var plates:Dictionary={}
 for route in Snow.ROUTES:
  s.start_adventure(route,3)
  var path:=Snow.plate_for(s)
  check(not plates.has(path),"distinct cold map "+route)
  plates[path]=true
  var tex:Texture2D=load(path)
  check(tex!=null and tex.get_size()==Vector2(1280,720),"usable floor layout "+route)
 s.start_adventure("bridge",3)
 var full:int=s.hero.hp
 s.hero.p=Vector2(570,469)
 s.area_tick=110
 Snow.update(s)
 check(s.area_warning==Snow.WARN and s.hero.hp==full,"bridge warning is readable before damage")
 s.hero.p.y=512.0
 s.area_warning=1
 Snow.update(s)
 check(s.hero.hp==full,"side step out of marked bridge lane")
 s.hero.p.y=501.0
 s.area_warning=1
 Snow.update(s)
 check(s.hero.hp<full and s.hero.speed.x*s.snow_props.dir>200.0,"boundary and wind shove agree")
 s.start_adventure("beacon",4)
 s.room=2
 s.spawn_wave()
 var dark:=0 if not s.snow_props.fires[0] else 1
 var lit:=1-dark
 s.hero.p=Snow.FIRES[lit]
 full=s.hero.hp
 s.area_warning=1
 Snow.update(s)
 check(s.hero.hp==full and Snow.warm(s,s.hero.p),"lit beacon protects its marked area")
 s.hero.p=Snow.FIRES[dark]
 s.area_warning=1
 Snow.update(s)
 check(s.hero.hp<full,"a dark fire is not shelter")
 s.hero.start("")
 s.hero.inv=0
 s.hero.p=Snow.FIRES[dark]
 s.touch(9,Snow.RELIGHT_BUTTON.get_center(),true)
 s.touch(9,Snow.RELIGHT_BUTTON.get_center(),false)
 check(Snow.warm(s,s.hero.p) and s.trace.any(func(e):return e.event=="beacon_relight"),"touch relights a cold beacon")
 s.start_adventure("avalanche",3)
 s.area_warning=1
 Snow.update(s)
 var state:Dictionary=s.snow_props
 check(state.sweep and (state.front<0 or state.front>1280),"snow wave enters from a forecast edge")
 full=s.hero.hp
 s.hero.p=Snow.BANKS[0]
 state.front=s.hero.p.x-state.dir*28.0
 Snow.update(s)
 check(s.hero.hp==full,"bank absorbs the same wave")
 state.touched=false
 s.hero.p=Vector2(657,488)
 state.front=s.hero.p.x-state.dir*28.0
 Snow.update(s)
 check(s.hero.hp<full,"unprotected hero struck by moving snow")
 var spent:int=s.hero.hp
 s.hero.inv=0
 Snow.update(s)
 check(s.hero.hp==spent,"moving snow cannot hit twice per wave")
 s.start_adventure("aerie",3)
 s.room=s.route_length()
 s.spawn_wave()
 var boss:F=s.mobs[0]
 boss.p=Vector2(288,501)
 boss.face=-1
 boss.start("warden_sky")
 boss.age=18
 s.hero.p=Vector2(650,534)
 for enemy in s.mobs:
  if enemy!=boss:
   enemy.lock=1000
 s.step(Vector2.ZERO)
 check(s.snow_props.rings.size()==1,"dragon marks landing at age nineteen")
 var landing:Vector2=s.snow_props.rings[0]
 full=s.hero.hp
 for i in range(15):
  s.step(Vector2.ZERO)
 check(boss.age==34 and boss.z>35.0,"dragon remains airborne during descent before impact")
 for i in range(8):
  s.step(Vector2.ZERO)
 check(boss.age==42 and boss.p.distance_to(landing)<.01 and boss.z<.1,"dragon lands inside its locked warning, including stage edge")
 check(s.hero.hp==full,"out of warned snow ring avoids landing")
 boss.start("warden_sky")
 boss.p=Vector2(460,516)
 boss.face=1
 boss.age=18
 s.step(Vector2.ZERO)
 landing=s.snow_props.rings[0]
 s.hero.p=landing+Vector2(126,0)
 for i in range(23):
  s.step(Vector2.ZERO)
 check(s.hero.hp<full,"the actual broad landing area hurts even beyond melee range")
 s.queue_free()
 await process_frame
 print("SNOW ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
