extends SceneTree
const Level=preload("res://main.tscn")
const Motion=preload("res://world/solo_motion.gd")
const Fighter=preload("res://world/fighter.gd")
const Gait=preload("res://world/hero_ground_gait.gd")
var checks:=0
var failures:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,message:String)->void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",message)

func sole_transform(g:Gait,index:int,alpha:float)->Transform2D:
 var pin:=g.foot(index,alpha)
 var factor:float=(1.09+(pin.y-510.0)*.00062)*208.0/256.0
 return Motion.hero_rig_boot(pin,factor,g.bearing(index,alpha))

func run()->void:
 var cells:Dictionary={}
 for i in 4:
  var art:=Motion.clip_frame("hero_ground_rig",i)
  if art!=null:
   cells[art.get("region").position]=true
 check(cells.size()==4,"runtime atlas has torso+hands+spear, thigh, shin, boot")
 # A single rigid transform preserves the distances and alignment of the art landmarks.
 var shaft:=[Vector2(59,118),Vector2(130,116),Vector2(191,113),Vector2(276,104)]
 var rigid:=true
 for face in [-1,1]:
  for weight in [0.0,.15,.55,1.0]:
   for lift in [-27.0,0.0,27.0]:
    var torso:=Motion.hero_rig_torso(Vector2(540,430),.887,face,weight,lift)
    for i in range(1,shaft.size()):
     var expected:float=shaft[0].distance_to(shaft[i])*.887
     var measured:float=(torso*shaft[0]).distance_to(torso*shaft[i])
     rigid=rigid and absf(measured-expected)<.001
 check(rigid,"hand, shaft and tip spacing is rigid at any weight and either facing")

 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 s.start_run()
 s.mobs.clear()
 var idle=s.add_mob("raider",Vector2(1170,450),200)
 idle.lock=9000
 idle.wait=9000
 var g:Gait=s.hero.ground_gait
 var start:=g.feet.duplicate()
 s.step(Vector2.ZERO)
 check(g.ready and g.feet==start,"first ground frame already uses the run rig's idle contacts")

 var old_face:int=s.hero.face
 var flips:=0
 var handoffs:=Vector2i.ZERO
 var max_foot_step:=0.0
 var max_pin_error:=0.0
 var max_grounded_footprint_error:=0.0
 var prior_support:int=g.support
 var wrong_direction:=false
 var diagonal_pin:=false
 for i in 141:
  var aim:=Vector2.ZERO
  if i<53:aim=Vector2.RIGHT
  elif i<98:aim=Vector2.LEFT
  elif i<122:aim=Vector2(.70,-.70)
  var points:=g.feet.duplicate()
  var old_support:=g.support
  var old_footprint:=sole_transform(g,old_support,1.0)
  s.step(aim)
  if s.hero.face!=old_face:
   flips+=1
   old_face=s.hero.face
  var held:=old_support
  if g.feet[held]!=points[held]:
   held=1-held
  max_pin_error=maxf(max_pin_error,g.feet[held].distance_to(points[held]))
  var stationary:=g.foot(held,.37)
  max_pin_error=maxf(max_pin_error,stationary.distance_to(points[held]))
  if held==old_support:
   var current_footprint:=sole_transform(g,held,.37)
   max_grounded_footprint_error=maxf(max_grounded_footprint_error,(current_footprint*Vector2(227,235)).distance_to(old_footprint*Vector2(227,235)))
   diagonal_pin=diagonal_pin or (i>106 and i<118 and g.ready)
  if g.support!=prior_support:
   if i<53:handoffs.x+=1
   elif i<98:handoffs.y+=1
   prior_support=g.support
  for foot in 2:
   max_foot_step=maxf(max_foot_step,g.feet[foot].distance_to(points[foot]))
   var delta:float=g.feet[foot].x-points[foot].x
   if (i<53 and delta<-.002) or (i>=63 and i<98 and delta>.002):
    wrong_direction=true
 check(g.feet[0].distance_to(start[0])>24.0 and handoffs.x>=3 and handoffs.y>=2,"both contacts cycle through real player movement in both directions")
 check(max_pin_error<.001 and diagonal_pin,"planted sole stays pinned at full and interpolated samples while steering")
 check(max_grounded_footprint_error<.001,"entire support boot keeps its world-facing transform")
 check(max_foot_step<32.0 and not wrong_direction,"plant swap and loop closure have bounded swing with no backwards jump")
 check(flips>=2 and g.mode==Gait.REST and g.heights==Vector2.ZERO,"turns and release settle without leaving a foot in the air")
 check(s.hero.locomotion==Vector2.ZERO,"ground rig does not change movement braking")
 s.hero.p=Vector2(250,525)
 s.hero.snapshot()
 check(g.ready and g.feet[0].distance_to(s.hero.p)<26.0 and g.feet[1].distance_to(s.hero.p)<26.0,"room's new root clears previous visual contacts")

 check(Motion.MOVES.pikeheavy[0]=="ground_sweep","heavy attack still uses ground sweep art")
 check(Fighter.Action.pikeheavy[0]==16 and Motion.pose_index("pikeheavy",16,16,12,49)==12,"sweep impact remains on authored pose")
 check(Motion.pose_index("pikeheavy",44,16,12,49)==20,"sweep recovery remains on final pose")
 check(Motion.clip_frame("ground_sweep",20)!=null,"sweep final pose is present")
 check(not Motion.armor_contours("ground_sweep",12).is_empty(),"sweep armor outline remains attached")
 print("FULL_BODY_MOTION ",checks," checks; ",failures," failures; max pin drift=",max_pin_error," px; max swing per tick=",max_foot_step," px; handoffs=",handoffs)
 s.queue_free()
 await process_frame
 quit(1 if failures else 0)
