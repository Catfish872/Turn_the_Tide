extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Front=preload("res://world/front_rework.gd")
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
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory","cathedral","citadel","rift"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 for route in Front.ROUTES:
  s.start_adventure(route,4)
  var art:Texture2D=load(Front.plate_for(s))
  check(art!=null and art.get_size()==Vector2(1280,720),"route has a dedicated combat environment "+route)
 s.start_adventure("citadel",4)
 s.hero.p=s.front_props.horn-Vector2(63,0)
 s.hero.face=1
 s.hero.start("pike1")
 s.hero.age=int(F.Action.pike1[0])
 Front.attack(s,s.hero)
 Front.attack(s,s.hero)
 check(s.front_props.horn_hp==1,"the same pulse cannot double count against the horn")
 s.tick+=20
 Front.attack(s,s.hero)
 check(s.front_props.horn_hp==0,"two distinct strikes smash the horn")
 s.area_tick=344
 Front.update(s)
 check(not s.front_props.patrol,"preemptive attack prevents reinforcement")
 s.spawn_wave()
 s.area_tick=344
 Front.update(s)
 check(s.front_props.patrol,"standing still with intact horn allows reinforcement")
 s.start_adventure("supply",4)
 var runner:F=s.mobs[0]
 runner.hp=runner.max_hp/2
 check(Front.retreating(s,runner),"wounded messenger attempts to escape")
 runner.p=Front.GOAL
 Front.update_runner(s)
 check(s.front_props.escaped and s.journey_captures==0,"escape does not grant captured cargo")
 s.spawn_wave()
 runner=s.mobs[0]
 runner.hp=0
 Front.update_runner(s)
 Front.update_runner(s)
 check(s.journey_captures==1,"routing a new messenger recovers one reward only")
 var gold0:int=s.harbor.state.gold
 var recovered:Array=s.harbor.chest_loot("supply",4,5,0,false,true,0,[],0,false,s.journey_captures)
 var standard:Array=s.harbor.chest_loot("supply",4,5,0,false,true,0,[])
 var result:Dictionary=s.harbor.complete("supply",4,[],false,s.journey_captures)
 check(result.captures==1 and s.harbor.state.gold==gold0 and recovered[1].amount==standard[1].amount+34,"captured supply bonus lives in the chest; settlement grants no coins")
 s.start_adventure("tomb",4)
 s.area_tick=105
 Front.update(s)
 var first:int=s.front_props.curse
 check(s.area_warning==Front.TELL,"tomb curse gives a warning")
 s.hero.p=Front.PEDESTALS[1-first]
 var full:int=s.hero.hp
 s.area_warning=1
 Front.update(s)
 check(s.hero.hp==full,"opposite side of tomb stays safe")
 s.area_tick=273
 Front.update(s)
 check(s.front_props.curse==1-first,"next curse alternates sides")
 s.area_warning=1
 Front.update(s)
 check(s.hero.hp<full,"visual active tomb rune matches damage")
 s.queue_free()
 await process_frame
 print("FRONT ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
