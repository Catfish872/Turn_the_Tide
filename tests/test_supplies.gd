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
 assert(Supply.BOOK.hp1.amount==38 and Supply.BOOK.mp1.amount==33)
 assert(Supply.BOOK.hp2.amount==85 and Supply.BOOK.mp2.amount==62)
 assert(Supply.BOOK.hp3.amount==150 and Supply.BOOK.mp3.amount==94)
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
 assert(not Supply.auto_enabled(s.harbor.state.supplies,"hp"))
 assert(not Supply.auto_enabled(s.harbor.state.supplies,"mp"))
 var bad:Dictionary=Supply.defaults()
 bad.auto={"hp":"true"}
 assert(not Supply.valid(bad))
 bad.auto={"ward":true}
 assert(not Supply.valid(bad))
 s.supply_menu=true
 Supply.menu_touch(s,Supply.AUTO_HP.get_center())
 assert(Supply.auto_enabled(s.harbor.state.supplies,"hp") and not Supply.auto_enabled(s.harbor.state.supplies,"mp"))
 s.supply_menu=false
 s.mobs.clear()
 s.hitstop=0
 s.supply_cooldowns.clear()
 s.hero.max_hp=200
 s.max_mp=120
 s.hero.hp=50
 s.current_mp=1
 s.mana_timer=0
 s.step(Vector2.ZERO)
 assert(s.hero.hp==50 and s.current_mp==1,"exactly 25 percent or disabled does not use a potion")
 s.hero.hp=49
 s.step(Vector2.ZERO)
 assert(s.hero.hp==87 and s.current_mp==1 and s.harbor.state.supplies.items.hp1==2,"low HP consumes one bound medicine")
 s.hero.hp=49
 s.step(Vector2.ZERO)
 assert(s.hero.hp==49 and s.harbor.state.supplies.items.hp1==2,"automatic and manual use share cooldown")
 Supply.menu_touch(s,Supply.AUTO_MP.get_center())
 s.current_mp=30
 s.step(Vector2.ZERO)
 assert(s.current_mp==30,"MP at exactly one quarter remains unchanged")
 s.current_mp=29
 s.loot_overlay=true
 s.step(Vector2.ZERO)
 assert(s.current_mp==29,"no automatic consumption while looting")
 s.loot_overlay=false
 s.step(Vector2.ZERO)
 assert(s.current_mp==62 and s.harbor.state.supplies.items.mp1==1)
 var persisted=Profile.new(file,"")
 assert(Supply.auto_enabled(persisted.state.supplies,"hp") and Supply.auto_enabled(persisted.state.supplies,"mp"))
 assert(Supply.configure(s.harbor,2,"")=="已更新快捷栏")
 s.supply_cooldowns.clear()
 s.hero.hp=1
 Supply.auto_spend(s)
 assert(s.hero.hp==1 and s.harbor.state.supplies.items.hp1==2,"unbound medicine remains in inventory")
 s.hero.hp=0
 s.current_mp=0
 Supply.auto_spend(s)
 assert(s.hero.hp==0 and s.current_mp==0 and not Supply.spend(s,1),"dead characters cannot auto-use or manually use medicine")
 for i in 4:
  var r:=UI.quick_rect(i)
  assert(UI.quick_at(r.get_center())==i)
  for key in s.Pad:
   assert(not r.intersects(Rect2(s.Pad[key]-Vector2.ONE*s.PadR[key],Vector2.ONE*s.PadR[key]*2.0)))
 for key in Profile.ITEMS:
  var icon_id:String=Profile.ITEMS[key].get("art",key)
  assert(icon_id in Art.KEYS or icon_id in Art.NEW_KEYS,"Equipment has no generated icon: "+key)
 # Exercise both label states using the actual menu font and control rectangles.
 var auto_boxes:=[Supply.AUTO_HP,Supply.AUTO_MP]
 for i in range(auto_boxes.size()):
  var box:Rect2=auto_boxes[i]
  assert(Supply.POPUP.grow(-10).encloses(box) and not Supply.CLOSE.intersects(box))
  assert(box.end.y+6<=Supply.SLOTS_TOP)
  for enabled in [false,true]:
   var label:=Supply.auto_label("hp" if i==0 else "mp",enabled)
   assert(label.contains("25%") and label.ends_with("开" if enabled else "关"))
   assert(s.FontR.get_string_size(label,HORIZONTAL_ALIGNMENT_CENTER,-1,16).x<=box.size.x-32)
   assert(s.FontR.get_height(16)<=box.size.y-12)
 assert(not Supply.AUTO_HP.grow(5).intersects(Supply.AUTO_MP.grow(5)))
 s.hero.hp=20
 s.harbor.state.xp=Profile.Catalog.xp_floor(35)
 s.harbor.state.gold=500
 for index in 4:
  var potion:String=["hp2","mp2","hp3","mp3"][index]
  assert(Supply.buy(s.harbor,potion).begins_with("已购买"))
  assert(Supply.configure(s.harbor,index,potion)=="已更新快捷栏")
 for index in 4:
  s.supply_cooldowns.clear()
  s.hero.max_hp=400
  s.hero.hp=20
  s.max_mp=180
  s.current_mp=10
  assert(Supply.spend(s,index))
  assert(s.hero.hp==[105,20,170,20][index] and s.current_mp==[10,72,10,104][index],"tiered recovery matches actual battle amounts")
 assert(Supply.icon("hp1")!=null and Supply.icon("antidote")!=null)
 DirAccess.remove_absolute(file)
 s.free()
 print("PASS supply: persistence, tier, swap, 4 distinct controls, shared cooldown, potion and mana on real stage, equipment atlas coverage")
 quit()
