local Logger = require("../../src/shared/Core/Logger")

return function(t)
	t:test("filters entries below minLevel", function()
		local entries = {}
		local logger = Logger.new("Test", {
			sink = function(entry)
				table.insert(entries, entry)
			end,
			minLevel = "WARN",
		})
		logger.debug("d")
		logger.info("i")
		logger.warn("w")
		logger.error("e")
		t:equal(#entries, 2)
		t:equal(entries[1].level, "WARN")
		t:equal(entries[2].level, "ERROR")
	end)

	t:test("defaults to INFO and forwards fields", function()
		local entries = {}
		local logger = Logger.new("App", {
			sink = function(entry)
				table.insert(entries, entry)
			end,
		})
		logger.debug("hidden")
		logger.info("visible", { count = 3 })
		t:equal(#entries, 1)
		t:equal(entries[1].scope, "App")
		t:equal(entries[1].message, "visible")
		t:deepEqual(entries[1].fields, { count = 3 })
	end)

	t:test("child loggers compose scopes", function()
		local entries = {}
		local logger = Logger.new("App", {
			sink = function(entry)
				table.insert(entries, entry)
			end,
		})
		local child = logger.child("Net")
		t:equal(child.scope, "App.Net")
		t:equal(child.child("Http").scope, "App.Net.Http")
		child.warn("slow")
		t:equal(#entries, 1)
		t:equal(entries[1].scope, "App.Net")
		t:equal(entries[1].level, "WARN")
	end)

	t:test("formats fields deterministically", function()
		t:equal(
			Logger.formatFields({ b = 2, a = 1, flag = true, text = "hi there" }),
			'a=1 b=2 flag=true text="hi there"'
		)
		t:equal(Logger.formatFields({}), "")
	end)

	t:test("formats nested tables and protects against cycles", function()
		t:equal(Logger.formatFields({ inner = { z = 1, a = "x" } }), 'inner={a="x", z=1}')
		local cyclic = {}
		cyclic.self = cyclic
		local rendered = Logger.formatFields({ loop = cyclic })
		t:isTrue(string.find(rendered, "<cycle>", 1, true) ~= nil)
	end)

	t:test("formats entries", function()
		t:equal(Logger.formatEntry({ level = "WARN", scope = "App.Net", message = "slow" }), "[WARN] App.Net: slow")
	end)
end
