class_name Shade
extends RefCounted
## Shaders written in code, one for each text. The graphics driver keeps some megabytes for every shader it is
## handed, even one it already knows word for word, so things that look alike share it.

static var _known := {}


static func of(code: String) -> Shader:
	if not _known.has(code):
		_known[code] = Shader.new()
		_known[code].code = code
	return _known[code]
