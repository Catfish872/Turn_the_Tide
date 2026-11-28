extends SceneTree

const Fight=preload("res://world/stage.gd")
const Knight=preload("res://world/knight_combat.gd")
const Fighter=preload("res://world/fighter.gd")
var errors:=0
var checks:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,message:String)->void:
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL: "+message)

func run()->void:
 var s:=Fight.new()
 root.add_child(s)
 s.set_process(false)
 s.set_physics_process(false)
 s.muted=true
 var old:Dictionary=s.spear_profile.state.duplicate(true)
 var best:=s.best_run
 s.confirm()
 check(s.phase=="select_character","title opens character selection")
 s.touch(-1,s.CharacterSelect.NEW_CARD.get_center(),true)
 check(s.phase=="create_character" and s.selected_class==1,"creation selects second class")
 s.touch(-1,s.CharacterSelect.TRIAL.get_center(),true)
 check(s.phase=="fight" and s.trial_session and s.harbor.path=="" and s.using_knight(),"trial is in-memory and uses chosen class")
 check(Knight.SLOTS.size()==s.Pad.size()-3,"eight active skill slots; attack, jump and defense separate")
 check(Knight.run_pose(Knight.RUN_LEAD)==0 and Knight.run_pose(Knight.RUN_LEAD+Knight.RUN_PERIOD)==0,"run cycle wraps from first contact to same contact")
 check(Knight.run_pose(Knight.RUN_LEAD+Knight.RUN_PERIOD*.51)==4,"opposite leg starts the second half of the stride")
 for key in Knight.SLOTS:
  s.start_run()
  s.mobs.clear()
  check(s.action_unlocked(key) and s.consume(s.hero,key,Vector2.RIGHT),"unlocked and playable slot "+key)
  check(s.hero.move==Knight.SLOTS[key][0] and s.hero.knight_gather,"unique action and passive bound to next attack skill "+key)
 s.start_run()
 s.mobs.clear()
 check(s.consume(s.hero,"dodge",Vector2.RIGHT),"guard begins")
 var hp:=s.hero.hp
 s.hurt_hero(40,-1,false)
 check(s.hero.hp>hp-22 and s.hero.hp<hp and s.hero.move=="knight_guard","front guard mitigates and stays active")
 check(s.consume(s.hero,"dodge",Vector2.ZERO) and s.hero.move=="knight_counter" and s.hero.knight_ready,"optional counter gives no damage gain/passive charge")
 s.spawn_mob("raider",s.hero.p+Vector2(242,60),600)
 s.spawn_mob("raider",s.hero.p+Vector2(242,67),600)
 s.spawn_mob("raider",s.hero.p+Vector2(279,0),600)
 s.spawn_mob("raider",s.hero.p+Vector2(-70,0),600)
 s.hero.age=8
 check(not s.hero.live(),"counter has no live arc ahead of the strike")
 s.hero.age=9
 check(s.hero.live(),"counter wave starts on the registered impact frame")
 s.apply_attack(s.hero)
 check(s.mobs[0].hp<s.mobs[0].max_hp,"counter damages new outer front/depth range")
 check(s.mobs[1].hp==s.mobs[1].max_hp and s.mobs[2].hp==s.mobs[2].max_hp and s.mobs[3].hp==s.mobs[3].max_hp,"outside lateral, forward and rear boundaries are not hit")
 check(s.hero.attack_row()[7]==12 and s.hero.knight_ready,"counter base damage and charge are preserved")
 s.start_run()
 s.mobs.clear()
 check(s.consume(s.hero,"dodge",Vector2.RIGHT),"second guard begins")
 s.hurt_hero(40,1,false)
 check(s.hero.move=="hurt","back hit bypasses guard")
 s.start_run()
 s.mobs.clear()
 s.spawn_mob("guard",s.hero.p+Vector2(127,12),1000)
 var enemy:Fighter=s.mobs[0]
 enemy.start("guard")
 enemy.age=35
 check(enemy.super_armor(),"test enemy is armored")
 check(s.consume(s.hero,"launch",Vector2.RIGHT),"opening push-launch")
 s.hero.age=18
 s.apply_attack(s.hero)
 check(enemy.move=="" and enemy.knight_pull>0 and enemy.z>0,"passive interrupts armor; main move launches once armor window is canceled")
 check(not s.hero.knight_ready and not s.hero.knight_gather and s.hero.knight_charge>0,"one charge consumed")
 var pulse_count:=s.fx.filter(func(row):return row.kind=="knight_pull").size()
 s.apply_attack(s.hero)
 check(s.fx.filter(func(row):return row.kind=="knight_pull").size()==pulse_count,"one pulse across active ticks")
 s.start_run()
 s.mobs.clear()
 s.spawn_mob("warden",s.hero.p+Vector2(145,0),20000)
 var boss:Fighter=s.mobs[0]
 boss.start("boss")
 boss.age=42
 check(s.consume(s.hero,"launch",Vector2.RIGHT),"boss check uses same opening")
 s.hero.age=18
 s.apply_attack(s.hero)
 check(boss.move=="" and boss.super_armor() and boss.knight_pull==0 and boss.z==0,"passive interrupts boss without pulling, breaking or launching")
 s.start_run()
 s.mobs.clear()
 s.consume(s.hero,"eddy",Vector2.RIGHT)
 s.hero.age=19
 s.apply_attack(s.hero)
 check(float(s.fx[-1].rx)>220.0,"existing gather widens on passive")
 s.finish_run()
 s.confirm()
 check(s.phase=="create_character" and s.selected_class==1 and not s.trial_session,"trial completion returns to the same card")
 check(s.harbor==s.spear_profile and s.spear_profile.state==old and s.best_run==best,"trial leaves active profile and times unchanged")
 s.start_character_trial()
 s._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(s.phase=="create_character" and not s.trial_session,"Android Back returns to creation")
 s.enter_selected_character()
 check(s.phase=="harbor" and s.using_knight() and s.has_knight_profile(),"female class saved and enters harbor")
 var starter:=str(s.harbor.state.equipped.get("weapon",""))
 check(not starter.is_empty() and s.harbor.can_wear(starter) and not s.harbor.can_wear("dock_spear"),"class uses greatsword and not spear")
 check(s.harbor.state!=old and s.spear_profile.state==old,"independent progress")
 var reloaded:=Fight.new()
 root.add_child(reloaded)
 reloaded.set_process(false)
 reloaded.set_physics_process(false)
 check(reloaded.has_knight_profile() and reloaded.knight_profile.state.equipped.get("weapon","")==starter,"creation survives restart")
 reloaded.free()
 s.free()
 print("KNIGHT_TRIAL %s (%d checks)"%["PASS" if errors==0 else "FAIL",checks])
 quit(1 if errors else 0)
