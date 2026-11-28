extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Forge=preload("res://world/forge_rework.gd")
var s
var time:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(25)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 s.start_adventure("rail",4)
 s.area_tick=93
 for fighter in s.mobs:
  fighter.lock=1500
 s.hero.p=Vector2(550,491)
 s.hero.snapshot()
 s.mobs[0].p=Vector2(719,492)
 s.mobs[0].snapshot()
 physics_frame.connect(sample)
func tap(at: Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)
func sample()->void:
 time+=1
 match time:
  72:
   var start_at:=Vector2(121,585)
   s.touch(9,start_at,true)
   s.steer(start_at+Vector2(0,92))
  96: s.touch(9,Vector2(121,585),false)
  147:
   assert(s.trace.any(func(e):return e.event=="mine_cart_enemy"))
   s.start_adventure("forge",4)
   s.hero.p=s.forge_props.valve-Vector2(79,0)
   s.hero.snapshot()
   for e in s.mobs:
    e.lock=999
  202:
   tap(Forge.VALVE_BUTTON.get_center())
   assert(s.forge_props.vented)
  262:
   s.start_adventure("furnace",2)
   s.room=s.route_length()
   s.spawn_wave()
   var hot: Dictionary=Forge.lit_kiln(s)
   s.hero.p=hot.p-Vector2(65,0)
   s.hero.face=1
   s.hero.snapshot()
   for e in s.mobs:
    e.lock=999
   s.mobs[0].p=hot.p+Vector2(-42,35)
   s.mobs[0].snapshot()
  297,336: tap(s.Pad.attack)
  432:
   assert(s.trace.any(func(e):return e.event=="kiln_down"))
   for player in s.audio_players:
    player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("minecart, coolant valve and lit kiln gameplay recorded")
   quit()
