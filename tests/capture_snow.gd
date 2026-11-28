extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Snow=preload("res://world/snow_rework.gd")
var s
var time:=0
func _initialize()->void:
 call_deferred("start")
func map(route:String,last:bool=false)->void:
 s.start_adventure(route,3)
 if last:
  s.room=s.route_length()
  s.spawn_wave()
 for enemy in s.mobs: enemy.lock=1500
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(35)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 map("bridge")
 s.hero.p=Vector2(585,465)
 s.hero.snapshot()
 s.area_tick=95
 physics_frame.connect(sample)
func tap(at: Vector2)->void:
 s.touch(8,at,true)
 s.touch(8,at,false)
func sample()->void:
 time+=1
 match time:
  42:
   s.touch(9,Vector2(113,585),true)
   s.steer(Vector2(113,669))
  68: s.touch(9,Vector2(113,585),false)
  111:
   map("beacon")
   s.room=2
   s.spawn_wave()
   for enemy in s.mobs: enemy.lock=1500
   s.area_tick=94
   var dark:=0 if not s.snow_props.fires[0] else 1
   s.hero.p=Snow.FIRES[dark]-Vector2(9,25)
   s.hero.snapshot()
  155:
   tap(Snow.RELIGHT_BUTTON.get_center())
   assert(Snow.warm(s,s.hero.p))
  223:
   map("avalanche")
   s.hero.p=Snow.BANKS[0]+Vector2(35,12)
   s.hero.snapshot()
   s.area_tick=100
  350:
   map("aerie",true)
   s.hero.p=Vector2(650,555)
   s.hero.snapshot()
   var boss:F=s.mobs[0]
   boss.p=Vector2(830,465)
   boss.snapshot()
   boss.face=-1
   boss.start("warden_sky")
  453:
   for player in s.audio_players: player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("snow wind, fire, wave and dragon landing recorded")
   quit()
