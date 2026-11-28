extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
var s
var tick:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 for route in ["warehouse","watergate","hunt","marsh"]:
  for _repeat in range(P.Catalog.XP_SCALE):
   assert(not s.harbor.complete(route,33,[]).is_empty())
 s.start_adventure("hunt",1)
 physics_frame.connect(sample)
func touch(key: String)->void:
 var p: Vector2=s.Pad[key]
 s.touch(3,p,true)
 s.touch(3,p,false)
func relocate(p: Vector2)->void:
 s.hero.p=p
 s.hero.face=1
 s.hero.snapshot()
func sample()->void:
 tick+=1
 match tick:
  3:
   var snare: Dictionary=s.forest_props[0]
   relocate(snare.p-Vector2(180,0))
   var wolf: F=s.mobs[0]
   wolf.p=snare.p+Vector2(150,0)
   wolf.snapshot()
   wolf.wait=1
  132:
   s.start_adventure("marsh",2)
   var pod: Dictionary=s.forest_props[0]
   relocate(pod.p-Vector2(79,0))
   s.area_target=pod.p
   s.area_warning=91
  164,201: touch("attack")
  273:
   s.start_adventure("altar",3)
   relocate(Vector2(625,503))
  293: touch("launch")
  398:
   s.start_adventure("wolf_den",4)
   s.room=s.route_length()
   s.spawn_wave()
   relocate(Vector2(612,506))
   var alpha: F=s.mobs[0]
   alpha.hp=roundi(float(alpha.max_hp)*.53)
   alpha.wait=2
   alpha.ground=8
  615:
   assert(s.mobs[0].banner_issued)
   for player in s.audio_players:
    player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("forest gameplay showcase recorded")
   quit()
