local _, IAA = ...
local Audio = IAA.Audio
local SoundPanel = {}
IAA.SoundPanel = SoundPanel

local POPUP = "INSTANCED_AUDIO_ADJUSTER_SAVE_VOLUME"
local channelByCVar = {}
local rowChannels = {}
local drag
local pending

for channel, cvar in pairs(Audio.channelCVars) do
    channelByCVar[cvar] = channel
end

local function DismissPrompt()
    if not pending then return end

    local edit = pending
    pending = nil
    StaticPopup_Hide(POPUP, edit)
    return edit
end

local function Resolve(edit, save)
    if not pending or pending ~= edit then return end
    pending = nil

    local instanceType, profile = Audio.GetActiveProfile()

    if
        save
        and instanceType == edit.instanceType
        and profile == edit.profile
        and profile[edit.channel] == edit.original
    then
        Audio.SaveVolume(instanceType, edit.channel, edit.value)
    else
        Audio.Apply(profile or edit.profile)
    end
end

local function KeepProfile(_, edit)
    Resolve(edit, false)
end

local dialog = {
    text = "Instanced Audio Adjuster\n\n"
        .. "You're previewing %s. Save it to your %s audio profile?",
    button1 = "Save to profile",
    button2 = "Keep saved profile",
    whileDead = true,
    hideOnEscape = true,
    OnShow = function(popup, edit)
        popup:GetButton1():SetText("Save to " .. edit.profileName)
    end,
    OnAccept = function(_, edit)
        Resolve(edit, true)
    end,
    OnCancel = KeepProfile,
    OnHide = KeepProfile,
}

local function ReviewEdit(edit)
    local instanceType, profile, profileName = Audio.GetActiveProfile()

    if
        not profile
        or instanceType ~= edit.instanceType
        or profile ~= edit.profile
    then
        Audio.Apply(profile or edit.profile)
        return
    end

    local saved = profile[edit.channel]
    -- Ignore rounding differences between the widget and the saved number.
    if math.abs(edit.value - saved) < 0.000001 then
        Audio.Apply(profile)
        return
    end

    -- The native slider already set the new volume. When replacing another
    -- preview, restore the rest of the mix without interrupting this channel.
    local previous = DismissPrompt()

    if
        previous
        and (previous.channel ~= edit.channel or previous.profile ~= profile)
    then
        Audio.Preview(profile, edit.channel, edit.value)
    end

    edit.original = saved
    edit.profileName = profileName
    pending = edit

    local label = Audio.channelLabels[edit.channel]
    local change = ("%s at %.0f%%"):format(label, edit.value * 100)

    if not StaticPopup_Show(POPUP, change, profileName, edit) then
        Resolve(edit, false)
    end
end

local function NewEdit(channel)
    local instanceType, profile = Audio.GetActiveProfile()
    return { channel = channel, instanceType = instanceType, profile = profile }
end

local function BeginDrag(row)
    local channel = rowChannels[row]
    if not channel or (drag and drag.row == row) then return end

    drag = NewEdit(channel)
    drag.row = row
end

local function FinishDrag(row, discard)
    if not drag or drag.row ~= row then return end

    local edit = drag
    drag = nil
    if discard then edit.instanceType = nil end
    if edit.value ~= nil then ReviewEdit(edit) end
end

local function HookRow(row)
    local controls = row.SliderWithSteppers
    local slider = controls.Slider

    slider:HookScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then BeginDrag(row) end
    end)

    slider:HookScript("OnValueChanged", function(_, value, userInput)
        if not userInput or not rowChannels[row] then return end

        BeginDrag(row)
        drag.value = value
        if not IsMouseButtonDown("LeftButton") then FinishDrag(row) end
    end)

    slider:HookScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then FinishDrag(row) end
    end)

    slider:HookScript("OnHide", function()
        FinishDrag(row, true)
    end)

    local function OnStep()
        local channel = rowChannels[row]
        if not channel or not slider:IsVisible() then return end

        local edit = NewEdit(channel)
        edit.value = slider:GetValue()
        ReviewEdit(edit)
    end

    -- Mouse buttons capture Blizzard's original method when the row is
    -- created. Gamepad navigation calls the method on the widget directly.
    controls.Back:HookScript("OnClick", OnStep)
    controls.Forward:HookScript("OnClick", OnStep)
    hooksecurefunc(controls, "OnStepperClicked", OnStep)
end

local function BindRow(row, initializer)
    local setting = initializer.GetTemplate
        and initializer:GetTemplate() == "SettingsSliderControlTemplate"
        and initializer:GetSetting()
    local channel = setting and channelByCVar[setting:GetVariable()]

    -- A pooled slider may next display an unrelated setting. False denotes
    -- a row with hooks installed but no managed channel currently bound.
    if rowChannels[row] ~= nil then
        if rowChannels[row] ~= channel then FinishDrag(row, true) end
        rowChannels[row] = channel or false
    elseif channel then
        rowChannels[row] = channel
        HookRow(row)
    end
end

function SoundPanel.Initialize()
    StaticPopupDialogs[POPUP] = dialog

    local scrollBox = SettingsPanel:GetSettingsList().ScrollBox
    ScrollUtil.AddInitializedFrameCallback(
        scrollBox,
        function(_, row, initializer)
            BindRow(row, initializer)
        end,
        SoundPanel
    )

    scrollBox:ForEachFrame(BindRow)
end

function SoundPanel.CancelEdits()
    local edit = DismissPrompt()
    local profile = edit and edit.profile

    if drag then
        if drag.value ~= nil then profile = drag.profile or profile end
        -- Ignore the rest of this gesture even if it ends in the same zone.
        drag.instanceType = nil
        drag.value = nil
    end

    return profile
end
