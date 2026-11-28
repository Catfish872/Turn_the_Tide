extends SceneTree
const Scene=preload("res://main.tscn")
var stage
func _initialize()->void:
 call_deferred("run")
func step_many(n: int)->void:
 for i in n:
  stage.step(Vector2.ZERO)
func shot(name: String)->void:
 stage.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://"+name+".png")
func run()->void:
 stage=Scene.instantiate()
 root.add_child(stage)
 stage.set_physics_process(false)
 stage.start_run()
 stage.mobs[0].p=Vector2(504,515)
 stage.mobs[1].p=Vector2(674,560)
 stage.mobs[2].p=Vector2(727,479)
 for enemy in stage.mobs:
  enemy.lock=300
 stage.hero.p=Vector2(357,516)
 stage.hero.energy=100
 stage.queue_action("ult")
 step_many(14)
 await shot("turn-three-ultimate")
 stage.queue_action("swap1")
 step_many(11)
 stage.queue_action("lift")
 step_many(23)
 await shot("turn-three-axis")
 stage.hero.handoff=100
 step_many(15)
 stage.hero.hp=88
 stage.swap_to(2)
 await shot("turn-three-heal")
 quit()
