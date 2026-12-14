
--!strict
-- AstralFlow UI | Utilities/Instance.lua

local UI = {}

export type Properties = {
	[string]: any
}

function UI.Create(
	ClassName: string,
	Properties: Properties?,
	Parent: Instance?
): Instance

	local Object = Instance.new(ClassName)
	local Props = Properties or {}

	local Success, Error = pcall(function()
		for Property, Value in pairs(Props) do
			if Property ~= "Parent" then
				(Object :: any)[Property] = Value
			end
		end

		Object.Parent = Parent or Props.Parent
	end)

	if not Success then
		Object:Destroy()

		error(
			string.format(
				"[AstralFlow] Failed to create %s: %s",
				ClassName,
				tostring(Error)
			),
			2
		)
	end

	return Object
end

function UI.Corner(
	Parent: Instance,
	Radius: number?
): UICorner

	return UI.Create("UICorner", {
		CornerRadius = UDim.new(0, Radius or 8),
	}, Parent) :: UICorner
end

function UI.Stroke(
	Parent: Instance,
	Color: Color3,
	Thickness: number?,
	Transparency: number?
): UIStroke

	return UI.Create("UIStroke", {
		Color = Color,
		Thickness = Thickness or 1,
		Transparency = Transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, Parent) :: UIStroke
end

function UI.Padding(
	Parent: Instance,
	Left: number?,
	Right: number?,
	Top: number?,
	Bottom: number?
): UIPadding

	return UI.Create("UIPadding", {
		PaddingLeft = UDim.new(0, Left or 0),
		PaddingRight = UDim.new(0, Right or 0),
		PaddingTop = UDim.new(0, Top or 0),
		PaddingBottom = UDim.new(0, Bottom or 0),
	}, Parent) :: UIPadding
end

function UI.List(
	Parent: Instance,
	Properties: Properties?
): UIListLayout

	local Props: Properties = {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}

	for Property, Value in pairs(Properties or {}) do
		Props[Property] = Value
	end

	return UI.Create(
		"UIListLayout",
		Props,
		Parent
	) :: UIListLayout
end
-- Component layout follows the owning tab's compact attribute.
-- Standalone components without a tab retain legacy dimensions.
function UI.CompactHost(Parent: Instance): Instance?
    local Current: Instance? = Parent
    while Current do
        if Current:GetAttribute("AstralFlowCompact") ~= nil then return Current end
        Current = Current.Parent
    end
    return nil
end

return UI