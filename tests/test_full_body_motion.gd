extends SceneTree
const Motion=preload("res://world/solo_motion.gd")
const Fighter=preload("res://world/fighter.gd")
func _initialize()->void:
 assert(is_equal_approx(Motion.HERO_STRIDE_PX,218.0))
 assert(Motion.hero_run_index(.0)==0)
 assert(Motion.hero_run_index(.5)==12)
 assert(Motion.hero_run_index(1.0)==0)
 assert(Motion.hero_run_index(2.0)==0)
 assert(Motion.hero_run_index(.999)==23)
 assert(Motion.grounded_entry_index(0.0)==0)
 assert(Motion.grounded_entry_index(.67)==4)
 var positions:Dictionary={}
 for i in 24:
  var cell:=Motion.clip_frame("run_stride",i)
  assert(cell!=null)
  positions[cell.get("region").position]=true
 assert(positions.size()==24)
 assert(Motion.clip_frame("run_entry",4)!=null)
 assert(Motion.MOVES.pikeheavy[0]=="ground_sweep")
 assert(Fighter.Action.pikeheavy[0]==16 and Motion.pose_index("pikeheavy",16,16,12,49)==12)
 assert(Motion.pose_index("pikeheavy",44,16,12,49)==20)
 assert(Motion.clip_frame("ground_sweep",20)!=null)
 assert(not Motion.armor_contours("ground_sweep",12).is_empty())
 print("FULL_BODY_MOTION: 24 unique run cels, two support phases, stop/start entry, synchronized sweep and armor outline PASS")
 quit(0)
