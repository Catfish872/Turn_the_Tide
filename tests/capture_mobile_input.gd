extends SceneTree
const Level=preload("res://main.tscn")
var s
var frame:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.start_run()
 root.size=Vector2i(854,480)
 physics_frame.connect(sample)
func finger(id:int,at:Vector2,pressed:bool)->void:
 var event:=InputEventScreenTouch.new()
 event.index=id
 event.position=at
 event.pressed=pressed
 root.push_input(event,true)
func sample()->void:
 frame+=1
 var center:Vector2=s.Pad.attack
 var corner:=center+Vector2(39.0,-39.0)
 if frame==10:
  print("window size ",root.size," logical ",s.get_viewport_rect().size)
  assert(s.get_viewport_rect().size.is_equal_approx(Vector2(1280,720)))
  finger(1,Vector2(-20,610),true)
  assert(s.stick_id==-999)
  finger(1,Vector2(120,610),true)
  assert(s.stick_id==1)
  var drag:=InputEventScreenDrag.new()
  drag.index=1
  drag.position=Vector2(187,610)
  root.push_input(drag,true)
  assert(s.stick_now.x>.9)
 if frame==18:
  finger(2,corner,true)
  assert(s.touch_pad.get(2)=="attack")
 if frame==62:
  finger(2,corner,false)
  finger(1,Vector2(-20,610),false)
  assert(s.stick_id==-999 and s.touch_pad.is_empty())
  var button:Vector2=s.Pad.rush+Vector2(-32,32)
  finger(3,button,true)
  assert(s.touch_pad.get(3)=="rush")
 if frame==72:
  finger(3,s.Pad.rush,false)
 if frame==134:
  physics_frame.disconnect(sample)
  for player in s.audio_players:player.stop()
  s.queue_free()
  await process_frame
  await process_frame
  print("small-window HUD and simulated touch edge / multitouch validated")
  quit()
