extends RefCounted
## Ground contact is stored in stage coordinates. Visual sampling never advances
## this state, so neither display interpolation nor facing changes can slide a planted boot.
const REST := 0
const STRIDE := 1
const SETTLE := 2
var feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var previous_feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var heights := Vector2.ZERO
var previous_heights := Vector2.ZERO
var directions := Vector2.ONE
var previous_directions := Vector2.ONE
var support := 0
var mode := REST
var ready := false
var last_root := Vector2.ZERO
var direction := Vector2.RIGHT
var distance := 0.0
var span := 1.0
var swing_from := Vector2.ZERO
var swing_to := Vector2.ZERO
var swing_start_height := 0.0
var settlement := 0.0
var pivoted := false

func reset(root: Vector2, face: int) -> void:
 feet[0]=root+Vector2(24.0*face,3.0)
 feet[1]=root+Vector2(-24.0*face,-3.0)
 previous_feet=feet.duplicate()
 heights=Vector2.ZERO
 previous_heights=Vector2.ZERO
 directions=Vector2(face,face)
 previous_directions=directions
 last_root=root
 direction=Vector2(float(face),0.0)
 support=0
 mode=REST
 pivoted=false
 ready=true

func foot(index: int, alpha: float) -> Vector2:
 return previous_feet[index].lerp(feet[index],alpha)

func lift(index: int, alpha: float) -> float:
 return lerpf(previous_heights[index],heights[index],alpha)

func bearing(index: int, alpha: float) -> float:
 return lerpf(previous_directions[index],directions[index],alpha)

func begin_swing(root: Vector2, aim: Vector2, retain_support: bool) -> void:
 if not retain_support:
  support=0 if (feet[0]-feet[1]).dot(aim)>=0.0 else 1
 var moving:=1-support
 direction=aim
 span=clampf(51.0+(feet[support]-root).dot(aim),30.0,83.0)
 distance=0.0
 swing_from=feet[moving]
 swing_start_height=heights[moving]
 swing_to=landing(root,span,moving)
 mode=STRIDE

func landing(root: Vector2, remaining: float, moving: int) -> Vector2:
 return root+direction*(remaining+28.0)+Vector2(0.0,4.0 if moving==0 else -4.0)

func tick(root: Vector2, moved: bool, face: int) -> void:
 if not ready or root.distance_squared_to(last_root)>28.0*28.0:
  reset(root,face)
 var motion:=root-last_root
 last_root=root
 previous_feet=feet.duplicate()
 previous_heights=heights
 previous_directions=directions
 if moved and motion.length_squared()>.01:
  drive(root,motion,face)
 elif mode!=REST:
  settle(root,face)

func drive(root: Vector2, motion: Vector2, face: int) -> void:
 var frame_distance:=motion.length()
 var aim:=motion/frame_distance
 if mode!=STRIDE:
  begin_swing(root-motion,aim,mode==SETTLE)
  pivoted=false
 elif not pivoted and direction.dot(aim)<-.15:
  # A real reversal redirects the airborne foot from its current world pose.
  # The other foot remains on the ground throughout the pivot.
  begin_swing(root-motion,aim,true)
  pivoted=true
 var phase:=clampf((distance+frame_distance)/span,0.0,1.0)
 var moving:=1-support
 direction=aim
 distance+=frame_distance
 # Steering can adjust a swing early; the last part converges on one point.
 if phase<.80:
  swing_to=swing_to.move_toward(landing(root,span-distance,moving),frame_distance*1.25)
 feet[moving]=swing_from.lerp(swing_to,smoothstep(0.0,1.0,phase))
 var arc:=lerpf(27.0,10.0,clampf(swing_start_height/27.0,0.0,1.0))*pow(sin(PI*phase),1.6)
 heights[moving]=swing_start_height*(1.0-phase)+arc
 if heights[moving]>10.0:
  directions[moving]=move_toward(directions[moving],float(face),.5)
 if phase>=1.0:
  heights[moving]=0.0
  support=moving
  mode=REST

func settle(root: Vector2, face: int) -> void:
 var moving:=1-support
 if mode!=SETTLE:
  mode=SETTLE
  settlement=0.0
  swing_from=feet[moving]
  swing_start_height=heights[moving]
  var side:=signf(root.x-feet[support].x)
  if absf(feet[support].x-root.x)<8.0:
   side=float(face)
  swing_to=root+Vector2(26.0*side,4.0 if moving==0 else -4.0)
 settlement=minf(1.0,settlement+.17)
 var ease:=smoothstep(0.0,1.0,settlement)
 feet[moving]=swing_from.lerp(swing_to,ease)
 var arc:=7.0*pow(sin(PI*settlement),1.6)
 heights[moving]=swing_start_height*(1.0-ease)+arc
 if heights[moving]>7.0:
  directions[moving]=move_toward(directions[moving],float(face),.5)
 if settlement>=1.0:
  heights[moving]=0.0
  mode=REST
