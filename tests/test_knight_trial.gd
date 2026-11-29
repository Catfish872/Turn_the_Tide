extends SceneTree

const Fight=preload("res://world/stage.gd")
const Knight=preload("res://world/knight_combat.gd")
const Choreography=preload("res://world/knight_motion.gd")
const Fighter=preload("res://world/fighter.gd")
class DrawProbe:
 var render_fraction:=1.0
 var tick:=0
 var knight_camera_offset:=Vector2(3,-2)
 var origin:=Vector2.ZERO
 var scale:=Vector2.ONE
 var sprite_origin:=Vector2.ZERO
 var sprite_scale:=Vector2.ONE
 func draw_set_transform(at:Vector2, _angle:float=0.0, size:Vector2=Vector2.ONE)->void:
  origin=at
  scale=size
 func draw_texture_rect(_texture:Texture2D, _rect:Rect2, _tile:bool, _light:Color)->void:
  sprite_origin=origin
  sprite_scale=scale
 func draw_polyline(_points:PackedVector2Array, _color:Color, _width:float, _smooth:bool)->void:
  pass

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
 var old:Dictionary=s.roster.profiles[1].state.duplicate(true)
 var best:=s.best_run
 s.confirm()
 check(s.phase=="select_character","title opens character selection")
 s.touch(-1,s.CharacterSelect.NEW_CARD.get_center(),true)
 check(s.phase=="create_character" and s.selected_class==1,"creation selects second class")
 s.touch(-1,s.CharacterSelect.TRIAL.get_center(),true)
 check(s.phase=="fight" and s.trial_session and s.harbor.path=="" and s.using_knight(),"trial is in-memory and uses chosen class")
 check(s.hero.max_hp==210 and s.hero.hp==210 and s.max_mp==115 and s.current_mp==115,"knight trial starts with actual class resources")
 check(Knight.SLOTS.size()==s.Pad.size()-3,"eight active skill slots; attack, jump and defense separate")
 check(Knight.run_pose(Knight.RUN_LEAD)==0 and Knight.run_pose(Knight.RUN_LEAD+Knight.RUN_PERIOD)==0,"run cycle wraps from first contact to same contact")
 check(Knight.run_pose(Knight.RUN_LEAD+Knight.RUN_PERIOD*.51)==4,"opposite leg starts the second half of the stride")
 var probe:=DrawProbe.new()
 s.hero.p=Vector2(410,510)
 s.hero.face=1
 s.hero.snapshot()
 check(Choreography.draw(probe,s.hero,Color.WHITE) and probe.sprite_scale.is_equal_approx(Vector2(.94,.94)),"combat idle uses the matched knight sprite scale")
 check(probe.sprite_origin==s.hero.p+probe.knight_camera_offset and probe.origin==probe.knight_camera_offset,"idle anchors at the feet and restores the camera transform")
 s.hero.p=Vector2(410,570)
 s.hero.face=-1
 s.hero.z=45
 s.hero.snapshot()
 var near_scale:=.94+(570.0-510.0)*.00094
 check(Choreography.draw(probe,s.hero,Color.WHITE) and probe.sprite_scale.is_equal_approx(Vector2(-near_scale,near_scale)),"mirrored airborne pose keeps depth scaling and aspect ratio")
 check(probe.sprite_origin==s.hero.p-Vector2(0,45)+probe.knight_camera_offset,"rescaling preserves the airborne foot anchor")
 for key in Knight.SLOTS:
  s.start_run()
  s.mobs.clear()
  check(s.action_unlocked(key) and s.consume(s.hero,key,Vector2.RIGHT),"unlocked and playable slot "+key)
  check(s.hero.move==Knight.SLOTS[key][0] and s.hero.knight_gather,"unique action and passive bound to next attack skill "+key)
 # Prioritize a real defensive input over any earlier buffered attack.
 for key in ["","attack","eddy","ult"]:
  s.start_run()
  s.mobs.clear()
  if not key.is_empty():check(s.consume(s.hero,key,Vector2.RIGHT),"start action to cancel "+key)
  var prior_move:=s.hero.move
  s.hero.age=5
  s.queue_action("launch")
  s.queue_action("dodge")
  s.step(Vector2.ZERO)
  check(s.hero.move=="knight_guard" and not s.hero.live(),"guard immediately replaces "+prior_move)
  check(not s.hero.knight_gather and s.hero.dodge_cd>0,"cancel removes the interrupted hit, starts defense cooldown")
  check(not s.consume(s.hero,"dodge",Vector2.ZERO),"guard cannot refresh before cooldown")
 s.start_run()
 s.mobs.clear()
 s.hero.z=40.0
 check(s.consume(s.hero,"attack",Vector2.RIGHT) and s.hero.move=="knight_air","air attack starts")
 check(s.consume(s.hero,"dodge",Vector2.ZERO) and s.hero.z==40.0,"air attack can cancel without resetting physics")
 s.start_run()
 s.mobs.clear()
 s.hero.lock=4
 check(not s.consume(s.hero,"dodge",Vector2.ZERO),"an attack cancel cannot escape existing hitstun")
 s.start_run()
 s.mobs.clear()
 var reference_hp:=s.hero.hp
 s.hurt_hero(40,-1,false)
 var unblocked_damage:=reference_hp-s.hero.hp
 s.start_run()
 s.mobs.clear()
 check(s.consume(s.hero,"dodge",Vector2.RIGHT),"guard begins")
 check(Knight.GUARD_ACTIVE==22+roundi(0.5*60*s.COMBAT_SPEED_PERCENT/100.0),"guard adds half a real-time second")
 for tick in range(Knight.GUARD_ACTIVE-1):s.advance(s.hero)
 check(s.hero.age==Knight.GUARD_ACTIVE-1 and Choreography.cursor(s.hero,1.0,s.tick)==["guard",2],"guard remains visibly braced at the last active tick")
 var hp:=s.hero.hp
 s.hurt_hero(40,-1,false)
 check(hp-s.hero.hp==maxi(1,roundi(unblocked_damage*.12)) and s.hero.move=="knight_counter","last active tick blocks 88 percent and auto-counters")
 check(s.hero.super_armor() and s.hero.knight_ready and s.hero.dodge_cd>0,"counter has armor but grants no passive charge or cooldown refund")
 s.spawn_mob("raider",s.hero.p+Vector2(293,74),600)
 s.spawn_mob("raider",s.hero.p+Vector2(293,79),600)
 s.spawn_mob("raider",s.hero.p+Vector2(314,0),600)
 s.spawn_mob("raider",s.hero.p+Vector2(-70,0),600)
 s.hero.age=1
 check(not s.hero.live(),"counter has no live arc ahead of the strike")
 s.hero.age=2
 check(s.hero.live() and Choreography.cursor(s.hero,1.0,s.tick)==["counter",3],"counter wave and painted impact agree at frame two")
 var expected_counter_damage:=s.player_stat_damage(s.hero,s.mobs[0],32.0*s.journey_attack,"physical")
 s.apply_attack(s.hero)
 check(s.mobs[0].max_hp-s.mobs[0].hp==expected_counter_damage and s.mobs[0].z>0.0 and s.mobs[0].vz>0.0,"counter hits and launches at outer front/depth range")
 check(s.mobs[1].hp==s.mobs[1].max_hp and s.mobs[2].hp==s.mobs[2].max_hp and s.mobs[3].hp==s.mobs[3].max_hp,"outside lateral, forward and rear boundaries are not hit")
 check(s.hero.attack_row()[7]==32 and s.hero.knight_ready,"counter base damage increases without consuming the passive")
 s.hurt_hero(21,1,true)
 check(s.hero.move=="knight_counter" and s.hero.age==2,"incoming pressure does not interrupt or restart the armored counter")
 s.start_run()
 s.mobs.clear()
 var swing:Array=Fighter.Action.enemy
 var hp_without_guard:=s.hero.hp
 s.hurt_hero(int(swing[7]),-1,false)
 var per_hit:=hp_without_guard-s.hero.hp
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(480,512)
 for side in [-1,1]:
  s.spawn_mob("raider",s.hero.p+Vector2(44*side,0),900)
  var attacker:Fighter=s.mobs[-1]
  attacker.face=-side
  attacker.start("enemy")
  attacker.age=int(swing[0])-1
 s.queue_action("dodge")
 var full_hp:=s.hero.hp
 s.step(Vector2.ZERO)
 var reduced:=maxi(1,roundi(float(per_hit)*Knight.GUARD_DAMAGE_TAKEN))
 check(full_hp-s.hero.hp==2*reduced and s.hero.move=="knight_counter","simultaneous attacks from opposite directions are both reduced")
 check(s.fx.filter(func(item):return item.kind=="knight_parry").size()==1,"simultaneous hits produce only one counter")
 check(s.hero.knight_guard_ticks==Knight.GUARD_ACTIVE,"counter does not refresh or consume the timer")
 s.mobs.clear()
 for i in range(Knight.GUARD_ACTIVE-1):s.advance(s.hero)
 check(s.hero.knight_guard_ticks==1 and s.hero.move!="knight_counter","guard persists after the counter animation ends")
 var prior:=s.hero.hp
 s.hurt_hero(int(swing[7]),-1,false)
 check(prior-s.hero.hp==reduced and s.hero.move!="knight_counter","last active tick reduces damage without a second counter")
 s.advance(s.hero)
 prior=s.hero.hp
 s.hurt_hero(int(swing[7]),-1,false)
 check(prior-s.hero.hp==per_hit and s.hero.move=="hurt","normal damage immediately returns when the original timer expires")
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(480,512)
 s.spawn_mob("guard",s.hero.p+Vector2(-95,0),2000)
 s.mobs[0].face=1
 s.mobs[0].start("guard")
 s.mobs[0].age=37
 s.queue_action("dodge")
 s.step(Vector2.RIGHT)
 check(s.hero.move=="knight_guard" and s.hero.face==-1,"guard input anticipates a real swing from behind despite opposite movement input")
 for i in 36:s.step(Vector2.ZERO)
 var incoming:=s.trace.filter(func(row):return row.event=="hit" and row.target==s.hero.id)
 var ripostes:=s.trace.filter(func(row):return row.event=="hit" and row.move=="knight_counter")
 check(not incoming.is_empty() and ripostes.size()==1 and ripostes[0].tick-incoming[0].tick<=5,"one input turns and auto-counters a real swing within five combat ticks including guard hitstop")
 s.start_run()
 s.mobs.clear()
 s.spawn_mob("warden",s.hero.p+Vector2(150,0),4000)
 var riposte_boss:Fighter=s.mobs[0]
 var poise_before:=riposte_boss.poise
 check(s.consume(s.hero,"dodge",Vector2.RIGHT),"guard prepares boss riposte")
 s.hurt_hero(30,-1,true)
 s.hero.age=2
 s.apply_attack(s.hero)
 check(poise_before-riposte_boss.poise==16 and riposte_boss.z==0 and riposte_boss.super_armor(),"riposte chips sixteen break points without launching an unbroken boss")
 s.apply_attack(s.hero)
 check(poise_before-riposte_boss.poise==16,"counter can only damage the same boss once")
 s.start_run()
 s.mobs.clear()
 s.consume(s.hero,"dodge",Vector2.RIGHT)
 s.hurt_hero(24,-1,false,0,"physical","",true)
 check(s.hero.move=="hurt","environmental hazard does not trigger directional guard")
 s.start_run()
 s.mobs.clear()
 s.consume(s.hero,"dodge",Vector2.RIGHT)
 for i in Knight.GUARD_ACTIVE:s.advance(s.hero)
 s.hurt_hero(25,-1,false)
 check(s.hero.move=="hurt","expired timing window cannot auto-counter")
 s.start_run()
 s.mobs.clear()
 s.consume(s.hero,"dodge",Vector2.RIGHT)
 s.bolts.append({"p":s.hero.p+Vector2(-33,0),"face":1,"life":120})
 s.step(Vector2.ZERO)
 check(s.hero.move=="knight_counter" and s.hero.face==-1 and s.bolts.is_empty(),"projectile triggers a response in its incoming direction")
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(480,465)
 s.spawn_mob("raider",s.hero.p+Vector2(175,137),3000)
 s.spawn_mob("raider",s.hero.p+Vector2(175,145),3000)
 check(s.consume(s.hero,"lift",Vector2.RIGHT),"sweep starts")
 s.hero.knight_gather=false
 s.hero.age=int(s.hero.attack_row()[0])
 s.apply_attack(s.hero)
 check(s.mobs[0].hp<s.mobs[0].max_hp and s.mobs[1].hp==s.mobs[1].max_hp,"sweep hits wider depth without going beyond 144")
 for chain in [["eddy",4,90,22],["break",3,113,28],["ult",5,241,23]]:
  s.start_run()
  s.mobs.clear()
  s.hero.p=Vector2(460,512)
  s.spawn_mob("raider",Vector2(610,500),60000)
  s.spawn_mob("crusher",Vector2(648,540),60000)
  for e in s.mobs:e.wait=900
  s.hero.knight_ready=false
  s.hero.knight_charge=400
  s.queue_action(chain[0])
  s.step(Vector2.RIGHT)
  var move:String=s.hero.move
  check(move==Knight.SLOTS[chain[0]][0],"one press opens "+move)
  var base:=0
  var arm_span:Vector2i=Knight.ARMOR[move]
  var frames:Array=Choreography.CHOREOGRAPHY[move]
  check(frames.size()>=16 and frames.all(func(frame):return Choreography.frame(frame[1],frame[2])!=null),"registered whole-body poses load for each major move "+move)
  for row in Knight.CHAINS[move]:
   var previous:=s.hero.age
   s.hero.age=int(row[0])
   var pose:=Choreography.cursor(s.hero,1.0,s.tick)
   check(frames.any(func(frame):return frame[0]==row[0] and [frame[1],frame[2]]==pose),"visible motion key lands at exact hit tick "+move)
   s.hero.age=previous
  for row in Knight.CHAINS[move]:base+=int(row[7])
  var poise:=0
  for amount in Knight.CHAIN_POISE[move]:poise+=int(amount)
  check(base==chain[2] and poise==chain[3],"tuned total base damage with unchanged boss break credit "+move)
  check(arm_span.y-arm_span.x>=55,"armored from opening through finishing hit "+move)
  s.held_attack_key=true
  for i in 160:s.step(Vector2.ZERO)
  s.held_attack_key=false
  for e in s.mobs:
   var landed:Array=s.trace.filter(func(row):return row.move==move and row.event=="hit" and row.target==e.id)
   check(landed.size()==chain[1],"one cast hits each target once per stage "+move)
   var seen:={}
   for row in landed:seen[row.pulse]=true
   check(seen.size()==chain[1],"all distinct pulses finish even with basic attack held "+move)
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
 # Both careers lock the only reachable enemy even while moving the other way.
 for cast in ["knight_drive","tide_dash","pikeheavy","eddy_cast"]:
  s.start_run()
  s.mobs.clear()
  s.hero.p=Vector2(600,520)
  var mark:=s.spawn_mob("raider",Vector2(429,545),9000)
  mark.wait=900
  s.begin_player(cast,Vector2(0.83,-0.53))
  check(s.hero.aim_id==mark.id and s.hero.face==-1,"one reachable enemy takes priority over opposing joystick "+cast)
  var before:=s.hero.p
  for i in 25:s.step(Vector2(.83,-.53))
  check(s.hero.face==-1,"sustained joystick does not override locked facing "+cast)
  check(s.hero.p.y>=before.y+8,"approach corrects lane toward the locked opponent "+cast)
  if cast=="knight_drive":check(s.hero.p.x<before.x-55,"heavy shoulder closes a real gap")
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(590,520)
 var near_west:=s.spawn_mob("raider",Vector2(450,516),9000)
 var near_east:=s.spawn_mob("raider",Vector2(740,520),9000)
 check(s.select_target("knight_drive",Vector2.RIGHT)==near_east and s.select_target("knight_drive",Vector2.LEFT)==near_west,"stick is a preference between similarly reachable enemies")
 near_east.p.y=685
 check(s.select_target("knight_drive",Vector2.RIGHT)==near_west,"off-lane enemy does not steal lock")
 near_west.hp=0
 s.begin_player("knight_drive",Vector2.RIGHT)
 check(s.hero.aim_id==-1 and s.hero.face==1,"empty-air skill respects the stick")
 for spec in [["knight_drop",18],["knight_break",62],["knight_fold",73],["knight_drive",13]]:
  s.start_run()
  s.mobs.clear()
  s.hero.p=Vector2(460,512)
  var leaper:=s.spawn_mob("raider",Vector2(612,512),10000)
  var heavy:=s.spawn_mob("warden",Vector2(646,514),10000)
  leaper.wait=900
  heavy.wait=900
  s.hero.start(spec[0])
  s.hero.age=spec[1]
  check(s.hero.live() and s.hero.super_armor(),"launching hit has proper armor "+spec[0])
  s.apply_attack(s.hero)
  check(leaper.vz>180.0 and leaper.z>=1.0 and heavy.z==0.0,"ordinary enemy lifts; unbroken boss stays down "+spec[0])
  s.hero.start("knight_pursuit")
  check(s.select_target("knight_pursuit",Vector2.ZERO)==leaper,"pursuit favors the launched target "+spec[0])
 s.start_run()
 s.mobs.clear()
 s.hero.p=Vector2(460,512)
 var falling:=s.spawn_mob("raider",Vector2(610,512),10000)
 falling.z=65.0
 s.hero.start("knight_break")
 s.hero.age=62
 s.apply_attack(s.hero)
 check(falling.vz<0.0 and falling.knight_bounce>0.0,"airborne enemy is slammed before bounce")
 for i in 12:s.advance(falling)
 check(falling.z>0.0 and falling.vz>0.0 and falling.knight_bounce==0.0,"first ground contact bounces exactly once")
 # Use the real chained input path instead of setting the finisher and pursuit ages.
 for pair in [["skill","knight_drop"],["break","knight_break"]]:
  s.start_run()
  s.mobs.clear()
  s.hero.p=Vector2(460,512)
  var victim:=s.spawn_mob("raider",Vector2(670,536),12000)
  victim.wait=900
  s.queue_action(pair[0])
  var opened:=false
  var sent_chase:=false
  for i in 195:
   s.step(Vector2(-0.6,-0.5))
   if not sent_chase and victim.vz>180.0 and s.hero.move==pair[1]:
    opened=true
    s.queue_action("chase")
    sent_chase=true
  var landed:=s.trace.any(func(row):return row.move=="knight_pursuit" and row.event=="hit" and row.target==victim.id and row.target_height>4.0)
  check(opened and landed,"real buffered pursuit reaches a rebounding target despite opposing stick "+pair[1])
 s.finish_run()
 s.confirm()
 check(s.phase=="create_character" and s.selected_class==1 and not s.trial_session,"trial completion returns to the same card")
 check(s.harbor==s.roster.profiles[1] and s.roster.profiles[1].state==old and s.best_run==best,"trial leaves active profile and times unchanged")
 s.start_character_trial()
 s._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(s.phase=="create_character" and not s.trial_session,"Android Back returns to creation")
 s.enter_selected_character()
 check(s.phase=="harbor" and s.using_knight() and s.roster.profiles.has(2),"female class saved and enters harbor")
 var starter:=str(s.harbor.state.equipped.get("weapon",""))
 check(not starter.is_empty() and s.harbor.can_wear(starter) and not s.harbor.can_wear("dock_spear"),"class uses greatsword and not spear")
 check(s.harbor.state!=old and s.roster.profiles[1].state==old,"independent progress")
 var reloaded:=Fight.new()
 root.add_child(reloaded)
 reloaded.set_process(false)
 reloaded.set_physics_process(false)
 check(reloaded.roster.profiles.has(2) and reloaded.roster.profiles[2].state.equipped.get("weapon","")==starter,"creation survives restart")
 var roster_ui=s.CharacterSelect
 var changed:Dictionary=s.harbor.state.duplicate(true)
 changed.gold=990
 changed.xp=700
 check(s.harbor.commit(changed),"original knight gains progress before duplicate")
 var original_knife:=s.harbor.path
 var original_hash:=FileAccess.get_sha256(original_knife)
 s.leave_harbor()
 s.touch(-1,roster_ui.NEW_CARD.get_center(),true)
 check(s.phase=="create_character" and s.selected_class==1,"existing class can open creation again")
 s.touch(-1,roster_ui.PRIMARY.get_center(),true)
 var second_knight:=s.active_save
 var extra_path:String=s.harbor.path
 check(s.phase=="harbor" and second_knight!=2 and s.harbor.class_id==1 and s.harbor.state.gold==110 and s.harbor.level()==1,"same class opens an independent level-one slot")
 check(FileAccess.get_sha256(original_knife)==original_hash and s.roster.profiles[2].state.gold==990,"duplicate creation does not write original")
 s.leave_harbor()
 s.touch(-1,roster_ui.DELETE.get_center(),true)
 s.touch(-1,roster_ui.PRIMARY.get_center(),true)
 check(s.pending_delete==second_knight and FileAccess.file_exists(extra_path) and s.phase=="select_character","deletion dialog blocks controls behind it")
 s.touch(-1,roster_ui.CANCEL_DELETE.get_center(),true)
 check(s.pending_delete==0 and FileAccess.file_exists(extra_path),"cancel keeps save")
 s.touch(-1,roster_ui.DELETE.get_center(),true)
 s.touch(-1,roster_ui.CONFIRM_DELETE.get_center(),true)
 check(not s.roster.profiles.has(second_knight) and not FileAccess.file_exists(extra_path),"confirm removes only selected slot")
 check(FileAccess.get_sha256(original_knife)==original_hash and s.roster.profiles.has(1),"both original slots remain")
 var disk=s.CharacterRoster.new()
 check(not disk.profiles.has(second_knight) and disk.profiles[2].state.gold==990,"deletion and untouched progress survive restart")
 var test_path:="user://roster-isolation-%d"%Time.get_ticks_usec()
 var isolated=s.CharacterRoster.new(test_path)
 var legacy=isolated.profiles[1]
 var old_disk:Dictionary=legacy.state.duplicate(true)
 old_disk.schema=1
 old_disk.erase("xpCurve")
 check(DirAccess.make_dir_recursive_absolute(test_path)==OK,"legacy fixture folder")
 var saved:=FileAccess.open(test_path.path_join(s.Harbor.PREVIOUS_SAVE_PATH.get_file()),FileAccess.WRITE)
 saved.store_string(JSON.stringify(old_disk))
 saved.close()
 isolated=s.CharacterRoster.new(test_path)
 check(FileAccess.file_exists(isolated.profiles[1].path),"legacy profile migrates before deletion")
 check(isolated.remove(1) and s.CharacterRoster.new(test_path).ids().is_empty(),"deleted original cannot resurrect from the old format")
 for i in range(s.CharacterRoster.LAST_SLOT):check(isolated.create(i%2)>0,"each profile slot can be filled")
 check(isolated.create(1)==0 and s.CharacterRoster.new(test_path).ids().size()==s.CharacterRoster.LAST_SLOT,"full roster preserves every save after reload")
 s.roster=isolated
 s.show_roster()
 s.touch(-1,roster_ui.NEXT.get_center(),true)
 check(s.selection_page==1 and s.selected_save==isolated.ids()[3],"next page selects its first save")
 s.touch(-1,roster_ui.save_card(2).get_center(),true)
 check(s.selected_save==isolated.ids()[5],"visible card maps to stable save ID")
 s.touch(-1,roster_ui.PREVIOUS.get_center(),true)
 check(s.selection_page==0 and s.selected_save==isolated.ids()[0],"previous page returns to first three cards")
 reloaded.free()
 s.free()
 print("KNIGHT_TRIAL %s (%d checks)"%["PASS" if errors==0 else "FAIL",checks])
 quit(1 if errors else 0)
