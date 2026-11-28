extends "res://tests/test_adventure.gd"
## Identical gear, input driver and seed within each route; only rank varies.
const CASES:=[
 ["warehouse",1,5,["dock_spear","watch_coat"]],
 ["rail",15,11,["iron_spear","iron_coat"]],
 ["rift",50,4,["veteran_spear","veteran_coat"]],
 ["ordeal",50,4,["veteran_spear","veteran_coat"]],
]

func starter_profile(spec:Array)->void:
 s.harbor=P.new("")
 var base:Dictionary=s.harbor.state.duplicate(true)
 base.xp=P.Catalog.xp_floor(int(spec[1]))
 var parent_route:String=P.ROUTES[spec[0]].get("requires","")
 if not parent_route.is_empty():base.clears[parent_route]=1
 # Combat comparison buys the same gear at every rank; campaign affordability is tested separately.
 base.gold=110 if int(spec[1])==1 else 0
 if int(spec[1])>1:
  for item in spec[3]:base.gold+=s.harbor.stock_price(item)
 check(s.harbor.commit(base),"profile for "+str(spec[0]))
 for item in spec[3]:
  check(int(P.ITEMS[item].rarity)<=1,"comparison uses only white or blue shop gear: "+item)
  check(s.harbor.buy(item).begins_with("已"),"level-appropriate merchant gear before "+str(spec[0])+": "+item)

func run()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.set_physics_process(false)
 var endgame_defeats:=0
 for spec:Array in CASES:
  var route:String=spec[0]
  var prior_ticks:=0
  var prior_xp:=0
  var normal_gold_rate:=0.0
  var normal_xp_rate:=0.0
  var earlier_won:=true
  for rank in range(3):
   starter_profile(spec)
   if route=="ordeal" and rank==0:
    s.start_adventure(route,int(spec[2]),rank)
    check(s.phase=="fight" and s.recommended_gear.is_empty(),"normal ordeal starts without endgame-gearing prompt")
   var won:=play_route(route,int(spec[2]),rank)
   print("DUNGEON RANK LIVE ",route," combat_rank=",rank," result=",s.phase," ticks=",s.tick," xp=",s.journey_result.get("xp",0)," remaining_hp=",s.hero.hp)
   if rank==0:
    check(won,"same-level merchant gear can clear normal "+route)
   elif route in ["rift","ordeal"] and s.phase=="journey_lost":
    endgame_defeats+=1
   elif rank==1 and route in ["warehouse","rail"]:
    check(won,"starter gear can clear "+route+" at rank "+str(rank))
   if won:
    check(earlier_won and s.tick>prior_ticks,"same gear and input require longer as rank rises: "+route)
    check(s.journey_result.difficulty==rank,"settlement keeps selected rank "+route)
    if spec[1]<50:
     check(int(s.journey_result.xp)>prior_xp,"settlement grants more experience per rank "+route)
    if route=="rail":
     var gold_rate:=float(s.journey_result.gold)/float(s.tick)
     var xp_rate:=float(s.journey_result.xp)/float(s.tick)
     if rank==0:
      normal_gold_rate=gold_rate
      normal_xp_rate=xp_rate
     else:
      check(gold_rate>normal_gold_rate and xp_rate>normal_xp_rate,"actual rail reward per combat tick rises after same-gear successful clears")
    prior_ticks=s.tick
    prior_xp=int(s.journey_result.xp)
   earlier_won=won
 check(endgame_defeats>=1,"endgame higher tiers demand more than unmodified blue gear")
 s.queue_free()
 await process_frame
 for label in failures:printerr("FAIL: ",label)
 print("DUNGEON RANK LIVE ",count," checks, ",failures.size()," failures; endgame defeats=",endgame_defeats)
 quit(int(not failures.is_empty()))
