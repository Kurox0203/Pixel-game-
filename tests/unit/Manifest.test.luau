local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Manifest = require("../../scripts/lib/Manifest")
local Files = require("../../scripts/lib/Files")

return function(t)
	t:test("builds and encodes a build manifest", function()
		local entries = {
			{ name = "place.rbxl", bytes = 123, sha256 = "aaa" },
			{ name = "test-place.rbxl", bytes = 456, sha256 = "bbb" },
		}
		local manifest = Manifest.build(entries, {
			version = "0.1.0",
			commit = "deadbeef",
			builtAt = "2026-01-01T00:00:00Z",
		})
		t:equal(manifest.name, "roblox-cloud-infra")
		t:equal(manifest.version, "0.1.0")
		t:equal(manifest.commit, "deadbeef")
		t:deepEqual(serde.decode("json", Manifest.encode(manifest)), manifest)
	end)

	t:test("formats SHA256SUMS for sha256sum -c", function()
		local sums = Manifest.sha256Sums({
			{ name = "place.rbxl", sha256 = "abc" },
			{ name = "test-place.rbxl", sha256 = "def" },
		})
		t:equal(sums, "abc  place.rbxl\ndef  test-place.rbxl\n")
	end)

	t:test("Files.sha256 matches known SHA-256 values", function()
		t:equal(Files.sha256("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
		t:equal(Files.sha256(""), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
	end)

	t:test("Files.writeText creates parent directories and round-trips content", function()
		local path = "build/tmp-unit/nested/sample.txt"
		Files.writeText(path, "hello\n")
		t:isTrue(fs.isFile(path))
		t:equal(Files.readText(path), "hello\n")
		t:equal(Files.basename("build/place.rbxl"), "place.rbxl")
		t:equal(Files.basename("place.rbxl"), "place.rbxl")
		t:equal(Files.isoNow():match("^%d%d%d%d%-%d%d%-%d%dT") ~= nil, true)
	end)
end
