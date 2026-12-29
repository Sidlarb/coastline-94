class_name ColorScriptLUT
extends RefCounted

# Pack 16B: Procedural 16x16x16 Kodachrome '94 / Firewatch split-tone 3D LUT.
# Cool teal-indigo shadows (fading cleanly to 0 near pure black so deep_night stays crisp),
# slightly richer midtone vibrance, and warm golden-amber sunlit highlights.
const LUT_SIZE: int = 16


static func build_kodachrome_94_lut() -> ImageTexture3D:
	var images: Array[Image] = []
	images.resize(LUT_SIZE)
	var denom: float = float(LUT_SIZE - 1)
	for b_i: int in range(LUT_SIZE):
		var img: Image = Image.create(LUT_SIZE, LUT_SIZE, false, Image.FORMAT_RGB8)
		var b_base: float = float(b_i) / denom
		for g_i: int in range(LUT_SIZE):
			var g_base: float = float(g_i) / denom
			for r_i: int in range(LUT_SIZE):
				var r: float = float(r_i) / denom
				var g: float = g_base
				var b: float = b_base

				var luma: float = 0.2126 * r + 0.7152 * g + 0.0722 * b
				# Gentle filmic S-curve contrast around 0.5
				var s_curve: float = luma * luma * (3.0 - 2.0 * luma)
				var s_luma: float = lerpf(luma, s_curve, 0.14)
				if luma > 0.001:
					var ratio: float = s_luma / luma
					r *= ratio
					g *= ratio
					b *= ratio

				# Midtone vibrance lift (stronger on less-saturated tones, avoids neon clipping)
				var max_c: float = maxf(r, maxf(g, b))
				var min_c: float = minf(r, minf(g, b))
				var sat: float = max_c - min_c
				var mid_w: float = sin(clampf(s_luma, 0.0, 1.0) * PI)
				var vib_boost: float = 0.10 * mid_w * (1.0 - clampf(sat, 0.0, 1.0))
				r = lerpf(s_luma, r, 1.0 + vib_boost)
				g = lerpf(s_luma, g, 1.0 + vib_boost)
				b = lerpf(s_luma, b, 1.0 + vib_boost)

				# Split-toning: cool teal-indigo shadows (never lifts near-black deep night pixels!)
				var sh_w: float = pow(clampf(1.0 - s_luma, 0.0, 1.0), 2.2) * smoothstep(0.025, 0.12, s_luma)
				r -= 0.018 * sh_w
				g += 0.004 * sh_w
				b += 0.030 * sh_w

				# Warm golden-amber sunlit highlights
				var hi_w: float = pow(clampf(s_luma, 0.0, 1.0), 1.85)
				r += 0.026 * hi_w
				g += 0.010 * hi_w
				b -= 0.022 * hi_w

				img.set_pixel(r_i, g_i, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0)))
		images[b_i] = img

	var tex3d: ImageTexture3D = ImageTexture3D.new()
	tex3d.create(Image.FORMAT_RGB8, LUT_SIZE, LUT_SIZE, LUT_SIZE, false, images)
	return tex3d
