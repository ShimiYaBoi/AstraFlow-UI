--!strict
-- Native keyboard completion and focus lifecycle shared by editable fields.
local UserInputService=game:GetService("UserInputService")
local InteractionManager=require(script.Parent.Parent.Core.InteractionManager)
local TextEntry={}

-- Route native keyboard Return through FocusLost's normal submission path.
-- The focus guard prevents a second submission if focus has already ended.
function TextEntry.ReturnPressed(Field: TextBox, Eligible: () -> boolean, Cancel: () -> ()): boolean
    if not Field:IsFocused() then return false end
    if not Eligible() then Cancel(); return false end
    Field:ReleaseFocus(true)
    return true
end

function TextEntry.Watch(Field: TextBox, Eligible: () -> boolean, Cancel: () -> (), Track: (RBXScriptConnection) -> ())
    local function Check()
        if Field:IsFocused() and not Eligible() then Cancel() end
    end
    Track(Field.ReturnPressedFromOnScreenKeyboard:Connect(function()
        TextEntry.ReturnPressed(Field,Eligible,Cancel)
    end))
    Track(Field.Focused:Connect(function()
        if not Field:IsFocused() then return end
        if not Eligible() then Cancel(); return end
        -- Editing text must not leave a concurrent pointer gesture or scroll lock.
        InteractionManager.CancelAll()
    end))
    Track(UserInputService.WindowFocusReleased:Connect(function()
        if Field:IsFocused() then Cancel() end
    end))
    Track(Field.AncestryChanged:Connect(Check))
    local Ancestor: Instance?=Field
    while Ancestor do
        if Ancestor:IsA("GuiObject") then
            Track(Ancestor:GetPropertyChangedSignal("Visible"):Connect(Check))
        elseif Ancestor:IsA("ScreenGui") then
            Track(Ancestor:GetPropertyChangedSignal("Enabled"):Connect(Check))
        end
        Ancestor=Ancestor.Parent
    end
end

return TextEntry
