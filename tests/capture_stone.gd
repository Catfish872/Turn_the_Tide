extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
var s
var stone:F
var time:=0
var saw_walk:=false
var saw_stoop:=false
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(25)
 save.clears.forge=1
 assert(s.harbor.commit(save))
 s.start_adventure("bridge",3)
 s.area_tick=-390
 s.hero.p=Vector2(580,525)
 s.hero.snapshot()
 stone=s.mobs[0]
 stone.p=Vector2(1000,525)
 stone.snapshot()
 for f in s.mobs:
  if f!=stone:
   f.lock=999
 physics_frame.connect(sample)
func sample()->void:
 time+=1
 saw_walk=saw_walk or stone.walking
 saw_stoop=saw_stoop or stone.move=="gargoyle_stoop"
 if time==265:
  assert(saw_walk and saw_stoop)
  for player in s.audio_players:player.stop()
  s.queue_free()
  await process_frame
  await process_frame
  print("gargoyle ground contact, approach, and attack recorded")
  quit()
