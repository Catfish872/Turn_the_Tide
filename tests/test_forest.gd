extends SceneTree
const Level=preload("res://main.tscn")
const F=preload("res://world/fighter.gd")
const P=preload("res://world/harbor_progress.gd")
const Forest=preload("res://world/forest_rework.gd")
var s
var errors:=0
var checks:=0
func _initialize()->void:
 call_deferred("run")
func check(value: bool,message: String)->void:
 checks+=1
 if not value:
  errors+=1
  printerr("FAIL: ",message)
func run()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.set_physics_process(false)
 s.harbor=P.new("")
 var profile:Dictionary=s.harbor.state.duplicate(true)
 profile.xp=P.Catalog.xp_floor(11)
 for route in ["warehouse","watergate","hunt","marsh"]:profile.clears[route]=1
 check(s.harbor.commit(profile),"forest fixture is independent of the progression XP curve")
 var urls: Dictionary={}
 for route in ["hunt","marsh","altar","wolf_den"]:
  s.start_adventure(route,11)
  var path:=Forest.plate_for(s)
  check(not urls.has(path),"entrances have unique landmarks: "+route)
  var plate: Texture2D=load(path)
  check(plate!=null and plate.get_size()==Vector2(1280,720),"distinct installed full-size background: "+route)
  urls[path]=true
 s.start_adventure("hunt",11)
 var wolf: F=s.mobs[0]
 check(wolf.adventure_art==8 and not wolf.is_boss(),"hunt spawns an ordinary thornhound")
 s.hero.start("spear_lift")
 s.hero.age=F.Action.spear_lift[0]
 for attack_tick in [14,15,28,29]:
  wolf.z=0.0
  wolf.vz=0.0
  wolf.lock=0
  wolf.stagger=0
  wolf.hp=5000
  wolf.start("wolf_lunge")
  wolf.age=attack_tick
  var armored: bool=attack_tick in [15,28]
  check(wolf.super_armor()==armored,"thornhound armor matches its committed leap at tick %d"%attack_tick)
  s.hit(s.hero,wolf)
  check(wolf.hp<5000 and (wolf.move=="wolf_lunge")==armored and (wolf.z==0.0)==armored,"thornhound takes damage but only unarmored frames are launched at tick %d"%attack_tick)
 var snare: Dictionary=s.forest_props[0]
 wolf.p=snare.p
 wolf.z=0
 wolf.start("wolf_lunge")
 Forest.stand_on_snares(s)
 check(snare.hp==0 and wolf.move.is_empty() and wolf.lock>=46,"walking a wolf over a snare interrupts through its actual state")
 Forest.stand_on_snares(s)
 check(s.trace.filter(func(r):return r.event=="forest_snare").size()==1,"a snare is only consumed once")
 s.start_adventure("marsh",11)
 var pod: Dictionary=s.forest_props[0]
 s.hero.p=pod.p-Vector2(80,0)
 s.hero.face=1
 s.area_warning=25
 s.area_target=pod.p
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 Forest.strike_props(s,s.hero)
 Forest.strike_props(s,s.hero)
 check(pod.hp==1 and s.area_warning==25,"a weapon pulse can only damage a pod once")
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 Forest.strike_props(s,s.hero)
 check(pod.hp==0 and s.area_warning==0,"destroying a target pod stops its current poison warning")
 check(Forest.poison_source(s)!=pod.p,"destroyed pod cannot be chosen again")
 s.start_adventure("altar",11)
 var caster: F=Forest.source_for_room(s)
 var guarded: F=s.mobs[0]
 caster.p=guarded.p+Vector2(150,13)
 check(Forest.active_root(s,guarded),"living in-range root caster supplies protection")
 caster.p=guarded.p+Vector2(410,0)
 check(not Forest.active_root(s,guarded),"distance breaks linked protection")
 caster.hp=0
 check(Forest.source_for_room(s)==null and Forest.stage_hint(s).is_empty(),"killing the caster permanently clears its link and tip")
 s.start_adventure("wolf_den",11)
 s.room=s.route_length()
 s.spawn_wave()
 var alpha: F=s.mobs[0]
 check(alpha.forest_alpha and alpha.super_armor(),"den uses alpha boss visuals and break resistance")
 check(s.warden_intent(alpha,Vector2(-210,0))=="alpha_bite","alpha picks its own pounce")
 alpha.hp=int(alpha.max_hp*.52)
 check(s.warden_intent(alpha,Vector2(-210,0))=="alpha_howl","lower health triggers a telegraphed call, not a hidden heal")
 alpha.start("alpha_howl")
 alpha.age=42
 var count: int=s.mobs.size()
 s.advance(alpha)
 check(alpha.banner_issued and s.mobs.size()==count+2,"reaching howl's impact frame calls exactly two wolves")
 check(s.warden_intent(alpha,Vector2(-210,0))=="alpha_bite","call cannot be repeated")
 var reward: Dictionary=preload("res://tests/loot_fixture.gd").recover_terminal(s.harbor,"wolf_den",9)
 check(reward.drop=="trapper_band" and s.harbor.state.owned.has("trapper_band"),"the first reward is claimed from a chest, not on leaving")
 check(s.harbor.complete("wolf_den",9,[]).drop!="trapper_band","side reward does not duplicate")
 s.queue_free()
 await process_frame
 print("FOREST ",checks," checks, ",errors," failures")
 quit(1 if errors else 0)
