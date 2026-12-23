-- HTTP transport used by the Open Cloud client. The transport is injectable so tests can
-- run without network access. Network errors never throw: they return status = 0.

local net = require("@lune/net")

local Http = {}

Http.DEFAULT_TIMEOUT_NOTE = "HTTP requests are bounded by the GitHub Actions job timeout."

function Http.request(options)
	local ok, response = pcall(function()
		return net.request({
			url = options.url,
			method = options.method or "GET",
			headers = options.headers,
			body = options.body,
		})
	end)
	if not ok then
		return {
			ok = false,
			status = 0,
			body = "network error: " .. tostring(response),
		}
	end
	return {
		ok = response.ok == true,
		status = tonumber(response.statusCode) or 0,
		body = tostring(response.body or ""),
	}
end

return Http
