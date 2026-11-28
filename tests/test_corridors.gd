extends SceneTree
const L=preload("res://world/corridor_layout.gd")
const P=preload("res://world/harbor_progress.gd")
func _initialize()->void:
 var count:=0
 for key in ["hunt","rail","beacon","priory","citadel","rift","abyss","ordeal"]:
  var rows:=P.encounter(key,2,0,3)
  var registered:Dictionary={}
  for seed in 3:
   var variant:=L.variant(seed,2,3)
   var changed:=L.adjust(rows,variant)
   var key_string:=JSON.stringify(changed)
   assert(not registered.has(key_string))
   registered[key_string]=true
   assert(changed.size()==rows.size() and changed[0][0]==rows[0][0])
   assert(L.variant(seed,1,3)==0 and L.variant(seed,3,3)==0)
   count+=3
 print("CORRIDORS ",count," checks, 0 failures")
 quit()
