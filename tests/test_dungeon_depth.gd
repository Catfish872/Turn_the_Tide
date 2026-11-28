extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
var checks:=0
var failures:=0
func _initialize()->void:
 call_deferred("run")

func check(ok:bool,why:String)->void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",why)

func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=P.new("")
 var loaded:Dictionary=s.harbor.state.duplicate(true)
 loaded.xp=P.Catalog.xp_floor(50)
 for route in P.ROUTES:
  loaded.clears[route]=1
 check(s.harbor.commit(loaded),"test map access")
 for route in P.ROUTES:
  var standard_hp:=0
  var standard_wait:=0
  for tier in range(3):
   s.start_adventure(route,4,tier)
   if s.recommended_gear==route:s.start_adventure(route,4,tier)
   check(s.journey_route==route and s.journey_difficulty==tier and s.route_length()>=4,"long route and rank applied: "+route)
   check(not s.mobs.any(func(m):return m.type=="warden"),"fight opens before terminal boss: "+route)
   s.room=s.route_length()
   s.spawn_wave()
   var bosses:Array=s.mobs.filter(func(m):return m.type=="warden")
   check(bosses.size()==1 and s.foe_name(bosses[0])==P.Catalog.BOSSES[route],"terminal named boss: "+route)
   if bosses.size()!=1:continue
   if tier==0:
    standard_hp=bosses[0].max_hp
    standard_wait=bosses[0].wait
   else:
    check(bosses[0].max_hp==standard_hp*(tier+1) and bosses[0].wait<standard_wait,"exact health multiplier and higher attack frequency: "+route)
   var base_hp:int=s.hero.hp
   s.hurt_hero(100,1,false)
   check(base_hp-s.hero.hp==roundi(100.0*P.incoming_scale(route)*float(P.Catalog.tier(tier).damage)),"selected rank applies exact damage multiplier: "+route)
 for tier in range(3):
  var profile:=P.new("")
  check(not profile.eligible("watergate") and profile.level()==1,"fresh record")
  var combat_count: int=[6,4,3][tier]
  for i in range(combat_count):
   var outcome:=profile.complete("warehouse",3,[],false,0,tier)
   check(outcome.xp==[125,188,250][tier] and profile.eligible("watergate")== (i==combat_count-1),"measured port unlock pace and repeat XP")
  check(profile.can_wear("watch_coat") and profile.state.gold>=110,"new level pace retains merchant safety net")
 var normal:=0
 var adventure:=0
 var king:=0
 for rng_seed in range(360):
  normal+=int(P.cache_item(rng_seed,2,1,true,0)=="astrolabe")
  adventure+=int(P.cache_item(rng_seed,2,1,true,1)=="astrolabe")
  king+=int(P.cache_item(rng_seed,2,1,true,2)=="astrolabe")
 check(normal<adventure and adventure<king,"same cache RNG has higher odds for top-tier finds at higher ranks")
 s.queue_free()
 await process_frame
 print("DUNGEON DEPTH ",checks," checks, ",failures," failures; extraction jackpot sample ",[normal,adventure,king])
 quit(1 if failures>0 else 0)
