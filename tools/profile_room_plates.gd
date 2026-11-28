extends SceneTree
## Developer-only probe: godot --headless --path . --script tools/profile_room_plates.gd
## Uncached here refers to Godot's resource cache, not the OS disk cache.
## Headless measurements exclude draw scheduling and GPU upload.

func _initialize() -> void:
 var files := DirAccess.get_files_at("res://assets/rooms")
 var samples: Array[float] = []
 var failed := false
 for file in files:
  if not file.ends_with(".webp"):
   continue
  var path := "res://assets/rooms/" + file
  var uncached: Array[float] = []
  for attempt in range(8):
   var start := Time.get_ticks_usec()
   var texture := ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
   var elapsed := (Time.get_ticks_usec() - start) / 1000.0
   if texture == null:
    push_error("Failed to load " + path)
    failed = true
    break
   uncached.append(elapsed)
   samples.append(elapsed)
  if uncached.is_empty():
   continue
  # A strong reference keeps the texture resident for this cached sample.
  var retained := ResourceLoader.load(path, "Texture2D") as Texture2D
  var start := Time.get_ticks_usec()
  var hit := ResourceLoader.load(path, "Texture2D") as Texture2D
  var warm := (Time.get_ticks_usec() - start) / 1000.0
  if retained == null or hit != retained:
   push_error("Resource cache probe failed for " + path)
   failed = true
   continue
  print("%s %dx%d uncached median=%.3f ms max=%.3f ms resident=%.3f ms" % [
   file, retained.get_width(), retained.get_height(), percentile(uncached, 0.5), uncached.max(), warm])
 if samples.is_empty():
  quit(1)
  return
 print("Total: %d uncached loads, median=%.3f ms p95=%.3f ms max=%.3f ms" % [
  samples.size(), percentile(samples, 0.5), percentile(samples, 0.95), samples.max()])
 quit(1 if failed else 0)

func percentile(data: Array[float], quantile: float) -> float:
 data.sort()
 return data[clampi(ceili(quantile * data.size()) - 1, 0, data.size() - 1)]
