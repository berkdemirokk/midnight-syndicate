class_name NetInvite
extends RefCounted
## Internet invite: the one code a host reads out or pastes to a friend. It carries the host's public IPv4 address, the
## port and the 6-character join code, so a friend needs nothing else to join.
## Layout, 18 characters shown as XXXXXX-XXXXXX-XXXXXX: 10 characters (address and port, 48 bits, as one number in
## base 31), the join code (6), two check characters. Alphabet: NetConfig.CODE_ALPHABET (no 0, O, 1, I, L).
## The check characters are weighted sums modulo 31 (a prime) over the 16 characters before them: every single wrong
## character and every swap of two different characters is caught, before any connection is tried.
## The invite is as secret as the join code inside it: it is shown to the host and never logged.
## shortcut: IPv4 only (what UPnP reports and what home routers forward), add IPv6 when a host needs it.

const HEAD_LEN: int = 10
const DATA_LEN: int = 16  ## head + join code
const LENGTH: int = 18
const ERR_FORMAT: String = "format"  ## wrong length, a character outside the alphabet, or an impossible number
const ERR_CHECKSUM: String = "checksum"  ## well formed, but mistyped somewhere


## The invite without separators, or "" when the address is not IPv4, the port is out of range or the join code is
## malformed.
static func encode(address: String, port: int, join_code: String) -> String:
	var ip: PackedByteArray = ipv4_bytes(address)
	var code: String = NetProtocol.normalize_code(join_code)
	if ip.is_empty() or port < 1 or port > 65535 or not NetProtocol.code_valid(code):
		return ""
	var value: int = (ip[0] << 40) | (ip[1] << 32) | (ip[2] << 24) | (ip[3] << 16) | port
	var base: int = NetConfig.CODE_ALPHABET.length()
	var head: String = ""
	for i: int in HEAD_LEN:
		head = NetConfig.CODE_ALPHABET.substr(value % base, 1) + head
		value /= base
	return head + code + _checks(head + code)


## {"error": ""|ERR_FORMAT|ERR_CHECKSUM, "address": String, "port": int, "code": String} from a typed or pasted invite
## (any case, spaces and dashes ignored).
static func decode(raw: Variant) -> Dictionary:
	var s: String = normalize(raw)
	if s.length() != LENGTH:
		return {"error": ERR_FORMAT}
	for i: int in LENGTH:
		if NetConfig.CODE_ALPHABET.find(s.substr(i, 1)) < 0:
			return {"error": ERR_FORMAT}
	if _checks(s.left(DATA_LEN)) != s.substr(DATA_LEN):
		return {"error": ERR_CHECKSUM}
	var base: int = NetConfig.CODE_ALPHABET.length()
	var value: int = 0
	for i: int in HEAD_LEN:
		value = value * base + NetConfig.CODE_ALPHABET.find(s.substr(i, 1))
	var port: int = value & 65535
	if value >= (1 << 48) or port < 1:
		return {"error": ERR_FORMAT}
	return {"error": "", "address": "%d.%d.%d.%d" % [(value >> 40) & 255, (value >> 32) & 255, (value >> 24) & 255, (value >> 16) & 255],
			"port": port, "code": s.substr(HEAD_LEN, NetConfig.CODE_LEN)}


## Upper case, without spaces and dashes.
static func normalize(raw: Variant) -> String:
	return str(raw).to_upper().replace(" ", "").replace("-", "").strip_edges()


## XXXXXX-XXXXXX-XXXXXX for the lobby ("" stays "").
static func grouped(invite: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in range(0, invite.length(), 6):
		parts.append(invite.substr(i, 6))
	return "-".join(parts)


## The four bytes of a dotted IPv4 address, empty when it is anything else (host names and IPv6 included).
static func ipv4_bytes(address: String) -> PackedByteArray:
	var parts: PackedStringArray = address.strip_edges().split(".")
	if parts.size() != 4:
		return PackedByteArray()
	var out := PackedByteArray()
	for p: String in parts:
		if p.is_empty() or p.length() > 3 or not p.is_valid_int() or p.begins_with("+") or p.begins_with("-") or int(p) > 255:
			return PackedByteArray()
		out.append(int(p))
	return out


## False for addresses that cannot be reached from the internet: private ranges, carrier NAT (100.64/10), loopback,
## link-local, 0.x and multicast or reserved space. A router that reports one of these as its external address sits
## behind another NAT, and a port opened on it is still closed to the outside.
static func is_public_ipv4(address: String) -> bool:
	var ip: PackedByteArray = ipv4_bytes(address)
	if ip.is_empty():
		return false
	var a: int = ip[0]
	var b: int = ip[1]
	if a == 0 or a == 10 or a == 127 or a >= 224:
		return false
	if (a == 172 and b >= 16 and b <= 31) or (a == 192 and b == 168) or (a == 169 and b == 254) or (a == 100 and b >= 64 and b <= 127):
		return false
	return true


## The two check characters of the 16 data characters: sums of position weight times character value, modulo 31.
static func _checks(data: String) -> String:
	var base: int = NetConfig.CODE_ALPHABET.length()
	var linear: int = 0
	var square: int = 0
	for i: int in data.length():
		var digit: int = NetConfig.CODE_ALPHABET.find(data.substr(i, 1))
		linear += (i + 1) * digit
		square += (i + 1) * (i + 1) * digit
	return NetConfig.CODE_ALPHABET.substr(linear % base, 1) + NetConfig.CODE_ALPHABET.substr(square % base, 1)
