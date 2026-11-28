extends SceneTree
const Downloader = preload("res://scripts/content_downloader.gd")
const Updates = preload("res://scripts/update_checker.gd")
class SilentIndex extends Updates:
	func _api_timeout_ms() -> int:
		return 120
	func _send_request(_url: String, _headers: PackedStringArray) -> Error:
		return OK

class NoDispatch extends Downloader:
	func _request_deadline_ms(_destination: String) -> int:
		return 110
	func _fetch(_url: String, _limit: int, _destination: String = "") -> Dictionary:
		await get_tree().create_timer(0.5).timeout
		return {}

class SilentTransport extends Downloader:
	var mode := "manifest"
	var first_request: HTTPRequest
	func _request_deadline_ms(_destination: String) -> int:
		return 120
	func _start_request(request: HTTPRequest, url: String) -> Error:
		if url.ends_with(".json"):
			if not is_instance_valid(first_request):
				first_request = request
			if mode in ["signature", "bad_signature"]:
				request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), "{}".to_utf8_buffer())
			elif mode == "start_error":
				return ERR_CANT_CONNECT
			elif mode == "not_found":
				request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 404, PackedStringArray(), PackedByteArray())
			elif mode == "tls":
				request.request_completed.emit(HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, 0, PackedStringArray(), PackedByteArray())
		elif mode == "bad_signature":
			request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), "bad".to_utf8_buffer())
		return OK

var failures := 0
var checks := 0
func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run")
func _next_terminal(downloader: Node) -> Dictionary:
	var state: Dictionary = await downloader.changed
	while state.status == "downloading":
		state = await downloader.changed
	return state

func run() -> void:
	var tag := "android-v2.9.9"
	var base := Downloader.RELEASES + tag + "/"
	check(Downloader.trusted_asset(base + "content-manifest.json", tag, "content-manifest.json"), "official manifest")
	for wrong in [base.replace("github.com", "github.com.evil.test"), base.replace("https:", "http:"), base.replace("Catfish872", "other"), base + "../", base + "?url="]:
		check(not Downloader.trusted_asset(wrong + "content-manifest.json", tag, "content-manifest.json"), "reject other manifest origin")
	var local := {"version_name":"2.9.3", "version_code":20903, "repository":Updates.REPOSITORY, "release_asset":"universal.apk"}
	var release := {"draft":false, "prerelease":false,"tag_name":tag,"html_url":Updates.RELEASES_URL + "/tag/" + tag,"assets":[]}
	for name in ["content-manifest.json", "content-manifest.sig"]:
		release.assets.append({"name":name,"state":"uploaded","browser_download_url":base + name,"size":100})
	var result := Updates.evaluate_release(release, local)
	check(result.status == "available" and result.content_manifest == base + "content-manifest.json", "content-only release available")
	var packed := release.duplicate(true)
	packed.assets.append({"name":"delta-from-20903.zip","state":"uploaded","browser_download_url":base+"delta-from-20903.zip","size":123})
	check(Updates.evaluate_release(packed, local).delta_bundle == {"base":20903,"size":123,"url":base+"delta-from-20903.zip"}, "only matching published base archive is selected")
	packed.assets[-1].browser_download_url=base+"delta-from-20903.zip?external=1"
	check(Updates.evaluate_release(packed, local).delta_bundle.is_empty(), "untrusted optional archive falls back to objects")
	packed.assets[-1].browser_download_url=base+"delta-from-20903.zip"
	packed.assets.append(packed.assets[-1].duplicate())
	check(Updates.evaluate_release(packed, local).delta_bundle.is_empty(), "ambiguous optional archive falls back to objects")
	var large := release.duplicate(true)
	for index in range(700):
		large.assets.append({"name":"obj-%064d.zip" % index, "description":"x".repeat(1600)})
	var large_body := JSON.stringify(large).to_utf8_buffer()
	check(large_body.size() > 1048576 and Updates.evaluate_response(HTTPRequest.RESULT_SUCCESS, 200, large_body, local).status == "available", "large release index accepted within bounded limit")
	var incomplete := release.duplicate(true)
	incomplete.assets.pop_back()
	check(Updates.evaluate_release(incomplete, local).status == "invalid_asset", "incomplete publication rejected")
	var duplicate := release.duplicate(true)
	duplicate.assets.append(duplicate.assets[0].duplicate())
	check(Updates.evaluate_release(duplicate, local).status == "untrusted_asset", "duplicate manifests rejected")
	var file := FileAccess.open("user://content-transfer-test.part", FileAccess.WRITE)
	file.store_string("real transferred bytes")
	file.close()
	var digest := FileAccess.get_sha256("user://content-transfer-test.part")
	check(Downloader.verify_file("user://content-transfer-test.part",digest,22), "exact disk bytes verified")
	check(not Downloader.verify_file("user://content-transfer-test.part",digest,23), "truncated transfer rejected")
	check(not Downloader.verify_file("user://content-transfer-test.part","a".repeat(64),22), "corrupt transfer rejected")
	DirAccess.remove_absolute("user://content-transfer-test.part")
	var downloader := Downloader.new()
	root.add_child(downloader)
	check(downloader.begin({}) == ERR_INVALID_DATA and not downloader.busy, "invalid request cannot start")
	downloader.queue_free()
	var silent := SilentTransport.new()
	root.add_child(silent)
	var states: Array[Dictionary] = []
	silent.changed.connect(func(state: Dictionary): states.append(state))
	create_timer(3).timeout.connect(func() -> void:
		push_error("Downloader never reached a terminal state")
		quit(20)
	)
	for mode in ["manifest", "signature", "start_error", "bad_signature", "not_found", "tls"]:
		silent.mode = mode
		states.clear()
		var started_at := Time.get_ticks_msec()
		check(silent.begin(result) == OK, "begin " + mode)
		var terminal := await _next_terminal(silent)
		check(terminal.status == "download_error" and not silent.busy and silent._request == null, "error releases request and busy state: " + mode)
		check(Time.get_ticks_msec() - started_at < 700, "bounded completion: " + mode)
		check(states.any(func(x):return x.message.contains("读取更新清单")), "manifest stage visible")
		match mode:
			"manifest", "start_error":
				check(terminal.message.contains("更新清单"), "manifest failure is distinct")
			"signature":
				check(states.any(func(x):return x.message.contains("读取更新签名")) and terminal.message.contains("更新签名"), "signature phase and failure are distinct")
			"bad_signature":
				check(terminal.message.contains("校验失败"), "invalid signature still rejected")
		check(terminal.diag.has("elapsed_ms") and terminal.diag.tag==tag,"duration and target are retained")
		match mode:
			"manifest","signature":
				check(terminal.diag.code=="DEADLINE_NO_CALLBACK" and terminal.diag.limit_ms==120 and terminal.diag.rx==0,"silent timeout is distinct")
			"not_found":
				check(terminal.diag.code=="HTTP_404" and terminal.diag.http==404,"HTTP status preserved")
			"tls":
				check(terminal.diag.code=="NET_5" and terminal.diag.result==HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR,"TLS result preserved")
			"start_error":
				check(terminal.diag.code.begins_with("START_"),"request start error preserved")
	silent.mode = "manifest"
	states.clear()
	silent.begin(result)
	await silent.changed
	await process_frame
	var cancelled_request: HTTPRequest = silent._request
	check(is_instance_valid(cancelled_request), "transfer exists before cancellation")
	silent.cancel()
	check(not silent.busy and silent._request == null, "cancellation detaches old transport immediately")
	silent.mode = "bad_signature"
	check(silent.begin(result) == OK, "retry immediately after cancellation")
	# Simulate a deferred completion from the cancelled request before deletion.
	if is_instance_valid(cancelled_request):
		cancelled_request.request_completed.emit(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), "stale".to_utf8_buffer())
	var retried := await _next_terminal(silent)
	check(retried.message.contains("校验失败") and not silent.busy, "late completion does not affect retry")
	silent.queue_free()
	var index := SilentIndex.new()
	root.add_child(index)
	index.check_for_updates()
	check(index.state.diag.phase=="index" and index.state.diag.limit_ms==120,"release index renders diagnostics from request start")
	var state: Dictionary = await index.state_changed
	while state.status=="checking":
		state=await index.state_changed
	check(state.status=="timeout" and state.diag.code=="DEADLINE_NO_CALLBACK" and not index.busy,"release index watchdog unlocks retry")
	check(index.diagnostic_report().contains("DEADLINE_NO_CALLBACK"),"copyable update report")
	var bridge := SilentIndex.new()
	root.add_child(bridge)
	check(bridge.diagnostic_report().contains("DEADLINE_NO_CALLBACK"),"report survives fresh updater instance")
	bridge.queue_free()
	index.queue_free()
	var blocked := NoDispatch.new()
	root.add_child(blocked)
	blocked.begin(result)
	var before_request := await _next_terminal(blocked)
	check(not blocked.busy and before_request.diag.code=="DEADLINE_BEFORE_REQUEST","independent watchdog survives a coroutine blocked before any request")
	check(before_request.diag.phase=="manifest" and before_request.diag.limit_ms==110 and not before_request.diag.request_started,"missing dispatch is visible in copied diagnostics")
	await create_timer(.6).timeout
	check(not blocked.busy,"late coroutine cannot reopen a completed operation")
	blocked.queue_free()
	print("CONTENT_DOWNLOADER %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
