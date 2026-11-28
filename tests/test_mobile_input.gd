extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
var failures:=0
var total:=0
func _initialize()->void:
 call_deferred("run")
func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)
func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.start_run()
 for key in s.Pad:
  var center:Vector2=s.Pad[key]
  var r:float=s.PadR[key]
  for signs in [Vector2.ONE,Vector2(-1,1),Vector2(1,-1),-Vector2.ONE]:
   var near:Vector2=center+signs*r*.78
   s.touch(7,near,true)
   check(s.touch_pad.get(7,"")==key,"visible diagonal belongs to "+key)
   s.touch(7,near,false)
 s.touch(1,Vector2(-25,611),true)
 check(s.stick_id==-999,"letterbox does not start the stick")
 s.touch(1,Vector2(114,611),true)
 s.steer(Vector2(178,611))
 s.touch(2,s.Pad.attack,true)
 check(s.stick_id==1 and s.stick_now.x>.9 and s.touch_pad.get(2)=="attack","movement and held attack still work together")
 s.touch(1,Vector2(-25,611),false)
 check(s.stick_id==-999 and s.touch_pad.has(2),"release in letterbox still clears only that finger")
 s.harbor=P.new("")
 var save=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(5)
 save.clears.warehouse=1
 save.clears.watergate=1
 assert(s.harbor.commit(save))
 s.start_adventure("salvage",1)
 s.touch(2,s.Pad.attack,true)
 s.touch(3,UI.BAG_BUTTON.get_center(),true)
 check(s.loot_overlay and s.touch_pad.is_empty() and s.buffer.is_empty(),"bag clears held and queued gameplay input")
 var event:=InputEventKey.new()
 event.keycode=KEY_J
 event.pressed=true
 s._input(event)
 check(not s.held_attack_key and s.buffer.is_empty(),"modal blocks key actions")
 s.touch(3,UI.BAG_CLOSE.get_center(),true)
 check(not s.loot_overlay and s.buffer.is_empty(),"closing bag does not replay old input")
 var voice:AudioStreamPlayer=s.audio_players[0]
 voice.stream=s.audio.hit
 voice.play()
 s.scanner.play()
 s.toggle_sound()
 check(s.muted and not voice.playing and not s.scanner.playing,"mute stops active effects and scanner")
 s.toggle_sound()
 check(not s.muted and not voice.playing and not s.scanner.playing,"unmute does not restart abandoned playback")
 s.queue_free()
 await process_frame
 print("MOBILE INPUT ",total," checks, ",failures," failures")
 quit(1 if failures else 0)
