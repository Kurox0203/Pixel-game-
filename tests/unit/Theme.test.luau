local Theme = require("../../src/client/UI/Theme")

return function(t)
	t:test("theme tokens follow the GDD design system", function()
		t:equal(Theme.GRID, 8)
		t:equal(Theme.CORNER, 12)
		t:equal(Theme.TOUCH_MIN, 44)
		t:equal(Theme.TEXT_MIN, 16)
		t:isTrue(Theme.ANIM_FAST >= 0.15 and Theme.ANIM_FAST <= 0.22)
		t:isTrue(Theme.ANIM_NORMAL >= 0.15 and Theme.ANIM_NORMAL <= 0.22)
		t:equal(Theme.FONTS.title, "FredokaOne")
		t:equal(Theme.FONTS.body, "Gotham")
		t:equal(Theme.step(3), 24)
		t:deepEqual(Theme.component("ink"), { 38, 42, 54 })
		t:deepEqual(Theme.component("unknown"), { 38, 42, 54 })
	end)

	t:test("all text/background pairs used by the UI pass WCAG AA contrast", function()
		for _, pair in Theme.TEXT_PAIRS do
			local foreground = Theme.component(pair[1])
			local background = Theme.component(pair[2])
			local ratio = Theme.contrastRatio(foreground, background)
			t:isTrue(
				Theme.isReadable(foreground, background, pair[3]),
				string.format("%s on %s contrast %.2f", pair[1], pair[2], ratio)
			)
		end
		t:isTrue(Theme.contrastRatio({ 0, 0, 0 }, { 255, 255, 255 }) > 20)
		t:isFalse(Theme.isReadable({ 255, 255, 255 }, { 232, 106, 74 }), "white on raw coral is rejected")
	end)
end
