extends "res://tests/test_adventure.gd"
# Replay the real endgame economy without issuing any simulated clear.
func run()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.set_physics_process(false)
 s.harbor=P.new("")
 var profile:Dictionary=s.harbor.state.duplicate(true)
 profile.xp=P.Catalog.xp_floor(50)
 profile.clears.citadel=1
 profile.gold=s.harbor.stock_price("veteran_spear")+s.harbor.stock_price("veteran_coat")+19
 profile.iron=9
 if not s.harbor.commit(profile):
  push_error("Could not initialize endgame test")
  quit(1)
  return
 check(s.harbor.buy("veteran_spear").begins_with("已") and s.harbor.buy("veteran_coat").begins_with("已"),"fresh level-50 blue gear is the only starting gear")
 var time_total:=0
 var results_ok:=true
 for seed_value in range(1,8):
  var success:=play_route("rift",seed_value)
  check(success,"blue gear clears rift on seed "+str(seed_value))
  time_total+=s.tick
  if not success:
   results_ok=false
   break
 if results_ok:
  for seed_value in range(1,7):
   var success:=play_route("abyss",seed_value)
   check(success,"blue gear clears abyss on seed "+str(seed_value))
   time_total+=s.tick
   if not success:
    results_ok=false
    break
 if results_ok:
  check(s.harbor.state.gold>=720 and s.harbor.state.crest==42 and s.harbor.state.shard==42 and not s.harbor.state.owned.has("moon_spear"),"only blue-gear clears paid all necessary gold and guaranteed currencies")
  var before_purchase:Dictionary=s.harbor.state.duplicate(true)
  for choice in ["rift","bulwark"]:
   if choice=="bulwark":
    check(s.harbor.commit(before_purchase),"start second build from independent identical earnings")
   var parts:Array=["rift_cuirass","rift_ring","rift_belt"] if choice=="rift" else ["bulwark_coat","bulwark_ring","bulwark_belt"]
   for key in parts:
    check(s.harbor.buy(key).begins_with("已"),"actual endgame earnings buy "+key)
   check(s.harbor.buy("moon_spear").begins_with("已"),"no luck required for epic")
   for i in range(6):
    check(s.harbor.improve("weapon",0).begins_with("强化成功"),"endgame route earnings fund successful attempts to +"+str(i+1))
   check(play_route("ordeal",4),"practical "+choice+" build completes final fight")
  print("ECONOMY LIVE repeat_ticks=",time_total," both_paths_spending_baseline=",before_purchase.gold," gold_before_trial=",s.harbor.state.gold)
 for label in failures:printerr("FAIL: ",label)
 s.queue_free()
 await process_frame
 print("ENDURANCE ",count," checks, ",failures.size()," failures")
 quit(1 if not failures.is_empty() else 0)
