extends SceneTree
const Stage=preload("res://world/stage.gd")
const Profile=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/forged_ui.gd")
const Supply=preload("res://world/quick_supply.gd")
const Art=preload("res://world/gear_art.gd")

func _initialize()->void:
 call_deferred("run")

func run()->void:
 var file:="user://saves/supply_test.json"
 if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
 var p=Profile.new(file,"")
 assert(Supply.valid(Supply.defaults()))
 assert(not Supply.valid({"items":{"hp1":4},"slots":["hp1","hp1","",""]}))
 assert(Supply.configure(p,2,"hp2")=="等级不足")
 assert(Supply.buy(p,"hp1").begins_with("已购买"))
 assert(Supply.configure(p,2,"hp1")=="已更新快捷栏")
 var state_read=Profile.new(file,"")
 assert(state_read.state.supplies.slots==["","mp1","hp1",""])
 assert(state_read.state.supplies.items.hp1==4)
 var s=Stage.new()
 root.add_child(s)
 s.set_physics_process(false)
 s.harbor=state_read
 s.start_adventure("warehouse",44)
 assert(s.current_mp==s.max_mp)
 var hp_before:int=s.hero.hp
 assert(not Supply.spend(s,2))
 s.hero.hp-=50
 s.touch(4,UI.quick_rect(2).get_center(),true)
 assert(s.hero.hp==hp_before-12)
 assert(s.harbor.state.supplies.items.hp1==3)
 s.hero.hp-=11
 assert(not Supply.spend(s,2))
 assert(s.harbor.state.supplies.items.hp1==3)
 s.current_mp=0
 assert(not s.consume(s.hero,"launch",Vector2.ZERO))
 assert(s.hero.lift_cd==0)
 assert(Supply.spend(s,1))
 assert(s.current_mp==33)
 assert(s.consume(s.hero,"launch",Vector2.ZERO))
 assert(s.current_mp==28)
 for i in Supply.REGEN_TICKS:s.update_supply_clock()
 assert(s.current_mp==32)
 s.harbor.state.xp=Profile.Catalog.xp_floor(25)
 assert(Supply.buy(s.harbor,"ward").begins_with("已购买"))
 assert(Supply.buy(s.harbor,"antidote").begins_with("已购买"))
 assert(Supply.configure(s.harbor,0,"ward")=="已更新快捷栏")
 assert(Supply.configure(s.harbor,3,"antidote")=="已更新快捷栏")
 var before_ward:float=s.live_character_stats().physical_defense
 assert(Supply.spend(s,0))
 assert(is_equal_approx(float(s.live_character_stats().physical_defense),before_ward+14.0))
 assert(not Supply.spend(s,3))
 s.hero.apply_debuff("chill",90)
 assert(s.live_character_stats().move_speed<1.0)
 assert(Supply.spend(s,3))
 assert(is_equal_approx(float(s.live_character_stats().move_speed),1.0))
 assert(is_equal_approx(float(s.live_character_stats().physical_defense),before_ward+14.0))
 assert(s.harbor.state.supplies.items.ward==0 and s.harbor.state.supplies.items.antidote==0)
 for i in 4:
  var r:=UI.quick_rect(i)
  assert(UI.quick_at(r.get_center())==i)
  for key in s.Pad:
   assert(not r.intersects(Rect2(s.Pad[key]-Vector2.ONE*s.PadR[key],Vector2.ONE*s.PadR[key]*2.0)))
 for key in Profile.ITEMS:
  var icon_id:String=Profile.ITEMS[key].get("art",key)
  assert(icon_id in Art.KEYS or icon_id in Art.NEW_KEYS,"Equipment has no generated icon: "+key)
 assert(Supply.icon("hp1")!=null and Supply.icon("antidote")!=null)
 DirAccess.remove_absolute(file)
 s.free()
 print("PASS supply: persistence, tier, swap, 4 distinct controls, shared cooldown, potion and mana on real stage, equipment atlas coverage")
 quit()
