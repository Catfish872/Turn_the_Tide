extends SceneTree
const Guard=preload("res://scripts/content_save_guard.gd")
func _initialize()->void:
 var base := "user://guard-test-" + str(Time.get_ticks_usec())
 var saves := base.path_join("saves")
 var backup := base.path_join("backup")
 DirAccess.make_dir_recursive_absolute(saves)
 var original := saves.path_join("best_run.json")
 var temporary := original+".tmp"
 if not put(original,"42") or Guard.capture(backup,saves)!=OK:
  quit(1)
  return
 if not put(original,"25") or not put(temporary,"24") or Guard.restore(backup,saves)!=OK:
  quit(2)
  return
 if FileAccess.get_file_as_string(original)!="42" or FileAccess.file_exists(temporary):
  quit(3)
  return
 if not put(backup.path_join("best_run.json"),"corrupt") or not put(original,"15"):
  quit(4)
  return
 if Guard.restore(backup,saves)==OK or FileAccess.get_file_as_string(original)!="15":
  quit(5)
  return
 print("Save rollback and corruption checks passed")
 quit()
func put(path: String, body: String)->bool:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 if f==null:
  return false
 f.store_string(body)
 return true
