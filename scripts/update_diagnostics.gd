extends RefCounted

const PHASE := {"queued":"准备请求","index":"检查版本","manifest":"读取清单","signature":"读取签名","verify":"验证签名与版本","platform":"检查平台","cache":"核对本机素材","bundle":"下载增量包","bundle_verify":"校验增量包","object":"下载变化内容","hash":"校验文件","stage":"保存待更新版本","done":"等待重启"}
const CONNECTION := ["未连接","解析域名","建立连接","连接失败","已连接","等待响应","接收数据","中断","TLS 握手失败"]
const RESULT := {
	HTTPRequest.RESULT_SUCCESS:"成功", HTTPRequest.RESULT_CHUNKED_BODY_SIZE_MISMATCH:"数据不完整",
	HTTPRequest.RESULT_CANT_CONNECT:"连不上服务器", HTTPRequest.RESULT_CANT_RESOLVE:"域名解析失败",
	HTTPRequest.RESULT_CONNECTION_ERROR:"连接中断", HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:"TLS 握手失败",
	HTTPRequest.RESULT_NO_RESPONSE:"没有 HTTP 响应", HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:"响应过大",
	HTTPRequest.RESULT_BODY_DECOMPRESS_FAILED:"解压失败", HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN:"下载文件无法打开",
	HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:"下载文件写入失败", HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:"重定向过多",
	HTTPRequest.RESULT_TIMEOUT:"请求超时", HTTPRequest.RESULT_REQUEST_FAILED:"请求未能完成",
}
const REPORT_PATH := "user://update-report.txt"
const MAX_ROWS := 16

static func sample(request: HTTPRequest, started: int, limit: int) -> Dictionary:
	return {
		"elapsed_ms": maxi(0, Time.get_ticks_msec()-started),
		"limit_ms": limit,
		"rx": maxi(0, request.get_downloaded_bytes()),
		"expected": maxi(0, request.get_body_size()),
		"connection": int(request.get_http_client_status())
	}

static func result_label(num: int) -> String:
	return str(RESULT.get(num,"未知请求结果"))

static func size_text(n: int) -> String:
	return "%.2f MB"%(n/1048576.0) if n>=1048576 else ("%.1f KB"%(n/1024.0) if n>=1024 else "%d B"%n)

static func lines(d: Dictionary) -> PackedStringArray:
	if d.is_empty():
		return PackedStringArray()
	var phase := str(d.get("phase",""))
	var title := str(PHASE.get(phase,phase))
	if int(d.get("object_total",0))>0:
		title += "  %d / %d"%[d.get("object_index",0),d.object_total]
	if d.has("tag") and not str(d.tag).is_empty():
		title += "   "+str(d.tag).trim_prefix("android-v")
	var timing := ""
	if d.has("elapsed_ms"):
		timing="%.1f s"%(float(d.elapsed_ms)/1000.0)
		if int(d.get("limit_ms",0))>0:
			timing+=" / %.0f s"%(float(d.limit_ms)/1000.0)
	if d.has("rx"):
		timing+="   已收 "+size_text(int(d.rx))
		if int(d.get("expected",0))>0:
			timing+=" / "+size_text(int(d.expected))
	if d.has("all_total") and int(d.all_total)>0:
		timing+="   合计 "+size_text(int(d.get("all_rx",0)))+" / "+size_text(int(d.all_total))
	var detail := ""
	var connection := int(d.get("connection",-1))
	if connection>=0 and connection<CONNECTION.size() and not d.has("code"):
		detail=CONNECTION[connection]
	if d.has("result"):
		detail=result_label(int(d.result))
	if d.has("request_started") and not d.request_started and detail.is_empty():
		detail="请求尚未发出"
	if int(d.get("http",0))>0:
		detail+="   HTTP %d"%int(d.http)
	if d.has("code"):
		detail+="   "+str(d.code)
	return PackedStringArray([title,timing.strip_edges(),detail.strip_edges()])

static func safe_copy(d: Dictionary) -> Dictionary:
	var row := {}
	for k in ["phase","tag","code","elapsed_ms","limit_ms","rx","expected","connection","request_started","result","http","object_index","object_total","all_rx","all_total"]:
		if d.has(k):
			row[k]=d[k]
	return row

static func report(version: String, history: Array, current: Dictionary) -> String:
	var out := PackedStringArray(["开潮 "+version+" / 增量更新诊断"])
	for row in history:
		if row is Dictionary and row!=current:
			out.append(" | ".join(lines(row)))
	if not current.is_empty():
		out.append(" | ".join(lines(current)))
	return "\n".join(out)
