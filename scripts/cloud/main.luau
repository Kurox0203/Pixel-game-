-- Entry point for the Open Cloud CLI:
--   lune run scripts/cloud/main.luau <command> [options]
-- See docs/OPEN_CLOUD.md for the commands and required secrets.

local process = require("@lune/process")
local stdio = require("@lune/stdio")
local Cli = require("./Cli")

local exitCode = Cli.run(process.args, process.env, {
	stdout = function(message)
		print(message)
	end,
	stderr = function(message)
		stdio.ewrite(message .. "\n")
	end,
})

process.exit(exitCode)
