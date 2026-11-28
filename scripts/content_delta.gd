extends RefCounted
## Read only stored ZIP entries by their signed content identity. Never ask a
## generic unzipper to allocate based on an untrusted expanded size or path.

const MAX_BUNDLE := 256 * 1024 * 1024
const MAX_ENTRY := 64 * 1024 * 1024
const LOCAL_HEADER := 0x04034b50
const CENTRAL_HEADER := 0x02014b50
const END_HEADER := 0x06054b50
const NAME_BYTES := 72

static func next_object(file: FileAccess, allowed: Dictionary, seen: Dictionary) -> Dictionary:
	var offset := file.get_position()
	var available := file.get_length() - offset
	if available < 4:
		return {}
	var marker := file.get_32()
	if marker == CENTRAL_HEADER or marker == END_HEADER:
		return {"end": true}
	if marker != LOCAL_HEADER or available < 30 + NAME_BYTES:
		return {}
	var header := file.get_buffer(26)
	if header.size() != 26:
		return {}
	# Flags and compression must be zero: no descriptors, encryption or expansion.
	if header.decode_u16(2) != 0 or header.decode_u16(4) != 0 or header.decode_u16(22) != NAME_BYTES or header.decode_u16(24) != 0:
		return {}
	var size := int(header.decode_u32(14))
	if size < 1 or size > MAX_ENTRY or size != int(header.decode_u32(18)) or size > available - 30 - NAME_BYTES:
		return {}
	var name := file.get_buffer(NAME_BYTES).get_string_from_ascii()
	var digest := name.substr(4, 64)
	if name != "obj-" + digest + ".zip" or not allowed.has(digest) or int(allowed[digest]) != size or seen.has(digest):
		return {}
	seen[digest] = true
	return {"sha256": digest, "size": size}
