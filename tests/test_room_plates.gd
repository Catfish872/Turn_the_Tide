extends SceneTree
const Level=preload("res://main.tscn")
const Plates=preload("res://world/room_plates.gd")
var failures:=0
var total:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)

func await_idle(plates)->void:
 plates.poll()
 var deadline:=Time.get_ticks_msec()+2500
 while not plates.pending_path.is_empty() and Time.get_ticks_msec()<deadline:
  await create_timer(.01).timeout
  plates.poll()

func run()->void:
 var s=Level.instantiate()
 root.add_child(s)
 s.set_physics_process(false)
 var plates=s.room_plates
 await await_idle(plates)
 check(plates.current_texture()!=null and plates.current_path.ends_with("/outer.webp"),"entrance plate loads")
 s.journey_seed=0
 s.journey_rooms=[10,10,10]
 s.start_run("avalanche")
 await await_idle(plates)
 check(plates.current_texture()!=null and plates.current_path.ends_with("/snow_avalanche.webp"),"route-specific current plate")
 var old:Texture2D=plates.current_texture()
 s.exit_open=true
 s.take_detour()
 check(s.exit_fade==1 and plates.next_path.ends_with("/snow_bridge.webp"),"detour selects its actual bridge before transition")
 check(plates.current_texture()==old,"prefetch leaves current plate intact")
 await await_idle(plates)
 check(plates.resolved.size()==2 and plates.resolved.get(plates.next_path)!=null,"only current and chosen destination retained")
 for i in range(s.EXIT_FADE_TICKS/2): s.step(Vector2.ZERO)
 check(s.room==2 and plates.current_path.ends_with("/snow_bridge.webp") and plates.current_texture()!=null,"destination is ready at fade midpoint")
 check(plates.resolved.size()==1 and plates.next_path.is_empty(),"previous room released after handover")
 var missing:="res://assets/rooms/__test_missing_plate.webp"
 var separate:=Plates.new()
 separate.set_rooms("res://assets/rooms/iron_rail.webp")
 separate.poll()
 separate.set_rooms(missing)
 check(separate.current_texture()==null,"stale in-flight texture never offered as current")
 await await_idle(separate)
 check(separate.pending_path.is_empty() and separate.resolved.size()==1 and separate.resolved.has(missing) and separate.current_texture()==null,"missing asset uses fallback without repeated requests")
 s.queue_free()
 await process_frame
 print("ROOM PLATES ",total," checks, ",failures," failures")
 quit(1 if failures else 0)
