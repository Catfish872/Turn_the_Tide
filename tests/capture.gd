extends SceneTree
const Scene=preload("res://main.tscn")
var game
func _initialize()->void:
 call_deferred("capture")
func shot(name: String)->void:
 game.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://"+name+".png")
func capture()->void:
 game=Scene.instantiate()
 root.add_child(game)
 game.set_physics_process(false)
 await shot("title")
 game.start_run()
 game.hero.p=Vector2(491,533)
 game.mobs[0].p=Vector2(556,534)
 game.mobs[1].p=Vector2(789,481)
 game.mobs[2].p=Vector2(880,566)
 for m in game.mobs:
  m.wait=10000
  m.lock=10000
 game.queue_action("lift")
 for n in 14: game.step(Vector2.ZERO)
 game.queue_action("jump")
 for n in 10: game.step(Vector2.ZERO)
 game.queue_action("attack")
 for n in 8: game.step(Vector2.ZERO)
 await shot("air-chain")
 game.room=3
 game.spawn_wave()
 game.hero.p=Vector2(702,541)
 game.mobs[0].p=Vector2(881,540)
 game.mobs[0].start("sweep")
 game.mobs[0].age=39
 await shot("warden-warning")
 for m in game.mobs:
  m.hp=0
 for n in 45: game.step(Vector2.ZERO)
 await shot("exit-open")
 quit()
