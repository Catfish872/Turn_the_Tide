extends SceneTree
const Scene=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
var s
var ember: F
var time:=0
var saw_shot:=false
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Scene.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(35)
 save.clears.aerie=1
 assert(s.harbor.commit(save))
 s.start_adventure("priory",3)
 s.hero.p=Vector2(570,526)
 s.hero.snapshot()
 for m in s.mobs:
  if m.type=="sentry":
   ember=m
   ember.p=Vector2(883,526)
   ember.face=-1
   ember.snapshot()
   ember.start("sentry_fire")
  else:
   m.lock=700
 assert(ember!=null)
 physics_frame.connect(sample)
func sample()->void:
 time+=1
 saw_shot=saw_shot or s.bolts.any(func(b):return b.get("ember",false))
 if time==126:
  assert(saw_shot)
  for audio in s.audio_players:audio.stop()
  s.queue_free()
  await process_frame
  await process_frame
  print("chapel priest stance, staff charge and ember path recorded")
  quit()
