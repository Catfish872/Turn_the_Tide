extends SceneTree
const Level=preload("res://main.tscn")
const Motion=preload("res://world/solo_motion.gd")
const Fighter=preload("res://world/fighter.gd")
var count:=0
var failures:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,label:String)->void:
 count+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)

func exercise(s,face:int)->void:
 s.start_run()
 s.mobs.clear()
 var foe=s.add_mob("raider",Vector2(605,428),200)
 foe.wait=9000
 foe.lock=9000
 s.hero.face=face
 s.hero.p=Vector2(220 if face==1 else 1060,512)
 s.hero.snapshot()
 var seen:Dictionary={}
 var wraps:=0
 var previous:=-1.0
 var last_origin:=Vector2.ZERO
 var biggest_reverse:=0.0
 for frame in 124:
  s.step(Vector2(face,0))
  var travel:float=s.hero.visual_run_distance(1.0)
  if travel<Motion.RUN_ENTRY_DISTANCE:continue
  var phase:=Motion.hero_run_phase(travel-Motion.RUN_ENTRY_DISTANCE)
  var index:=Motion.hero_run_index(phase)
  var origin:Vector2=s.hero.p+Vector2(Motion.hero_run_pivot(phase,index)*Motion.RUN_NOMINAL_SCALE*face,0)
  if previous>=0.0:
   biggest_reverse=maxf(biggest_reverse,float(face)*(last_origin.x-origin.x))
   if phase<previous:wraps+=1
  previous=phase
  last_origin=origin
  seen[index]=true
 check(seen.size()>=40 and wraps>=2,"at least forty distinct exposures across two full-speed loops in facing %d"%face)
 check(biggest_reverse<.001,"no backward visual-root jump through seam in facing %d"%face)
 check(is_equal_approx(s.hero.locomotion.x,366.0*face),"ground speed stays unchanged in facing %d"%face)
 for frame in 10:s.step(Vector2.ZERO)
 check(s.hero.locomotion==Vector2.ZERO and s.hero.visual_run_distance(1.0)==0.0,"release resets pose origin")
 s.step(Vector2(face,0))
 check(s.hero.visual_run_distance(1.0)<Motion.RUN_ENTRY_DISTANCE,"restart uses the entry cels before the cyclic strip")

func diagonal_after_long_travel(s,depth:int)->void:
 s.start_run()
 s.mobs.clear()
 var foe=s.add_mob("raider",Vector2(1100,520),200)
 foe.wait=9000
 foe.lock=9000
 s.hero.p=Vector2(220,438 if depth==1 else 576)
 s.hero.gait_travel=30000.0
 s.hero.run_distance_origin=500.0
 s.hero.walk_weight=1.0
 s.hero.snapshot()
 var start_y:float=s.hero.p.y
 var okay:=true
 for frame in 42:
  var was:float=s.hero.visual_run_distance(1.0)
  s.step(Vector2(1.0,depth).normalized())
  var now:float=s.hero.visual_run_distance(1.0)
  var a:=Motion.hero_run_phase(was-Motion.RUN_ENTRY_DISTANCE)
  var b:=Motion.hero_run_phase(now-Motion.RUN_ENTRY_DISTANCE)
  var advance:=fposmod(b-a,Motion.RUN_PERIOD)
  var expected:float=(now-was)/Motion.RUN_NOMINAL_SCALE
  okay=okay and absf(expected-advance)<.001 and advance<6.0
 check(okay and float(depth)*(s.hero.p.y-start_y)>60.0,"far/near diagonal advances every visual exposure monotonically after extended travel")

func run()->void:
 Motion.load_packs()
 var cells:Dictionary={}
 var content:Dictionary={}
 var atlas_image:Image=null
 var clean:=true
 for i in 48:
  var tex:=Motion.clip_frame("run_polearm",i) as AtlasTexture
  if tex==null:continue
  cells[tex.region.position]=true
  if atlas_image==null:atlas_image=tex.atlas.get_image()
  if atlas_image==null:continue
  var cel:=atlas_image.get_region(Rect2i(tex.region))
  content[hash(cel.get_data())]=true
  var silhouette:=cel.get_used_rect()
  clean=clean and silhouette.size.y>190 and silhouette.position.x>0 and silhouette.end.x<cel.get_width()
 check(cells.size()==48,"48 full-body run atlas regions loaded")
 check(content.size()==48 and clean,"48 distinct uncut complete silhouettes, including both borders of the spear")
 var registration:=Motion.RUN_ART_RECT.position+Motion.RUN_ART_PADDING*Motion.RUN_ART_SCALE
 check(registration.is_equal_approx(Vector2(-190.0,-239.0)*Motion.RUN_ART_SCALE),"new blade padding leaves every existing body and foot at its prior projection")
 var entry:Dictionary={}
 var entry_inside:=true
 for i in 4:
  var tex:=Motion.clip_frame("run_polearm_entry",i) as AtlasTexture
  if tex==null:continue
  entry[tex.region.position]=true
  var image:=tex.atlas.get_image()
  if image==null:
   entry_inside=false
   continue
  var bounds:=image.get_region(Rect2i(tex.region)).get_used_rect()
  entry_inside=entry_inside and bounds.position.x>5 and bounds.position.y>5 and bounds.end.x<int(tex.region.size.x)-5
 check(entry.size()==4 and entry_inside,"4 intact grip changes with uncropped blade clearance")
 var exact:=true
 for i in 48:
  var phase:float=Motion.RUN_SITES[i]
  exact=exact and Motion.hero_run_index(phase)==i and Motion.hero_run_pivot(phase,i)==0.0
 check(exact,"all cel registrations select exact their own exposure")
 var max_site_gap:=Motion.RUN_PERIOD-float(Motion.RUN_SITES[-1])
 for i in range(1,Motion.RUN_SITES.size()):
  max_site_gap=maxf(max_site_gap,float(Motion.RUN_SITES[i])-float(Motion.RUN_SITES[i-1]))
 check(max_site_gap<12.0,"no prolonged hold between the denser exposures")
 check(Motion.RUN_SITES[24]==Motion.RUN_HALF and Motion.RUN_ENTRY_DISTANCE==21.0,
  "the opposite footfall and startup still occur at their original travel distances")
 var pre:=Motion.RUN_PERIOD-.0001
 var end:=Motion.hero_run_phase(Motion.RUN_PERIOD*Motion.RUN_NOMINAL_SCALE)
 check(Motion.hero_run_index(pre)==47 and Motion.hero_run_index(end)==0,"both ends cross exactly once into the next lead plant")
 check(Motion.hero_run_pivot(pre,47)==0.0 and Motion.hero_run_pivot(end,0)==0.0,"loop boundary returns to the same body registration")
 var maximum_drift:=0.0
 for point in range(ceilf(Motion.RUN_PERIOD*20.0)):
  var phase:=float(point)/20.0
  var index:=Motion.hero_run_index(phase)
  if not Motion.hero_run_has_support(phase):continue
  var drift:float=phase-Motion.RUN_SITES[index]+Motion.hero_run_pivot(phase,index)
  maximum_drift=maxf(maximum_drift,absf(drift))
 check(maximum_drift<3.0,"distance sampling stays close to measured support-sole registration")
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 exercise(s,1)
 exercise(s,-1)
 diagonal_after_long_travel(s,1)
 diagonal_after_long_travel(s,-1)
 check(Motion.MOVES.pikeheavy[0]=="ground_sweep","sweep art unchanged")
 check(Fighter.Action.pikeheavy[0]==16 and Motion.pose_index("pikeheavy",16,16,12,49)==12,"sweep impact remains on authored pose")
 check(Motion.pose_index("pikeheavy",44,16,12,49)==20,"sweep recovery stays on authored pose")
 check(Motion.clip_frame("ground_sweep",20)!=null,"sweep recovery present")
 check(not Motion.armor_contours("ground_sweep",12).is_empty(),"armor outline stays attached")
 print("FULL_BODY_MOTION ",count," checks; ",failures," failures; worst support sampling residual=",maximum_drift)
 s.queue_free()
 await process_frame
 quit(1 if failures else 0)
