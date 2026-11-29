extends SceneTree
const Stats=preload("res://world/character_stats.gd")
const Fighter=preload("res://world/fighter.gd")
const Progress=preload("res://world/harbor_progress.gd")
const Scene=preload("res://main.tscn")
var checks:=0
var failures:Array[String]=[]
var s
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures.append(label);printerr("FAIL: ",label)
func modified(changes:Dictionary)->Dictionary:
 return Stats.apply_buffs(Stats.snapshot(null),[{"id":"test","ticks":999,"stats":changes}])
func test_sheet()->void:
 var base:=Stats.snapshot(null)
 check(Stats.FIELDS.size()==43,"43 ordered visible fields")
 var keys:Dictionary={}
 for row in Stats.FIELDS:
  check(not keys.has(row[0]) and base.has(row[0]),"unique computed field "+str(row[0]))
  keys[row[0]]=true
  var formatted:=Stats.format_value(row[0],float(base[row[0]]))
  check(not formatted.contains("%g") and not formatted.is_empty(),"valid formatted field "+str(row[0]))
 check(base.max_hp==200 and base.max_mp==120 and base.mp_regen==4,"base resource contract")
 check(Stats.damage(base,{},100)==100 and Stats.incoming(base,100)==100,"neutral combat unchanged")
 var naked_knight:=Stats.snapshot(null,[],1)
 var knight_profile=Progress.new("","",1)
 var knight_sheet:=Stats.snapshot(knight_profile)
 check(naked_knight==knight_sheet and knight_sheet.max_hp==210 and knight_sheet.max_mp==115,"knight base sheet is identical in no-gear preview and adventure")
 check([knight_sheet.strength,knight_sheet.intelligence,knight_sheet.vitality,knight_sheet.spirit]==[12.0,8.0,15.0,8.0],"knight four attributes differ from lancer")
 check(roundi(knight_sheet.physical_attack)==103 and roundi(knight_sheet.magical_attack)==95 and knight_sheet.independent_attack==103,"knight three attack stats use distinct class baseline")
 check(knight_sheet.physical_defense==4 and knight_sheet.magical_defense==2 and Stats.incoming(knight_sheet,100,"physical")==96,"base defense is used in actual damage")
 knight_profile.state.equipped.coat="watch_coat"
 var armored_knight:=Stats.snapshot(knight_profile)
 check(armored_knight.max_hp>210 and armored_knight.max_mp==115 and armored_knight.physical_defense>4,"equipment builds on the class base rather than replacing it")
 var strength:=modified({"strength":25.0})
 var intellect:=modified({"intelligence":25.0})
 check(Stats.damage(strength,{},100)>100 and Stats.damage(strength,{},100,"magical")==100,"strength binds physical damage")
 check(Stats.damage(intellect,{},100,"magical")>100 and Stats.damage(intellect,{},100)==100,"intelligence binds magic damage")
 check(modified({"vitality":10.0}).max_hp==220 and modified({"spirit":10.0}).max_mp==140,"body/spirit bind capacities")
 check(Stats.damage(modified({"independent_attack":50.0}),{"physical_defense":9999},20,"fixed")==30,"independent damage ignores ordinary armor")
 check(Stats.damage(base,{},100,"physical","",true)==150,"critical multiplier")
 check(Stats.incoming(modified({"physical_defense":100.0}),100)==50,"physical defense binds damage")
 check(Stats.incoming(modified({"magical_defense":100.0}),100,"magical")==50,"magical defense binds damage")
 check(Stats.incoming(modified({"anti_magic":200.0}),100,"magical")==50,"anti magic binds magical protection")
 for element in Stats.ELEMENTS:
  var amplified:=modified({element+"_attack":20.0})
  var resistant:=modified({element+"_resist":20.0})
  check(Stats.damage(amplified,{},100,"physical",element)==120,"element attack "+element)
  check(Stats.incoming(resistant,100,"physical",element)==80,"element resistance "+element)
 var profile=Progress.new("")
 profile.state.owned=["dock_spear","watch_coat"]
 profile.state.equipped={"weapon":"dock_spear","coat":"watch_coat"}
 var saved:=JSON.stringify(profile.state)
 var equipped:=Stats.snapshot(profile)
 check(equipped.physical_attack>=118 and equipped.max_hp>=224,"blue white baseline progression retained")
 check(saved==JSON.stringify(profile.state),"sheet never writes save")
 for id in Progress.ITEMS:
  check(not Stats.item_affix_lines(id,Progress.ITEMS[id]).is_empty(),"named equipment has visible affixes "+str(id))
func test_buffs()->void:
 var fighter=Fighter.new(0,"hero",Vector2.ZERO,200)
 fighter.combat_stats=Stats.snapshot(null)
 fighter.add_stat_buff("strength_tonic",{"strength":50.0},3)
 check(fighter.current_stats().physical_attack==120,"temporary strength recalculates visible attack")
 fighter.tick_stat_effects();fighter.tick_stat_effects()
 check(fighter.current_stats().physical_attack==120,"buff remains through full duration")
 fighter.tick_stat_effects()
 check(fighter.current_stats().physical_attack==100,"expiry restores live number")
 var held_snapshot:Dictionary=fighter.current_stats()
 fighter.apply_debuff("chill",120)
 check(held_snapshot.has("poise") and held_snapshot.move_speed==1.0,"buff cache invalidation preserves caller snapshots")
 check(fighter.current_stats().move_speed<1.0 and fighter.current_stats().attack_speed<1.0,"chill changes live speed fields")
 fighter.clear_debuffs()
 check(fighter.current_stats().move_speed==1.0,"cleanse restores base fields")
 fighter.apply_debuff("poison",180,3)
 for i in 60:fighter.tick_stat_effects()
 check(fighter.hp==197,"poison periodic damage occurs")
 fighter.clear_debuffs()
 fighter.add_stat_buff("resist",{"status_resist":0.25,"bleed_resist":0.25},999)
 fighter.apply_debuff("bleed",180,3)
 check(fighter.timed_buffs[-1].ticks==90,"general and selected resistance reduce status duration")
 fighter.clear_debuffs()
 check(fighter.timed_buffs.size()==1 and fighter.timed_buffs[0].id=="resist","cleanse preserves beneficial potion")
 fighter.hp=150
 fighter.add_stat_buff("regen",{"hp_regen":2.0},120)
 for i in 60:fighter.tick_stat_effects()
 check(fighter.hp>=151,"HP regeneration affects health")
func test_live()->void:
 s=Scene.instantiate();root.add_child(s)
 s.set_physics_process(false);s.set_process(false)
 s.start_run();s.mobs.clear()
 s.hero.add_stat_buff("guard_tonic",{"physical_defense":100.0},5)
 s.hurt_hero(100,1,false)
 check(s.hero.hp==150 and s.live_character_stats().physical_defense==100,"guard potion panel and damage use same live value")
 for i in 5:s.hero.tick_stat_effects()
 check(s.live_character_stats().physical_defense==0,"guard potion expiry is live")
 var lengths:Array=[]
 for rate in [0.75,1.0,1.50]:
  s.start_run();s.mobs.clear();s.trace.clear()
  var target:Fighter=s.add_mob("raider",Vector2(572,512),9999)
  target.lock=9999;target.wait=9999
  s.hero.add_stat_buff("speed",{"attack_speed":rate-1.0},999)
  s.begin_player("rapid_thrust",Vector2.ZERO)
  var elapsed:=0
  while s.hero.move!="" and elapsed<220:
   s.step(Vector2.ZERO);elapsed+=1
  lengths.append(elapsed)
  check(9999-target.hp==92,"all three rapid hits resolve once at speed "+str(rate))
 check(lengths[0]>lengths[1] and lengths[1]>lengths[2],"attack speed changes action length without dropping hits")
 s.start_run();s.mobs.clear()
 var target:Fighter=s.add_mob("raider",Vector2(572,512),9999)
 s.hero.add_stat_buff("damage",{"physical_crit":1.0,"lifesteal":0.2},999)
 s.hero.hp=100
 var damage:int=s.player_stat_damage(s.hero,target,100)
 s.after_stat_hit(target,damage)
 check(damage==150 and s.hero.hp==130,"critical chance and lifesteal reach real hit processing")
 s.hero.stat_cache.clear();s.hero.combat_stats=modified({"cooldown_reduction":0.5})
 s.hero.skill_cd=20
 for i in 5:s.advance(s.hero)
 check(s.hero.skill_cd==10,"cooldown reduction advances real cooldown")
 s.hero.timed_buffs.clear();s.hero.stat_cache.clear();s.hero.combat_stats=Stats.snapshot(null)
 s.hero.combat_stats._traits={"tide_cut":2}
 s.hero.affix_hits=0
 var before:=target.hp
 s.after_stat_hit(target,10);s.after_stat_hit(target,10)
 check(before-target.hp==8,"fun affix triggers independent fixed hit")
 # Movement, casting and jump all read the same live panel values.
 s.start_run();s.mobs.clear()
 s.move_input(s.hero,Vector2.RIGHT,Vector2(300,200),9999.0,true)
 var normal_step:float=s.hero.p.x-285.0
 s.start_run();s.hero.add_stat_buff("move",{"move_speed":0.5},999)
 s.move_input(s.hero,Vector2.RIGHT,Vector2(300,200),9999.0,true)
 check(s.hero.p.x-285.0>normal_step*1.45,"movement speed changes actual displacement")
 s.start_run();s.hero.z=1;s.hero.vz=400;s.advance(s.hero)
 var normal_jump:float=s.hero.vz
 s.start_run();s.hero.add_stat_buff("jump",{"jump_power":0.5},999)
 s.hero.z=1;s.hero.vz=400;s.advance(s.hero)
 check(s.hero.vz>normal_jump,"jump field changes actual launch velocity")
 var casts:Array=[]
 for bonus in [0.0,0.5]:
  s.start_run();s.mobs.clear()
  var far:Fighter=s.add_mob("raider",Vector2(1100,512),9999)
  far.wait=9999;far.lock=9999
  s.hero.add_stat_buff("cast",{"cast_speed":bonus},999)
  s.begin_player("ritual_cast",Vector2.ZERO)
  var frames:=0
  while s.fields.is_empty() and frames<80:s.step(Vector2.ZERO);frames+=1
  casts.append(frames)
 check(casts[1]<casts[0],"casting speed advances actual field release")
 s.start_run();s.mobs.clear()
 s.hero.add_stat_buff("poise",{"poise":20.0},999)
 s.hurt_hero(10,1,false)
 check(s.hero.hp==190 and s.hero.move.is_empty(),"poise avoids small-hit stagger while retaining damage")
 s.start_run();s.mobs.clear()
 s.hero.add_stat_buff("resolve",{"stun_resist":0.5},999)
 s.hurt_hero(10,1,true)
 check(s.hero.hurt_length<23,"stun resistance shortens heavy-hit disable")
 s.start_run();s.mobs.clear()
 s.hero.add_stat_buff("evasion",{"evasion":1.0},999)
 s.hurt_hero(100,1,true)
 check(s.hero.hp==200,"evasion protects real player health")
 s.start_run();s.mobs.clear()
 var nimble:Fighter=s.add_mob("raider",Vector2(572,512),9999)
 nimble.adventure_art=8
 var graze_count:=0
 for sample in 120:
  var hit:int=s.player_stat_damage(s.hero,nimble,100)
  check(hit in [70,100],"nimble hit preserves seventy-percent graze "+str(sample))
  if hit==70:graze_count+=1
 check(graze_count>0,"nimble enemies actually use evasion")
 s.hero.add_stat_buff("accuracy",{"hit_rate":0.10},999)
 var perfect:=true
 for sample in 30:perfect=perfect and s.player_stat_damage(s.hero,nimble,100)==100
 check(perfect,"accuracy counters agile enemy evasion")
 s.queue_free()
func run()->void:
 test_sheet();test_buffs();test_live()
 print("CHARACTER_STATS ",checks," checks; failures=",failures)
 quit(1 if not failures.is_empty() else 0)
