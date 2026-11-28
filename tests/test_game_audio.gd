extends SceneTree
const Scene=preload("res://main.tscn")
const Audio=preload("res://world/game_audio.gd")
const P=preload("res://world/harbor_progress.gd")
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,reason:String)->void:
 checks+=1
 if not ok:
  printerr("FAIL: ",reason)
  failures+=1
func run()->void:
 var stage=Scene.instantiate()
 root.add_child(stage)
 stage.set_process(false)
 stage.set_physics_process(false)
 stage.harbor=P.new("")
 var engine:Audio=stage.soundtrack
 var names:Dictionary={}
 for region in range(7):
  for phase in ["harbor","fight"]:
   var key:=Audio.track_for(phase,region,false,false)
   var stream:=Audio.load_stream(Audio.MUSIC_ROOT+key,false)
   check(stream is AudioStreamOggVorbis and stream.get_length()>30.0 and not names.has(key),"unique playable BGM "+key)
   names[key]=true
 for key:String in ["boss","abyss"]:
  var stream:=Audio.load_stream(Audio.MUSIC_ROOT+key,false)
  check(stream is AudioStreamOggVorbis and stream.get_length()>30.0,"real dedicated "+key+" BGM")
 for key:String in Audio.EFFECTS+Audio.FOLEY:
  check(engine.effects.has(key) and engine.effects[key].get_length()>.025,"real replacement cue "+key)
 # Keep the telegraph clear of the impact and keep both body sounds short.
 for cue:String in ["boss_warn","boss_slam","boss_break"]:
  var maximum:=.23 if cue=="boss_warn" else .36
  var stream:=engine.effects.get(cue) as AudioStreamOggVorbis
  check(stream!=null and stream.get_length()>=.10 and stream.get_length()<=maximum and not stream.loop,"short non-looping boss cue "+cue)
 for surface in ["wood","stone","grass","snow","dirt"]:
  check(engine.effect_sets.get("step_"+surface,[]).size()>=3,"varied footfalls "+surface)
 check(engine.scanner.stream==null,"scan stays silent like Void Rift")
 var original_rarity_sha256:={
  "extract_common":"f7088a1a162e29b2fe38383553fe9305f020bb47019680a63d50d9183991ea51",
  "extract_purple":"d4ea0e6745dcb3e08c8741006cd78c606e70d09c19c38e94ca7632e681530b95",
  "extract_gold":"ceb29636cb091abee1f74b4e54d05641cc49ec31b097e5ad0840be59e6fe2bb6",
  "extract_red":"824c26b74d6c97ab41581033a21af7580eedcbae19387f7b7b278309b2feffba",
 }
 for key:String in Audio.LOOT_REVEAL_RANKS.keys():
  check(engine.effects[key] is AudioStreamMP3,"uses original MP3 for "+key)
  check(FileAccess.get_sha256(Audio.EFFECT_ROOT+key+".mp3")==original_rarity_sha256[key],"byte-exact original "+key)
 check(engine.effects.coin_receive!=engine.effects.extract_gold,"coin reception isn't a rarity reveal")
 check(FileAccess.get_sha256("res://assets/audio/effects/loot_pickup.ogg")=="73fe3fe3da3da455f50ac959a633751002616c08268d91a0e874e3589f1a0ea6","exact author-owned pickup")
 check(FileAccess.get_sha256("res://assets/audio/effects/loot_move.ogg")=="bf7ed2acd1a47fdbbc4600be2127449013324f09589b4252795e63d76ecc2823","exact author-owned move")
 engine.browserless=false
 engine.sync("town_harbor",.72)
 engine.play("extract_red")
 engine.play("extract_common")
 check(engine.loot_voices[0].volume_db==-10.0,"reference rarity gain")
 engine.sync("town_harbor",.08)
 check(is_equal_approx(engine.loot_duck_db,-6.0),"reveal ducks the music by 6 dB over 80ms")
 check(not engine.counters.has("extract_common"),"common doesn't interrupt high rarity reveal")
 engine.sync("town_harbor",.35)
 check(is_equal_approx(engine.loot_duck_db,-6.0),"reveal duck holds for 350ms")
 engine.sync("town_harbor",.50)
 check(is_zero_approx(engine.loot_duck_db),"music recovers after the 500ms release")
 engine.stop_effects()
 engine.browserless=true
 engine.sync("",.72)
 stage._process(1.0)
 var title:=engine.target
 var initial:AudioStream=engine.music[title].stream
 check(title>=0 and engine.requested=="town_harbor" and initial.loop,"title calm harbor theme loops")
 stage.enter_harbor()
 stage._process(.25)
 check(engine.target==title and engine.music[title].stream==initial,"town shares title's current harbor music without restarting")
 stage.start_adventure("warehouse",0)
 stage._process(.15)
 var field:int=engine.target
 check(engine.requested=="dungeon_harbor" and field!=title and engine.levels[field]>0.0 and engine.levels[title]>0.0,"entering dungeon starts crossfade")
 stage.next_room()
 stage._process(1.0)
 check(engine.target==field and engine.tracks[title].is_empty(),"ordinary room transition keeps track alive and releases prior stream")
 stage.room=stage.route_length()
 stage._process(1.0)
 check(engine.requested=="boss" and engine.target>=0,"last fight uses boss theme")
 check(is_equal_approx(engine.music[engine.target].volume_db,-9.5),"boss percussion leaves room for combat cues")
 stage.journey_abyss_nonce=1
 stage.journey_abyss_room=stage.room
 stage._process(1.0)
 check(engine.requested=="abyss" and engine.target>=0,"Abyss room takes precedence")
 stage.toggle_sound()
 var current:int=engine.target
 check(stage.muted and engine.music[current].stream_paused,"master mute pauses music")
 stage.toggle_sound()
 check(not stage.muted and not engine.music[current].stream_paused,"unmute resumes current music")
 engine.set_suspended(true)
 check(engine.music[current].stream_paused,"Android background suspends playback")
 engine.set_suspended(false)
 check(not engine.music[current].stream_paused,"return resumes playback")
 stage.phase="journey_clear"
 stage.journey_result={"gold":0,"iron":0,"xp":0,"drop":"","cargo":0}
 stage._process(1.0)
 check(engine.requested.is_empty() and engine.tracks.all(func(x):return x==""),"settlement fades and does not loop combat music")
 check(Audio.step_marker(0.0)==-1 and Audio.step_marker(Audio.Motion.RUN_ENTRY_DISTANCE+1.0)==0 and Audio.step_marker(Audio.Motion.RUN_ENTRY_DISTANCE+(Audio.Motion.RUN_HALF+1.0)*Audio.Motion.RUN_NOMINAL_SCALE)==1,"foot marks fire at entry and second support step")
 check(Audio.surface_for(0,"warehouse",false)=="wood" and Audio.surface_for(0,"watergate",false)=="stone" and Audio.surface_for(3,"",true)=="snow","floor material follows place, not input")
 engine.browserless=false
 var before:int=engine.counters.get("ui_click",0)
 engine.play("ui_click")
 engine.play("ui_click")
 check(int(engine.counters.get("ui_click",0))==before+1,"rapid duplicate click does not replay")
 engine.set_muted(true)
 engine.play("impact_heavy")
 check(not engine.counters.has("impact_heavy"),"mute suppresses effects")
 for group in range(3):
  stage.audio_credit_group=group
  check(stage.AudioCredits.get_lines(stage).size()>4,"each attribution document is readable by actual in-game panel")
 stage.phase="title"
 stage.touch(4,stage.AudioCredits.OPEN.get_center(),true)
 stage.touch(4,stage.AudioCredits.OPEN.get_center(),false)
 check(stage.audio_credit_open,"title credits button opens packaged attribution")
 stage.touch(4,stage.AudioCredits.tab(1).get_center(),true)
 check(stage.audio_credit_group==1,"credits tabs respond to touch")
 stage.touch(4,Vector2(24,29),true)
 check(not stage.audio_credit_open and stage.phase=="title","credits dismiss without changing scene")
 stage.queue_free()
 await process_frame
 print("GAME AUDIO ",checks," checks; ",failures," failures")
 quit(int(failures>0))
