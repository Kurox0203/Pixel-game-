-- Minimal PNG inspector used by the asset audit and tests: reads the signature and IHDR chunk
-- to report width, height, colour type and byte size without decompressing pixel data.

local Png = {}

local function u32(bytes: string, offset: number): number
	local a, b, c, d = string.byte(bytes, offset, offset + 3)
	if a == nil or b == nil or c == nil or d == nil then
		error("unexpected end of PNG file", 0)
	end
	return a * 16777216 + b * 65536 + c * 256 + d
end

function Png.inspect(bytes: string)
	if type(bytes) ~= "string" or #bytes < 33 then
		error("PNG too short", 0)
	end
	if string.sub(bytes, 1, 8) ~= "\137PNG\r\n\26\n" then
		error("not a PNG file (bad signature)", 0)
	end
	if string.sub(bytes, 13, 16) ~= "IHDR" then
		error("PNG first chunk is not IHDR", 0)
	end
	local width = u32(bytes, 17)
	local height = u32(bytes, 21)
	local bitDepth, colorType = string.byte(bytes, 25, 26)
	if width == 0 or height == 0 then
		error("PNG has zero dimensions", 0)
	end
	return {
		width = width,
		height = height,
		bitDepth = bitDepth or 0,
		colorType = colorType or 0,
		bytes = #bytes,
	}
end

return Png
