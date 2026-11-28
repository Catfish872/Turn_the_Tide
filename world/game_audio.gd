extends Node
## Owns playback only. Neither sound triggers nor the soundtrack drive combat.
const Towns=preload("res://world/town_catalog.gd")
const Motion=preload("res://world/solo_motion.gd")
const MUSIC_ROOT:="res://assets/audio/music/"
const EFFECT_ROOT:="res://assets/audio/effects/"
const FOLEY_ROOT:="res://assets/audio/foley/"
const FADE_SECONDS:=0.72
const VOICES:=11
const EFFECTS:=["swing","hit","air","boss","good","bell","surge","pike","impact_light","impact_guard","impact_heavy","windup","boss_break","dodge","jump","land","loot_blue","loot_rare","spear_lift","pikeheavy","pike_dive","tide_dash","eddy_cast","ritual_cast","sky_chase","tide_break","repeated_thrust","shield_cast","boss_warn","boss_slam","player_hurt","extract_common","extract_purple","extract_gold","extract_red","skill_dash","skill_eddy","skill_ultimate","coin_receive","loot_pickup","loot_move"]
const FOLEY:=["ui_click","ui_confirm","ui_cancel"]
# Original Void Rift cues keep their reveal-channel priority and mix.
const LOOT_REVEAL_RANKS:={"extract_common":0,"extract_purple":1,"extract_gold":2,"extract_red":3}
const SURFACES:=["wood","grass","stone","snow","stone","dirt","stone"]
const GAINS:={"ui_click":-12.0,"ui_confirm":-11.0,"ui_cancel":-12.0,"step":-13.0,"windup":-14.0,"boss_warn":-12.0,"impact_heavy":-7.0,"boss_break":-7.0,"player_hurt":-13.0,"ritual_cast":-10.0,"good":-11.0,"coin_receive":-10.0,"loot_pickup":-20.0,"loot_move":-25.0}
const PRIORITY:={"step":0,"ui_click":1,"ui_cancel":1,"swing":1,"windup":1,"boss_break":4,"impact_heavy":3,"boss_slam":3,"ritual_cast":4,"extract_red":4}
const VARIANTS:=["swing","hit","impact_light","impact_heavy","impact_guard"]
var effects:Dictionary={}
var effect_sets:Dictionary={}
var voices:Array[AudioStreamPlayer]=[]
var voice_ranks:Array[int]=[]
var voice_times:Array[int]=[]
var music:Array[AudioStreamPlayer]=[]
var levels:Array[float]=[0.0,0.0]
var tracks:Array[String]=["",""]
var target:=-1
var requested:=""
var silent:=false
var suspended:=false
var browserless:=false
var last_ms:Dictionary={}
var counters:Dictionary={}
var foot_mark:=-1
var scanner:AudioStreamPlayer
var loot_voices:Array[AudioStreamPlayer]=[]
var loot_ranks:Array[int]=[0,0,0]
var loot_duck_db:=0.0
var loot_duck_initial:=0.0
var loot_duck_elapsed:=-1.0

func _ready()->void:
 browserless=DisplayServer.get_name()=="headless"
 for i in VOICES:
  var p:=AudioStreamPlayer.new()
  p.name="Effect%d"%i
  add_child(p)
  voices.append(p)
  voice_ranks.append(0)
  voice_times.append(0)
 for i in range(2):
  var p:=AudioStreamPlayer.new()
  p.name="Music%d"%i
  p.volume_db=-80
  add_child(p)
  music.append(p)
 for key:String in EFFECTS+FOLEY:
  var dir:=FOLEY_ROOT if key in FOLEY else EFFECT_ROOT
  var options:Array[AudioStream]=[]
  var main:=load_stream(dir+key)
  if main!=null:
   effects[key]=main
   options.append(main)
  if key in VARIANTS:
   for n in range(2,4):
    var extra:=load_stream(dir+key+"_"+str(n))
    if extra!=null:options.append(extra)
  if not options.is_empty():effect_sets[key]=options
 for surface:String in ["wood","stone","grass","snow","dirt"]:
  var steps:Array[AudioStream]=[]
  for n in range(1,6):
   var p:=load_stream(FOLEY_ROOT+"step_"+surface+"_"+str(n))
   if p!=null:steps.append(p)
  if not steps.is_empty():effect_sets["step_"+surface]=steps
 # The reference has no search-loop cue. Keep this node inert until old stage
 # cleanup calls are removed; only a completed reveal plays the rarity sound.
 scanner=AudioStreamPlayer.new()
 scanner.name="ContainerSearch"
 add_child(scanner)
 for i in 3:
  var voice:=AudioStreamPlayer.new()
  voice.name="LootReveal%d"%i
  add_child(voice)
  loot_voices.append(voice)

func reset_loot_duck()->void:
 loot_duck_elapsed=-1.0
 loot_duck_db=0.0

func _update_loot_duck(delta:float)->void:
 if loot_duck_elapsed<0.0:return
 loot_duck_elapsed+=delta
 if loot_duck_elapsed<.08:
  loot_duck_db=lerpf(loot_duck_initial,-6.0,loot_duck_elapsed/.08)
 elif loot_duck_elapsed<.43:
  loot_duck_db=-6.0
 elif loot_duck_elapsed<.93:
  loot_duck_db=lerpf(-6.0,0.0,(loot_duck_elapsed-.43)/.50)
 else:
  reset_loot_duck()

func _play_loot_reveal(key:String)->void:
 var rank:int=LOOT_REVEAL_RANKS[key]
 var slot:=-1
 for i in loot_voices.size():
  if rank==0 and loot_voices[i].playing and loot_ranks[i]>=2:return
  if slot<0 and not loot_voices[i].playing:slot=i
 if slot<0:
  for i in loot_voices.size():
   if slot<0 or loot_ranks[i]<loot_ranks[slot]:slot=i
  if loot_ranks[slot]>rank:return
 var voice:=loot_voices[slot]
 voice.stop()
 voice.stream=effects[key]
 # Originals retain their PCM, playback pitch, and default source level.
 voice.volume_db=-10.0
 loot_ranks[slot]=rank
 counters[key]=int(counters.get(key,0))+1
 voice.play()
 if target>=0 and music[target].playing:
  loot_duck_initial=loot_duck_db
  loot_duck_elapsed=0.0


static func load_stream(path:String,cache:=true)->AudioStream:
 for ext in [".mp3",".ogg",".wav"]:
  var full:String=path+ext
  if ResourceLoader.exists(full):
   return ResourceLoader.load(full,"AudioStream",ResourceLoader.CACHE_MODE_REUSE if cache else ResourceLoader.CACHE_MODE_IGNORE) as AudioStream
 return null

static func track_for(phase:String,region:int,boss:bool,abyss:bool)->String:
 var region_key:String=Towns.KEYS[clampi(region,0,Towns.KEYS.size()-1)]
 match phase:
  "title":return "town_harbor"
  "harbor":return "town_"+region_key
  "fight":return "abyss" if abyss else ("boss" if boss else "dungeon_"+region_key)
 return ""

func sync(track:String,delta:float)->void:
 if track!=requested:
  requested=track
  target=-1
  if not track.is_empty():
   for i in range(2):
    if tracks[i]==track:target=i
   if target<0:
    var index:=0 if levels[0]<=levels[1] else 1
    var stream:=load_stream(MUSIC_ROOT+track,false)
    if stream!=null:
     if stream is AudioStreamOggVorbis:stream.loop=true
     music[index].stop()
     music[index].stream=stream
     tracks[index]=track
     levels[index]=0.0
     music[index].volume_db=-80
     music[index].play()
     music[index].stream_paused=silent or suspended
     target=index
 if silent or suspended:return
 _update_loot_duck(delta)
 for i in range(2):
  levels[i]=move_toward(levels[i],1.0 if i==target else 0.0,delta/FADE_SECONDS)
  # Leave room for telegraphs and hits over the boss track's dense percussion.
  var gain:=-9.5 if tracks[i]=="boss" else (-5.0 if tracks[i].begins_with("town_") else -7.5)
  music[i].volume_db=linear_to_db(maxf(.0002,sin(levels[i]*PI*.5)))+gain+loot_duck_db
  if i!=target and levels[i]<=.0001 and not tracks[i].is_empty():
   music[i].stop()
   music[i].stream=null
   tracks[i]=""

func set_muted(value:bool)->void:
 silent=value
 for player in music:
  player.stream_paused=silent or suspended
 if silent:stop_effects()

func set_suspended(value:bool)->void:
 suspended=value
 for player in music:
  player.stream_paused=silent or suspended
 if suspended:stop_effects()

func stop_effects()->void:
 scanner.stop()
 for player in voices+loot_voices:
  player.stop()
 reset_loot_duck()

func play(key:String)->void:
 if silent or suspended or browserless or not effect_sets.has(key):return
 if key in LOOT_REVEAL_RANKS:
  _play_loot_reveal(key)
  return
 var group:="step" if key.begins_with("step_") else key
 var now:=Time.get_ticks_msec()
 var minimum:=115 if group=="step" else (65 if group.begins_with("ui_") else 45)
 if now-int(last_ms.get(group,-10000))<minimum:return
 var rank:=int(PRIORITY.get(group,2))
 var slot:=-1
 for i in voices.size():
  if not voices[i].playing:
   slot=i
   break
  if voice_ranks[i]<=rank and (slot<0 or voice_ranks[i]<voice_ranks[slot] or (voice_ranks[i]==voice_ranks[slot] and voice_times[i]<voice_times[slot])):
   slot=i
 if slot<0:return
 last_ms[group]=now
 var seq:=int(counters.get(key,0))
 counters[key]=seq+1
 var pool:Array=effect_sets[key]
 var p:=voices[slot]
 p.stop()
 p.stream=pool[seq%pool.size()]
 p.volume_db=float(GAINS.get(group,-9.0))+2.0
 p.pitch_scale=[1.0,.97,1.025,.99][seq%4] if group=="step" or key in VARIANTS else 1.0
 voice_ranks[slot]=rank
 voice_times[slot]=now
 p.play()

static func step_marker(distance:float)->int:
 var local:float=(distance-Motion.RUN_ENTRY_DISTANCE)/Motion.RUN_NOMINAL_SCALE
 if local<0.0:return -1
 return floori(local/Motion.RUN_PERIOD)*2+int(fposmod(local,Motion.RUN_PERIOD)>=Motion.RUN_HALF)

static func surface_for(region:int,route:String,town:bool)->String:
 if not town:
  if route in ["watergate","altar","tomb","abyss","rift","ordeal"]:return "stone"
  if route=="marsh":return "dirt"
  if route=="supply":return "wood"
 return SURFACES[clampi(region,0,SURFACES.size()-1)]

func step_foley(f,region:int,eligible:bool,route:="",town:=false)->void:
 if not eligible:return
 if not f.walking or not f.move.is_empty() or f.z>.5 or f.walk_weight<.12:
  foot_mark=-1
  return
 var mark:=step_marker(f.visual_run_distance(1.0))
 if mark<0 or mark<foot_mark:
  foot_mark=-1
  return
 if mark!=foot_mark:
  foot_mark=mark
  var key:="step_"+surface_for(region,route,town)
  play(key if effect_sets.has(key) else "step_stone")
