--!strict
-- BLOCK EXPRESS — phase 8 notification queue (GDD part 4 § 10 Notifications): at most 3 visible
-- toasts, extra notifications wait in a FIFO queue, auto-dismiss 3.5 s (5 s for warnings),
-- click-to-open metadata and a central banner kind. Pure Luau for unit tests.

export type Toast = {
	id: number,
	text: string,
	kind: string,
	target: string?,
	expiresAt: number,
	banner: boolean,
}

local NotificationQueue: any = {}

NotificationQueue.MAX_VISIBLE = 3
NotificationQueue.DURATION = 3.5
NotificationQueue.WARN_DURATION = 5
NotificationQueue.BANNER_DURATION = 4.5

function NotificationQueue.new(): any
	return setmetatable({
		_nextId = 1,
		_visible = {},
		_pending = {},
	}, { __index = NotificationQueue })
end

local function durationFor(kind: string, banner: boolean): number
	if banner then
		return NotificationQueue.BANNER_DURATION
	end
	if kind == "warn" or kind == "alert" then
		return NotificationQueue.WARN_DURATION
	end
	return NotificationQueue.DURATION
end

function NotificationQueue.push(self: any, payload: any, now: number): Toast?
	if type(payload) ~= "table" or type(payload.text) ~= "string" or #payload.text == 0 then
		return nil
	end
	local kind = if type(payload.kind) == "string" then payload.kind else "info"
	local target = if type(payload.target) == "string" and #payload.target > 0 then payload.target else nil
	local banner = payload.banner == true or kind == "banner"
	local toast: Toast = {
		id = self._nextId,
		text = payload.text,
		kind = kind,
		target = target,
		expiresAt = (tonumber(now) or 0) + durationFor(kind, banner),
		banner = banner,
	}
	self._nextId += 1
	if #self._visible < NotificationQueue.MAX_VISIBLE then
		table.insert(self._visible, toast)
		return toast
	end
	table.insert(self._pending, toast)
	return nil
end

function NotificationQueue.expire(self: any, now: number): { Toast }
	local removed: { Toast } = {}
	local kept: { Toast } = {}
	local current = tonumber(now) or 0
	for _, toast in self._visible do
		if current >= toast.expiresAt then
			table.insert(removed, toast)
		else
			table.insert(kept, toast)
		end
	end
	self._visible = kept
	while #self._visible < NotificationQueue.MAX_VISIBLE and #self._pending > 0 do
		local nextToast = table.remove(self._pending, 1)
		-- A queued toast starts its own display duration when it becomes visible.
		nextToast.expiresAt = current + durationFor(nextToast.kind, nextToast.banner)
		table.insert(self._visible, nextToast)
	end
	return removed
end

function NotificationQueue.dismiss(self: any, id: number, now: number): boolean
	for index, toast in self._visible do
		if toast.id == id then
			table.remove(self._visible, index)
			if #self._pending > 0 then
				local nextToast = table.remove(self._pending, 1)
				nextToast.expiresAt = (tonumber(now) or 0) + durationFor(nextToast.kind, nextToast.banner)
				table.insert(self._visible, nextToast)
			end
			return true
		end
	end
	for index, toast in self._pending do
		if toast.id == id then
			table.remove(self._pending, index)
			return true
		end
	end
	return false
end

function NotificationQueue.visible(self: any): { Toast }
	return table.clone(self._visible)
end

function NotificationQueue.pendingCount(self: any): number
	return #self._pending
end

function NotificationQueue.clear(self: any)
	table.clear(self._visible)
	table.clear(self._pending)
end

return table.freeze(NotificationQueue)
