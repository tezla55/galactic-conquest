class_name JoinCode
extends RefCounted


const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const GROUP_SIZE := 5


static func encode(ipv4: String, port: int) -> String:
	var octets := ipv4.split(".")
	if octets.size() != 4:
		return ""
	var bytes := PackedByteArray()
	for o in octets:
		if not o.is_valid_int():
			return ""
		var v := int(o)
		if v < 0 or v > 255:
			return ""
		bytes.append(v)
	if port < 1 or port > 65535:
		return ""
	bytes.append((port >> 8) & 0xFF)
	bytes.append(port & 0xFF)

	var bits := 0
	var acc := 0
	var out := ""
	for b in bytes:
		acc = (acc << 8) | b
		bits += 8
		while bits >= 5:
			bits -= 5
			out += ALPHABET[(acc >> bits) & 0x1F]
	if bits > 0:
		out += ALPHABET[(acc << (5 - bits)) & 0x1F]

	var grouped := PackedStringArray()
	var i := 0
	while i < out.length():
		grouped.append(out.substr(i, GROUP_SIZE))
		i += GROUP_SIZE
	return "-".join(grouped)


static func decode(code: String) -> Dictionary:
	var cleaned := code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if cleaned.length() != 10:
		return {"ok": false}

	var acc := 0
	var bits := 0
	var bytes := PackedByteArray()
	for c in cleaned:
		var v := ALPHABET.find(c)
		if v == -1:
			return {"ok": false}
		acc = (acc << 5) | v
		bits += 5
		if bits >= 8:
			bits -= 8
			bytes.append((acc >> bits) & 0xFF)
	if bytes.size() != 6:
		return {"ok": false}

	var ip := "%d.%d.%d.%d" % [bytes[0], bytes[1], bytes[2], bytes[3]]
	var port := (bytes[4] << 8) | bytes[5]
	if port < 1:
		return {"ok": false}
	return {"ok": true, "ip": ip, "port": port}


static func parse_ip_port(text: String, default_port: int = 45703) -> Dictionary:
	var cleaned := text.strip_edges()
	if cleaned == "":
		return {"ok": false}
	var ip := cleaned
	var port := default_port
	var colon := cleaned.find(":")
	if colon != -1:
		if cleaned.find(":", colon + 1) != -1:
			return {"ok": false}
		ip = cleaned.substr(0, colon).strip_edges()
		var port_str := cleaned.substr(colon + 1).strip_edges()
		if not port_str.is_valid_int():
			return {"ok": false}
		port = int(port_str)
	var code := encode(ip, port)
	if code == "":
		return {"ok": false}
	var decoded := decode(code)
	if not bool(decoded.get("ok", false)):
		return {"ok": false}
	return {"ok": true, "ip": String(decoded["ip"]), "port": int(decoded["port"]), "code": code}
