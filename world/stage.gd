extends Node2D
const Motion=preload("res://world/solo_motion.gd")
const TideField=preload("res://world/tide_field.gd")
const Stats=preload("res://world/character_stats.gd")
const Fighter=preload("res://world/fighter.gd")
const Painter=preload("res://world/painter.gd")
const RoomPlates=preload("res://world/room_plates.gd")
var room_plates:=RoomPlates.new()
const Harbor=preload("res://world/harbor_progress.gd")
const HarborMenu=preload("res://world/harbor_menu.gd")
const Forest=preload("res://world/forest_rework.gd")
const End=preload("res://world/end_rework.gd")
const RegionalAbyss=preload("res://world/regional_abyss.gd")
const Layout=preload("res://world/corridor_layout.gd")
const Front=preload("res://world/front_rework.gd")
const Abbey=preload("res://world/abbey_rework.gd")
const Snow=preload("res://world/snow_rework.gd")
const Forge=preload("res://world/forge_rework.gd")
const LootGrid=preload("res://world/loot_grid.gd")
var harbor: Harbor
var harbor_tab:=0
var harbor_region:=0
var town_route:=""
var town_difficulty:=0
var town_abyss:=false
var harbor_compare:=""
var harbor_commissions:=false
var harbor_recipe_page:=0
var harbor_stock_page:=0
var harbor_owned:=false
var harbor_notice:=""
var journey_route:=""
var journey_rooms: Array=[]
var journey_detour:=false
var journey_seed:=0
var journey_result: Dictionary={}
var commission_run_kills:Dictionary={}
var commission_seen_enemies:Dictionary={}
var commission_run_feats:Dictionary={}
var journey_fragments:Array[String]=[]
var journal_page:=-1
var journal_selection:=""
var journey_search_index:=0
var stat_rng:=RandomNumberGenerator.new()
var journey_attack:=1.0
var journey_guard:=0
var journey_pieces:=0
var first_skill_room:=-1
var journey_bulwark:=0
var loot_bag: Array=[]
var loot_overlay:=false
var loot_source:Array=[]
var loot_has_source:=false
var loot_shows_source:=false
var loot_selected:=-1
var loot_message:=""
var loot_reveal_id:=-1
var loot_reveal_left:=0
var loot_ambush_pending:=false
var journey_coin_total:=0
var retreat_armed:=false
var corridor_variant:=0
var area_tick:=0
var area_warning:=0
var area_target:=Vector2.ZERO
var area_radius:=0.0
var area_hit_life:=0
var area_pattern:=""
var area_reinforcements:=0
var forest_props: Array[Dictionary]=[]
var end_props: Dictionary={}
var front_props: Dictionary={}
var journey_captures:=0
var journey_difficulty:=0
var journey_abyss_nonce:=0
var journey_abyss_room:=0
var journey_abyss_defeated:=false
var abbey_props: Dictionary={}
var snow_props: Dictionary={}
var forge_props: Dictionary={}
var recommended_gear:=""
const SIZE=Vector2(1280,720)
const Supply=preload("res://world/quick_supply.gd")
const ForgedUI=preload("res://world/forged_ui.gd")
var current_mp:=120
var max_mp:=120
var mana_timer:=0
var mana_regen_fraction:=0.0
var supply_cooldowns:Dictionary={}
var supply_notice:=""
var supply_notice_ticks:=0
var supply_menu:=false
var supply_slot:=0
var stat_page:=-1
const StatsPanel=preload("res://world/stats_panel.gd")
const HP_ORB=ForgedUI.HP_CENTER
var preview_build:=OS.has_feature("solo_preview")
const MIN_Y=416.0
const MAX_Y=596.0
const LIFT_CD=125
const RAPID_CD=178
const SECOND_CD=224
const RUSH_CD=297
const EDDY_CD=438
const ULT_CD=1224
const HERO_MAX_HP=200
const WARDEN_HP=2313
const MOB_HP_MULTIPLIER=1.75
const BREAK_FX_TICKS=47
const DODGE_CD=51
const COMBAT_SPEED_PERCENT=85
const RUSH_LINK_TICKS=137
const ECHO_MAX=2
const ECHO_REFILL_TICKS=255
const EXIT_X=1160.0
const EXIT_Y=448.0
const EXIT_LANE=67.0
const EXIT_FADE_TICKS=26
const CHASE_CD=242
const BREAK_CD=380
const JUGGLE_TICKS=147
const INPUT_BUFFER_TICKS=27
const JUGGLE_LINKS=3
const HIT_LINKS={
 "pike3":["sky_chase","tide_break"], "spear_lift":["sky_chase","tide_break"],
 "pikeair":["sky_chase","tide_break"], "sky_chase":["attack","tide_break","skill"],
 "rapid_thrust":["tide_break"], "pikeheavy":["tide_break"],
}
const ECHO_MOVES=["spear_lift","rapid_thrust","pikeheavy","pike_dive","tide_dash","sky_chase","tide_break","eddy_cast","ritual_cast"]
const Updates=preload("res://scripts/update_checker.gd")
const FontR=preload("res://assets/ui.otf")
const ROOM_NAMES=["外堤","货栈","沉钟渠","铸潮台","拆船场","潮契库","锁潮门"]
# Keep the old three-room record; five rooms are a different course.
const BEST_RUN_PATH="user://saves/best_run_7.json"
const Pad={"attack":Vector2(1101,620),"lift":Vector2(993,620),"skill":Vector2(1101,510),"jump":Vector2(1209,510),"dodge":Vector2(1209,620),"ult":Vector2(1209,400),"chase":Vector2(885,510),"break":Vector2(885,400),"launch":Vector2(993,510),"rush":Vector2(993,400),"eddy":Vector2(1101,400)}
const PadR={"attack":50.0,"lift":44.0,"skill":46.0,"jump":44.0,"dodge":44.0,"ult":47.0,"chase":44.0,"break":44.0,"launch":44.0,"rush":44.0,"eddy":46.0}
const ROLE_NAMES=["砚汐","赤翎","铃砂"]
const ROLE_COLORS=[Color("#90ece2"),Color("#ff9574"),Color("#f0d386")]
const CHAINS=[["cut1","cut2","cut3"],["pike1","pike2","pike3"],["bell1","bell2","bell3"]]
const BASIC_PRESSURE_LIMIT:=3
const BASIC_PRESSURE_WINDOW:=65
const BASIC_GUARD_DURATION:=76
# The first two strikes leave time for the next grounded strike's startup.
const BASIC_OPENING_STUN:={"pike1":21,"pike2":27,"knight_one":21,"knight_two":23}

const AIR=["air","pikeair","bellair"]
var hero: Fighter
var fields: Array[TideField]=[]
var held_attack_key:=false
var command_motion:=Vector2.ZERO
var render_fraction:=1.0
var combat_clock:=0
var active_slot:=1
var banner:=0
var banner_slot:=0
var banner_kind:=""
var mobs: Array[Fighter]=[]
var next_id:=1
var tick:=0
var room:=1
var world_x:=0.0
var phase:="title"
var transition:=0
var hitstop:=0
var rumble:=0.0
var flash:=0.0
var combo:=0
var hud_focus_id:=-1
var hud_focus_hold:=0
var combo_age:=0
var air_combo:=0
var buffer: Array[Dictionary]=[]
var fx: Array[Dictionary]=[]
var trace: Array[Dictionary]=[]
var debug_boxes:=false
var input_vec:=Vector2.ZERO
var touch_pad: Dictionary={}
var stick_id:=-999
var stick_at:=Vector2(120,596)
var stick_origin:=Vector2(120,596)
var stick_now:=Vector2.ZERO
var echo_charges:=1
var echo_elapsed:=0
var exit_open:=false
var echoes: Array[Fighter]=[]
var bolts: Array[Dictionary]=[]
var exit_fade:=0
const AudioCredits=preload("res://world/audio_credits.gd")
const GameAudio=preload("res://world/game_audio.gd")
var soundtrack:GameAudio
var audio_credit_open:=false
var audio_credit_group:=0
var audio_credit_page:=0
var audio_credit_cache:Dictionary={}
var audio={}
var muted:=false
var time_alive:=0.0
var audio_players: Array[AudioStreamPlayer]=[]
var scanner: AudioStreamPlayer
var demo:=false
var _ready_done:=false
var update_ui:=false
var report_copied:=false
var update: Node
var update_state: Dictionary={}
var best_run:=0
const Knight=preload("res://world/knight_combat.gd")
const CharacterSelect=preload("res://world/character_select.gd")
const CharacterRoster=preload("res://world/character_roster.gd")
var selected_class:=0
var active_class:=0
var selected_save:=0
var active_save:=0
var selection_page:=0
var pending_delete:=0
var selection_notice:=""
var trial_session:=false
var trial_return_profile
var roster:CharacterRoster
var knight_camera_offset:=Vector2.ZERO

func show_roster(preferred:int=0)->void:
 phase="select_character"
 pending_delete=0
 selection_notice=""
 var ids:=roster.ids()
 var next:=preferred if ids.has(preferred) else (int(ids[0]) if not ids.is_empty() else 0)
 pick_save(next)

func pick_save(id:int)->void:
 selected_save=id
 if roster.profiles.has(id):
  selected_class=roster.profiles[id].class_id
  selection_page=floori(float(roster.ids().find(id))/CharacterSelect.PAGE_SIZE)
 else:selection_page=0
 selection_notice=""

func open_creation()->void:
 var selected=roster.profiles.get(selected_save)
 var has_knight:=roster.profiles.values().any(func(profile):return profile.class_id==1)
 selected_class=1 if selected!=null and not has_knight else (selected.class_id if selected!=null else 0)
 phase="create_character"
 selection_notice=""
 clear_combat_input()

func leave_selection()->void:
 clear_combat_input()
 if pending_delete!=0:
  pending_delete=0
 elif phase=="create_character":
  show_roster(selected_save)
 else:
  phase="title"

func cycle_save(direction:int)->void:
 var ids:=roster.ids()
 if not ids.is_empty():pick_save(ids[posmod(ids.find(selected_save)+direction,ids.size())])

func remove_selected_character()->void:
 var id:=pending_delete
 pending_delete=0
 if id==0:return
 if not roster.remove(id):
  selection_notice="存档未能删除。"
  return
 if active_save==id:
  active_save=0
  harbor=Harbor.new("","",0)
  active_class=0
 show_roster()
 selection_notice="角色已删除。"

func enter_selected_character()->void:
 if pending_delete!=0:return
 if phase=="create_character":
  if roster.first_free(selected_class)==0:
   selection_notice="存档已满。"
   return
  var created:=roster.create(selected_class)
  if created==0:
   selection_notice="存档未能创建。"
   return
  pick_save(created)
 if not roster.profiles.has(selected_save):
  open_creation()
  return
 var profile=roster.profiles[selected_save]
 if profile.blocked:
  selection_notice="此存档无法读取。"
  return
 if active_save!=selected_save:
  if has_meta("town_inventory"):remove_meta("town_inventory")
  if has_meta("commission_selected"):remove_meta("commission_selected")
  HarborMenu.close_commission_reward(self)
  harbor_notice=""
  harbor_recipe_page=0
  harbor_stock_page=0
  town_route=""
  town_difficulty=0
  town_abyss=false
 harbor=profile
 active_save=selected_save
 active_class=harbor.class_id
 harbor_region=clampi(int(harbor.state.get("lastTown",0)),0,6)
 if harbor.level()<Harbor.Catalog.REGION_LEVELS[harbor_region]:harbor_region=0
 enter_harbor()

func start_character_trial()->void:
 trial_return_profile=harbor
 trial_session=true
 harbor=Harbor.new("","",selected_class)
 clear_combat_input()
 start_run()
 mobs.clear()
 spawn_mob("raider",Vector2(661,466),480)
 spawn_mob("raider",Vector2(757,553),480)
 spawn_mob("guard",Vector2(850,513),750)
 spawn_mob("crusher",Vector2(1050,476),1150)

func leave_character_trial()->void:
 trial_session=false
 harbor=trial_return_profile
 trial_return_profile=null
 clear_combat_input()
 stat_page=-1
 phase="create_character"

func using_knight()->bool:
 return selected_class==1 if trial_session else active_class==1

func _ready() -> void:
 get_tree().set_quit_on_go_back(false)
 soundtrack=GameAudio.new()
 soundtrack.name="Soundtrack"
 add_child(soundtrack)
 audio_players=soundtrack.voices
 scanner=soundtrack.scanner
 audio=soundtrack.effects
 roster=CharacterRoster.new()
 var ids:=roster.ids()
 active_save=int(ids[0]) if not ids.is_empty() else 0
 harbor=roster.profiles.get(active_save)
 if harbor==null:harbor=Harbor.new("","",0)
 active_class=harbor.class_id
 harbor_region=clampi(int(harbor.state.get("lastTown",0)),0,6)
 if harbor.level()<Harbor.Catalog.REGION_LEVELS[harbor_region]:harbor_region=0
 demo="--showcase" in OS.get_cmdline_user_args()
 start_run()
 if not demo:
  phase="title"
 var saved: Variant=JSON.parse_string(FileAccess.get_file_as_string(BEST_RUN_PATH)) if FileAccess.file_exists(BEST_RUN_PATH) else null
 if saved is Dictionary:
  best_run=clampi(int(saved.get("seconds",0)),0,1000000)
 update=Updates.new()
 update.auto_download_enabled=false
 add_child(update)
 update.state_changed.connect(func(v):
  if v.get("status")!=update_state.get("status"):
   report_copied=false
  update_state=v
 )
 update_state=update.state
 _ready_done=true
func _exit_tree()->void:
 room_plates.finish_pending()

func enter_harbor()->void:
 HarborMenu.ForgePanel.close(self)
 if trial_session:
  leave_character_trial()
  return
 stop_scan_audio()
 exit_fade=0
 supply_menu=false
 stat_page=-1
 if DisplayServer.get_name()!="headless":Motion.warm_region(0)
 phase="harbor"
 journal_page=-1
 journal_selection=""
 recommended_gear=""
 harbor_tab=-1
 hero=Fighter.new(0,"hero",Vector2(470,540),HERO_MAX_HP)
 hero.slot=1
 configure_character_stats()
 hero.ground=10
 rumble=0.0
 harbor_owned=false
 harbor_compare=""
 harbor_commissions=false
 loot_overlay=false
 retreat_armed=false
 input_vec=Vector2.ZERO
 touch_pad.clear()
 buffer.clear()
 stick_id=-999

func leave_harbor()->void:
 if phase!="harbor":return
 stop_scan_audio()
 clear_combat_input()
 exit_fade=0
 stat_page=-1
 journal_page=-1
 journal_selection=""
 supply_menu=false
 harbor_compare=""
 harbor_owned=false
 harbor_commissions=false
 recommended_gear=""
 loot_overlay=false
 retreat_armed=false
 town_abyss=false
 harbor_tab=-1
 show_roster(active_save)

func start_adventure(route: String,seed_override: int=-1,difficulty: int=0,regional_abyss:bool=false)->void:
 if not harbor.eligible(route):
  harbor_notice="完成当前主线后开放"
  return
 var seed_value: int=randi_range(0,1000000000) if seed_override<0 else seed_override
 if route=="ordeal" and difficulty>0 and (maxi(harbor.set_pieces(),harbor.set_pieces("bulwark"))<2 or harbor.enhancement_level("weapon")<6):
  harbor_notice="试炼推荐两件套装与 +6 武器。再次点击仍可出发。"
  if recommended_gear!=route:
   recommended_gear=route
   return
 recommended_gear=""
 var nonce:=harbor.begin_abyss(route,seed_value,difficulty) if regional_abyss else 0
 if regional_abyss and nonce==0:
  harbor_notice="进入需持有对应区域的深渊挑战书"
  return
 var variants: Array=Harbor.ROUTES[route].rooms
 journey_seed=seed_value
 harbor_region=int(Harbor.ROUTES[route].get("region",0))
 journey_rooms=variants[posmod(seed_value,variants.size())].duplicate()
 var special:=0
 if nonce>0:
  special=journey_rooms.size()
  journey_rooms.insert(special-1,13)
 start_run(route,difficulty,nonce,special)

func is_abyss_room(room_number:int=0)->bool:
 return journey_abyss_nonce>0 and journey_abyss_room==(room if room_number==0 else room_number)

func route_length()->int:
 return ROOM_NAMES.size() if journey_route.is_empty() else journey_rooms.size()

func adventure_title()->String:
 return str(Harbor.ROUTES[journey_route].name)

func foe_name(f: Fighter)->String:
 if not f.abyss_species.is_empty():return RegionalAbyss.species_name(f.abyss_species)
 if f.type=="warden" and is_abyss_room():return RegionalAbyss.NAME
 if f.is_boss() and not journey_route.is_empty():
  return str(Harbor.Catalog.BOSSES.get(journey_route,"遗迹守将"))
 if f.adventure_art<8:
  return ""
 if f.forest_alpha: return "荆棘猎王"
 if f.type=="warden":
  return {"forge":"封炉守卫","aerie":"霜牙","bell":"无钟主祭","siege":"王旗守将","tomb":"古王残影","rift":"裂界守将","abyss":"深渊看门人","ordeal":"破界审判官"}.get(area_pattern,"遗迹守将")
 var region_names: Array=[
  ["荆棘猎犬","缠根古木","毒枝哨兽","白鹿守木"],
  ["矿洞游荡者","铸铜卫兵","赤铁匠","熔炉重偶"],
  ["雪地猎兽","冰脊石像","霜矢哨兵","霜牙幼龙"],
  ["烛影侍从","持灯骑士","烛祭司","大教堂禁卫"],
  ["无旗斥候","城塞盾卫","军械弩手","攻城卫士"],
  ["裂隙猎犬","碎界护卫","虚空观测者","裂隙重铠"]]
 var i:=clampi(f.adventure_art-8,0,5)
 return region_names[i][["raider","guard","sentry","crusher"].find(f.type)]


func room_art(room_number: int=0)->int:
 if room_number==0: room_number=room
 return room_number if journey_route.is_empty() else int(journey_rooms[room_number-1])

func action_unlocked(key: String)->bool:
 return journey_route.is_empty() or harbor.skill_allowed(key)

func start_run(route: String="",difficulty: int=0,abyss_nonce:int=0,abyss_room:int=0) -> void:
 journey_route=route
 journey_abyss_nonce=abyss_nonce
 journey_abyss_room=abyss_room
 journey_abyss_defeated=false
 journey_difficulty=0 if route.is_empty() else clampi(difficulty,0,2)
 corridor_variant=0
 forest_props.clear()
 end_props.clear()
 front_props.clear()
 journey_captures=0
 abbey_props.clear()
 snow_props.clear()
 forge_props.clear()
 journey_detour=false
 area_pattern=""
 area_warning=0
 area_hit_life=0
 journey_search_index=0
 journey_fragments.clear()
 loot_bag.clear()
 reset_loot_source()
 journey_coin_total=0
 loot_overlay=false
 retreat_armed=false
 journey_result={}
 commission_run_kills.clear()
 commission_seen_enemies.clear()
 commission_run_feats.clear()
 if route.is_empty():
  journey_attack=1.0
  journey_guard=0
  journey_pieces=0
  journey_bulwark=0
 else:
  journey_attack=1.0+float(harbor.stat("atk"))*.045
  journey_guard=harbor.stat("guard")
  journey_pieces=harbor.set_pieces()
  journey_bulwark=harbor.set_pieces("bulwark")
  if journey_bulwark>=3: journey_attack*=1.07
 first_skill_room=-1
 tick=0
 combat_clock=0
 room=1
 next_id=1
 time_alive=0
 echo_charges=1
 echo_elapsed=0
 exit_open=false
 echoes.clear()
 bolts.clear()
 exit_fade=0
 combo=0
 hud_focus_id=-1
 hud_focus_hold=0
 combo_age=0
 air_combo=0
 hitstop=0
 transition=0
 rumble=0
 buffer.clear()
 fx.clear()
 trace.clear()
 fields.clear()
 held_attack_key=false
 active_slot=1
 banner=0
 hero=Fighter.new(0,"hero",Vector2(285,512),HERO_MAX_HP+(harbor.stat("hp") if not journey_route.is_empty() else 0))
 hero.slot=1
 configure_character_stats()
 var sheet:=live_character_stats()
 max_mp=int(sheet.get("max_mp",Supply.BASE_MP))
 current_mp=max_mp
 mana_timer=0
 mana_regen_fraction=0.0
 supply_cooldowns.clear()
 supply_notice_ticks=0
 supply_menu=false
 stat_page=-1
 world_x=0
 phase="fight"
 spawn_wave()
func spawn_wave() -> void:
 apply_door_traits()
 mobs.clear()
 if not journey_route.is_empty():
  spawn_adventure_wave()
  room_plates.set_rooms(Painter.room_plate_path(self,room))
  return
 room_plates.set_rooms(Painter.room_plate_path(self,room))
 if room==1:
  spawn_mob("raider",Vector2(710,490),127)
  spawn_mob("raider",Vector2(830,552),136)
  spawn_mob("guard",Vector2(950,453),192)
 elif room==2:
  spawn_mob("raider",Vector2(680,535),149)
  spawn_mob("guard",Vector2(810,458),177)
  spawn_mob("raider",Vector2(900,552),149)
  spawn_mob("guard",Vector2(1015,488),160)
 elif room==3:
  spawn_mob("guard",Vector2(698,514),231)
  spawn_mob("raider",Vector2(785,419),160)
  spawn_mob("raider",Vector2(878,592),160)
  spawn_mob("guard",Vector2(1020,480),220)
 elif room==4:
  spawn_mob("guard",Vector2(718,450),254)
  spawn_mob("guard",Vector2(802,571),254)
  spawn_mob("raider",Vector2(959,519),188)
  spawn_mob("raider",Vector2(1110,451),180)
 elif room==5:
  spawn_mob("crusher",Vector2(730,485),251)
  spawn_mob("raider",Vector2(905,551),144)
  spawn_mob("sentry",Vector2(1060,455),157)
 elif room==6:
  spawn_mob("guard",Vector2(735,552),213)
  spawn_mob("sentry",Vector2(1115,441),149)
  spawn_mob("crusher",Vector2(921,500),248)
 else:
  add_mob("warden",Vector2(897,508),WARDEN_HP)
  spawn_mob("raider",Vector2(753,567),153)
  spawn_mob("guard",Vector2(1000,453),190)
func spawn_adventure_wave()->void:
 area_tick=0
 area_warning=0
 area_hit_life=0
 area_reinforcements=0
 area_pattern=str(Harbor.ROUTES[journey_route].get("pattern",""))
 forest_props=Forest.make_props(journey_route,room,journey_seed)
 end_props=End.create(journey_route)
 front_props=Front.create(journey_route)
 abbey_props=Abbey.create(journey_route)
 snow_props=Snow.create(journey_route,journey_seed,room)
 forge_props=Forge.create(journey_route,journey_seed,room)
 var art_id:=room_art()
 if DisplayServer.get_name()!="headless":Motion.warm_region(art_id)
 var previous: Array
 if is_abyss_room():
  area_pattern="regional_abyss"
  forest_props.clear()
  end_props.clear()
  front_props.clear()
  abbey_props.clear()
  snow_props.clear()
  forge_props.clear()
  var region_level:=int(Harbor.ROUTES[journey_route].level)
  previous=RegionalAbyss.lineup(journey_seed,region_level)
 elif journey_route=="warehouse":
  previous=([["raider",719,520,222],["sentry",939,457,275]] if room==1 else
   ([["warden",865,515,760],["raider",1032,450,252]] if room==route_length() else
   ([["raider",689,458,238],["sentry" if art_id==3 else "guard",933,537,280]] if room%2==0 else
   [["crusher",865,515,439],["raider",1032,450,252]])))
 elif journey_route=="watergate":
  previous=([["guard",729,496,337],["crusher",927,522,439]] if room==1 else
   ([["warden",899,506,WARDEN_HP]] if room==route_length() else
   [["guard",691,518,444],["crusher",942,474,434],["sentry" if art_id==6 else "raider",1045,559,314]]))
 elif journey_route=="salvage":
  previous=([["raider",720,511,280],["sentry",922,460,275]] if room==1 else
   ([["warden",847,517,840],["sentry",1027,455,272]] if room==route_length() else
   [["guard",721,503,350],["crusher",942,477,444],["sentry",1010,551,275]]))
 else:
  previous=Harbor.encounter(journey_route,room,art_id,route_length())
 if journey_detour and room==2 and not is_abyss_room():
  previous=[["raider" if journey_route=="supply" else "crusher",874,508,365+harbor.level()*5],["sentry",1025,454,202+harbor.level()*3]]
 corridor_variant=Layout.variant(journey_seed,room,route_length()) if int(Harbor.ROUTES[journey_route].get("region",0))>0 else 0
 if (not journey_detour or room!=2) and not is_abyss_room():
  previous=Layout.adjust(previous,corridor_variant)
 var multiplier:=Harbor.threat_scale(journey_route)
 for row in previous:
  var at:=Vector2(row[1],row[2])
  if room>1 and room!=route_length() and posmod(journey_seed,2)==1:
   at.y=1017-at.y
  var base_hp:=maxi(1,roundi(row[3]*multiplier))
  var boss_slot:bool=row[0]=="warden"
  var archetype:String=Harbor.Catalog.BOSS_ARCHETYPES.get(journey_route,"warden") if boss_slot and not is_abyss_room() else row[0]
  var mob:=add_mob(archetype,at,base_hp+(820 if boss_slot and journey_route=="ordeal" else 0))
  if is_abyss_room() and row.size()>4:mob.abyss_species=str(row[4])
  mob.promoted_boss=boss_slot and archetype!="warden"
  if art_id>=8 and not (is_abyss_room() and mob.type=="sentry" and mob.abyss_species.is_empty()):
   mob.adventure_art=art_id
  if mob.type=="warden" and journey_route=="wolf_den" and not is_abyss_room():
   mob.forest_alpha=true
  mob.wait+=enemy_wait(27*mobs.size() if multiplier<=.25 else 5*mobs.size())
 if not is_abyss_room():
  Front.bind(self)
  add_rank_reinforcements(multiplier,art_id)

func add_rank_reinforcements(threat:float,art_id:int)->void:
 if journey_difficulty==0:
  return
 # Scale the small enemies, not the unique boss. Keep at least one escort on King.
 var regulars:=0
 for mob in mobs:
  if not mob.is_boss():regulars+=1
 var recruits:=Harbor.Catalog.rank_extra_enemies(regulars,journey_difficulty)
 if room==route_length() and journey_difficulty==2 and regulars==0:recruits=1
 for index in range(recruits):
  var anchors:=[Vector2(810,423),Vector2(827,590),Vector2(1066,423),Vector2(1054,590),Vector2(615,508),Vector2(1145,503),Vector2(680,423),Vector2(679,590),Vector2(951,509)]
  var offset:=posmod(journey_seed+room+index,anchors.size())
  var at:=Vector2.ZERO
  var best_clearance:=-1.0
  for lane in range(anchors.size()):
   var candidate:Vector2=anchors[(offset+lane)%anchors.size()]
   var clearance:=INF
   for mob in mobs:
    clearance=minf(clearance,candidate.distance_squared_to(mob.p))
   if clearance>best_clearance:
    best_clearance=clearance
    at=candidate
  # A short lag separates their first attack from the original formation.
  var kind:="guard" if index%2==1 and room>1 else "raider"
  var recruit:=add_mob(kind,at,roundi((245.0 if kind=="guard" else 198.0)*threat))
  recruit.wait+=enemy_wait(25+index*14)
  if art_id>=8:
   recruit.adventure_art=art_id

func spawn_mob(kind: String, at: Vector2, previous_hp: int) -> Fighter:
 return add_mob(kind,at,roundi(previous_hp*MOB_HP_MULTIPLIER))

func enemy_wait(ticks: int)->int:
 return maxi(1,roundi(float(ticks)*float(Harbor.Catalog.tier(journey_difficulty).recovery)))

func add_mob(kind: String, at: Vector2, hp: int) -> Fighter:
 var scaled_hp:=hp if journey_route.is_empty() else maxi(1,roundi(hp*Harbor.Catalog.ENEMY_HP_SCALE))
 var supported_hp:=scaled_hp*int(Harbor.Catalog.tier(journey_difficulty).hp)
 var h:=Fighter.new(next_id,kind,at,supported_hp)
 h.wait=enemy_wait(24+next_id*11%32)
 next_id+=1
 mobs.append(h)
 return h

func clear_combat_input()->void:
 stick_id=-999
 stick_now=Vector2.ZERO
 input_vec=Vector2.ZERO
 touch_pad.clear()
 held_attack_key=false
 buffer.clear()

func _notification(what: int)->void:
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and _ready_done:
  if HarborMenu.ForgePanel.show(self):HarborMenu.ForgePanel.close(self)
  elif trial_session:leave_character_trial()
  elif phase in ["select_character","create_character"]:leave_selection()
  elif phase=="harbor" and harbor_tab<0:leave_harbor()
  elif phase=="title":get_tree().quit()
  return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
  clear_combat_input()
 if is_instance_valid(soundtrack):
  if what==NOTIFICATION_APPLICATION_PAUSED:soundtrack.set_suspended(true)
  elif what==NOTIFICATION_APPLICATION_RESUMED:soundtrack.set_suspended(false)
func _physics_process(delta: float) -> void:
 input_vec=keyboard()
 if stick_id!=-999:
  input_vec=stick_now
 if loot_overlay:
  HarborMenu.Salvage.tick_grid(self,delta)
  return
 if journal_page>=0 or (phase=="harbor" and stat_page>=0):
  return
 if phase=="harbor" and harbor_tab<0:
  hero.snapshot()
  hero.walking=false
  move_free_player(input_vec,true,true)
  update_face(hero,input_vec.x)
  hero.update_walk_weight()
  if using_knight():Knight.track_stride(hero)
  soundtrack.step_foley(hero,harbor_region,true,"",true)
  return
 if phase=="fight" and not exit_open:
  time_alive+=delta
 advance_combat_clock(input_vec)
 if hero!=null:soundtrack.step_foley(hero,harbor_region,phase=="fight" and exit_fade==0 and hitstop==0,journey_route)

## The fixed 60-Hz simulation stays unchanged. An integer phase accumulator
## paces only the fight, including enemy AI, movement, cooldowns and effects.
func advance_combat_clock(input_motion: Vector2) -> void:
 if phase!="fight":
  combat_clock=0
  step(input_motion)
  return
 combat_clock+=COMBAT_SPEED_PERCENT
 if combat_clock<100:
  return
 combat_clock-=100
 if demo:
  autoplay()
 step(input_vec if demo else input_motion)

func _process(delta: float) -> void:
 room_plates.poll()
 if soundtrack.silent!=muted:soundtrack.set_muted(muted)
 var abyss:=phase=="fight" and (is_abyss_room() or (journey_route=="abyss" and room==route_length()))
 var boss:=phase=="fight" and room==route_length()
 soundtrack.sync(GameAudio.track_for(phase,harbor_region,boss,abyss),delta)
 if not is_physics_processing():
  render_fraction=1.0
 elif phase=="fight":
  render_fraction=minf(1.0,(float(combat_clock)+Engine.get_physics_interpolation_fraction()*COMBAT_SPEED_PERCENT)/100.0)
 else:
  render_fraction=Engine.get_physics_interpolation_fraction()
 queue_redraw()

func step(motion: Vector2) -> void:
 tick+=1
 if phase!="fight":
  return
 if exit_fade>0:
  exit_fade+=1
  if exit_fade==EXIT_FADE_TICKS/2:
   if room>=route_length():
    finish_run()
   else:
    next_room()
  elif exit_fade>=EXIT_FADE_TICKS:
   exit_fade=0
  return
 hero.update_hp_display()
 hud_focus_hold=maxi(0,hud_focus_hold-1)
 hero.snapshot()
 for e in echoes:
  e.snapshot()
 for enemy in mobs:
  enemy.update_hp_display()
  enemy.snapshot()
 if hitstop>0:
  hitstop-=1
  return
 for i in range(fx.size()-1,-1,-1):
  fx[i].life-=1
  if fx[i].life<=0:
   fx.remove_at(i)
 rumble=move_toward(rumble,0,0.41)
 flash=move_toward(flash,0,.035)
 combo_age=maxi(0,combo_age-1)
 if combo_age==0:
  combo=0
  air_combo=0
 for i in range(buffer.size()-1,-1,-1):
  buffer[i].left-=1
  if buffer[i].left<0:
   buffer.remove_at(i)
 banner=maxi(0,banner-1)
 command_motion=motion
 if using_knight() and not hero.knight_ready:
  hero.knight_charge=maxi(0,hero.knight_charge-1)
  hero.knight_ready=hero.knight_charge==0
 if not using_knight() and echo_charges<ECHO_MAX:
  echo_elapsed+=1
  if echo_elapsed>=ECHO_REFILL_TICKS:
   echo_elapsed=0
   echo_charges+=1
 update_supply_clock()
 advance(hero)
 choose_player(motion)
 hero.update_walk_weight()
 if using_knight():Knight.track_stride(hero)
 update_casts(hero)
 for enemy in mobs:
  if enemy.hp>0 or enemy.slam_pending:
   advance(enemy)
   if enemy.hp>0:
    drive_enemy(enemy)
   enemy.update_walk_weight()
 if hero.live():
  apply_attack(hero)
 advance_echoes()
 advance_fields()
 advance_bolts()
 if not journey_route.is_empty() and not exit_open:
  if is_abyss_room():RegionalAbyss.tick_room(self)
  else:adventure_mechanics()
 for enemy in mobs:
  if enemy.hp>0 and hero.hp>0 and enemy.live() and not ((journey_route=="aerie" and enemy.move=="warden_sky") or (journey_route=="cathedral" and enemy.move=="warden_bell")) and enemy.intersects(hero) and not enemy.hit_ids.has(hero.id):
   if not hero.invulnerable():
    hit(enemy,hero)
   else:
    enemy.hit_ids[hero.id]=true
    reward_dodge()
 if not journey_route.is_empty():
  Supply.auto_spend(self)
  record_commission_defeats()
 if hero.hp<=0:
  stop_scan_audio()
  phase="lost" if journey_route.is_empty() else "journey_lost"
  return
 if not mobs.all(func(m): return m.hp<=0):
  return
 if transition<39:
  transition+=1
  if transition==39:
   if is_abyss_room():journey_abyss_defeated=true
   play("good")
   exit_open=true
   area_warning=0
   area_hit_life=0
   if forge_props.has("cart"):
    forge_props.cart.active=false
   if abbey_props.has("wave"):
    abbey_props.wave=0.0
    abbey_props.tell=false
   if snow_props.has("sweep"):
    snow_props.sweep=false
    snow_props.rings.clear()
   bolts.clear()
 if exit_open and motion.x>.26 and hero.p.x>=EXIT_X and absf(hero.p.y-EXIT_Y)<=EXIT_LANE and hero.z<2.0 and hero.move=="":
  begin_room_transition()

func begin_room_transition()->void:
 clear_combat_input()
 if room<route_length():
  room_plates.set_rooms(room_plates.current_path,Painter.room_plate_path(self,room+1))
 exit_fade=1

func record_commission_defeats()->void:
 for mob in mobs:
  if mob.hp>0 or mob.is_boss() or commission_seen_enemies.has(mob.id):continue
  commission_seen_enemies[mob.id]=true
  var enemy_kind:String="forest_hound" if mob.type=="raider" and mob.adventure_art==8 else mob.type
  commission_run_kills[enemy_kind]=int(commission_run_kills.get(enemy_kind,0))+1

func finish_run() -> void:
 if phase=="journey_clear":return
 if journey_abyss_nonce>0 and (phase=="journey_clear" or not journey_abyss_defeated or room!=route_length() or not exit_open):return
 stop_scan_audio()
 exit_fade=0
 if not journey_route.is_empty():
  var recovered:=loot_bag.duplicate()
  for id in journey_fragments:
   recovered.append({"key":"","fragment":id})
  journey_result=harbor.complete(journey_route,journey_seed,recovered,journey_detour,journey_captures,journey_difficulty,journey_abyss_nonce,commission_run_kills,commission_run_feats)
  phase="journey_retry" if journey_result.is_empty() else "journey_clear"
  if not journey_result.is_empty():
   journey_result["gold"]=journey_coin_total
   journey_result["coin_pickups"]=journey_coin_total
  return
 phase="won"
 if trial_session:return
 var seconds:=maxi(1,roundi(time_alive))
 if best_run==0 or seconds<best_run:
  best_run=seconds
  if not demo and DisplayServer.get_name()!="headless":
   save_best()

func reward_dodge() -> void:
 if hero.move!="dodge" or hero.age>=Fighter.DODGE_I or hero.dodge_reward:
  return
 hero.dodge_reward=true
 if float(live_character_stats()._traits.get("dodge_rush",0.0))>0.0:
  hero.add_stat_buff("dodge_rush",{"move_speed":.12,"hit_recovery":.16},4*Stats.TICKS_PER_SECOND)
 fx.append({"kind":"halo","p":hero.p,"life":22,"slot":hero.slot,"width":84})
 play("bell")

func hurt_hero(damage: int,face: int,heavy: bool,lift: float=0.0,damage_type:String="physical",element:String="",environment:bool=false,regular_enemy:bool=false,guard_side:int=0) -> void:
 var blocked:=using_knight() and hero.knight_guard_ticks>0 and not environment
 var high_rank_mob:=regular_enemy and not journey_route.is_empty() and journey_difficulty>0
 var mob_scale:float=[1.0,1.30,1.60][journey_difficulty] if high_rank_mob else 1.0
 var impact:=roundi(float(damage)*Harbor.incoming_scale(journey_route)*float(Harbor.Catalog.tier(journey_difficulty).damage)*mob_scale)
 var flat_guard:=mini(journey_guard,floori(float(impact)*.48)) if high_rank_mob else journey_guard
 damage=maxi(1,impact-flat_guard)
 var stats:=live_character_stats()
 if not blocked and stat_rng.randf()<float(stats.evasion):return
 damage=Stats.incoming(stats,float(damage),damage_type,element,environment)
 if high_rank_mob:
  damage=maxi(damage,roundi(hero.max_hp*(.025 if journey_difficulty==1 else .0375)))
 if blocked:damage=maxi(1,roundi(float(damage)*Knight.GUARD_DAMAGE_TAKEN))
 hero.hp=maxi(0,hero.hp-damage)
 if phase=="fight" and not blocked:play("player_hurt")
 if hero.hp>0 and hero.hp*100<=hero.max_hp*30 and not hero.low_guard_used and bool(stats._traits.get("once_guard",false)):
  hero.low_guard_used=true
  hero.add_stat_buff("low_health_guard",{"physical_defense":50.0,"magical_defense":50.0},8*Stats.TICKS_PER_SECOND)
 if element=="ice":hero.apply_debuff("chill",2*Stats.TICKS_PER_SECOND)
 if environment and area_pattern=="poison":hero.apply_debuff("poison",3*Stats.TICKS_PER_SECOND,2.0)
 hero.flash=8
 if blocked:
  if hero.hp>0 and hero.move=="knight_guard":Knight.counter(self,hero,guard_side if guard_side!=0 else -face)
  return
 if hero.super_armor() or float(stats.poise)>float(damage):
  hero.inv=maxi(hero.inv,6)
  return
 hero.start("hurt")
 hero.face=-face
 hero.face_intent=-face
 hero.face_frames=0
 hero.hurt_length=maxi(6,roundi((23.0 if heavy else 18.0)/float(stats.hit_recovery)))
 if heavy:hero.hurt_length=maxi(6,roundi(hero.hurt_length*(1.0-clampf(float(stats.status_resist)+float(stats.stun_resist),0.0,0.75))))
 hero.lock=hero.hurt_length
 hero.inv=18 if heavy else 13
 hero.locomotion=Vector2.ZERO
 hero.walk_weight=0.0
 hero.speed=Vector2(float(face)*(246.0 if heavy else 184.0),0)
 if lift>0:
  hero.z=maxf(1.0,hero.z)
  hero.vz=lift
 combo=0
 air_combo=0

func warehouse_cover()->Array[Vector2]:
 return [Vector2(579,478),Vector2(824,550)] if journey_route=="warehouse" and room<3 else []

func advance_bolts() -> void:
 for i in range(bolts.size()-1,-1,-1):
  var b:=bolts[i]
  b.p+=Vector2(float(b.face)*9.7,0)
  b.life-=1
  var crate_hit:=false
  for box in warehouse_cover():
   if absf(b.p.x-box.x)<25.0 and absf(b.p.y-box.y)<22.0:
    crate_hit=true
    fx.append({"kind":"dust","p":box+Vector2(0,-24),"life":14})
    break
  if crate_hit:
   bolts.remove_at(i)
   continue
  var overlap: bool=absf(hero.p.x-b.p.x)<24.0 and absf(hero.p.y-b.p.y)<29.0 and hero.z<40.0
  if overlap and not exit_open:
   if not hero.invulnerable():
    var prior_hp:=hero.hp
    hurt_hero(10,int(b.face),false,0.0,"magical" if bool(b.get("ember",false)) else "physical","fire" if bool(b.get("ember",false)) else "",false,bool(b.get("regular",true)))
    hero.impact_face=int(b.face)
    hitstop=maxi(hitstop,4)
    rumble=maxf(rumble,4.0)
    flash=.13
    fx.append({"kind":"hit","p":hero.p-Vector2(0,55),"life":25,"n":prior_hp-hero.hp,"face":b.face,"enemy":true,"strength":1})
    play("hit")
   else:
    reward_dodge()
   bolts.remove_at(i)
  elif b.life<=0 or b.p.x<40.0 or b.p.x>1240.0:
   bolts.remove_at(i)

func advance(f: Fighter) -> void:
 if f.knight_guard_ticks>0:f.knight_guard_ticks-=1
 f.tick_stat_effects()
 advance_stat_cooldowns(f)
 f.ground+=1
 f.walking=false
 f.basic_chain_pause=maxi(0,f.basic_chain_pause-1)
 f.basic_guard=maxi(0,f.basic_guard-1)
 if f.basic_window>0:
  f.basic_window-=1
 elif f.basic_flinches>0:
  f.basic_flinches=0
 f.buffs=maxi(0,f.buffs-1)
 if f.rush_left>0:
  f.rush_left-=1
  if f.rush_left==0:
   f.rush_stage=0
   f.rush_cd=maxi(f.rush_cd,RUSH_CD)
 if f.broken_ticks>0:
  f.broken_ticks-=1
  if f.broken_ticks==0:
   f.poise=Fighter.BREAK_MAX
   f.weak=false
   f.wait=12
   f.stagger=0
   f.juggle_float=0
   f.vz=minf(f.vz,0.0)
   fx.append({"kind":"halo","p":f.p,"life":19,"slot":1,"width":128})
 f.inv=maxi(0,f.inv-1)
 f.flash=maxi(0,f.flash-1)
 f.dodge_cd=maxi(0,f.dodge_cd-1)
 f.skill_cd=maxi(0,f.skill_cd-1)
 f.second_cd=maxi(0,f.second_cd-1)
 f.lift_cd=maxi(0,f.lift_cd-1)
 f.rush_cd=maxi(0,f.rush_cd-1)
 f.eddy_cd=maxi(0,f.eddy_cd-1)
 f.chase_cd=maxi(0,f.chase_cd-1)
 f.break_cd=maxi(0,f.break_cd-1)
 f.ult_cd=maxi(0,f.ult_cd-1)
 f.impact_age=maxi(0,f.impact_age-1)
 f.wait=maxi(0,f.wait-1)
 f.lock=maxi(0,f.lock-1)
 f.decay=maxi(0,f.decay-1)
 if f.decay==0 and f.z==0:
  f.stagger=0
 if f.move!="":
  advance_stat_age(f)
  if f.age>=f.total():
   var old:=f.move
   f.start("")
   if f==hero and old in ["pike3","knight_three"]:
    f.basic_chain_pause=5
   if not f.abyss_species.is_empty():
    f.wait=enemy_wait(27 if f.is_boss() else 24)
    f.weak=f.is_boss()
   elif f.type=="warden" and old in ["boss","sweep","warden_counter","warden_charge","warden_stomp","warden_bell","warden_sky","abyss_lance","warden_banner","alpha_bite","alpha_howl","furnace_step"]:
    f.wait=enemy_wait(28 if old=="warden_charge" or old=="warden_stomp" else 19)
    f.weak=true
   elif f.promoted_boss:
    # Telegraph is unchanged; boss pacing only shortens the gap after the complete animation.
    f.wait=enemy_wait(int({"sentry":33,"crusher":31,"guard":21,"raider":17}[f.type]))
    f.weak=old in ["raider_counter","guard_counter","crusher_slam","sentry_fire"]
   elif f.type!="hero":
    f.wait=enemy_wait(int({"sentry":59,"crusher":46,"guard":24,"raider":20}.get(f.type,28)))
 if f.move=="sentry_fire" and f.stat_action_advanced and f.age==int(Fighter.Action.sentry_fire[0]):
  var ember:=f.adventure_art==11
  for lane in f.shot_lanes():
   var y:=f.p.y+lane
   if y>=MIN_Y-20.0 and y<=MAX_Y+20.0:
    bolts.append({"p":Vector2(f.p.x+f.face*(Abbey.EMBER_REACH if ember else 28.0),y),"face":f.face,"life":68,"ember":ember,"regular":not f.is_boss()})
  play("bell" if ember else "pike")
 if f.move=="abyss_lance" and f.stat_action_advanced and f.age==int(Fighter.Action.abyss_lance[0]):
  rumble=maxf(rumble,7.0)
  play("surge")
 if f.move=="warden_bell" and f.stat_action_advanced and f.age==47:
  fx.append({"kind":"land","p":f.p,"life":20,"face":f.face,"strength":3,"width":302})
  rumble=maxf(rumble,8.5)
  play("boss_slam")
 var frost_dive:=f.move=="warden_sky" and journey_route=="aerie"
 if f.move=="warden_sky":
  if frost_dive:
   f.z=83.0*smoothstep(8.0,22.0,float(f.age))*(1.0-smoothstep(27.0,42.0,float(f.age)))
   f.vz=0.0
   if not snow_props.get("rings",[]).is_empty() and f.age>=22 and f.age<=42:
    var landing: Vector2=snow_props.rings[0]
    f.p=f.p.move_toward(landing,11.2) if f.age<42 else landing
  else:
   if f.stat_action_advanced and f.age==9:f.vz=380.0
   if f.stat_action_advanced and f.age==28:f.vz=-490.0
   if f.age>=22 and f.age<=40:
    f.p.x+=float(f.face)*11.0
 if f.move=="warden_banner" and f.stat_action_advanced and f.age==41:
  f.banner_issued=true
  for y in [461,553]:
   var soldier:=add_mob("raider",Vector2(clampf(f.p.x+f.face*158.0,139.0,1102.0),y),242)
   soldier.adventure_art=f.adventure_art
 if f.move=="furnace_step" and f.age>=14 and f.age<=37:
  var kiln:=Forge.lit_kiln(self)
  if not kiln.is_empty():
   var p: Vector2=kiln.p
   f.p=f.p.move_toward(p,10.8)
 if f.move=="alpha_bite":
  if f.stat_action_advanced and f.age==22:
   f.vz=305.0
  if f.age>=23 and f.age<=38:
   f.p.x+=float(f.face)*9.2
 if f.move=="alpha_howl" and f.stat_action_advanced and f.age==43:
  f.banner_issued=true
  for y in [449.0,569.0]:
   var wolf:=add_mob("raider",Vector2(clampf(f.p.x+f.face*150.0,112.0,1132.0),y),92)
   wolf.adventure_art=8
  fx.append({"kind":"halo","p":f.p,"life":25,"slot":0,"width":141})
  play("boss")
  record("alpha_pack",f,null)
 if f.move=="wolf_lunge":
  if f.stat_action_advanced and f.age==15:
   f.vz=205.0
  if f.age>=16 and f.age<=28:
   f.p.x+=float(f.face)*6.4
 if f.move=="gargoyle_stoop":
  if f.stat_action_advanced and f.age==5:
   f.vz=325.0
  if f.stat_action_advanced and f.age==22:
   f.vz=-410.0
  if f.age>=18 and f.age<=33:
   f.p.x+=float(f.face)*8.8
 if f.move=="tide_dash" and f.stat_action_advanced and f.age==5:play("skill_dash")
 if f.move=="warden_charge" and f.age>=28 and f.age<45:
  f.p.x+=float(f.face)*(14.0- (f.age-28)*.28)
 if f.move=="abyss_maul_advance" and f.age>=20 and f.age<=37:
  f.p.x+=f.face*9.0
 if f.move=="abyss_shard_lunge" and f.age>=20 and f.age<=28:
  f.p.x+=f.face*6.0
 if f.move=="abyss_maul" and f.stat_action_advanced and f.age==45:
  fx.append({"kind":"land","p":f.p,"life":20,"face":f.face,"strength":3,"width":208})
  rumble=maxf(rumble,6.0)
  play("impact_heavy")
 if f.move=="warden_stomp" and f.stat_action_advanced and f.age==38:
  fx.append({"kind":"land","p":f.p,"life":20,"face":f.face,"strength":3,"width":226})
  rumble=maxf(rumble,8.0)
  play("impact_heavy")
 if f.move=="crusher_slam" and f.age>=36 and f.age<=43:
  f.p.x+=float(f.face)*4.0
 if f.move=="sky_chase" and f.chase_link and f.stat_action_advanced and f.age==24:
  f.hit_ids.clear()
  play("pike")
 if Knight.CHAINS.has(f.move) and f.stat_action_advanced:
  var rows:Array=Knight.CHAINS[f.move]
  for j in rows.size():
   if f.age!=int(rows[j][0]):continue
   f.hit_ids.clear()
   var finishing:=j==rows.size()-1
   play("impact_heavy" if finishing else ("pikeheavy" if j==0 else "swing"))
   if finishing:
    rumble=maxf(rumble,7.0 if f.move=="knight_ult" else 4.0)
   break
 if f.move=="rapid_thrust":
  for row in Fighter.RAPID_IMPACTS:
   if f.stat_action_advanced and f.age==int(row[0]):
    f.hit_ids.clear()
    play("pike")
 if not frost_dive and (f.z>0.0 or f.vz>0.0):
  if f.flight_age==0:
   if f==hero and f.vz>0.0:f.vz*=sqrt(float(live_character_stats().jump_power))
   f.flight_span=maxi(17,roundi(maxf(0.0,f.vz)*120.0/1050.0))
  f.flight_age+=1
  if f.type!="hero":
   f.juggle_age+=1
  var gravity:=1050.0
  if f.juggle_float>0:
   f.juggle_float-=1
   gravity=475.0
  if f.follow_float>0:
   f.follow_float-=1
   gravity=520.0
  if f.type!="hero" and f.airborne_hits==0 and f.decay>0:
   gravity=810.0
  f.vz-=gravity/60.0
  f.z=clampf(f.z+f.vz/60.0,0.0,183.0)
  if f.z>=182.9:
   f.vz=minf(0.0,f.vz)
  if f.z==0.0:
   if f==hero and f.flight_age>5:play("land")
   f.vz=0.0
   f.flight_age=0
   f.airborne_hits=0
   f.juggle_age=0
   f.juggle_float=0
   f.follow_float=0
   if f.knight_bounce>0.0:
    var bounce:=f.knight_bounce
    f.knight_bounce=0.0
    if f.hp>0 and not f.super_armor():
     f.z=1.0
     f.vz=bounce
    knight_ground_hit(f)
   if f.slam_pending:
    f.slam_pending=false
    f.lock=maxi(f.lock,14)
    fx.append({"kind":"land","p":f.p,"life":20,"face":f.impact_face,"strength":3})
    rumble=maxf(rumble,6.8)
    play("impact_heavy")
   f.air_used=false
   f.air_dodge_used=false
   f.ground=0
 f.p+=f.speed/60.0
 f.speed=f.speed.move_toward(Vector2.ZERO,22)
 clamp_to_stage(f)

func move_input(f: Fighter, motion: Vector2, speed: Vector2, ramp: float, plant: bool, brake: float=68.0) -> void:
 var speed_factor:float=float(live_character_stats().move_speed) if f==hero else (float(f.current_stats().move_speed) if not f.timed_buffs.is_empty() else 1.0)
 var desired:=motion*speed*speed_factor
 var response:=ramp if desired.length_squared()>4.0 else brake
 apply_locomotion(f,desired,response,plant)

func move_free_player(motion: Vector2, ground: bool, town: bool=false) -> void:
 var base_speed:=Vector2(275,205) if town else (Vector2(366,269) if ground else Vector2(309,228))
 var desired:=motion*base_speed*float(live_character_stats().move_speed)
 var response:=76.0 if town else (79.0 if ground else 64.0)
 if motion.is_zero_approx():
  response=108.0 if town else (134.0 if ground else 91.0)
 elif (desired-hero.locomotion).dot(hero.locomotion)<0.0:
  # Spend the stronger steering response removing old momentum; keep a gradual launch.
  response=135.0 if town else (159.0 if ground else 116.0)
 apply_locomotion(hero,desired,response,ground,town,true)

func apply_locomotion(f: Fighter, desired: Vector2, response: float, plant: bool, town: bool=false, stop_at_bound: bool=false) -> void:
 f.locomotion=f.locomotion.move_toward(desired,response)
 var prior:=f.p
 var next:=prior+f.locomotion/60.0
 f.p=next
 if town:
  f.p=f.p.clamp(Vector2(186,476),Vector2(1160,608))
 else:
  clamp_to_stage(f)
 if stop_at_bound:
  if next.x!=f.p.x:
   f.locomotion.x=0.0
  if next.y!=f.p.y:
   f.locomotion.y=0.0
 if plant and f.z<.5:
  var moved:=f.p.distance_to(prior)
  if moved>.32:
   f.walking=true
   f.gait_travel+=moved

func update_face(f: Fighter,x: float) -> void:
 if absf(x)<.31:
  f.face_frames=0
  return
 var wanted:=1 if x>0 else -1
 if f.face_intent!=wanted:
  f.face_intent=wanted
  f.face_frames=0
 f.face_frames+=1
 if f.face_frames>=3 and f.locomotion.x*float(wanted)>=-16.0:
  f.face=wanted

func choose_player(motion: Vector2) -> void:
 var f:=hero
 var input:=motion.limit_length()
 var used:=false
 # The defensive cancel takes precedence over any queued attack.
 for i in buffer.size():
  if buffer[i].key!="dodge":continue
  if consume(f,"dodge",input):
   buffer.remove_at(i)
   used=true
  break
 for i in buffer.size() if not used else 0:
  var a: String=buffer[i].key
  if consume(f,a,input):
   buffer.remove_at(i)
   used=true
   break
 if not used and phase=="fight" and f.basic_chain_pause==0 and (held_attack_key or "attack" in touch_pad.values()):
  consume(f,"attack",input)
 if f.lock>0:
  f.locomotion=Vector2.ZERO
  return
 if f.move.begins_with("knight_"):
  Knight.movement(self,f,input)
 elif f.move=="":
  move_free_player(input,f.z<.5)
  update_face(f,input.x)
 elif f.move=="dodge":
  f.locomotion=f.locomotion.move_toward(Vector2.ZERO,98.0)
  if f.age<18:
   var t0:=float(f.age)/18.0
   var t1:=float(f.age+1)/18.0
   var dodge_speed: float=(278.0 if not f.air_dodge_used else 199.0)*(pow(1.0-t0,1.7)-pow(1.0-t1,1.7))
   f.p+=f.dodge_dir*Vector2(dodge_speed,dodge_speed*.70)
 elif f.move=="tide_dash":
  if f.age>=5 and f.age<=23:
   if absf(input.x)>.67 and int(signf(input.x))!=f.face and not f.turned and f.hit_ids.is_empty() and aim_target(f)==null:
    f.face=int(signf(input.x))
    f.turned=true
    f.aim_id=-1
   var steer_y:=target_steer(f,input)*252.0
   var drive:=lerpf(14.0,23.0,sin(PI*(f.age-4)/20.0))+(1.65*maxi(f.rush_stage-1,0))
   f.p.x+=f.face*drive
   move_input(f,Vector2(0,signf(steer_y)),Vector2(0,absf(steer_y)),36.0,false)
  else:
   move_input(f,input,Vector2(72,130),32.0,false)
 elif f.move=="pikeheavy":
  if f.age<10 and absf(input.x)>.58 and not f.turned and int(signf(input.x))!=f.face and aim_target(f)==null:
   f.face=int(signf(input.x))
   f.turned=true
   f.aim_id=-1
  move_input(f,Vector2(target_strafe(f,input.x),target_steer(f,input)),Vector2(165,190),31.0,false)
  var impact: int=Fighter.Action.pikeheavy[0]
  if f.age>=impact-4 and f.age<=impact+7:
   f.p.x+=f.face*sin(PI*float(f.age-impact+5)/13.0)*5.5
 elif f.move=="rapid_thrust":
  var pulse:=f.rapid_pulse()
  if pulse>=0:
   f.p.x+=f.face*(4.0+2.0*pulse)
  if f.age<int(Fighter.RAPID_IMPACTS[2][0])+3:
   move_input(f,Vector2(0,target_steer(f,input)),Vector2(0,120),24.0,false)
 elif f.move in ["pikeair","sky_chase"] and (f.z>0.0 or f.move=="sky_chase"):
  var target:=air_target(f.aim_id,505.0)
  if target!=null and f.age>=2 and f.age<=(26 if f.move=="sky_chase" else 14):
   var offset:=target.p-f.p
   var follow_x: float=clampf((absf(offset.x)-105.0)/50.0,0.0,1.0)*signf(offset.x)
   var y: float=target_steer(f,input)
   move_input(f,Vector2(follow_x,y),Vector2(1240,400) if f.move=="sky_chase" else Vector2(287,208),205.0 if f.move=="sky_chase" else 58.0,false,255.0 if f.move=="sky_chase" else 68.0)
  else:
   move_input(f,input,Vector2(188,146),30.0,false)
 elif f.move=="tide_break":
  move_input(f,Vector2(target_strafe(f,input.x),target_steer(f,input)),Vector2(143,155),38.0,false)
  var row: Array=Fighter.Action[f.move]
  var wind:=Motion.accent(f.move,f.age,int(row[0]),int(row[1]))
  if f.move=="tide_break" and f.z>0.0 and f.age==int(row[0])-8:
   f.follow_float=0
   f.vz=-330.0
  if f.age<=int(row[0])+4:
   f.p.x+=float(f.face)*5.0*wind
 elif f.move=="eddy_cast":
  if aim_target(f)==null:update_face(f,input.x)
  move_input(f,Vector2(target_strafe(f,input.x),target_steer(f,input)),Vector2(118,111),24.0,false)
 elif f.move in ["pikeair","pike_dive"]:
  move_input(f,input,Vector2(180,144),28.0,false)
 else:
  f.locomotion=f.locomotion.move_toward(Vector2.ZERO,86.0)
 clamp_to_stage(f)

func update_supply_clock()->void:
 if journey_route.is_empty():return
 supply_notice_ticks=maxi(0,supply_notice_ticks-1)
 for key in supply_cooldowns.keys():
  supply_cooldowns[key]=maxi(0,int(supply_cooldowns[key])-1)
 mana_timer+=1
 if mana_timer>=Supply.REGEN_TICKS:
  mana_timer=0
  var snapshot:=live_character_stats()
  max_mp=int(snapshot.get("max_mp",Supply.BASE_MP))
  mana_regen_fraction+=float(snapshot.get("mp_regen",4))
  var recovered:=floori(mana_regen_fraction)
  mana_regen_fraction-=float(recovered)
  current_mp=clampi(current_mp+recovered,0,max_mp)

func pay_mana(key:String)->void:
 if not journey_route.is_empty():current_mp-=int(Supply.COSTS.get(key,0))

func consume(f: Fighter, a: String, motion: Vector2) -> bool:
 if not action_unlocked(a) or a.begins_with("swap"):
  return false
 if f.lock>0:
  return false
 if not journey_route.is_empty() and current_mp<int(Supply.COSTS.get(a,0)):
  return false
 if using_knight():return Knight.try_action(self,f,a,motion)
 var on_ground:=f.z<=0 and f.vz<=0
 var free:=f.move==""
 var recover:=false
 if f.move in Fighter.Action:
  var row: Array=Fighter.Action[f.move]
  var threshold:=Motion.link_tick(f.move,row[0],row[1],row[2])
  recover=f.age>=threshold
 if f.move=="eddy_cast":
  recover=false
 if f.move=="sky_chase" and f.chase_link and f.age<29:
  recover=false
 var move_for_key: String={"chase":"sky_chase","break":"tide_break","launch":"spear_lift","lift":"rapid_thrust","skill":"pikeheavy" if on_ground else "pike_dive","rush":"tide_dash","eddy":"eddy_cast","ult":"ritual_cast"}.get(a,a)
 var skill_ready:=free or recover or (move_for_key in ECHO_MOVES and can_echo_move(f))
 if not f.hit_ids.is_empty() and not f.live() and not (f.move=="sky_chase" and f.chase_link and f.age<29) and move_for_key in HIT_LINKS.get(f.move,[]):
  if f.move!="rapid_thrust" or f.age>=int(Fighter.RAPID_IMPACTS[2][0])+int(Fighter.RAPID_IMPACTS[2][1]):
   skill_ready=true
 # A dodge cancels the action directly, unlike chaining into another skill.
 var dodge_cancel:=f.slot==1 and f.move in ECHO_MOVES
 if a=="dodge" and (on_ground or not f.air_dodge_used) and (free or recover or dodge_cancel) and f.dodge_cd==0:
  var dir:=motion.normalized() if motion.length()>.18 else Vector2(f.face,0)
  f.dodge_dir=dir
  f.speed=Vector2.ZERO
  if not on_ground:
   f.air_dodge_used=true
   f.vz=clampf(f.vz,-118,118)
   f.follow_float=0
  f.start("dodge")
  play("dodge")
  f.dodge_reward=false
  f.dodge_cd=DODGE_CD
  fx.append({"p":f.p,"life":17,"kind":"dust","face":f.face})
  return true
 if a=="jump" and on_ground and (free or recover):
  f.vz=438
  f.ground=1
  f.start("")
  if absf(motion.x)>.24:
   f.face=1 if motion.x>0 else -1
  fx.append({"p":f.p,"life":12,"kind":"dust","face":f.face})
  play("jump")
  return true
 if a=="jump" and f.move in ["lift","spear_lift"] and f.age>=int(Fighter.Action[f.move][0])+1 and not f.hit_ids.is_empty() and f.z<1:
  var previous_target:=f.aim_id
  f.vz=474
  f.start("")
  f.aim_id=previous_target
  play("jump")
  return true
 if a=="attack":
  var chain: Array=CHAINS[f.slot]
  if not on_ground:
   if not f.air_used and (free or recover or (f.move=="sky_chase" and skill_ready)):
    f.air_used=true
    begin_player(AIR[f.slot],motion)
    return true
  elif free:
   begin_player(chain[0],motion)
   return true
  elif recover and f.move in [chain[0],chain[1]]:
   begin_player(chain[1] if f.move==chain[0] else chain[2],motion)
   return true
 if a=="chase" and skill_ready and f.chase_cd==0:
  pay_mana(a)
  begin_player("sky_chase",motion)
  var target:=air_target(f.aim_id,505.0)
  if target!=null:
   f.vz=clampf((target.z-f.z)*4.0+235.0,120.0,430.0)
  elif not on_ground:
   f.vz=maxf(f.vz,25.0)
  f.chase_cd=CHASE_CD
  return true
 if a=="break" and skill_ready and f.break_cd==0:
  pay_mana(a)
  begin_player("tide_break",motion)
  if not on_ground:
   f.follow_float=int(Fighter.Action.tide_break[0])-8
   f.vz=clampf(f.vz,22.0,70.0)
  f.break_cd=BREAK_CD
  return true
 if a=="launch" and on_ground and skill_ready and f.lift_cd==0:
  pay_mana(a)
  begin_player("spear_lift",motion)
  f.lift_cd=LIFT_CD
  return true
 if a=="lift" and on_ground and skill_ready and f.skill_cd==0:
  pay_mana(a)
  begin_player("rapid_thrust",motion)
  f.skill_cd=RAPID_CD
  return true
 if a=="skill" and f.second_cd==0 and skill_ready:
  var special: String="pikeheavy" if on_ground else "pike_dive"
  pay_mana(a)
  begin_player(special,motion)
  if not on_ground:
   f.follow_float=0
   f.vz=-400
  f.second_cd=SECOND_CD
  return true
 if a=="rush" and on_ground and skill_ready and f.rush_cd==0:
  if f.rush_left==0:
   f.rush_stage=0
  pay_mana(a)
  begin_player("tide_dash",motion)
  f.rush_stage+=1
  if f.rush_stage<3:
   f.rush_left=RUSH_LINK_TICKS
  else:
   f.rush_left=0
   f.rush_cd=RUSH_CD
  return true
 if a=="eddy" and on_ground and f.eddy_cd==0 and skill_ready:
  pay_mana(a)
  begin_player("eddy_cast",motion)
  f.eddy_cd=EDDY_CD
  return true
 if a=="ult" and on_ground and f.ult_cd==0 and skill_ready:
  pay_mana(a)
  begin_player("ritual_cast",motion)
  f.ult_cd=ULT_CD
  banner=Painter.Awakening.HOLD_TICKS
  banner_slot=f.slot
  banner_kind="ult"
  rumble=6.5
  play(["surge","pike","bell"][f.slot])
  return true
 return false

func update_casts(f: Fighter)->void:
 if f.move in ["pikeheavy","pike_dive","spear_lift","tide_dash"]:
  var row: Array=Fighter.Action[f.move]
  if f.age==int(row[0])+int(row[1])-2:
   var key: String={"spear_lift":"sweep_fx","tide_dash":"rush_fx"}.get(f.move,"heavy_fx")
   fx.append({"kind":"tail","p":f.p-Vector2(0,f.z+50),"life":18,"face":f.face,"width":float(row[3]),"texture":key})
 if f.landed_effect:
  return
 if f.move not in ["eddy_cast","ritual_cast","sky_chase"] or f.age<int(Fighter.Action[f.move][0]):
  return
 f.landed_effect=true
 var ritual:=f.move=="ritual_cast"
 var center:=f.p+Vector2(f.face*(248.0 if ritual else 130.0),0)
 center.x=clampf(center.x,125.0,1155.0)
 var field:=TideField.new("ritual" if ritual else "eddy",center,f.id)
 field.detached=not ritual and f.echo_actor
 field.actor_p=f.p
 field.actor_face=f.face
 fields.append(field)
 if ritual:
  rumble=maxf(rumble,6.0)
  flash=.22
 play("skill_ultimate" if ritual else "skill_eddy")

func advance_fields() -> void:
 for i in range(fields.size()-1,-1,-1):
  var field:=fields[i]
  if field.kind=="eddy" and not field.detached:
   if hero.move!="eddy_cast":
    fields.remove_at(i)
    continue
   field.actor_p=hero.p
   field.actor_face=hero.face
   field.center=hero.p+Vector2(hero.face*108.0,0)
   field.center.x=clampf(field.center.x,90.0,1190.0)
  field.age+=1
  if field.finished():
   fields.remove_at(i)
   continue
  var hit_any:=false
  for enemy in mobs:
   if enemy.hp<=0 or not field.includes(enemy.p,enemy.z):
    continue
   if not enemy.super_armor() and enemy.z<12.0 and enemy.p.distance_to(field.center)>12.0:
    enemy.p=enemy.p.move_toward(field.center,2.8 if field.kind=="eddy" else 3.5)
    enemy.locomotion*=.80
   if field.has_pulse():
    hit_any=true
    hit_field(field,enemy)
  if field.has_pulse():
   if field.kind=="ritual":
    play("surge" if field.final_pulse() else "pike")
    rumble=maxf(rumble,13.0 if field.final_pulse() else 5.0)
    flash=maxf(flash,.50 if field.final_pulse() else .17)
    if hit_any and field.final_pulse():
     hitstop=maxi(hitstop,6)
   elif hit_any and field.final_pulse():
    hitstop=maxi(hitstop,2)
    play("bell")
   field.pulse+=1

func hit_field(field: TideField, enemy: Fighter) -> void:
 var damage:=int(field.config.damage[field.pulse])
 if Forge.protected_target(self,enemy):
  damage=maxi(1,roundi(damage*.70))
 if enemy.is_boss():
  if enemy.is_broken():
   damage=roundi(damage*1.10)
  else:
   damage=roundi(damage*.76)
   damage_poise(enemy,(18 if field.final_pulse() else 8) if field.kind=="ritual" else (10 if field.final_pulse() else 6))
 damage=player_stat_damage(hero,enemy,float(damage)*journey_attack,"magical" if field.kind=="ritual" else "physical","ritual_cast" if field.kind=="ritual" else "eddy_cast")
 if damage<=0:return
 var effective_damage:=mini(enemy.hp,damage)
 enemy.hp=maxi(0,enemy.hp-damage)
 after_stat_hit(enemy,effective_damage)
 enemy.flash=6
 if not enemy.super_armor():
  enemy.start("")
  enemy.lock=maxi(enemy.lock,12 if field.final_pulse() else 7)
  if field.final_pulse() and field.kind=="ritual":
   enemy.z=maxf(enemy.z,1.0)
   enemy.vz=maxf(enemy.vz,325.0)
 combo+=1
 combo_age=105
 contact(hero,enemy,damage,2 if field.final_pulse() else 1,false,false)
 trace.append({"tick":tick,"event":field.kind,"move":field.kind,"attacker":field.source,"target":enemy.id,"pulse":field.pulse})
 if trace.size()>220:
  trace.pop_front()

func apply_attack(f: Fighter)->void:
 if f==hero and using_knight():
  var enhanced:=f.knight_gather
  Knight.gather(self,f)
  if f.stat_action_advanced and Knight.CHAINS.has(f.move) and f.age==int(f.attack_row()[0]):
   if f.move=="knight_fold" and (f.age==36 or (f.age==19 and not enhanced)):
    var draw_in:Array=Knight.ACTIONS.knight_fold
    Knight.pull(self,f,float(draw_in[3]),float(draw_in[4]),false)
 Forest.strike_props(self,f)
 Forge.hit_kiln(self,f)
 if not is_abyss_room():Front.attack(self,f)
 End.hit_prism(self,f)
 for enemy in mobs:
  if enemy.hp>0 and f.intersects(enemy) and not f.hit_ids.has(enemy.id):
   hit(f,enemy)

func air_target(id: int,reach: float) -> Fighter:
 for e in mobs:
  if e.id==id and e.hp>0 and (e.z>4.0 or (e.z>0.0 and e.vz>0.0)) and absf(e.p.x-hero.p.x)<=reach and absf(e.p.y-hero.p.y)<137.0:
   return e
 return null

# Reachable targets outrank joystick preference. The stick breaks close ties,
# not eligibility. Each movement-assisted skill has a bounded approach budget.
const AIM_APPROACH:={"tide_dash":184.0,"sky_chase":207.0,"pikeheavy":72.0,"tide_break":77.0,
 "knight_rise":133.0,"knight_drive":158.0,"knight_pursuit":125.0,
 "knight_drop":37.0,"knight_break":80.0,"knight_sweep":48.0,"knight_fold":43.0,"knight_ult":28.0}
const AIM_LANE_CORRECTION:={"tide_dash":31.0,"sky_chase":45.0,"pikeheavy":31.0,"tide_break":29.0,
 "pike_dive":23.0,"pikeair":18.0,"rapid_thrust":24.0,"eddy_cast":16.0,
 "knight_rise":32.0,"knight_drive":25.0,"knight_pursuit":27.0,
 "knight_drop":31.0,"knight_break":29.0,"knight_sweep":23.0,"knight_fold":28.0,"knight_ult":28.0}

func select_target(move:String,motion:Vector2)->Fighter:
 var row:Array=Fighter.Action[move]
 var reach:=float(row[3])
 var lane:=float(row[4])
 var radius_x:=reach+float(AIM_APPROACH.get(move,24.0))
 var radius_y:=lane+float(AIM_LANE_CORRECTION.get(move,0.0))
 var air_follow:=move in ["pikeair","sky_chase","tide_break","knight_pursuit","knight_drop","knight_break"]
 var best:Fighter=null
 var score:=INF
 for m in mobs:
  if m.hp<=0 or (move not in ["eddy_cast","ritual_cast"] and not hero.vertical_reach(m.z,row)):continue
  if move=="sky_chase" and not (m.z>4.0 or (m.z>0.0 and m.vz>0.0)):continue
  var d:=m.p-hero.p
  var x:=absf(d.x)
  var y:=absf(d.y)
  if x>radius_x or y>radius_y:continue
  var body_pad:=30.0 if m.type=="warden" else 20.0
  var distance:=x+y*2.05
  var needs_move:=maxf(0.0,x-reach-body_pad)+maxf(0.0,y-lane)*2.5
  var bias:float=motion.limit_length().dot(d.normalized())*70.0 if motion.length()>.22 else 0.0
  var rank:=distance+needs_move*2.1-bias
  if air_follow and m.z>4.0:
   rank-=80.0
   if m.id==hero.aim_id:rank-=43.0
  if rank<score:
   score=rank
   best=m
 return best

func aim_target(f:Fighter)->Fighter:
 if f.aim_id<0 or not Fighter.Action.has(f.move):return null
 var row:Array=f.attack_row()
 for enemy in mobs:
  if enemy.id!=f.aim_id or enemy.hp<=0:continue
  var d:=enemy.p-f.p
  if d.x*f.face< -27.0 or absf(d.y)>float(row[4])+65.0 or absf(d.x)>float(row[3])+215.0:break
  return enemy
 return null

func target_steer(f:Fighter,motion:Vector2)->float:
 var enemy:=aim_target(f)
 if enemy==null:return motion.y
 var gap:=enemy.p.y-f.p.y
 if absf(gap)<10.0:
  # Small movements can still be steered; don't walk out of the locked lane.
  return motion.y*.27
 return clampf(gap/42.0,-1.0,1.0)

func target_strafe(f:Fighter,motion_x:float)->float:
 var enemy:=aim_target(f)
 if enemy==null:return motion_x
 var gap:float=(enemy.p.x-f.p.x)*f.face
 if gap<76.0:return 0.0
 return f.face*maxf(clampf((gap-float(f.attack_row()[3])*.76)/96.0,0.0,.85), maxf(0.0,motion_x*f.face)*.42)

func can_echo_move(f: Fighter) -> bool:
 if echo_charges==0 or f.move not in ECHO_MOVES:
  return false
 var row: Array=Fighter.Action[f.move]
 if f.age<maxi(4,int(row[0])-5):
  return false
 match f.move:
  "eddy_cast":
   if f.age<8:
    return false
   if not f.landed_effect:
    return true
   return fields.any(func(field):return field.kind=="eddy" and not field.detached)
  "ritual_cast":
   return f.age<36
  "rapid_thrust":
   return f.age<28
  "sky_chase":
   return f.age<(29 if f.chase_link else 21)
 return f.age<int(row[0])+int(row[1])

func split_echo(from: Fighter, next: String) -> void:
 echo_charges-=1
 trace.append({"tick":tick,"event":"afterimage","move":from.move,"next":next,"attacker":from.id,"target":-1})
 play("bell")
 if from.move=="eddy_cast" and from.landed_effect:
  for field in fields:
   if field.kind=="eddy" and not field.detached:
    field.detached=true
    field.actor_p=from.p
    field.actor_face=from.face
    return
 var ghost:=Fighter.new(from.id,"hero",from.p,1)
 ghost.slot=from.slot
 ghost.start(from.move)
 ghost.age=from.age
 ghost.z=from.z
 ghost.vz=from.vz
 ghost.follow_float=from.follow_float
 ghost.face=from.face
 ghost.aim_id=from.aim_id
 ghost.rush_stage=from.rush_stage
 ghost.landed_effect=from.landed_effect
 ghost.chase_link=from.chase_link
 ghost.hit_ids=from.hit_ids.duplicate()
 ghost.echo_actor=true
 ghost.echo_fresh=true
 ghost.snapshot()
 echoes.append(ghost)

func advance_echoes() -> void:
 for i in range(echoes.size()-1,-1,-1):
  var f:=echoes[i]
  f.snapshot()
  if f.echo_fresh:
   f.echo_fresh=false
  else:
   advance(f)
  if f.move.is_empty():
   echoes.remove_at(i)
   continue
  if f.move=="tide_dash" and f.age>=5 and f.age<=23:
   f.p.x+=f.face*(lerpf(14.0,23.0,sin(PI*(f.age-4)/20.0))+1.65*maxi(f.rush_stage-1,0))
  elif f.move=="rapid_thrust" and f.rapid_pulse()>=0:
   f.p.x+=f.face*(4.0+2.0*f.rapid_pulse())
  elif f.move=="tide_break" and f.z>0.0 and f.age==12:
   f.follow_float=0
   f.vz=-330.0
  elif f.move=="sky_chase" and f.age<=22:
   for m in mobs:
    if m.id==f.aim_id and m.hp>0:
     var d: Vector2=m.p-f.p
     f.p+=Vector2(float(f.face)*clampf((d.x*f.face-105.0)*.09,0.0,14.0),clampf(d.y*.14,-5.0,5.0))
     break
  clamp_to_stage(f)
  update_casts(f)
  if f.live():
   apply_attack(f)

func begin_player(move: String,motion: Vector2) -> void:
 if move in ECHO_MOVES and can_echo_move(hero):
  split_echo(hero,move)
 var target:=select_target(move,motion)
 if target!=null:
  if absf(target.p.x-hero.p.x)>9.0:hero.face=1 if target.p.x>hero.p.x else -1
 elif absf(motion.x)>.30:
  hero.face=1 if motion.x>0 else -1
 # Bleed off the lunge on a chain so a quick input cannot coast past the
 # selected target during the next weapon's wind-up.
 if hero.move=="sky_chase" and target!=null and absf(motion.x)<.38:
  hero.locomotion.x=clampf(hero.locomotion.x,-235.0,235.0)
 hero.face_intent=hero.face
 hero.start(move)
 if target!=null:
  hero.aim_id=target.id
 if move.begins_with("knight_"):
  play({"knight_rise":"spear_lift","knight_drive":"skill_dash","knight_ult":"ritual_cast","knight_drop":"pikeheavy","knight_break":"tide_break","knight_fold":"pikeheavy"}.get(move,"swing"))
 else:play(move if move in ["spear_lift","pikeheavy","pike_dive","tide_dash","eddy_cast","ritual_cast","sky_chase","tide_break"] else ("repeated_thrust" if move=="rapid_thrust" else ("air" if move in AIR else "swing")))
 record("move",hero,null)

func damage_poise(f: Fighter,amount: int) -> void:
 if not f.is_boss() or f.is_broken() or f.hp<=0:
  return
 f.poise=maxi(0,f.poise-roundi(float(amount)*(1.40 if f.weak else 1.0)))
 if f.poise>0:
  return
 f.broken_ticks=Fighter.BREAK_TICKS
 f.weak=false
 f.basic_guard=0
 f.basic_window=0
 f.basic_flinches=0
 f.stagger=0
 f.juggle_age=0
 f.start("")
 f.locomotion=Vector2.ZERO
 f.speed=Vector2.ZERO
 f.lock=0
 f.wait=0
 fx.append({"kind":"boss_break","p":f.p,"z":f.z,"life":BREAK_FX_TICKS})
 hitstop=maxi(hitstop,8)
 rumble=maxf(rumble,9.0)
 play("boss_break")
 if journey_route=="citadel" and room==route_length() and not is_abyss_room():commission_run_feats["boss_break"]=1
 if hero!=null:
  var refund:=int(live_character_stats()._traits.get("break_mp",0))
  current_mp=mini(max_mp,current_mp+refund)
 record("break",hero,f)

func warden_intent(e: Fighter,d: Vector2) -> String:
 if e.forest_alpha:
  if e.hp*100<e.max_hp*57 and not e.banner_issued and absf(d.x)<440.0:
   return "alpha_howl"
  return "alpha_bite" if absf(d.y)<55.0 and absf(d.x)<295.0 else ""
 if journey_route=="furnace" and e.boss_pattern%3==0:
  var kiln:=Forge.lit_kiln(self)
  if not kiln.is_empty() and e.p.distance_to(kiln.p)>155.0:
   return "furnace_step"
 if area_pattern=="siege" and e.hp*2<e.max_hp and not e.banner_issued and int(front_props.get("horn_hp",0))>0:
  return "warden_banner"
 if e.boss_pattern%3==1:
  if area_pattern=="bell" and absf(d.x)<298.0:
   return "warden_bell"
  if area_pattern=="aerie" and absf(d.x)<327.0 and absf(d.y)<61.0:
   return "warden_sky"
  if area_pattern in ["abyss","ordeal","regional_abyss"] and absf(d.x)<390.0 and absf(d.y)<46.0:
   return "abyss_lance"
 if absf(d.y)<53.0 and absf(d.x)>=210.0 and absf(d.x)<=454.0:
  return "warden_charge"
 if absf(d.x)>215.0 or absf(d.y)>92.0:
  return ""
 if absf(d.y)>52.0 or e.boss_pattern%3==2:
  return "warden_stomp"
 return "boss" if e.boss_pattern%3==0 else "sweep"

func promoted_boss_intent(e:Fighter,d:Vector2)->String:
 # These are the original archetype animations and hitboxes, not warden attacks.
 match e.type:
  "raider":
   if e.adventure_art==8 and absf(d.x)<179.0 and absf(d.y)<35.0:return "wolf_lunge"
   if absf(d.x)<143.0 and absf(d.y)<33.0 and (e.boss_pattern%2==1 or absf(d.x)>=81.0):return "raider_counter"
   if absf(d.x)<81.0 and absf(d.y)<30.0:return "enemy"
  "guard":
   if absf(d.x)<181.0 and absf(d.y)<42.0 and (e.boss_pattern%2==1 or absf(d.x)>=80.0):return "guard_counter"
   if absf(d.x)<80.0 and absf(d.y)<31.0:return "guard"
  "crusher":
   if absf(d.x)<155.0 and absf(d.y)<60.0:return "crusher_slam"
  "sentry":
   if absf(d.x)<550.0 and absf(d.y)<27.0:return "sentry_fire"
 return ""

func drive_enemy(e: Fighter) -> void:
 if e.knight_pull>0:
  var offset:=e.knight_pull_target-e.p
  e.p+=offset.limit_length(27.0)
  e.knight_pull-=1
  clamp_to_stage(e)
 if e.is_broken() or e.move!="" or e.lock>0 or e.z>0.1 or e.ground<8:
  e.locomotion=e.locomotion.move_toward(Vector2.ZERO,22.0)
  return
 if not is_abyss_room() and Front.retreating(self,e):
  var escape_motion:=(Front.GOAL-e.p).normalized()
  update_face(e,escape_motion.x)
  move_input(e,escape_motion,Vector2(224,132),22.0,true)
  return
 var d:=hero.p-e.p
 if e.weak and e.wait>0:
  e.locomotion=Vector2.ZERO
  return
 e.weak=false
 if absf(d.x)>24.0:
  update_face(e,signf(d.x))
 if not e.abyss_species.is_empty():
  var intent:=RegionalAbyss.intent(e.abyss_species,d,e.boss_pattern)
  if not intent.is_empty() and e.wait<=0:
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.boss_pattern+=1
   e.start(intent)
   play("boss_warn" if e.is_boss() else "windup")
   return
  var stop:=122.0 if e.is_boss() else 73.0
  var pace:=112.0 if e.abyss_species in ["brass","cinder"] else 155.0
  var push:=Vector2(signf(d.x)*smoothstep(stop,stop+64.0,absf(d.x)),clampf(d.y/62.0,-1.0,1.0))
  move_input(e,push.limit_length(),Vector2(pace,pace*.71),12.0,true)
  return
 if e.type=="warden" and e.wait<=0:
  var intent:=warden_intent(e,d)
  if intent!="":
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.boss_pattern+=1
   e.start(intent)
   play("boss_warn")
   return
 if e.promoted_boss and e.wait<=0:
  var intent:=promoted_boss_intent(e,d)
  if not intent.is_empty():
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.boss_pattern+=1
   e.start(intent)
   play("boss_warn")
   return
 if e.type=="sentry":
  if not e.promoted_boss and e.wait<=0 and absf(d.y)<28.0 and absf(d.x)<555.0:
   e.locomotion=Vector2.ZERO
   e.face=1 if d.x>=0 else -1
   e.start("sentry_fire")
   return
  var spacing:=signf(d.x)*clampf((absf(d.x)-300.0)/100.0,-.65,1.0)
  move_input(e,Vector2(spacing,clampf(d.y/85.0,-1.0,1.0)).limit_length(),Vector2(106,88),11.0,true)
  return
 if e.adventure_art==8 and e.type=="raider" and e.wait<=0 and absf(d.x)<180.0 and absf(d.y)<35.0:
  e.face=1 if d.x>=0.0 else -1
  e.locomotion=Vector2.ZERO
  e.start("wolf_lunge")
  play("windup")
  return
 if e.adventure_art==10 and e.type=="raider" and e.wait<=0 and absf(d.x)<292.0 and absf(d.x)>70.0 and absf(d.y)<52.0:
  e.face=1 if d.x>=0.0 else -1
  e.locomotion=Vector2.ZERO
  e.start("gargoyle_stoop")
  play("windup")
  return
 if e.type=="crusher" and e.wait<=0 and absf(d.x)<138.0 and absf(d.y)<53.0:
  e.locomotion=Vector2.ZERO
  e.face=1 if d.x>=0 else -1
  e.start("crusher_slam")
  play("windup")
  return
 if e.basic_guard>0 and e.wait<=0 and e.type!="warden":
  var counter: String={"warden":"warden_counter","guard":"guard_counter","raider":"raider_counter","crusher":"crusher_slam"}[e.type]
  var stats: Array=Fighter.Action[counter]
  if absf(d.x)<float(stats[3])-9.0 and absf(d.y)<float(stats[4])-5.0:
   e.face=1 if d.x>=0 else -1
   e.locomotion=Vector2.ZERO
   e.start(counter)
   play("shield_cast" if e.type=="guard" else ("boss" if e.type=="warden" else "pike"))
   return
 if e.type not in ["crusher","warden"] and e.wait<=0 and absf(d.y)<32.0 and absf(d.x)<82.0:
  e.locomotion=Vector2.ZERO
  e.start("guard" if e.type=="guard" else "enemy")
  return
 var approach_x:=signf(d.x)*smoothstep(64.0 if e.type!="warden" else 121.0,134.0 if e.type!="warden" else 206.0,absf(d.x))
 var approach_y:=signf(d.y)*smoothstep(9.0,56.0,absf(d.y))
 var pace:=124.0 if e.type=="warden" else (152.0 if e.type=="raider" else (94.0 if e.type=="crusher" else 115.0))
 pace*=float(Harbor.Catalog.tier(journey_difficulty).pace)*(1.09 if e.promoted_boss else 1.0)
 if e.type=="raider" and area_pattern in ["wolves","hunt","chase"] and absf(d.x)>102.0:
  # Side flank uses a stable per-actor lane instead of fighting for the same spot.
  var side: float=1.0 if e.id%2==0 else -1.0
  var lane:=clampf(hero.p.y+side*62.0,MIN_Y+12,MAX_Y-12)
  approach_y=clampf((lane-e.p.y)*.025,-1.0,1.0)
  pace+=28.0
 move_input(e,Vector2(approach_x,approach_y).limit_length(),Vector2(pace,pace*.78),12.0,true)
 for other in mobs:
  if other!=e and other.hp>0 and e.p.distance_squared_to(other.p)<784:
   e.p+=e.p.direction_to(other.p)*-.47
 clamp_to_stage(e)

func knight_ground_hit(target:Fighter)->void:
 fx.append({"kind":"land","p":target.p,"life":20,"face":target.impact_face,"strength":3,"width":110})
 rumble=maxf(rumble,4.8)

func hit(source: Fighter,target: Fighter) -> void:
 source.hit_ids[target.id]=true
 var row: Array=source.attack_row()
 var was_air:=target.z>4.0
 var damage:=int(row[7])
 var friendly:=source.type=="hero"
 if friendly:
  damage=player_stat_damage(source,target,float(damage)*journey_attack,"magical" if source.move in ["wave","surge","bell1","bell2","bell3","bellair","bell_ring","bell_ult"] else "physical")
  if damage<=0:return
  if journey_pieces>=3 and source.move=="tide_dash" and source.rush_stage==3:
   damage=roundi(float(damage)*1.42)
  if journey_pieces>=2 and target.is_broken():
   damage=roundi(float(damage)*1.08)
 var basic:=friendly and source.move in ["pike1","pike2","pike3","pikeair","knight_one","knight_two","knight_three","knight_air"]
 if friendly and target.weak:
  damage+=9
 if not friendly:
  var heavy:=source.move in ["abyss_maul","abyss_maul_advance","abyss_glass_cross","sweep","crusher_slam","warden_charge","warden_stomp","warden_counter","gargoyle_stoop","warden_bell","warden_sky","abyss_lance"]
  var keeps_move:=target.super_armor()
  var recoil_face:=source.face
  if source.move in ["warden_stomp","abyss_maul"] and absf(hero.p.x-source.p.x)>8.0:
   recoil_face=int(signf(hero.p.x-source.p.x))
  var prior_hp:=target.hp
  var guarded:=using_knight() and target.knight_guard_ticks>0
  var incoming_element:String="ice" if source.adventure_art==10 else ("dark" if source.move=="abyss_lance" else ("light" if source.adventure_art==11 else ""))
  var guard_side:=int(signf(source.p.x-hero.p.x)) if absf(source.p.x-hero.p.x)>1.0 else -recoil_face
  hurt_hero(damage,recoil_face,heavy,260.0 if source.move=="sweep" else 0.0,"magical" if source.move in ["abyss_lance","warden_bell"] else "physical",incoming_element,false,not source.is_boss(),guard_side)
  if target.hp<prior_hp and source.adventure_art==12 and heavy:hero.apply_debuff("bleed",3*Stats.TICKS_PER_SECOND,2.0)
  contact(source,target,prior_hp-target.hp,3 if heavy else 2,guarded,true)
  target.impact_face=recoil_face
  if keeps_move:
   fx.append({"kind":"armor","p":target.p-Vector2(0,target.z),"life":12})
  record("hit",source,target)
  return
 var armored:=target.super_armor()
 if Forest.active_root(self,target):
  damage=maxi(1,roundi(damage*.75))
 if Forge.protected_target(self,target):
  damage=maxi(1,roundi(damage*.70))
 if target.is_boss() and not target.is_broken():
  damage=roundi(damage*.76)
  var strain: int={"pike1":5,"pike2":6,"pike3":9,"pikeair":7,"spear_lift":18,"pikeheavy":20,"tide_dash":15,"sky_chase":11,"pike_dive":20,"tide_break":27}.get(source.move,9)
  if source.move=="rapid_thrust":
   strain=13 if source.rapid_pulse()==2 else 7
  if Knight.CHAIN_POISE.has(source.move):
   strain=Knight.CHAIN_POISE[source.move][Knight.pulse(source.move,source.age)]
  elif Knight.POISE.has(source.move):strain=Knight.POISE[source.move]
  damage_poise(target,strain)
  armored=target.super_armor()
 elif target.is_broken():
  damage=roundi(damage*1.10)
 var blocked:=false
 if not target.is_broken() and target.type=="guard" and target.move=="" and target.lock==0 and target.z<1 and source.z<1:
  if (source.p.x-target.p.x)*target.face>0 and source.move not in ["lift","cut3","dashcut","wave","surge","pike_ult","bell_ult","spear_lift","pikeheavy","pike_dive","rapid_thrust","tide_break"] and not Knight.finisher(source.move,source.age):
   blocked=true
 if blocked:
  damage=maxi(1,roundi(damage*.45))
  target.wait=0
 var suppress_basic_reaction:=false
 if basic and not target.is_boss() and not (source.move=="pikeair" and was_air):
  if target.basic_guard>0:
   suppress_basic_reaction=true
  elif not armored and not blocked:
   if target.basic_flinches>=BASIC_PRESSURE_LIMIT and target.basic_window>0:
    target.basic_guard=BASIC_GUARD_DURATION
    target.basic_flinches=0
    target.basic_window=0
    target.wait=0
    suppress_basic_reaction=true
   else:
    target.basic_flinches+=1
    target.basic_window=BASIC_PRESSURE_WINDOW
  if suppress_basic_reaction:
   damage=maxi(1,roundi(damage*(.50 if target.type=="guard" else .72)))
 var effective_damage:=mini(target.hp,damage)
 target.hp=maxi(0,target.hp-damage)
 after_stat_hit(target,effective_damage)
 target.flash=8
 var lift:=float(row[8])
 if friendly and was_air and source.move=="sky_chase" and source.age<24:
  source.chase_link=true
 var rebound:float=Knight.BOUNCE.get(source.move,0.0) if source.move=="knight_drop" or Knight.finisher(source.move,source.age) else 0.0
 var bounce_ok:=rebound>0.0 and target.hp>0 and not armored and (target.is_broken() or (target.stagger<3 and target.juggle_age<JUGGLE_TICKS))
 if bounce_ok:
  target.stagger+=1
  target.decay=100
  if target.z>0.0:
   target.knight_bounce=rebound
  else:
   target.z=1.0
   target.vz=rebound
   knight_ground_hit(target)
 var air_link:=friendly and was_air and source.move in ["pikeair","sky_chase"]
 if air_link and not armored and (target.is_broken() or (target.airborne_hits<JUGGLE_LINKS and target.juggle_age<JUGGLE_TICKS)):
  target.airborne_hits+=1
  target.juggle_float=20
  target.vz=clampf(maxf(target.vz,159.0-26.0*target.airborne_hits),0.0,165.0)
  if source.z>4.0:
   source.vz=maxf(source.vz,58.0 if source.move=="sky_chase" else 39.0)
   source.follow_float=21
 elif not air_link and lift>0 and not armored and not suppress_basic_reaction and (target.is_broken() or (target.stagger<3 and target.juggle_age<JUGGLE_TICKS)):
  target.vz=lift
  target.z=maxf(1,target.z)
  target.stagger+=1
  target.decay=100
 if lift<0 and not armored and (was_air or (not bounce_ok and target.z>0.0) or target.knight_bounce>0.0):
  target.vz=lift
  target.juggle_float=0
  target.slam_pending=source.move in ["tide_break","pike_dive"]
 if not armored and not blocked and not suppress_basic_reaction:
  target.start("")
  target.lock=(10 if source.move=="pike3" else 7) if basic else (19 if source.move in ["lift","cut3","dive","spear_lift"] else 13)
  if basic and not target.is_boss() and BASIC_OPENING_STUN.has(source.move):
   target.lock=maxi(target.lock,ceili(float(BASIC_OPENING_STUN[source.move])/float(source.current_stats().attack_speed)))
  target.locomotion=Vector2.ZERO
  var push:=118.0
  if air_link or was_air and lift<0.0 or bounce_ok or (lift>=240.0 and source.move.begins_with("knight_")):
   push=34.0
  elif source.move=="tide_break":
   push=240.0
  elif source.move=="spear_lift":
   push=85.0
  if Knight.CHAINS.has(source.move) and not Knight.finisher(source.move,source.age):
   var next:Array=Knight.CHAINS[source.move][Knight.pulse(source.move,source.age)+1]
   target.lock=maxi(target.lock,ceili(float(int(next[0])-source.age)/float(source.current_stats().attack_speed))+2)
   push=27.0
  target.speed=Vector2(source.face*push,0) if target.knight_pull==0 else Vector2.ZERO
 combo+=1
 if was_air:
  air_combo+=1
 combo_age=105
 if armored and not target.is_boss():
  fx.append({"kind":"armor","p":target.p-Vector2(0,target.z),"life":12})
 var strength:=3 if (source.move in ["knight_three","knight_drop"] or Knight.finisher(source.move,source.age)) else 2
 if source.move in ["pike1","pike2","pikeair","sky_chase"] or (source.move=="rapid_thrust" and source.rapid_pulse()<2):
  strength=1
 elif source.move in ["tide_break","pike_dive","sweep","crusher_slam"]:
  strength=3
 contact(source,target,damage,strength,blocked or suppress_basic_reaction)
 record("hit",source,target)
func hud_enemy() -> Fighter:
 var nearest: Fighter=null
 var distance:=INF
 var focused: Fighter=null
 for e in mobs:
  if e.is_boss() and (e.hp>0 or not exit_open):
   return e
  if e.id==hud_focus_id and (e.hp>0 or hud_focus_hold>0):
   focused=e
  if e.hp>0:
   var d:=hero.p.distance_squared_to(e.p)
   if d<distance:
    nearest=e
    distance=d
 return focused if focused!=null else nearest

func contact(source: Fighter,target: Fighter,damage: int,strength: int,blocked: bool=false,freeze: bool=true) -> void:
 var is_enemy:=target==hero
 target.update_hp_display()
 if not is_enemy:
  hud_focus_id=target.id
  hud_focus_hold=22
 var first_this_tick:=hitstop==0
 target.impact_age=15
 target.impact_strength=strength
 target.impact_face=source.face
 target.impact_blocked=blocked
 var center:=target.p-Vector2(float(source.face)*12.0,target.z+(66.0 if target.type=="warden" else 54.0))
 fx.append({"kind":"hit","p":center,"life":25,"n":damage,"face":source.face,
  "enemy":is_enemy,"strength":strength,"blocked":blocked,"airborne":target.z>4.0})
 if not freeze:
  return
 var pause: int=2 if blocked else ([0,4,6,9][strength] if not is_enemy else 7)
 if source.move=="rapid_thrust" and source.rapid_pulse()<2:
  pause=1
 if Knight.CHAINS.has(source.move) and not Knight.finisher(source.move,source.age) and not blocked:
  pause=2
 hitstop=maxi(hitstop,pause)
 rumble=maxf(rumble,1.4 if blocked else [0.0,2.5,5.1,8.0][strength])
 flash=maxf(flash,.05 if blocked else [.0,.08,.13,.22][strength])
 if first_this_tick:
  play("impact_guard" if blocked else ["hit","impact_light","hit","impact_heavy"][strength])

func clamp_to_stage(f: Fighter) -> void:
 f.p.x=clampf(f.p.x,60,1220)
 f.p.y=clampf(f.p.y,MIN_Y,MAX_Y)
func record(event: String,src: Fighter,target: Fighter)->void:
 if phase=="fight" and not journey_route.is_empty() and event in ["forge_vent","beacon_relight","abbey_snuff","captured_runner"]:
  commission_run_feats[event]=int(commission_run_feats.get(event,0))+1
 trace.append({"tick":tick,"event":event,"attacker":src.id,"target":target.id if target else -1,"move":src.move,"height":snappedf(src.z,.1),"target_height":snappedf(target.z,.1) if target else 0,"pulse":src.rapid_pulse() if src.move=="rapid_thrust" else (Knight.pulse(src.move,src.age) if Knight.CHAINS.has(src.move) else -1)})
 if trace.size()>220:
  trace.pop_front()
func queue_action(action: String)->void:
 # Keep distinct intended commands in order. A still-pending same button
 # simply refreshes its window instead of filling all four queue slots.
 for pending in buffer:
  if pending.key==action:
   pending.left=INPUT_BUFFER_TICKS
   return
 buffer.append({"key":action,"left":INPUT_BUFFER_TICKS})
 if buffer.size()>4:
  buffer.pop_front()

func next_room() -> void:
 hero.knight_guard_ticks=0
 room+=1
 echoes.clear()
 bolts.clear()
 exit_open=false
 transition=0
 fx.clear()
 combo=0
 hud_focus_id=-1
 hud_focus_hold=0
 combo_age=0
 air_combo=0
 current_mp=mini(max_mp,current_mp+26)
 hero.hp=mini(hero.max_hp,hero.hp+(43 if journey_bulwark>=3 else 33))
 journey_search_index=0
 reset_loot_source()
 retreat_armed=false
 fields.clear()
 hero.p=Vector2(250,524)
 hero.locomotion=Vector2.ZERO
 hero.walk_weight=0
 hero.z=0
 hero.vz=0
 hero.flight_age=0
 hero.basic_chain_pause=0
 hero.speed=Vector2.ZERO
 hero.lock=0
 hero.inv=30
 if hero.rush_left>0:
  hero.rush_cd=maxi(hero.rush_cd,RUSH_CD)
 hero.rush_stage=0
 hero.rush_left=0
 hero.snapshot()
 hero.start("")
 buffer.clear()
 spawn_wave()
 phase="fight"
func save_best()->void:
 if DirAccess.make_dir_recursive_absolute("user://saves")!=OK:
  return
 var f:=FileAccess.open(BEST_RUN_PATH+".tmp",FileAccess.WRITE)
 if f==null:
  return
 f.store_string(JSON.stringify({"seconds":best_run}))
 f.flush()
 f.close()
 DirAccess.rename_absolute(BEST_RUN_PATH+".tmp",BEST_RUN_PATH)
func show_updates()->void:
 if preview_build:
  return
 update_ui=true
 if not update.busy and not update.content_downloader.busy and update_state.get("status") in ["idle","up_to_date"]:
  update.check_for_updates()
func update_action()->void:
 if update.content_downloader.busy:
  update.cancel_download()
 elif update_state.get("status")=="available":
  if bool(update_state.get("requires_apk",false)) or str(update_state.get("content_manifest","")).is_empty():
   update.open_releases()
  elif update.open_download()!=OK:
   update_state={"status":"download_error","message":"无法开始下载，请稍后重试。"}
 elif update_state.get("status")!="content_ready":
  update.check_for_updates()
func confirm()->void:
 if update_ui:
  return
 if phase=="journey_retry":
  play("ui_confirm")
  finish_run()
 elif phase=="title":
  show_roster(active_save)
 elif phase in ["select_character","create_character"]:
  enter_selected_character()
 elif phase in ["journey_clear","journey_lost","won","lost"]:
  play("ui_confirm")
  enter_harbor()
func keyboard()->Vector2:
 var x:=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 var y:=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
 return Vector2(x,y).limit_length()
func _input(e: InputEvent)->void:
 # This scene handles both native touch and mouse. Godot's emulated
 # duplicate must never dispatch a second button press (download -> cancel).
 if e.device==InputEvent.DEVICE_ID_EMULATION and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
  return
 if e is InputEventKey and (update_ui or loot_overlay or exit_fade>0) and e.keycode not in [KEY_ESCAPE, KEY_M]:
  return
 if e is InputEventKey and e.keycode==KEY_J and not e.echo:
  held_attack_key=e.pressed
 if e is InputEventKey and e.pressed and not e.echo:
  var keys: Dictionary={KEY_J:"attack",KEY_K:"lift",KEY_L:"skill",KEY_I:"launch",KEY_O:"rush",KEY_P:"eddy",KEY_Y:"chase",KEY_T:"break",KEY_SPACE:"jump",KEY_SHIFT:"dodge",KEY_U:"ult"}
  if audio_credit_open and e.keycode!=KEY_M:
   if e.keycode==KEY_ESCAPE:
    audio_credit_open=false
    play("ui_cancel")
   return
  if phase in ["select_character","create_character"]:
   if e.keycode==KEY_ESCAPE:leave_selection()
   elif pending_delete!=0:return
   elif e.keycode==KEY_ENTER:enter_selected_character()
   elif e.keycode==KEY_N and phase=="select_character":open_creation()
   elif e.keycode==KEY_T and phase=="create_character":start_character_trial()
   elif e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
    if phase=="create_character":selected_class=1-selected_class
    else:cycle_save(-1 if e.keycode in [KEY_LEFT,KEY_UP] else 1)
   return
  if e.keycode==KEY_ESCAPE and trial_session:
   leave_character_trial()
  elif e.keycode==KEY_ESCAPE and update_ui:
   update_ui=false
  elif e.keycode==KEY_ESCAPE and loot_overlay:
   close_loot()
  elif (e.keycode==KEY_ESCAPE or e.keycode==KEY_C) and stat_page>=0:
   stat_page=-1
  elif e.keycode==KEY_C and phase in ["harbor","fight"] and not supply_menu and journal_page<0 and not HarborMenu.ForgePanel.show(self):
   stat_page=0
  elif e.keycode==KEY_ESCAPE and supply_menu:
   supply_menu=false
  elif e.keycode==KEY_ESCAPE and phase=="harbor":
   if HarborMenu.ForgePanel.show(self):HarborMenu.ForgePanel.close(self)
   elif journal_page>=0: journal_page=-1
   elif not harbor_compare.is_empty():
    harbor_compare=""
   elif harbor_owned or harbor_tab==3: HarborMenu.Inventory.close(self)
   elif not str(get_meta("commission_reward","")).is_empty():HarborMenu.close_commission_reward(self)
   elif harbor_commissions: harbor_commissions=false
   elif harbor_tab>=0: harbor_tab=-1
   else: leave_harbor()
  elif e.keycode==KEY_ESCAPE and phase=="fight" and journey_route.is_empty():
   demo=false
   enter_harbor()
  elif e.keycode==KEY_F3 and phase=="harbor" and not HarborMenu.ForgePanel.show(self) and stat_page<0 and not supply_menu and not harbor_owned and harbor_compare.is_empty():
   journal_page=-1 if journal_page>=0 else 0
   journal_selection=""
   clear_combat_input()
  elif journal_page>=0:
   return
  elif e.keycode==KEY_E and phase=="harbor" and harbor_tab<0:
   HarborMenu.interact(self)
  elif e.keycode==KEY_E and phase=="fight" and not is_abyss_room() and Snow.cold_fire(self)>=0:
   Snow.relight(self)
  elif e.keycode==KEY_E and phase=="fight" and Forge.near_valve(self):
   Forge.pull_valve(self)
  elif e.keycode==KEY_E and not journey_route.is_empty() and phase=="fight" and not loot_overlay:
   begin_search()
  elif e.keycode==KEY_U and phase=="title":
   if update_ui:
    update_ui=false
   else:
    show_updates()
  elif e.keycode in ForgedUI.QUICK_KEYS and phase=="fight":
   Supply.spend(self,ForgedUI.QUICK_KEYS.find(e.keycode))
  elif e.keycode in keys and phase=="fight":
   queue_action(keys[e.keycode])
  elif e.keycode==KEY_ENTER:
   confirm()
  elif e.keycode==KEY_F2:
   debug_boxes=not debug_boxes
  elif e.keycode==KEY_M:
   toggle_sound()
 elif e is InputEventScreenTouch:
  touch(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag and e.index==stick_id:
  steer(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  touch(-1,e.position,e.pressed)
 elif e is InputEventMouseMotion and stick_id==-1:
  steer(e.position)
func begin_move_stick(index: int, at: Vector2)->void:
 stick_id=index
 stick_at=Vector2(clampf(at.x,71,145),clampf(at.y,472,644))
 stick_origin=at
 stick_now=Vector2.ZERO

func steer(at: Vector2)->void:
 var offset:=at-stick_origin
 var amplitude:=clampf(inverse_lerp(7.8,52.2,offset.length()),0.0,1.0)
 stick_now=offset.normalized()*amplitude
func toggle_sound()->void:
 muted=not muted
 soundtrack.set_muted(muted)
 if not muted:play("ui_click")

func skill_at(at: Vector2)->String:
 var best_key:=""
 var best:=INF
 for key in Pad:
  if not action_unlocked(key):
   continue
  var center:Vector2=Pad[key]
  var d:Vector2=(at-center).abs()
  var r:float=PadR[key]
  # SLOT uses chamfered corners, so keep the face usable without accepting empty diagonals.
  if maxf(d.x,d.y)>r+5.0 or d.x+d.y>r*1.65+7.0:
   continue
  var candidate:float=(at-center).length_squared()
  if candidate<best:
   best=candidate
   best_key=key
 return best_key

func touch(index: int,at: Vector2,down: bool)->void:
 if not down:
  touch_pad.erase(index)
  if stick_id==index:
   stick_id=-999
   stick_now=Vector2.ZERO
  return
 if not get_viewport_rect().has_point(at):
  return
 if audio_credit_open:
  AudioCredits.touch(self,at)
  return
 if update_ui:
  if Rect2(823,535,107,60).has_point(at):
   update_ui=false
  elif Rect2(350,535,221,60).has_point(at):
   update_action()
  elif Rect2(590,535,208,60).has_point(at):
   DisplayServer.clipboard_set(update.diagnostic_report())
   report_copied=true
  return
 if phase in ["select_character","create_character"]:
  CharacterSelect.touch(self,at)
  return
 if phase=="title" and AudioCredits.OPEN.has_point(at):
  audio_credit_open=true
  play("ui_click")
  return
 if not supply_menu and not loot_overlay and journal_page<0 and phase in ["harbor","fight"] and not HarborMenu.ForgePanel.show(self) and StatsPanel.touch(self,at):
  play("ui_click")
  return
 if phase=="title" and Rect2(1030,37,203,54).has_point(at):
  play("ui_click")
  show_updates()
  return
 if phase=="harbor":
  if supply_menu:
   var prior:=town_sound_state()
   Supply.menu_touch(self,at)
   if town_sound_state()!=prior:play("ui_click")
   return
  if journal_page>=0:
   var prior:=town_sound_state()
   HarborMenu.Salvage.journal_touch(self,at)
   if town_sound_state()!=prior:play("ui_click")
   return
  if harbor_tab<0:
   var nearby:=HarborMenu.nearest_station(self)
   if nearby in [3,4] and HarborMenu.station_hit(nearby,harbor_region).has_point(at):
    HarborMenu.interact(self,nearby)
    return
  if harbor_tab<0 and at.x<205 and at.y>440 and stick_id==-999:
   begin_move_stick(index,at)
   return
  var prior:=town_sound_state()
  HarborMenu.touch_town(self,at)
  if town_sound_state()!=prior:
   var confirmed:=phase=="fight" or int(prior[12])!=int(harbor.state.gold)
   play("ui_confirm" if confirmed else ("ui_cancel" if harbor_tab<0 or (bool(prior[1]) and not harbor_owned) else "ui_click"))
  return
 if phase!="fight":
  if Rect2(453,478,374,91).has_point(at):
   confirm()
  return
 if journey_route.is_empty() and HarborMenu.RETURN_BUTTON.has_point(at):
  demo=false
  enter_harbor()
  return
 if exit_fade>0:
  return
 if not journey_route.is_empty():
  if loot_overlay:
   HarborMenu.Salvage.grid_touch(self,at)
   return
  if HarborMenu.RETURN_BUTTON.has_point(at):
   if retreat_armed:
    play("ui_confirm")
    stop_scan_audio()
    phase="journey_lost"
   else:
    play("ui_click")
    retreat_armed=true
   return
  retreat_armed=false
  if Snow.RELIGHT_BUTTON.has_point(at) and not is_abyss_room() and Snow.cold_fire(self)>=0:
   Snow.relight(self)
   return
  if Forge.VALVE_BUTTON.has_point(at) and Forge.near_valve(self):
   Forge.pull_valve(self)
   return
  if HarborMenu.DETOUR_BUTTON.has_point(at) and has_detour():
   take_detour()
   return
  if HarborMenu.BAG_BUTTON.has_point(at):
   open_loot(false)
   return
  if journey_route=="salvage" and HarborMenu.EXIT_BUTTON.has_point(at) and exit_open:
   finish_run()
   return
  if HarborMenu.SEARCH_BUTTON.has_point(at) and exit_open and journey_search_index<search_count() and near_search():
   begin_search()
   return
 if not journey_route.is_empty():
  var quick:=ForgedUI.quick_at(at)
  if quick>=0:
   Supply.spend(self,quick)
   return
 var best_key:=skill_at(at)
 if best_key!="":
  queue_action(best_key)
  touch_pad[index]=best_key
 elif at.x<205 and at.y>420 and stick_id==-999:
  begin_move_stick(index,at)
func town_sound_state()->Array:
 var inv:Dictionary=get_meta("town_inventory",{})
 return [get_meta("commission_selected",0),get_meta("commission_reward",""),get_meta("commission_choice",""),harbor_tab,harbor_owned,harbor_compare,supply_menu,stat_page,journal_page,journal_selection,town_route,town_difficulty,town_abyss,harbor_recipe_page,harbor_stock_page,harbor_notice,harbor.state.gold,hash(harbor.state.get("supplies",{})),inv.get("tab",-1),inv.get("sort",-1),inv.get("page",-1),inv.get("slot",-1),inv.get("sort_popup",false),inv.get("selected",""),inv.get("batch",false),hash(inv.get("offer",{})),hash(inv.get("dismantle_offer",{})),hash(inv.get("basket",{})),inv.get("vault_open",false),hash(inv.get("vault_page",[])),inv.get("vault_side",-1),str(inv.get("notice","")),hash(harbor.vault_contents())]

func has_detour()->bool:
 return journey_abyss_nonce==0 and not journey_route.is_empty() and journey_route not in ["salvage","ordeal","abyss","rift"] and room==1 and exit_open and exit_fade==0 and not journey_detour

func take_detour()->void:
 if not has_detour():
  return
 journey_detour=true
 commission_run_feats["detour"]=1
 journey_rooms.insert(1,6 if journey_route=="warehouse" else int(journey_rooms[1]))
 begin_room_transition()

func adventure_mechanics()->void:
 if journey_route=="supply":
  Front.update_runner(self)
 if area_pattern.is_empty() or not mobs.any(func(e):return e.hp>0):
  return
 area_tick+=1
 Forest.stand_on_snares(self)
 if Snow.update(self) or Forge.update(self) or Abbey.update(self) or Front.update(self) or End.update(self):
  return
 if area_hit_life>0:
  area_hit_life-=1
 if area_pattern in ["roots","smith","clergy"] and area_tick%115==0:
  var support_alive: bool=mobs.any(func(e):return e.hp>0 and e.type=="sentry")
  if support_alive:
   for ally in mobs:
    if ally.hp>0 and ally.type!="sentry" and (area_pattern!="roots" or Forest.active_root(self,ally)):
     ally.hp=mini(ally.max_hp,ally.hp+roundi(ally.max_hp*.08))
     fx.append({"kind":"heal","p":ally.p-Vector2(0,85),"life":26,"n":roundi(ally.max_hp*.08)})
 if area_pattern in ["supply","siege","ordeal"] and area_reinforcements<2 and area_tick>=420+area_reinforcements*310:
  area_reinforcements+=1
  var add:=add_mob("guard",Vector2(1005,446+96*posmod(area_reinforcements,2)),225 if area_pattern=="ordeal" else 146)
  add.adventure_art=room_art()
 if area_warning>0:
  area_warning-=1
  if area_warning==0:
   area_hit_life=19
   var delta:=hero.p-area_target
   var lane:=area_pattern=="rail" or area_pattern=="bridge"
   var touched: bool=absf(delta.y)<42.0 if lane else Vector2(delta.x/area_radius,delta.y/maxf(44.,area_radius*.54)).length_squared()<1.0
   if touched and hero.z<32.0 and not hero.invulnerable():
    hurt_hero(21 if area_pattern in ["abyss","ordeal"] else 14,1,false,0.0,"magical" if area_pattern in ["poison","beacon","aerie","bell","tomb","rift","abyss","ordeal"] else "physical","ice" if area_pattern in ["bridge","aerie"] else ("dark" if area_pattern in ["tomb","rift","abyss","ordeal"] else ""),true)
   play("surge")
  return
 if area_pattern not in ["poison","rail","bridge","beacon","aerie","bell","tomb","rift","abyss","ordeal"]:
  return
 var cadence: int=142 if area_pattern=="ordeal" else (181 if area_pattern in ["rift","abyss"] else 221)
 if area_tick%cadence==120:
  var boss:=mobs.filter(func(e):return e.hp>0 and e.is_boss())
  if not boss.is_empty() and boss[0].is_broken():
   return
  area_target=Forest.poison_source(self) if area_pattern=="poison" else hero.p
  if area_pattern=="poison" and area_target==Vector2.ZERO:
   return
  area_warning=39 if area_pattern=="ordeal" else 53
  area_radius=139.0 if area_pattern in ["abyss","ordeal","aerie"] else 103.0

func search_count()->int:
 if journey_route.is_empty():return 0
 if is_abyss_room():return int(abyss_cache())
 # The historical route id survives in existing saves; standard runs use
 # a cargo box in the first side room and a discretionary sealed cache later.
 if boss_cache():return 1
 if journey_route=="salvage":return 2 if room==2 else 1
 var count:=route_length()
 if room==mini(2,count) or (count>=4 and room==count-1):
  return 1
 return 0

func boss_cache()->bool:
 return not journey_route.is_empty() and room==route_length() and not is_abyss_room()

func abyss_cache()->bool:
 return is_abyss_room() and journey_abyss_defeated

func risky_search()->bool:
 return search_risky_at(journey_search_index)

func search_risky_at(index:int)->bool:
 if boss_cache() or abyss_cache():return false
 if journey_route=="salvage":
  return room>=2 and index==search_count()-1
 return route_length()>=4 and room==route_length()-1

func search_point(index:int=-1)->Vector2:
 var slot:=journey_search_index if index<0 else index
 if boss_cache() or abyss_cache():return Vector2(1021,548)
 if journey_route=="salvage":
  return Vector2(765.0+153.0*slot,497.0-65.0*slot)
 return Vector2(871,548) if search_risky_at(slot) else Vector2(777,462)

func near_search()->bool:
 return hero.p.distance_to(search_point())<103.0 and hero.z<4.0 and hero.move==""

func begin_search()->void:
 if journey_route.is_empty() or not exit_open or exit_fade>0 or loot_overlay or journey_search_index>=search_count() or not near_search():
  return
 if loot_has_source:
  open_loot(true)
  return
 var risk:=risky_search()
 var entries:Array=harbor.abyss_chest_loot(journey_route,journey_seed,journey_difficulty,loot_bag) if abyss_cache() else harbor.chest_loot(journey_route,journey_seed,room,journey_search_index,risk,boss_cache(),journey_difficulty,loot_bag,journey_abyss_nonce,journey_detour,journey_captures)
 var notes:Dictionary=harbor.state.get("fragments",{})
 var can_take_note:=not notes.has(journey_route) and not journey_fragments.has(journey_route)
 if not can_take_note:entries=entries.filter(func(e):return e.kind!="fragment")
 for i in entries.size():
  entries[i]["id"]=room*1000+journey_search_index*40+i
  entries[i]["discovered"]=false
 loot_source=LootGrid.pack(entries,LootGrid.SOURCE_SIZE)
 if loot_source.is_empty():return
 loot_has_source=true
 loot_ambush_pending=risk
 open_loot(true)

func stop_scan_audio()->void:
 if is_instance_valid(scanner):
  scanner.stream_paused=false
  scanner.stop()
 if is_instance_valid(soundtrack):soundtrack.reset_loot_duck()

func reset_loot_source()->void:
 loot_source.clear()
 loot_has_source=false
 loot_selected=-1
 loot_message=""
 loot_reveal_id=-1
 loot_reveal_left=0
 loot_ambush_pending=false

func open_loot(source:bool)->void:
 loot_overlay=true
 loot_shows_source=source
 loot_selected=-1
 loot_reveal_id=-1
 loot_reveal_left=0
 loot_message=""
 clear_combat_input()
 HarborMenu.Salvage.reset_grid(self,source)
 play("ui_click")

func take_loot(id:int,target:=Rect2i())->bool:
 if not loot_shows_source:return false
 for index in loot_source.size():
  var row:Dictionary=loot_source[index]
  if int(row.id)!=id or not row.discovered:continue
  match str(row.kind):
   "coin":
    if not harbor.collect_coins(int(row.amount)):
     loot_message="保存失败，金币仍在箱中"
     return false
    journey_coin_total+=int(row.amount)
   "fragment":
    var fragment:String=row.fragment
    if not journey_fragments.has(fragment):journey_fragments.append(fragment)
   _:
    if not store_in_bag(row,target):
     loot_message="行囊空间不足，物品仍在箱中"
     return false
  loot_source.remove_at(index)
  loot_message=""
  if str(row.kind)=="coin":play("coin_receive")
  loot_selected=-1
  return true
 return false

func store_in_bag(row:Dictionary,target:Rect2i)->bool:
 if not target.has_area():
  return LootGrid.auto_place(loot_bag,row)
 var dims:Vector2i=LootGrid.size_of(row)
 if target.size!=dims and target.size!=Vector2i(dims.y,dims.x):return false
 if not Rect2i(Vector2i.ZERO,LootGrid.BAG_SIZE).encloses(target) or loot_bag.any(func(e):return e.rect.intersects(target)):
  return false
 var placed:=row.duplicate(true)
 placed["rect"]=target
 placed["size"]=target.size
 loot_bag.append(placed)
 return true

func close_loot()->void:
 loot_overlay=false
 stop_scan_audio()
 play("ui_cancel")
 if not loot_shows_source:return
 loot_shows_source=false
 var trigger:=loot_ambush_pending
 loot_ambush_pending=false
 if loot_source.is_empty():
  reset_loot_source()
  journey_search_index+=1
 if trigger:
  exit_open=false
  transition=0
  var level:int=Harbor.ROUTES[journey_route].level
  add_mob("guard",Vector2(1040,464),maxi(106,65+level*4))
  add_mob("raider",Vector2(655,534),maxi(76,42+level*3))

func autoplay()->void:
 var target: Fighter=null
 var nearest:=INF
 for m in mobs:
  if m.hp>0 and hero.p.distance_squared_to(m.p)<nearest:
   nearest=hero.p.distance_squared_to(m.p)
   target=m
 if target==null:
  input_vec=Vector2(1.0,clampf((EXIT_Y-hero.p.y)/37.0,-1.0,1.0)).limit_length() if exit_open else Vector2.ZERO
  return
 var d:=target.p-hero.p
 input_vec=Vector2(signf(d.x) if absf(d.x)>(156 if journey_route.is_empty() else 117) else 0, signf(d.y) if absf(d.y)>12 else 0).limit_length()
 if tick%9==0 and absf(d.x)<230 and absf(d.y)<36:
  var action: String="attack"
  if action_unlocked("ult") and hero.ult_cd==0 and absf(d.x)<=200 and absf(d.y)<=55:
   action="ult"
  elif action_unlocked("rush") and (hero.rush_left>0 or tick%78==0 and hero.rush_cd==0):
   action="rush"
  elif tick%36==0 and action_unlocked("lift") and hero.skill_cd==0:
   action="lift"
  elif tick%27==0 and action_unlocked("skill") and hero.second_cd==0:
   action="skill"
  elif target.z>8 and action_unlocked("chase") and hero.chase_cd==0:
   action="chase"
  elif target.z>8 and action_unlocked("break") and hero.break_cd==0:
   action="break"
  elif tick%63==0 and action_unlocked("eddy") and hero.eddy_cd==0:
   action="eddy"
  elif not journey_route.is_empty() and hero.lift_cd==0 and tick%18==0:
   action="launch"
  queue_action("jump" if target.move=="sweep" else action)
func play(key: String)->void:
 if not muted and is_instance_valid(soundtrack):soundtrack.play(key)

func _draw()->void:
 if phase in ["select_character","create_character"]:
  CharacterSelect.draw(self)
  return
 if hero!=null:
  Painter.paint(self)
  if phase=="title" and not update_ui:
   HarborMenu.action(self,AudioCredits.OPEN,"音乐与音效署名")
  if audio_credit_open:AudioCredits.draw(self)
  if supply_menu and phase=="harbor":
   Supply.menu(self)
  elif stat_page>=0 and phase in ["harbor","fight"] and not update_ui and not loot_overlay:
   StatsPanel.draw(self)

func configure_character_stats()->void:
 hero.combat_stats=Stats.snapshot(harbor) if phase=="harbor" or not journey_route.is_empty() else Stats.snapshot(null,[],1 if using_knight() else 0)
 hero.max_hp=roundi(float(hero.combat_stats.max_hp))
 hero.hp=hero.max_hp
 stat_rng.seed=int(journey_seed)^582031

func live_character_stats()->Dictionary:
 if phase=="harbor" or hero==null:return Stats.snapshot(harbor)
 if hero.buffs<=0:return hero.current_stats()
 var active:Array=hero.timed_buffs.duplicate(true)
 active.append({"id":"counterattack","stats":{"damage_bonus":0.18},"ticks":hero.buffs})
 return Stats.apply_buffs(hero.combat_stats if not hero.combat_stats.is_empty() else Stats.snapshot(null,[],1 if using_knight() else 0),active)

func apply_door_traits()->void:
 if hero!=null and bool(live_character_stats().get("_traits",{}).get("doorstep",false)):
  hero.add_stat_buff("doorstep",{"move_speed":0.10},4*Stats.TICKS_PER_SECOND)

func player_stat_damage(source:Fighter,target:Fighter,raw:float,kind:String="physical",skill:="")->int:
 var stats:=live_character_stats()
 var defense:Dictionary=target.current_stats()
 if target.type=="raider" and target.adventure_art in [8,10]:
  defense=defense.duplicate()
  defense.evasion=maxf(float(defense.evasion),0.08)
 var hit_chance:=clampf(float(stats.hit_rate)-float(defense.evasion),0.10,1.0)
 var grazed:bool=hit_chance<1.0 and stat_rng.randf()>=hit_chance
 var critical:bool=not grazed and stat_rng.randf()<float(stats.magical_crit if kind=="magical" else stats.physical_crit)
 var move:=source.move if skill.is_empty() else skill
 var bonus:=float(stats.get("_skills",{}).get(move,0.0))
 var opening:=float(stats._traits.get("first_skill",0.0))
 if opening>0.0 and first_skill_room!=room and move not in ["","pike1","pike2","pike3","pikeair","cut1","cut2","cut3"]:
  first_skill_room=room
  bonus+=opening
 var result:=Stats.damage(stats,defense,raw*(1.0+bonus),kind,str(stats.get("_element","")),critical)
 if grazed:
  result=maxi(1,roundi(result*0.70))
  trace.append({"tick":tick,"event":"graze","target":target.id,"attacker":hero.id,"amount":result})
 if critical:trace.append({"tick":tick,"event":"critical","target":target.id,"attacker":hero.id,"amount":result})
 return result

func after_stat_hit(target:Fighter,damage:int)->void:
 if damage<=0:return
 var stats:=live_character_stats()
 var heal:=floori(float(damage)*float(stats.lifesteal))
 if heal>0:hero.hp=mini(hero.max_hp,hero.hp+heal)
 hero.affix_hits+=1
 var traits:Dictionary=stats.get("_traits",{})
 var every:=int(traits.get("tide_cut",0))
 if every>0 and hero.affix_hits%every==0 and target.hp>0:
  var extra:=mini(target.hp,Stats.damage(stats,{},8.0,"fixed"))
  target.hp-=extra
  fx.append({"kind":"hit","p":target.p-Vector2(0,48),"life":20,"n":extra,"face":hero.face,"enemy":false,"strength":1})
  trace.append({"tick":tick,"event":"independent_hit","attacker":hero.id,"target":target.id,"amount":extra})
 for status in ["bleed","chill"]:
  if target.hp>0 and stat_rng.randf()<float(traits.get(status,0.0)):target.apply_debuff(status,(3 if status=="bleed" else 2)*Stats.TICKS_PER_SECOND,maxf(1.0,float(stats.independent_attack)*0.025))

func advance_stat_cooldowns(f:Fighter)->void:
 if f!=hero:return
 var reduction:float=float(live_character_stats().cooldown_reduction)
 if reduction<=0.0:return
 f.stat_cooldown_fraction+=1.0/(1.0-reduction)-1.0
 var extra:=floori(f.stat_cooldown_fraction)
 f.stat_cooldown_fraction-=extra
 if extra<=0:return
 for key in ["skill_cd","second_cd","lift_cd","rush_cd","eddy_cd","chase_cd","break_cd","ult_cd"]:
  f.set(key,maxi(0,int(f.get(key))-extra))

func advance_stat_age(f:Fighter)->void:
 f.stat_action_advanced=true
 if f!=hero or f.move=="knight_guard" or not Fighter.Action.has(f.move):
  f.age+=1
  return
 var stats:=live_character_stats()
 var rate:float=float(stats.cast_speed if f.move in ["eddy_cast","ritual_cast","wave_cast","surge_cast","mend"] else stats.attack_speed)
 f.stat_age_fraction+=rate
 var frames:=floori(f.stat_age_fraction)
 f.stat_age_fraction-=frames
 if frames<=0:
  f.stat_action_advanced=false
  return
 var destination:=f.age+frames
 # Preserve every strike/pulse/cast boundary even when animation speed rises.
 var row:Array=Fighter.Action[f.move]
 var boundaries:Array=[int(row[0]),int(row[0])+int(row[1])-2,int(row[0])+int(row[1]),int(row[2])]
 if f.move=="rapid_thrust":
  for pulse in Fighter.RAPID_IMPACTS:boundaries.append(int(pulse[0]));boundaries.append(int(pulse[0])+int(pulse[1]))
 if Knight.CHAINS.has(f.move):
  for pulse in Knight.CHAINS[f.move]:
   boundaries.append(int(pulse[0]))
   boundaries.append(int(pulse[0])+int(pulse[1]))
 if f.move=="sky_chase":boundaries.append(24)
 for boundary in boundaries:
  if int(boundary)>f.age and int(boundary)<destination:destination=int(boundary)
 f.age=destination
