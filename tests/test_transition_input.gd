extends SceneTree
const Level=preload("res://main.tscn")
const P=preload("res://world/harbor_progress.gd")
const UI=preload("res://world/harbor_menu.gd")
var failures:=0
var total:=0
func _initialize()->void:
 call_deferred("run")
func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)
func prepare_exit(s)->void:
 for enemy in s.mobs:
  enemy.hp=0
 s.transition=39
 s.exit_open=true
 s.hero.p=Vector2(s.EXIT_X+8,s.EXIT_Y)
 s.hero.snapshot()
func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 var path:="user://saves/gate_test_%d.json"%Time.get_ticks_usec()
 s.harbor=P.new(path)
 var save:Dictionary=s.harbor.state.duplicate(true)
 save.xp=P.Catalog.xp_floor(5)
 save.clears.warehouse=1
 save.clears.watergate=1
 assert(s.harbor.commit(save))
 s.start_adventure("salvage",1)
 prepare_exit(s)
 s.touch(1,Vector2(120,610),true)
 s.steer(Vector2(185,610))
 s.step(s.stick_now)
 check(s.exit_fade==1 and s.stick_id==-999,"fade starts and clears movement held at the gate")
 s.touch(2,UI.BAG_BUTTON.get_center(),true)
 s.touch(3,s.Pad.attack,true)
 check(not s.loot_overlay and s.buffer.is_empty(),"bag and actions cannot interrupt the fade")
 for i in 6: s.step(Vector2.ZERO)
 s.notification(NOTIFICATION_APPLICATION_PAUSED)
 s.notification(NOTIFICATION_APPLICATION_RESUMED)
 for i in range(s.EXIT_FADE_TICKS+5): s.step(s.stick_now)
 check(s.room==2 and s.exit_fade==0 and s.phase=="fight","one destination loads after simulated pause and resume")
 check(s.hero.p.x<300 and s.stick_id==-999,"old touch cannot move character in the destination")
 s.room=s.route_length()
 s.spawn_wave()
 prepare_exit(s)
 check(P.bag_place(s.loot_bag,"astrolabe"),"fixture cargo in bag")
 s.step(Vector2.RIGHT)
 for i in 6: s.step(Vector2.ZERO)
 s.notification(NOTIFICATION_APPLICATION_PAUSED)
 s.notification(NOTIFICATION_APPLICATION_RESUMED)
 for i in range(s.EXIT_FADE_TICKS+5): s.step(s.stick_now)
 var reopened:=P.new(path)
 check(s.phase=="journey_clear" and reopened.state.cargo.get("astrolabe",0)==1 and reopened.state.clears.get("salvage",0)==1,"final gate credits one durable settlement")
 s.confirm()
 s.confirm()
 check(P.new(path).state.cargo.get("astrolabe",0)==1,"repeated confirm cannot credit the same cargo")
 s.harbor_tab=1
 var wallet:int=s.harbor.state.gold
 var shown_price:int=P.CARGO.astrolabe.price
 var inv=UI.Inventory
 for point in [UI.TRADER_INVENTORY.get_center(),inv.grid_rect(0).get_center(),inv.SELL_ONE.get_center(),inv.SALE_CONFIRM.get_center()]:
  s.touch(5,point,true)
  s.touch(5,point,false)
 var sold:=P.new(path)
 check(sold.state.gold-wallet==shown_price and inv.state(s).notice.contains(str(shown_price)) and sold.state.cargo.is_empty(),"merchant inventory credits shown cargo price after confirming")
 s.touch(5,inv.SALE_CONFIRM.get_center(),true)
 check(P.new(path).state.gold==sold.state.gold,"repeating sale cannot pay again")
 s.queue_free()
 await process_frame
 DirAccess.remove_absolute(path)
 print("TRANSITION INPUT ",total," checks, ",failures," failures")
 quit(1 if failures else 0)
