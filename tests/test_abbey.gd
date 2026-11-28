extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Motion=preload("res://world/solo_motion.gd")
const Abbey=preload("res://world/abbey_rework.gd")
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
 save.xp=P.Catalog.xp_floor(45)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 s.start_adventure("priory",3)
 check(Abbey.plate_for(s).ends_with("cloister.webp"),"priory entry is the cloister")
 var post:Vector2=Abbey.POSTS[0]
 s.hero.p=post
 var priest:F
 var soldier:F
 for e in s.mobs:
  if e.type=="sentry": priest=e
  else: soldier=e
 assert(priest!=null and soldier!=null)
 Motion.warm_region(11)
 check(Motion.frames.get("chapel_cast",[]).size()==22 and Motion.chapel_cast_pose(38.0)==12,"staff release pose is registered to the same launch tick")
 priest.face=-1
 priest.start("sentry_fire")
 priest.age=37
 var origin:=priest.p
 s.advance(priest)
 check(s.bolts.size()==1 and s.bolts[0].ember and s.bolts[0].p.is_equal_approx(origin-Vector2(Abbey.EMBER_REACH,0)),"the staff launches ember at the declared animation tick and drawn origin")
 s.bolts.clear()
 priest.start("")
 priest.p=post+Vector2(90,0)
 soldier.p=post+Vector2(160,60)
 soldier.hp-=80
 for i in Abbey.CLAIM: Abbey.update(s)
 check(s.abbey_props.posts[0]==0,"near priest blocks occupation")
 var injured:=soldier.hp
 s.area_tick=109
 Abbey.update(s)
 check(soldier.hp>injured,"unextinguished lamp heals only wounded nearby foes")
 priest.p=Vector2(1078,500)
 s.area_tick=114
 for i in 20: Abbey.update(s)
 check(s.abbey_props.posts[0]==20,"uncontested occupation visibly accumulates")
 s.hero.z=40.0
 Abbey.update(s)
 check(s.abbey_props.posts[0]==18,"airborne player cannot occupy")
 s.hero.z=0.0
 for i in 30: Abbey.update(s)
 check(s.abbey_props.posts[0]==Abbey.CLAIM,"lamp extinguishes after the complete hold")
 injured=soldier.hp
 s.area_tick=255
 Abbey.update(s)
 check(soldier.hp==injured,"extinguished post cannot heal on a subsequent pulse")
 s.start_adventure("cathedral",3)
 var nave:=Abbey.plate_for(s)
 s.room=s.route_length()
 s.spawn_wave()
 var bell:=Abbey.plate_for(s)
 check(nave.ends_with("nave.webp") and bell.ends_with("bell.webp"),"belfry distinct from approach")
 var boss:F=s.mobs[0]
 boss.p=Vector2(774,497)
 boss.start("warden_bell")
 boss.age=18
 s.hero.p=Vector2(480,497)
 Abbey.update(s)
 check(s.abbey_props.tell and s.abbey_props.wave==0.0,"visible windup is not a damage pulse")
 boss.age=47
 Abbey.update(s)
 var full:int=s.hero.hp
 check(s.abbey_props.wave==1.0 and s.hero.hp==full,"bell starts at the caster, no instant whole-room hit")
 for i in 25: Abbey.update(s)
 check(s.hero.hp<full and s.abbey_props.spent,"outward wave reaches grounded player")
 var wounded:int=s.hero.hp
 s.hero.inv=0
 for i in 6: Abbey.update(s)
 check(s.hero.hp==wounded,"single bell wave cannot hit twice")
 s.abbey_props.wave=0.0
 Abbey.update(s)
 s.hero.z=42.0
 for i in 25: Abbey.update(s)
 check(s.hero.hp==wounded and s.abbey_props.spent,"jumping over the same wave is safe")
 s.queue_free()
 await process_frame
 print("ABBEY ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
