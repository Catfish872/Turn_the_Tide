extends RefCounted
## Keep the current plate and the selected destination only. The draw path
## reads a reference; only poll() consumes a completed Godot load.

var current_path := ""
var next_path := ""
var pending_path := ""
var resolved: Dictionary = {}

func set_rooms(current: String, destination: String = "") -> void:
 current_path = current
 next_path = destination
 for old in resolved.keys():
  if old != current_path and old != next_path:
   resolved.erase(old)

func current_texture() -> Texture2D:
 return resolved.get(current_path)

func poll() -> void:
 if not pending_path.is_empty():
  var status := ResourceLoader.load_threaded_get_status(pending_path)
  if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   return
  var texture: Texture2D
  if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_FAILED:
   # A failed result must also be consumed to release the loader's request.
   texture = ResourceLoader.load_threaded_get(pending_path) as Texture2D
  if pending_path == current_path or pending_path == next_path:
   resolved[pending_path] = texture
  pending_path = ""
 for path: String in [current_path, next_path]:
  if path.is_empty() or resolved.has(path):
   continue
  if ResourceLoader.exists(path, "Texture2D") and ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
   pending_path = path
   return
  resolved[path] = null

func finish_pending() -> void:
 # The game scene is being removed. Consume the outstanding request so the
 # engine can tear down the loader without retaining its resource.
 if not pending_path.is_empty():
  if ResourceLoader.load_threaded_get_status(pending_path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   ResourceLoader.load_threaded_get(pending_path)
  pending_path = ""
