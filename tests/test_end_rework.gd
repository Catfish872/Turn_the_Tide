extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const End=preload("res://world/end_rework.gd")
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
 save.xp=P.Catalog.xp_floor(50)
 save.clears.citadel=1
 save.clears.rift=1
 assert(s.harbor.commit(save))
 var tiles:Dictionary={}
 for route in End.ROUTES:
  s.start_adventure(route,2)
  for spot in [1,s.route_length()]:
   s.room=spot
   s.spawn_wave()
   var file:=End.plate_for(s)
   var tex:Texture2D=load(file)
   check(not tiles.has(file) and tex!=null and tex.get_size()==Vector2(1280,720),"endgame route landmark "+route+" room "+str(spot))
   tiles[file]=true
 s.start_adventure("rift",4)
 s.room=s.route_length()
 s.spawn_wave()
 var boss:F=s.mobs[0]
 s.area_tick=105
 s.hero.p=Vector2(605,460)
 End.update(s)
 var idx:int=s.end_props.index
 var point:Vector2=End.PRISMS[idx]
 check(s.area_warning==End.PRISM_WARN and s.end_props.face==1,"charged prism locks one directional band")
 var full:int=s.hero.hp
 s.hero.p=point+Vector2(96,0)
 s.area_warning=1
 End.update(s)
 check(full>s.hero.hp,"untouched prism strikes target in pole range")
 s.hero.hp=full
 s.hero.inv=0
 s.area_tick=334
 End.update(s)
 check(s.end_props.index==1-idx and s.end_props.face==-1,"next prism charges reverse lane")
 point=End.PRISMS[s.end_props.index]
 boss.p=point-Vector2(143,0)
 s.hero.p=point-Vector2(65,0)
 s.hero.face=-1
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 End.hit_prism(s,s.hero)
 check(not s.end_props.reflected,"swinging away does not reflect")
 s.hero.face=1
 End.hit_prism(s,s.hero)
 check(s.end_props.reflected,"attack hit box can reach and charge the active prism")
 s.area_warning=1
 var hp:=boss.hp
 var poise:=boss.poise
 End.update(s)
 check(full==s.hero.hp and boss.hp==hp-124 and boss.poise==poise-26,"reflected beam spares hero, damages boss and poise")
 check(not End.in_beam(point-Vector2(85,End.LINE_HALF+1.0),0.0,point,-1),"side-step boundary agrees with drawn beam")
 check(not End.in_beam(point-Vector2(85,0),48.0,point,-1),"high jump clears beam")
 s.queue_free()
 await process_frame
 print("END REDESIGN ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
