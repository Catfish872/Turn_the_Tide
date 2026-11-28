extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const F=preload("res://world/fighter.gd")
const Abbey=preload("res://world/abbey_rework.gd")
var s
var time:=0
var initial:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(45)
 for route in ["warehouse","watergate","hunt","marsh","altar","rail","forge","bridge","beacon","aerie","priory"]:
  save.clears[route]=1
 assert(s.harbor.commit(save))
 s.start_adventure("priory",3)
 s.hero.p=Abbey.POSTS[0]-Vector2(53,7)
 s.hero.snapshot()
 for enemy in s.mobs: enemy.lock=1500
 physics_frame.connect(sample)
func sample()->void:
 time+=1
 match time:
  120:
   assert(s.abbey_props.posts[0]>=Abbey.CLAIM)
   s.start_adventure("cathedral",3)
   s.room=s.route_length()
   s.spawn_wave()
   for enemy in s.mobs: enemy.lock=1500
   s.hero.p=Vector2(514,520)
   s.hero.snapshot()
   initial=s.hero.hp
   var boss:F=s.mobs[0]
   boss.p=Vector2(831,520)
   boss.snapshot()
   boss.face=-1
   boss.start("warden_bell")
  188: s.queue_action("jump")
  237: assert(s.hero.hp==initial and s.abbey_props.spent)
  271:
   for player in s.audio_players: player.stop()
   s.queue_free()
   await process_frame
   await process_frame
   print("abbey extinguish and jump across bell wave recorded")
   quit()
