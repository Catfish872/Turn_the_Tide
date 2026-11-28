extends SceneTree
const Level=preload("res://main.tscn")
const BUTTONS:=["launch","chase","break"]
const MOVES:=["spear_lift","sky_chase","tide_break"]
var s
var elapsed:=0
var next_button:=0
var due:=20
var target
var stage:=0
var cut_tick:=0
func _initialize()->void:
 call_deferred("start")
func start()->void:
 s=Level.instantiate()
 root.add_child(s)
 s.set_process_input(false)
 s.start_run()
 s.mobs.clear()
 target=s.add_mob("guard",Vector2(675,519),118)
 target.wait=1200
 target.lock=1200
 physics_frame.connect(capture_tick)

func tap(key: String)->void:
 s.touch(8,s.Pad[key],true)
 s.touch(8,s.Pad[key],false)

func capture_tick()->void:
 elapsed+=1
 if stage==0:
  if elapsed==due and next_button<BUTTONS.size():
   tap(BUTTONS[next_button])
   due=-1
  if next_button<MOVES.size():
   var want: String=MOVES[next_button]
   if s.trace.filter(func(ev):return ev.event=="hit" and ev.move==want and ev.target==target.id).size()>=(2 if want=="sky_chase" else 1):
    due=elapsed+20
    next_button+=1
  if s.exit_open:
   s.touch(4,Vector2(130,583),true)
   s.steer(Vector2(198,583))
   stage=1
 elif stage==1:
  if s.room==2 and s.exit_fade==0:
   s.touch(4,Vector2(198,583),false)
   for enemy in s.mobs:
    enemy.wait=1200
    enemy.lock=1200
   s.mobs[0].p=Vector2(425,525)
   s.mobs[1].p=Vector2(496,549)
   stage=2
   cut_tick=elapsed
 elif stage==2:
  if elapsed==cut_tick+20:
   tap("eddy")
  if elapsed==cut_tick+73:
   tap("rush")
  if elapsed==cut_tick+191:
   tap("rush")
  if elapsed==cut_tick+255:
   assert(next_button==3 and s.room==2 and s.trace.any(func(ev):return ev.event=="afterimage"))
   print("Touch route, door and passive capture complete")
   quit()
 if elapsed>750:
  printerr("Capture timed out ",stage," ",next_button)
  quit(1)
