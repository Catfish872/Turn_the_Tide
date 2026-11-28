extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
var s
var wolf: F
var tick:=0
var bit:=false
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 for route in ["warehouse","watergate"]:
  for _repeat in range(P.Catalog.XP_SCALE):
   assert(not s.harbor.complete(route,3,[]).is_empty())
 s.start_adventure("hunt",2)
 s.mobs.clear()
 s.hero.p=Vector2(500,515)
 s.hero.snapshot()
 wolf=s.add_mob("raider",Vector2(934,515),301)
 wolf.adventure_art=8
 wolf.wait=30
 physics_frame.connect(sample)
func sample()->void:
 tick+=1
 if wolf.move=="wolf_lunge":
  bit=true
 if tick==285:
  assert(bit)
  for player in s.audio_players:
   player.stop()
  s.queue_free()
  await process_frame
  await process_frame
  print("thornhound run and full bite recorded")
  quit()
