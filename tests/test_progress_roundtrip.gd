extends SceneTree
const P=preload("res://world/harbor_progress.gd")
var count:=0
var failures:=0
func _initialize()->void:
 call_deferred("run")
func check(value:bool,message:String)->void:
 count+=1
 if not value:
  failures+=1
  printerr("FAIL: ",message)
func run()->void:
 var path:="user://saves/profile_roundtrip_%d.json"%Time.get_ticks_usec()
 var sample:=P.new("")
 var data:=sample.state.duplicate(true)
 for field in ["claimed","forge","pity","crest","shard","xpCurve"]:
  data.erase(field)
 data.clears.warehouse=1
 data.clears.watergate=1
 data.schema=1
 data.xp=P.Catalog.legacy_xp_floor(5)+17
 data.gold=321
 DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 var v1_path:=path+".v1"
 var legacy_raw:=JSON.stringify(data)
 var out:=FileAccess.open(v1_path,FileAccess.WRITE)
 out.store_string(legacy_raw)
 out.close()
 var older:=P.new(path,v1_path)
 check(not older.blocked and older.state.gold==321 and older.state.claimed.is_empty(),"old disk save migrates optional fields without losing gold")
 check(older.level()==5 and older.state.xp==P.Catalog.xp_floor(5)+floori(float(17)/46.0*P.Catalog.xp_to_next(5)) and FileAccess.get_file_as_string(v1_path)==legacy_raw,"XP migration preserves level and fractional progress without altering rollback file")
 check(P.new(path,v1_path).state.xp==older.state.xp,"second opening never multiplies migrated XP")
 check(older.job_status("port_lights")=="ready","valid prior clear immediately grants claim eligibility")
 check(older.claim_job("port_lights").begins_with("获得"),"one-time reward writes to real save")
 var reopened:=P.new(path)
 check(reopened.job_status("port_lights")=="claimed" and reopened.state.gold==385,"claimed flag and wallet survive disk reload together")
 reopened.claim_job("port_lights")
 check(reopened.state.gold==385,"reload does not enable duplicate reward")
 var newer:=reopened.state.duplicate(true)
 newer.cargo.astrolabe=2
 check(reopened.commit(newer),"new rare collectible accepted from run")
 var returning:=P.new(path)
 check(returning.state.cargo.astrolabe==2 and returning.sell_cargo()==876 and returning.state.gold==1261,"two rare drops sell at the visible inventory price")
 var weak:=returning.state.duplicate(true)
 weak.claimed["not_a_contract"]=true
 check(not returning.commit(weak) and P.new(path).state.gold==1261,"invalid quest state cannot overwrite a valid disk save")
 DirAccess.remove_absolute(path)
 DirAccess.remove_absolute(v1_path)
 print("PROGRESS SAVE ",count," checks, ",failures," failures")
 quit(1 if failures else 0)
