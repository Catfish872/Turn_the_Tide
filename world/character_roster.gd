extends RefCounted

const Progress=preload("res://world/harbor_progress.gd")
const KNIGHT_FILE:="iron_ridge_profile_v2.json"
const LAST_SLOT:=12
var folder:String
var profiles:Dictionary={}

func _init(save_folder:String="user://saves")->void:
 folder=save_folder
 var spear_path:=folder.path_join(Progress.SAVE_PATH.get_file())
 var spear_legacy:=folder.path_join(Progress.PREVIOUS_SAVE_PATH.get_file())
 var knight_path:=folder.path_join(KNIGHT_FILE)
 if FileAccess.file_exists(spear_path) or (not FileAccess.file_exists(spear_path+".deleted") and FileAccess.file_exists(spear_legacy)):
  profiles[1]=Progress.new(spear_path,spear_legacy,0)
 if FileAccess.file_exists(knight_path):
  profiles[2]=Progress.new(knight_path,"",1)
 for id in range(1,LAST_SLOT+1):
  if profiles.has(id):continue
  for career:int in Progress.CLASS_EQUIPMENT:
   var file:=extra_path(id,career)
   if FileAccess.file_exists(file):
    profiles[id]=Progress.new(file,"",career)
    break
 # Preserve the original first-launch entry. After deleting it, show the empty roster.
 if not profiles.has(1) and not FileAccess.file_exists(spear_path+".deleted"):
  profiles[1]=Progress.new(spear_path,"",0)

func extra_path(id:int,career:int)->String:
 return folder.path_join("character_%02d_%d.json"%[id,career])

func ids()->Array:
 var slots:=profiles.keys()
 slots.sort()
 return slots

func first_free(career:int)->int:
 var original:=1+career
 var path:=folder.path_join(Progress.SAVE_PATH.get_file() if career==0 else KNIGHT_FILE)
 if not profiles.has(original) and not FileAccess.file_exists(path+".deleted"):return original
 for id in range(1,LAST_SLOT+1):
  if not profiles.has(id):return id
 return 0

func create(career:int)->int:
 if not Progress.CLASS_EQUIPMENT.has(career):return 0
 var id:=first_free(career)
 if id==0:return 0
 var file:=extra_path(id,career)
 var original:=folder.path_join(Progress.SAVE_PATH.get_file() if career==0 else KNIGHT_FILE)
 if id==1+career and not FileAccess.file_exists(original+".deleted"):file=original
 var profile:=Progress.new(file,"",career)
 var initial:=profile.state.duplicate(true)
 if career!=0:
  var starter:=Progress.class_gear_key(career,0,0,"weapon")
  initial.owned=[starter]
  initial.gearCopies[starter]=1
  initial.equipped.weapon=starter
 if not profile.commit(initial):return 0
 profiles[id]=profile
 return id

func remove(id:int)->bool:
 if not profiles.has(id):return false
 var profile=profiles[id]
 # Keep a recoverable copy and remove the entry in one rename. The original
 # lancer marker also prevents loading the pre-v2 file after deletion.
 var retired:String=profile.path+".deleted"
 if profile.path.get_file().begins_with("character_"):
  retired+=".%d.%d"%[int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
 if not FileAccess.file_exists(profile.path):
  if profile.blocked or not profile.commit(profile.state.duplicate(true)):return false
 if FileAccess.file_exists(retired) or DirAccess.rename_absolute(profile.path,retired)!=OK:return false
 profiles.erase(id)
 return true
