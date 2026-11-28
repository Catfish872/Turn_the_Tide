extends RefCounted
## Sprite templates and their visual timing, separate from input and cooldowns.
const PACKS := {
 "hero_recoil":[16,4], "thrust": [17, 4], "sweep": [17, 4], "air": [17, 4], "dodge": [17, 4], "run": [16, 4], "run_registered":[16,4],
 "thrust_fx": [6, 3], "sweep_fx": [6, 3], "heavy_fx": [6, 3],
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
 "pikeheavy":["sweep","heavy_fx",false],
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
static var frames := {}
static func load_packs() -> void:
 if not frames.is_empty():
  return
 for key: String in PACKS:
  var path := "res://assets/motion/%s.png" % key
  if not ResourceLoader.exists(path):
   continue
  var texture: Texture2D = load(path)
  var spec: Array = PACKS[key]
  var cell := Vector2(texture.get_width()/float(spec[1]),texture.get_height()/ceilf(float(spec[0])/spec[1]))
  var clip: Array[AtlasTexture] = []
  for i in spec[0]:
   var a:=AtlasTexture.new()
   a.atlas=texture
   a.region=Rect2(Vector2(i%int(spec[1]),floorf(float(i)/spec[1]))*cell,cell)
   a.filter_clip=true
   clip.append(a)
  frames[key]=clip

# Boot registration measured from the hero's packed run.cels: upward
# gaps caused by inconsistent source anchors are removed at playback.
const RUN_SOLE_Y: Array[int] = [0,0,0,0,0,8,15,11,0,0,0,0,0,0,18,17]

static func loop_index(phase: float) -> int:
 return mini(15, floori(fposmod(phase, 1.0)*16.0))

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

static func pose_index(move: String, age: int, onset: int, duration: int, total: int) -> int:

 if move=="rapid_thrust":
  var map: Array=[Vector2(0,0),Vector2(10,4),Vector2(17,10),Vector2(24,16),Vector2(41,22)]
  for i in range(1,map.size()):
   var right: Vector2=map[i]
   if age<=right.x:
    var left: Vector2=map[i-1]
    return roundi(lerpf(left.y,right.y,(age-left.x)/(right.x-left.x)))
  return 22
 var count:=23 if move in ["pikeair","pike_dive","sky_chase","tide_break","eddy_cast"] else 17
 var span:=total
 if move in ["pike1","pike2","pike3","pikeair"]:
  span=mini(total,link_tick(move,onset,duration,total)+1)
 elif move!="eddy_cast":
  span=mini(total,maxi(onset+duration+1,link_tick(move,onset,duration,total)+1))
 return sampled_frame(count,age,onset,duration,span)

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
