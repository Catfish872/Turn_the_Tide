extends RefCounted
## Sprite templates and their visual timing, separate from input and cooldowns.
const PACKS := {
 "hero_recoil":[16,4], "thrust": [17, 4], "braced_sweep":[21,4], "sweep": [17, 4], "air": [17, 4], "dodge": [17, 4], "run": [16, 4], "run_registered":[16,4], "run_polearm":[48,6], "run_polearm_entry":[4,4], "ground_sweep":[21,4],
 "thrust_fx": [6, 3], "sweep_fx": [6, 3], "heavy_fx": [6, 3],
 "bramble_run":[16,4], "bramble_bite":[21,4], "abyss_lance":[21,4], "frost_dive":[22,4], "stone_walk":[16,4], "stone_stoop":[21,4], "chapel_cast":[22,4],
 "sentry_walk":[16,4], "crusher_walk":[16,4], "sentry_attack":[16,4], "crusher_attack":[16,4],
 "raider_walk":[16,4], "guard_walk":[16,4], "warden_walk":[16,4],
 "raider_attack":[16,4], "guard_attack":[16,4], "warden_attack":[16,4],
 "rapid_thrust":[23,4], "air_jab":[23,4], "plunge":[23,4],
 "rush_fx":[3,3], "eddy":[23,4], "ritual":[23,4], "eddy_body":[23,4], "skills":[12,4],
}
# [pose template, effect template, reverse arc in the vertical plane]
const MOVES := {
 "rapid_thrust":["rapid_thrust","thrust_fx",false],
 "pike1":["thrust","thrust_fx",false],
 "pike2":["sweep","sweep_fx",true],
 "pike3":["sweep","heavy_fx",false],
 "spear_lift":["sweep","sweep_fx",false],
 "pikeheavy":["ground_sweep","heavy_fx",false],
 "pikeair":["air_jab","sweep_fx",false],
 "pike_dive":["plunge","heavy_fx",true],
 "pike_ult":["sweep","heavy_fx",false],
 "tide_dash":["thrust","rush_fx",false],
 "sky_chase":["air_jab","thrust_fx",false],
 "tide_break":["plunge","heavy_fx",false],
 "eddy_cast":["eddy_body","eddy",false],
 "ritual_cast":["sweep","ritual",false],
}
const FX_END := 12
const REGIONAL_PACKS:={8:["bramble_run","bramble_bite"],10:["frost_dive","stone_walk","stone_stoop"],11:["chapel_cast"],13:["abyss_lance"]}
static var frames:Dictionary={}
static var core_preloaded:=false
static var missing:Dictionary={}

static func load_pack(key:String)->void:
 if frames.has(key) or missing.has(key) or not PACKS.has(key):
  return
 var ext:="webp" if key in ["run_polearm","run_polearm_entry","ground_sweep"] else "png"
 var path:="res://assets/motion/%s.%s"%[key,ext]
 if not ResourceLoader.exists(path):
  missing[key]=true
  return
 var texture:Texture2D=load(path)
 if texture==null:
  missing[key]=true
  return
 var spec:Array=PACKS[key]
 var cell:=Vector2(texture.get_width()/float(spec[1]),texture.get_height()/ceilf(float(spec[0])/spec[1]))
 var clip:Array[AtlasTexture]=[]
 for i in spec[0]:
  var a:=AtlasTexture.new()
  a.atlas=texture
  a.region=Rect2(Vector2(i%int(spec[1]),floorf(float(i)/spec[1]))*cell,cell)
  a.filter_clip=true
  clip.append(a)
 frames[key]=clip

static func load_packs()->void:
 if core_preloaded: return
 core_preloaded=true
 for key:String in PACKS:
  if key not in ["run","run_registered","braced_sweep","bramble_run","bramble_bite","frost_dive","abyss_lance","stone_walk","stone_stoop","chapel_cast"]:
   load_pack(key)

static func warm_region(region:int)->void:
 var keep:Array=REGIONAL_PACKS.get(region,[])
 for keys in REGIONAL_PACKS.values():
  for key in keys:
   if key in keep: load_pack(key)
   else: frames.erase(key)

# Boot registration measured from the hero's packed run.cels: upward
# gaps caused by inconsistent source anchors are removed at playback.
const RUN_SOLE_Y: Array[int] = [0,0,0,0,0,8,15,11,0,0,0,0,0,0,18,17]

static func loop_index(phase: float) -> int:
 return mini(15, floori(fposmod(phase, 1.0)*16.0))

# Full-body stance registration. Distances are in the sprite's pre-perspective
# units; spent ground travel, not frame time, advances these exposures.
const RUN_ENTRY_DISTANCE := 21.0
const RUN_ART_SCALE := Vector2(208.0/256.0*.89,208.0/256.0)
# Extra canvas space protects the real-length trailing blade and the rising
# blade at startup. Subtracting it from the draw rect preserves the old root.
const RUN_ART_PADDING := Vector2(128.0,64.0)
const RUN_ART_RECT := Rect2((Vector2(-190.0,-239.0)-RUN_ART_PADDING)*RUN_ART_SCALE,(Vector2(416.0,256.0)+RUN_ART_PADDING)*RUN_ART_SCALE)
const RUN_HALF := 136.0
const RUN_PERIOD := 300.0
const RUN_NOMINAL_SCALE := 1.09
# Plant portions are measured on the painted sole, not distributed uniformly.
# Lift and flight portions smoothly bridge to the opposite heel strike.
const RUN_SITES := [
 0.000,6.990,13.980,20.970,27.960,34.950,41.940,46.415,50.890,55.365,59.840,63.590,
 67.340,71.090,74.840,80.900,86.960,93.015,99.070,105.035,111.000,117.000,123.000,129.500,
 136.000,143.200,150.400,157.600,164.800,172.005,179.210,182.865,186.520,190.185,193.850,205.420,
 216.990,226.075,235.160,244.245,253.330,259.665,266.000,272.000,278.000,283.500,289.000,294.500
]
static func hero_run_phase(distance:float) -> float:
 # Perspective affects drawing only. Re-scaling accumulated travel on a
 # depth change would reverse or skip cels on long diagonal runs.
 return fposmod(distance/RUN_NOMINAL_SCALE,RUN_PERIOD)

static func hero_run_index(phase: float) -> int:
 var local:=fposmod(phase,RUN_PERIOD)
 for i in range(RUN_SITES.size()-1):
  if local<(RUN_SITES[i]+RUN_SITES[i+1])*.5:
   return i
 return RUN_SITES.size()-1

static func hero_run_has_support(phase: float) -> bool:
 # The original intervals without a planted sole are in travel units rather
 # than frame indices, so adding samples cannot move a footfall.
 return not ((phase>=105.035 and phase<129.5) or phase>=259.665)

static func hero_run_pivot(phase: float, index: int) -> float:
 # Keep head, grip and shaft on the same whole-cel correction as the boot.
 if not hero_run_has_support(phase):
  return 0.0
 return clampf(RUN_SITES[index]-phase,-4.0,4.0)

static func walk_sole_offset(key: String, index: int) -> float:
 return float(RUN_SOLE_Y[index])*208.0/256.0 if key=="run" else 0.0

const ENEMY_WALK_MARKS={
 "raider_walk":[118,118,118,157,157,156,156,122,121,127,131,140,145,140,135,123],
 "guard_walk":[112,112,112,162,162,162,161,122,122,123,123,150,151,151,150,112],
 "warden_walk":[145,145,145,145,145,143,141,138,136,136,136,137,137,139,141,143],
 "sentry_walk":[144,139,134,128,123,126,129,132,135,133,130,128,125,130,135,139],
 "crusher_walk":[146,145,144,143,141,141,140,140,139,139,140,141,141,143,144,145],
}

static func walk_anchor_x(key: String,index: int) -> float:
 if not ENEMY_WALK_MARKS.has(key):
  return 0.0
 return 121.0-float(ENEMY_WALK_MARKS[key][index])*318.0/320.0

static var outline_loaded:=false
static var outline_frames: Dictionary={}
static func armor_contours(key: String,index: int) -> Array:
 if not outline_loaded:
  outline_loaded=true
  var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/armor_contours.json"))
  if raw is Dictionary:
   for k in raw:
    var poses: Array=[]
    for pose in raw[k]:
     var paths: Array[PackedVector2Array]=[]
     for strip in pose:
      var path:=PackedVector2Array()
      for i in range(0,strip.size(),2):
       path.append(Vector2(float(strip[i]),float(strip[i+1])))
      paths.append(path)
     poses.append(paths)
    outline_frames[k]=poses
 var poses_for_key: Array=outline_frames.get(key,[])
 if index<0 or index>=poses_for_key.size():
  return []
 return poses_for_key[index]

static func clip_frame(key: String,index: int) -> Texture2D:
 if not frames.has(key):load_pack(key)
 return frames[key][clampi(index,0,frames[key].size()-1)] if frames.has(key) else null

static func sampled_frame(count: int,age: int,onset: int,duration: int,total: int) -> int:
 if duration<=0:
  return clampi(floori(float(age)*count/maxi(1,total)),0,count-1)
 var startup_frames:=mini(onset,floori(count*.46))
 var active_frames:=mini(duration,maxi(1,floori(count*.28)))
 var recovery_ticks:=maxi(1,total-onset-duration)
 var recovery_frames:=count-startup_frames-active_frames
 if recovery_frames>recovery_ticks:
  var next:=mini(onset-startup_frames,recovery_frames-recovery_ticks)
  startup_frames+=next
  recovery_frames-=next
 if recovery_frames>recovery_ticks:
  var next:=mini(duration-active_frames,recovery_frames-recovery_ticks)
  active_frames+=next
  recovery_frames-=next
 if age<onset:
  return clampi(floori(float(age)*startup_frames/maxi(1,onset)),0,count-1)
 if age<onset+duration:
  return clampi(startup_frames+floori(float(age-onset)*active_frames/maxi(1,duration)),0,count-1)
 return clampi(startup_frames+active_frames+floori(float(age-onset-duration)*recovery_frames/recovery_ticks),0,count-1)

static func link_tick(move: String,onset: int,duration: int,total: int) -> int:
 match move:
  "pike1": return 19
  "pike2": return 22
  "pike3": return 29
  "pikeair": return 25
  "sky_chase": return 31
  "tide_break": return 43
 return maxi(onset+duration-1,total-7)

# Blade silhouette leads the effect, then the final stance settles before
# control returns. The contacts are keyed to the exact existing damage ticks.
const POSE_BEATS := {
 "pike1":[Vector2i(0,0),Vector2i(8,8),Vector2i(13,11),Vector2i(18,16)],
 "pike2":[Vector2i(0,0),Vector2i(6,6),Vector2i(9,9),Vector2i(14,12),Vector2i(21,16)],
 "pike3":[Vector2i(0,0),Vector2i(9,6),Vector2i(13,10),Vector2i(20,13),Vector2i(27,16)],
 "spear_lift":[Vector2i(0,0),Vector2i(9,7),Vector2i(12,10),Vector2i(19,13),Vector2i(29,16)],
 "pikeheavy":[Vector2i(0,0),Vector2i(5,2),Vector2i(9,4),Vector2i(12,7),Vector2i(14,9),Vector2i(16,12),Vector2i(22,14),Vector2i(29,17),Vector2i(44,20)],
 "rapid_thrust":[Vector2i(0,0),Vector2i(10,4),Vector2i(17,10),Vector2i(24,17),Vector2i(32,20),Vector2i(40,22)],
 "pike_dive":[Vector2i(0,0),Vector2i(10,6),Vector2i(14,10),Vector2i(23,15),Vector2i(36,22)],
 "tide_break":[Vector2i(0,0),Vector2i(14,7),Vector2i(20,11),Vector2i(28,15),Vector2i(42,22)],
}

static func pose_index(move: String, age: int, onset: int, duration: int, total: int) -> int:
 if POSE_BEATS.has(move):
  var beats: Array=POSE_BEATS[move]
  for i in range(1,beats.size()):
   var right: Vector2i=beats[i]
   if age<=right.x:
    var left: Vector2i=beats[i-1]
    return floori(lerpf(left.y,right.y,clampf(float(age-left.x)/float(right.x-left.x),0.0,1.0))+.0001)
  return beats[-1].y
 var count:=23 if move in ["pikeair","sky_chase","eddy_cast"] else 17
 var span:=total
 if move=="pikeair":
  span=mini(total,link_tick(move,onset,duration,total)+1)
 elif move!="eddy_cast":
  span=mini(total,maxi(onset+duration+1,link_tick(move,onset,duration,total)+1))
 return sampled_frame(count,age,onset,duration,span)

# Continuous support transfer around an impact; used only for the artwork.
# Horizontal weight shift and upper-body arc are tuned per attack, never a ghost.
const BODY_POSES := {
 "pike1":Vector2(6,.035), "pike2":Vector2(6,-.047), "pike3":Vector2(10,-.082),
 "spear_lift":Vector2(7,-.130), "pikeair":Vector2(5,.032),
 "pikeheavy":Vector2(2,.012), "pike_dive":Vector2(7,.115),
 "tide_break":Vector2(9,.118), "rapid_thrust":Vector2(9,.041),
 "tide_dash":Vector2(8,.048), "sky_chase":Vector2(7,-.072),
}

static func support_transfer(age: float,onset: float,wind: float,through: float,finish: float)->float:
 if age<onset-3.0:
  return -.57*smoothstep(maxf(0.0,onset-wind),onset-3.0,age)
 if age<onset+2.0:
  return lerpf(-.57,1.0,smoothstep(onset-3.0,onset+2.0,age))
 return 1.0-smoothstep(onset+through,finish,age)

static func body_pose(move: String,age: float,onset: int,active: int,total: int)->Vector2:
 var limits: Vector2=BODY_POSES.get(move,Vector2.ZERO)
 if limits==Vector2.ZERO:
  return limits
 if move=="rapid_thrust":
  var t:=0.0
  for i in 3:
   var at:=10.0+float(i)*7.0
   var swing:=support_transfer(age,at,5.0,2.0,at+5.0)
   if age>=at-5.0 and age<at+5.0:
    t+=swing*(.62+.19*i)
  return limits*clampf(t,-.68,1.0)
 return limits*support_transfer(age,float(onset),minf(float(onset),13.0),minf(4.0,float(active)),minf(total-1.0,onset+active+8.0))

static func field_frame(kind: String, age: int) -> int:
 # Absolute increasing phase order. Pulse damage never resets a visual.
 var anchors: Array=([Vector2(0,0),Vector2(13,4),Vector2(34,8),Vector2(55,12),Vector2(77,18),Vector2(95,22)] if kind=="eddy"
  else [Vector2(0,0),Vector2(32,8),Vector2(53,10),Vector2(74,12),Vector2(95,15),Vector2(119,18),Vector2(152,22)])
 for i in range(1,anchors.size()):
  var right: Vector2=anchors[i]
  if age<=right.x:
   var left: Vector2=anchors[i-1]
   return clampi(roundi(lerpf(left.y,right.y,(age-left.x)/(right.x-left.x))),0,22)
 return 22

static func reach_scale(age: int, onset: int, duration: int) -> float:
 return lerpf(.78,1.0,clampf(float(age-onset+1)/maxi(1,mini(4,duration)),0,1))

## One directional anticipation, extension, then return; never a repeating shake.
static func accent(move: String,age: int,onset: int,active: int) -> float:
 var t:=float(age-onset)
 if t<0:
  return -.81*smoothstep(-12.0,-2.0,t)*(1.0-smoothstep(-2.0,0.0,t))
 return (1.0-smoothstep(0.0,float(active+8),t))

static func chapel_cast_pose(age:float)->int:
 const T:=[0.0,10.0,19.0,30.0,38.0,48.0,57.0,68.0]
 for i in range(T.size()-1):
  if age<T[i+1]:
   return i*3+floori(3.0*inverse_lerp(T[i],T[i+1],maxf(0.0,age)))
 return 21

static func stone_stoop_pose(age:float)->int:
 const T:=[0.0,5.0,13.0,22.0,28.0,38.0,49.0,60.0]
 const K:=[0,3,6,8,11,14,17,20]
 for i in range(T.size()-1):
  if age<T[i+1]:
   return floori(lerpf(float(K[i]),float(K[i+1]),inverse_lerp(T[i],T[i+1],maxf(0.0,age))))
 return 20

static func frost_dive_pose(age:float)->int:
 const T:=[0.0,8.0,14.0,27.0,37.0,42.0,55.0,74.0]
 for i in range(T.size()-1):
  if age<T[i+1]:
   return i*3+floori(3.0*inverse_lerp(T[i],T[i+1],maxf(0.0,age)))
 return 21

static func abyss_lance_pose(age: float)->int:
 # 11 is the committed contact cel. The last cel is the standing silhouette.
 if age<42.0:
  return clampi(floori(age*11.0/42.0),0,10)
 if age<49.0:
  return 11+floori((age-42.0)*3.0/7.0)
 return mini(20,14+floori((age-49.0)*6.0/35.0))
