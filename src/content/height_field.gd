class_name HeightField
extends RefCounted
## CPU copy of a terrain heightmap: same decoding and bilinear filtering as
## src/world/shaders/terrain.gdshader, so things placed on the ground line up.

var size_m := 0.0
var samples := 0
var h_min := 0.0
var h_max := 1.0
var _data := PackedByteArray()   ## uint16 big-endian, row 0 = north


static func from_info(info: Dictionary) -> HeightField:
	var f := HeightField.new()
	f.size_m = float(info["size_m"])
	f.samples = int(info["samples"])
	f.h_min = float(info["height_min_m"])
	f.h_max = float(info["height_max_m"])
	f._data = FileAccess.get_file_as_bytes(info["heightmap"])
	return f


func bytes() -> PackedByteArray:
	return _data


func _texel(ix: int, iy: int) -> float:
	ix = clampi(ix, 0, samples - 1)
	iy = clampi(iy, 0, samples - 1)
	var i := (iy * samples + ix) * 2
	return lerpf(h_min, h_max, float(_data[i] * 256 + _data[i + 1]) / 65535.0)


## Ground height (above the terrain datum) at local x, z.
func height_at(x: float, z: float) -> float:
	var gx := (x + size_m * 0.5) / size_m * samples - 0.5
	var gy := (z + size_m * 0.5) / size_m * samples - 0.5
	var ix := floori(gx)
	var iy := floori(gy)
	var fx := gx - ix
	var fy := gy - iy
	var a := _texel(ix, iy)
	var b := _texel(ix + 1, iy)
	var c := _texel(ix, iy + 1)
	var d := _texel(ix + 1, iy + 1)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## Height as drawn by a terrain mesh whose vertices sit every `spacing` meters
## (from the -size/2 corner): bilinear between the four nearest vertices.
## Things placed far away use this so they sit on the coarser mesh drawn there.
func height_on_grid(x: float, z: float, spacing: float) -> float:
	var gx := (x + size_m * 0.5) / spacing
	var gz := (z + size_m * 0.5) / spacing
	var ix := floorf(gx)
	var iz := floorf(gz)
	var fx := gx - ix
	var fz := gz - iz
	var x0 := ix * spacing - size_m * 0.5
	var z0 := iz * spacing - size_m * 0.5
	var a := height_at(x0, z0)
	var b := height_at(x0 + spacing, z0)
	var c := height_at(x0, z0 + spacing)
	var d := height_at(x0 + spacing, z0 + spacing)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)
