--!strict
-- Template: code-built UI component. Copy to src/client/ui/<Name>.luau and require it from
-- a client script. Returns a factory: create(parent, props) -> ScreenGui.
-- Replace the sample layout with the real interface; keep Destroy() as the cleanup path.

export type Props = {
	title: string?,
	onClose: (() -> ())?,
}

local UiComponent = {}

function UiComponent.create(playerGui: PlayerGui, props: Props?): ScreenGui
	local options: Props = props or {}

	local screen = Instance.new("ScreenGui")
	screen.Name = "ExamplePanel"
	screen.ResetOnSpawn = false
	screen.Enabled = true
	screen.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(360, 200)
	panel.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
	panel.BorderSizePixel = 0
	panel.Parent = screen

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -32, 0, 32)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 20
	title.TextColor3 = Color3.fromRGB(240, 244, 248)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = options.title or "Panel"
	title.Parent = panel

	if options.onClose ~= nil then
		local closeButton = Instance.new("TextButton")
		closeButton.Name = "Close"
		closeButton.AnchorPoint = Vector2.new(1, 0)
		closeButton.Position = UDim2.new(1, -12, 0, 12)
		closeButton.Size = UDim2.fromOffset(32, 32)
		closeButton.Text = "X"
		closeButton.TextColor3 = Color3.fromRGB(240, 244, 248)
		closeButton.BackgroundColor3 = Color3.fromRGB(60, 68, 82)
		closeButton.BorderSizePixel = 0
		closeButton.Parent = panel

		local callback = options.onClose
		closeButton.Activated:Connect(function()
			callback()
		end)
	end

	return screen
end

return UiComponent
