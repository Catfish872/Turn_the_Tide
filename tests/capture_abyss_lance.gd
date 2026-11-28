extends SceneTree
const Stage=preload("res://main.tscn")
const F=preload("res://world/fighter.gd")
const H=preload("res://world/harbor_progress.gd")
var s
var boss: F
var t:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Stage.instantiate()
 root.add_child(s)
 s.harbor=H.new("")
 var fixed=s.harbor.state.duplicate(true)
 fixed.xp=H.Catalog.xp_floor(50)
 fixed.clears.citadel=1
 assert(s.harbor.commit(fixed))
 s.start_adventure("abyss",19)
 s.room=s.route_length()
 s.spawn_wave()
 boss=s.mobs[0]
 s.mobs.resize(1)
 boss.p=Vector2(767,508)
 boss.snapshot()
 s.hero.p=Vector2(502,508)
 s.hero.snapshot()
 boss.wait=1000
 physics_frame.connect(sample)
func sample()->void:
 t+=1
 if t==41:
  boss.face=-1
  boss.start("abyss_lance")
 if t==72:
  var from:=Vector2(108,592)
  s.touch(4,from,true)
  s.steer(from+Vector2(0,70))
 if t==117:
  s.touch(4,Vector2(108,592),false)
 if t==190:
  assert(s.hero.hp==s.hero.max_hp)
  for player in s.audio_players:
   player.stop()
  s.queue_free()
  await process_frame
  await process_frame
  print("abyss lane and sidestep recorded")
  quit()
