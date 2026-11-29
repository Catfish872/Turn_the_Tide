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
func finger(s,index:int,at:Vector2,pressed:bool)->void:
 var event:=InputEventScreenTouch.new()
 event.index=index
 event.position=at
 event.pressed=pressed
 s._input(event)
func drag(s,index:int,at:Vector2)->void:
 var event:=InputEventScreenDrag.new()
 event.index=index
 event.position=at
 s._input(event)
func movement_regression(s)->void:
 s.start_run()
 s.mobs.clear()
 var idle_foe=s.add_mob("raider",Vector2(1090,520),200)
 idle_foe.wait=9999
 idle_foe.lock=9999
 var center:=Vector2(180,450)
 var initial:Vector2=s.hero.p
 finger(s,4,center,true)
 for frame in 3:
  s._physics_process(1.0/60.0)
 check(s.stick_id==4 and s.stick_now==Vector2.ZERO and s.hero.p==initial,"off-center touch remains neutral without dragging")
 drag(s,4,center+Vector2(7,0))
 check(s.stick_now==Vector2.ZERO,"stick keeps its center dead zone")
 drag(s,4,center+Vector2(20,0))
 check(s.stick_now.x>=.26 and s.stick_now.x<=.30,"small drag produces controllable motion")
 drag(s,4,center+Vector2(53,0))
 check(s.stick_now==Vector2.RIGHT,"full drag reaches the unchanged speed cap")
 var peak_shift:=0.0
 var ramp_frames:=0
 while s.hero.locomotion.x<365.9 and ramp_frames<20:
  var prior:Vector2=s.hero.p
  s._physics_process(1.0/60.0)
  peak_shift=maxf(peak_shift,s.hero.p.distance_to(prior))
  ramp_frames+=1
 check(ramp_frames<=6 and is_equal_approx(s.hero.locomotion.x,366.0),"full combat speed in at most six 60-Hz frames")
 drag(s,4,center+Vector2(-55,0))
 var reversed_frames:=0
 var wrong_travel:=0.0
 while s.hero.locomotion.x>=0.0 and reversed_frames<20:
  var prior:Vector2=s.hero.p
  s._physics_process(1.0/60.0)
  peak_shift=maxf(peak_shift,s.hero.p.distance_to(prior))
  wrong_travel+=maxf(0.0,s.hero.p.x-prior.x)
  reversed_frames+=1
 check(reversed_frames<=4 and wrong_travel<5.0,"opposite drag reverses without continued slide")
 for frame in 11:
  var prior:Vector2=s.hero.p
  s._physics_process(1.0/60.0)
  peak_shift=maxf(peak_shift,s.hero.p.distance_to(prior))
 check(is_equal_approx(s.hero.locomotion.x,-366.0) and peak_shift<=6.11,"reversal retains the speed cap and continuous position")
 finger(s,4,center,false)
 var released:Vector2=s.hero.p
 var stop_frames:=0
 while not s.hero.locomotion.is_zero_approx() and stop_frames<20:
  s._physics_process(1.0/60.0)
  stop_frames+=1
 check(stop_frames<=4 and s.hero.p.distance_to(released)<6.0,"touch release brakes within four frames and six pixels")
 s.hero.p.x=1220.0
 finger(s,4,center,true)
 drag(s,4,center+Vector2(55,0))
 for frame in 8:
  s._physics_process(1.0/60.0)
 check(is_equal_approx(s.hero.p.x,1220.0) and s.hero.locomotion.x==0.0,"wall does not retain blocked outward momentum")
 drag(s,4,center+Vector2(-55,0))
 for frame in 2:
  s._physics_process(1.0/60.0)
 check(s.hero.p.x<1220.0,"reversing away from a wall moves on the first active tick")
 finger(s,4,center,false)
 s.enter_harbor()
 # Drive through the town's real input path as well as the paced fight above.
 center=Vector2(120,590)
 var cap:float=275.0*s.live_character_stats().move_speed
 finger(s,4,center,true)
 drag(s,4,center+Vector2(55,0))
 for frame in 4:
  s._physics_process(1.0/60.0)
 check(is_equal_approx(s.hero.locomotion.x,cap),"town reaches the same equipment-adjusted speed cap promptly")
 drag(s,4,center+Vector2(-55,0))
 for frame in 3:
  s._physics_process(1.0/60.0)
 check(s.hero.locomotion.x<0.0,"town reverses within three input frames")
 finger(s,4,center,false)
func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.set_process(false)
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
 movement_regression(s)
 # Drain audio playback before releasing the fixture; the mixer may still
 # own the streams for a short interval after the stop request.
 s.soundtrack.stop_effects()
 voice.stream=null
 s.scanner.stream=null
 await create_timer(.10).timeout
 s.queue_free()
 await process_frame
 print("MOBILE INPUT ",total," checks, ",failures," failures")
 quit(1 if failures else 0)
