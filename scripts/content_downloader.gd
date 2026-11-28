extends Node
## Downloads immutable, signed content into a persistent hash cache. Completed
## objects survive interruption; only verified complete releases can be staged.
signal changed(value: Dictionary)
signal apk_required

const Store = preload("res://scripts/content_store.gd")
const Delta = preload("res://scripts/content_delta.gd")
const BUNDLE_PART := Store.ROOT + "/delta-download.part"
const Diag = preload("res://scripts/update_diagnostics.gd")
const RELEASES := "https://github.com/Catfish872/Turn_the_Tide/releases/download/"
const MANIFEST_LIMIT := 4194304
const METADATA_DEADLINE_MS := 15000
const OBJECT_DEADLINE_MS := 90000
const BUNDLE_DEADLINE_MS := 180000
var busy := false
var _cancelled := false
var _request: HTTPRequest
var _generation := 0
var _progress_clock := 0.0
var _received := 0
var _total := 0
var _phase := ""
var _tag := ""
var _phase_started := 0
var _watch_ms := 0
var _request_dispatched := false
var _last_sample := {}
var _object_index := 0
var _object_total := 0
var _headline := ""

static func trusted_asset(url: String, tag: String, name: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^android-v[0-9]+\\.[0-9]+\\.[0-9]+$")
	return pattern.search(tag) != null and url == RELEASES + tag + "/" + name

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if not busy:
		return
	# Start the deadline before any deferred/coroutine work. Landing here
	# without an HTTPRequest is itself an actionable diagnostic.
	if _phase!="bundle" and _watch_ms>0 and Time.get_ticks_msec()-_phase_started>=_watch_ms:
		var d := _diagnostic()
		_last_sample=d
		_generation+=1
		_cancelled=true
		var code := "DEADLINE_BEFORE_REQUEST"
		if _request!=null:
			code="DEADLINE_NO_CALLBACK"
			_release_request(_request)
		elif _request_dispatched:
			code="DEADLINE_AFTER_REQUEST"
		_fail("下载等待超时，已完成的内容会保留。",code)
		return
	_progress_clock+=delta
	if _progress_clock>=.3:
		_progress_clock=0.0
		_publish("downloading", _headline)

func _diagnostic(code := "") -> Dictionary:
	var d := _last_sample.duplicate()
	if _request != null:
		_last_sample=Diag.sample(_request,_phase_started,_watch_ms)
		d=_last_sample.duplicate()
	d.elapsed_ms=maxi(0,Time.get_ticks_msec()-_phase_started)
	if _watch_ms>0:
		d.limit_ms=_watch_ms
		d.request_started=_request_dispatched
		if not d.has("rx"):
			d.rx=0
	if int(d.get("expected",0))<int(d.get("rx",0)):
		d.expected=0
	d.phase=_phase
	d.tag=_tag
	d.object_index=_object_index
	d.object_total=_object_total
	d.all_rx=mini(_total, _received+(int(d.get("rx",0)) if _phase in ["object","bundle"] else 0))
	d.all_total=_total
	if not code.is_empty():
		d.code=code
	return d

func _publish(status: String, message: String, code := "") -> void:
	var d := _diagnostic(code)
	var progress := 1.0 if status=="content_ready" else (clampf(float(d.all_rx)/_total,0.0,1.0) if _total>0 else 0.0)
	changed.emit({"status":status,"progress":progress,"message":message,"diag":d})

func _enter(phase: String, message: String) -> void:
	_phase=phase
	_phase_started=Time.get_ticks_msec()
	_watch_ms=0
	match phase:
		"queued", "manifest", "signature":
			_watch_ms=_request_deadline_ms("")
		"object":
			_watch_ms=OBJECT_DEADLINE_MS
		"bundle":
			_watch_ms=BUNDLE_DEADLINE_MS
	_request_dispatched=false
	_last_sample={}
	_headline=message
	_publish("downloading",message)

func _fail_network(message: String) -> void:
	_fail(message, str(_last_sample.get("code","NO_RESPONSE")))

func cancel() -> void:
	_generation += 1
	_cancelled = true
	if _request != null:
		_last_sample=Diag.sample(_request,_phase_started,_watch_ms)
		_release_request(_request)
	DirAccess.remove_absolute(BUNDLE_PART)
	busy = false
	_publish("download_error","下载已取消；已完成的内容会保留。","CANCELLED")

func _request_deadline_ms(destination: String) -> int:
	return METADATA_DEADLINE_MS if destination.is_empty() else (BUNDLE_DEADLINE_MS if destination == BUNDLE_PART else OBJECT_DEADLINE_MS)

func _start_request(request: HTTPRequest, url: String) -> Error:
	return request.request(url)

func _release_request(request: HTTPRequest) -> void:
	if request == _request:
		_request = null
	if not request.is_queued_for_deletion():
		request.cancel_request()
		request.queue_free()

func _fetch(url: String, limit: int, destination: String = "") -> Dictionary:
	if _cancelled:
		return {}
	var generation := _generation
	var request := HTTPRequest.new()
	var deadline_ms := _request_deadline_ms(destination)
	_phase_started=Time.get_ticks_msec()
	_watch_ms=deadline_ms
	var deadline := _phase_started + deadline_ms
	request.timeout = deadline_ms / 1000.0
	request.max_redirects = 5
	request.body_size_limit = limit
	request.download_file = destination
	add_child(request)
	_request = request
	var completed: Array = []
	request.request_completed.connect(
		func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			completed.append_array([result, code, body]),
		CONNECT_ONE_SHOT
	)
	_request_dispatched=true
	var start_error := _start_request(request, url)
	if start_error != OK:
		_last_sample=Diag.sample(request,_phase_started,_watch_ms)
		_last_sample.code="START_%d"%start_error
		_release_request(request)
		return {}
	# An engine/transport failure that never emits completion must still
	# release the UI. A fresh node isolates cancellation and late completion.
	while completed.is_empty() and generation == _generation and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if generation != _generation:
		return {}
	var final_sample:=Diag.sample(request,_phase_started,_watch_ms)
	final_sample.rx=maxi(int(final_sample.rx),int(_last_sample.get("rx",0)))
	final_sample.expected=maxi(int(final_sample.expected),int(_last_sample.get("expected",0)))
	if not destination.is_empty():
		var written:=FileAccess.open(destination,FileAccess.READ)
		if written!=null:
			final_sample.rx=maxi(int(final_sample.rx),written.get_length())
		final_sample.expected=limit
	_last_sample=final_sample
	_release_request(request)
	if completed.is_empty():
		_last_sample.code="DEADLINE_NO_CALLBACK"
		return {}
	_last_sample.result=completed[0]
	_last_sample.http=completed[1]
	_last_sample.rx=maxi(int(_last_sample.rx),(completed[2] as PackedByteArray).size())
	if completed[0] != HTTPRequest.RESULT_SUCCESS or completed[1] != 200:
		_last_sample.code=("HTTP_%d"%completed[1]) if completed[0]==HTTPRequest.RESULT_SUCCESS else ("NET_%d"%completed[0])
		return {}
	_publish("downloading",_headline,"FETCH_OK")
	return {"body": completed[2]}

func _fail(message: String, code: String) -> void:
	busy = false
	_publish("download_error", message, code)

func begin(candidate: Dictionary) -> Error:
	if busy:
		return ERR_BUSY
	var tag := str(candidate.get("tag", ""))
	if not trusted_asset(str(candidate.get("content_manifest", "")), tag, "content-manifest.json") or not trusted_asset(str(candidate.get("content_signature", "")), tag, "content-manifest.sig"):
		return ERR_INVALID_DATA
	busy = true
	_cancelled = false
	_received = 0
	_total = 0
	_tag=tag
	_object_index=0
	_object_total=0
	_generation += 1
	var generation:=_generation
	_enter("queued","正在准备更新请求……")
	_run.call_deferred(candidate, generation)
	return OK

func _run(candidate: Dictionary, generation: int) -> void:
	if generation!=_generation:
		return
	_enter("manifest","正在读取更新清单……")
	var response: Dictionary = await _fetch(candidate.content_manifest, MANIFEST_LIMIT)
	if generation != _generation:
		return
	if response.is_empty():
		_fail_network("更新清单读取失败，请重试。")
		return
	var body: PackedByteArray = response.body
	_enter("signature","正在读取更新签名……")
	response = await _fetch(candidate.content_signature, 16384)
	if generation != _generation:
		return
	if response.is_empty():
		_fail_network("更新签名读取失败，请重试。")
		return
	var signature: PackedByteArray = response.body
	_enter("verify","正在验证清单的签名和版本……")
	var manifest: Dictionary = Store.verify_manifest(body, signature)
	if manifest.is_empty():
		_fail("签名或清单格式校验失败。","MANIFEST_INVALID")
		return
	if int(manifest.get("version_code", 0)) != int(candidate.get("version_code", -1)):
		_fail("清单版本与发布版本不一致。","VERSION_MISMATCH")
		return
	if not Store.compatible(manifest):
		_enter("platform","此版本需要完整安装包。")
		busy = false
		_publish("available","此版本需要完整安装包。","APK_REQUIRED")
		apk_required.emit()
		return
	_enter("cache","正在核对本机已有内容……")
	await get_tree().process_frame
	if generation != _generation:
		return
	var journal_error: Error=Store.remember_download(body, signature)
	if journal_error != OK:
		_fail("无法保存下载记录。","JOURNAL_%d"%journal_error)
		return
	var missing: Array = Store.missing_objects(manifest)
	_object_total=missing.size()
	for object in missing:
		_total += int(object.size)
	var bundle_used: int = await _try_bundle(candidate, manifest, missing, generation)
	if _cancelled or generation != _generation:
		return
	if bundle_used > 0:
		missing = Store.missing_objects(manifest)
	for object in missing:
		if _cancelled or generation != _generation:
			return
		var path: String = Store.object_path(str(object.sha256))
		_object_index+=1
		_enter("object","正在下载变化内容……")
		var dir_error:=DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if dir_error != OK:
			_fail("无法创建内容缓存。","CACHE_DIR_%d"%dir_error)
			return
		var part := path + ".part"
		response = await _fetch(str(object.url), int(object.size), part)
		if _cancelled or generation != _generation:
			return
		if response.is_empty():
			DirAccess.remove_absolute(part)
			_fail_network("文件下载失败；已完成的内容会保留。")
			return
		_enter("hash","正在校验下载文件……")
		if not verify_file(part, str(object.sha256), int(object.size)):
			DirAccess.remove_absolute(part)
			_fail("文件长度或哈希校验失败。","OBJECT_HASH")
			return
		var save_error:=DirAccess.rename_absolute(part,path)
		if save_error != OK:
			_fail("无法保存下载文件。","OBJECT_SAVE_%d"%save_error)
			return
		_received += int(object.size)
	_enter("stage","正在保存待更新版本……")
	await get_tree().process_frame
	if generation != _generation:
		return
	var stage_error: Error=Store.stage(body, signature)
	if stage_error != OK:
		_fail("无法保存待更新版本。","STAGE_%d"%stage_error)
		return
	busy = false
	_phase="done"
	_publish("content_ready","更新已就绪，完全关闭游戏后重新打开。","READY")

func _try_bundle(candidate: Dictionary, manifest: Dictionary, missing: Array, generation: int) -> int:
	var bundle: Variant = candidate.get("delta_bundle", {})
	if not bundle is Dictionary or bundle.is_empty() or missing.is_empty():
		return 0
	var base: Variant = bundle.get("base")
	var size: Variant = bundle.get("size")
	if not Store._integer(base, 2100000000) or not Store._integer(size, Delta.MAX_BUNDLE):
		return 0
	var url := str(bundle.get("url", ""))
	if not trusted_asset(url, _tag, "delta-from-%d.zip" % int(base)):
		return 0
	# A resumed download with only a few holes is cheaper via cached objects.
	if int(size) > _total + 4096 * missing.size():
		_publish("downloading", "继续下载剩余文件……", "BUNDLE_SKIP_SIZE")
		return 0
	DirAccess.remove_absolute(BUNDLE_PART)
	if DirAccess.make_dir_recursive_absolute(Store.ROOT) != OK:
		return 0
	_enter("bundle", "正在一次下载变化内容……")
	var response: Dictionary = await _fetch(url, int(size), BUNDLE_PART)
	if generation != _generation:
		return 0
	var file := FileAccess.open(BUNDLE_PART, FileAccess.READ)
	if response.is_empty() or file == null or file.get_length() != int(size):
		if file != null:
			file.close()
		DirAccess.remove_absolute(BUNDLE_PART)
		_publish("downloading", "增量包未下载完成，改用逐文件更新……", "BUNDLE_FALLBACK_FETCH")
		return 0
	_enter("bundle_verify", "正在校验增量包中的文件……")
	var allowed := {str(manifest.logic.sha256): int(manifest.logic.size)}
	for object in manifest.assets:
		allowed[str(object.sha256)] = int(object.size)
	var needed := {}
	for object in missing:
		needed[str(object.sha256)] = true
	var seen := {}
	var done := 0
	var rejected := false
	while generation == _generation:
		var member := Delta.next_object(file, allowed, seen)
		if member.get("end", false):
			break
		if member.is_empty():
			rejected = true
			break
		var digest: String = member.sha256
		var length: int = member.size
		if needed.has(digest):
			var bytes := file.get_buffer(length)
			var ctx := HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(bytes)
			if bytes.size() != length or ctx.finish().hex_encode() != digest:
				rejected = true
				break
			if Store.atomic_write(Store.object_path(digest), bytes) != OK:
				rejected = true
				break
			done += 1
			_received += length
			_object_index += 1
		else:
			file.seek(file.get_position() + length)
		# Keep cancellation and progress responsive between stored objects.
		await get_tree().process_frame
	file.close()
	if generation == _generation:
		DirAccess.remove_absolute(BUNDLE_PART)
		var fallback := rejected or done < missing.size()
		_publish("downloading", "将补齐缺少的文件……" if fallback else "增量包校验完成。", "BUNDLE_FALLBACK_OBJECTS" if fallback else "BUNDLE_VERIFIED")
	return done

static func verify_file(path: String, sha256: String, size: int) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() != size:
		return false
	file.close()
	return FileAccess.get_sha256(path) == sha256
