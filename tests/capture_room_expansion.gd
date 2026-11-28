extends SceneTree
const Level=preload("res://main.tscn")
var s
var elapsed:=0
var switch_tick:=0
var chapter:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.start_run()
 for e in s.mobs:
  e.wait=2000
  e.lock=2000
 physics_frame.connect(sample)

func stick(v: Vector2)->void:
 var base:=Vector2(127,591)
 if v==Vector2.ZERO:
  s.touch(4,base,false)
 else:
  if s.stick_id!=4:
   s.touch(4,base,true)
  s.steer(base+74.0*v)

func tap(key: String)->void:
 s.touch(8,s.Pad[key],true)
 s.touch(8,s.Pad[key],false)

func sample()->void:
 elapsed+=1
 if chapter==0:
  if elapsed==10:
   stick(Vector2.RIGHT)
  if elapsed==105:
   stick(Vector2.ZERO)
  if elapsed==120:
   stick(Vector2.LEFT)
  if elapsed==205:
   stick(Vector2.ZERO)
  if elapsed==222:
   assert(s.hero.gait_travel>660.0)
   next_example(5,Vector2(340,512))
   s.mobs[0].p=Vector2(600,513)
   s.mobs[1].p=Vector2(815,565)
   s.mobs[2].p=Vector2(900,513)
 elif chapter==1:
  var t:=elapsed-switch_tick
  if t==10:
   stick(Vector2.RIGHT)
  if t==34:
   stick(Vector2.ZERO)
  if t==93:
   tap("jump")
  if t==133:
   tap("lift")
  if t==177:
   next_example(6,Vector2(730,512))
   for e in s.mobs:
    e.hp=0
 elif chapter==2:
  var t:=elapsed-switch_tick
  if t==65:
   assert(s.exit_open)
   tap("lift")
  if t==82:
   tap("break")
  if t==170:
   stick(Vector2(1.0,-.24).normalized())
  if s.room==7 and s.exit_fade==0:
   stick(Vector2.ZERO)
   chapter=3
   switch_tick=elapsed
 elif chapter==3 and elapsed==switch_tick+65:
  print("locomotion, two new rooms, practice and exit capture complete")
  quit()
 if elapsed>900:
  printerr("capture timed out ",chapter)
  quit(1)

func next_example(room: int, at: Vector2)->void:
 s.start_run()
 s.room=room
 s.hero.p=at
 s.hero.snapshot()
 s.spawn_wave()
 switch_tick=elapsed
 chapter+=1
