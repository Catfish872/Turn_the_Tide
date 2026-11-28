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

const ORIGINAL_BOSS_ROUTES:=["watergate","wolf_den","furnace","aerie","cathedral","citadel","tomb","rift","abyss","ordeal"]

func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=P.new("")
 var loaded:Dictionary=s.harbor.state.duplicate(true)
 loaded.xp=P.Catalog.xp_floor(50)
 loaded.claimed.sluice_repair=true # Focus this suite on dungeon behavior after the story pass.
 for route in P.ROUTES:
  loaded.clears[route]=1
 check(s.harbor.commit(loaded),"test map access")
 for route in P.ROUTES:
  var standard_hp:=0
  var standard_wait:=0
  var standard_pack:=0
  var standard_terminal_pack:=0
  for tier in range(3):
   s.start_adventure(route,4,tier)
   if s.recommended_gear==route:s.start_adventure(route,4,tier)
   check(s.journey_route==route and s.journey_difficulty==tier and s.route_length()>=4,"long route and rank applied: "+route)
   check(not s.mobs.any(func(m):return m.is_boss()),"fight opens before terminal boss: "+route)
   if tier==0:standard_pack=s.mobs.size()
   check(s.mobs.size()==standard_pack+P.Catalog.rank_extra_enemies(standard_pack,tier),"rank adds 50%/100% enemies to opening pack: "+route)
   for a in range(standard_pack,s.mobs.size()):
    for b in range(a):
     check(s.mobs[a].p.distance_to(s.mobs[b].p)>60.0,"reinforcements do not stack with the initial pack: "+route)
   if route=="warehouse":
    check(s.mobs[0].max_hp==84*(tier+1),"warehouse old HP 56 rises 50 percent at every rank")
   s.room=s.route_length()
   s.next_id=1 # Match ID-based timing jitter before comparing rank recovery.
   s.spawn_wave()
   var bosses:Array=s.mobs.filter(func(m):return m.is_boss())
   check(bosses.size()==1 and s.foe_name(bosses[0])==P.Catalog.BOSSES[route],"terminal named boss: "+route)
   if bosses.size()!=1:continue
   if tier==0:
    var boss=bosses[0]
    standard_wait=boss.wait
    var archetype:String=P.Catalog.BOSS_ARCHETYPES.get(route,"warden")
    check(boss.type==archetype and boss.promoted_boss==(archetype!="warden"),"terminal model/action archetype: "+route)
    check((boss.type=="warden")==ORIGINAL_BOSS_ROUTES.has(route),"only previously boss-less routes receive promotions: "+route)
    if route=="watergate":
     check(s.foe_name(boss)=="铜冠" and s.warden_intent(boss,Vector2(-320,0))=="warden_charge" and s.warden_intent(boss,Vector2(-110,65))=="warden_stomp","Copper Crown retains its original model and distinct attack set")
    check(s.hud_enemy()==boss and boss.super_armor(),"non-warden bosses keep HUD priority and resistance: "+route)
    if boss.promoted_boss:
     boss.boss_pattern=1
     var intent:String=s.promoted_boss_intent(boss,Vector2(-95,0))
     var expected:Dictionary={"raider":"raider_counter","guard":"guard_counter","crusher":"crusher_slam","sentry":"sentry_fire"}
     if route=="hunt":expected.raider="wolf_lunge"
     check(intent==expected[archetype],"boss actually selects its own archetype's attack: "+route)
     if archetype=="sentry":
      check(boss.shot_lanes().size()==1,"normal sentry-boss volley")
      boss.boss_pattern=3
      check(boss.shot_lanes().size()==3,"boss sentry fires a telegraphed three-lane volley every third cast")
     s.damage_poise(boss,boss.BREAK_MAX)
     check(boss.is_broken() and not boss.super_armor() and s.fx.any(func(effect):return effect.kind=="boss_break"),"promoted boss breaks and emits feedback: "+route)
    standard_terminal_pack=s.mobs.size()
    standard_hp=bosses[0].max_hp
   else:
    check(bosses[0].max_hp==standard_hp*(tier+1) and bosses[0].wait<standard_wait,"exact health multiplier and higher attack frequency: "+route)
   var extra_escorts:=P.Catalog.rank_extra_enemies(standard_terminal_pack-1,tier)
   if standard_terminal_pack==1 and tier==2:extra_escorts=1
   check(s.mobs.size()==standard_terminal_pack+extra_escorts,"terminal escort group scales without duplicating the boss: "+route)
   if route=="warehouse":
    check(bosses[0].max_hp==285*(tier+1),"warehouse terminal boss old HP 190 rises 50 percent at every rank")
   var base_hp:int=s.hero.hp
   s.hurt_hero(100,1,false)
   check(base_hp-s.hero.hp==roundi(100.0*P.incoming_scale(route)*float(P.Catalog.tier(tier).damage)),"selected rank applies exact damage multiplier: "+route)
 for tier in range(3):
  var profile:=P.new("")
  check(not profile.eligible("watergate") and profile.level()==1,"fresh record")
  var combat_count: int=[6,4,2][tier]
  for i in range(combat_count):
   var outcome:=profile.complete("warehouse",3,[],false,0,tier)
   check(outcome.xp==roundi(P.ROUTES.warehouse.xp*float(P.Catalog.tier(tier).xp)) and profile.eligible("watergate")== (i==combat_count-1),"measured port unlock pace and repeat XP")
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
