local CHANNEL_CVARS = {
    master = "Sound_MasterVolume",
    music = "Sound_MusicVolume",
    sfx = "Sound_SFXVolume",
    ambience = "Sound_AmbienceVolume",
    dialog = "Sound_DialogVolume",
}

local CHANNEL_LABELS = {
    master = "Master",
    music = "Music",
    sfx = "SFX",
    ambience = "Ambience",
    dialog = "Dialog",
}

local INSTANCE_TYPE_INFO = {
    none = {
        name = "Open World",
        description = "Active while exploring the open world, questing, or in capital cities.",
    },
    party = {
        name = "Dungeon",
        description = "Active inside 5-player dungeons.",
    },
    raid = {
        name = "Raid",
        description = "Active inside raid instances (Flex: 10-30, Mythic: 20, Classic: 40, 25, 10).",
    },
    scenario = {
        name = "Scenario",
        description = "Active during scenarios and solo story instances.",
    },
    arena = {
        name = "Arena",
        description = "Active during arena matches (2v2, 3v3, solo shuffle).",
    },
    pvp = {
        name = "Battleground",
        description = "Active inside battlegrounds and epic battlegrounds.",
    },
    interior = {
        name = "Interior",
        description = "Active in Neighborhood home interiors.",
    },
    neighborhood = {
        name = "Neighborhood",
        description = "Active in Neighborhood outdoor areas.",
    },
}

-----------------------------------------------------------
-- Addon Table & Defaults
-----------------------------------------------------------

local _, IAA = ...
IAA.name = "Instanced Audio Adjuster"
IAA.defaults = {
    verbose = true,
    instanceTypes = {
        none = {
            master = 0.35,
            music = 0.0,
            sfx = 0.1,
            ambience = 0.15,
            dialog = 0.2,
        },
        party = {
            master = 0.75,
            music = 0.0,
            sfx = 0.05,
            ambience = 0.0,
            dialog = 0.2,
        },
        raid = {
            master = 0.75,
            music = 0.0,
            sfx = 0.05,
            ambience = 0.0,
            dialog = 0.2,
        },
        scenario = {
            master = 0.75,
            music = 0.3,
            sfx = 0.25,
            ambience = 0.25,
            dialog = 0.2,
        },
        arena = {
            master = 0.75,
            music = 0.0,
            sfx = 0.25,
            ambience = 0.0,
            dialog = 0.25,
        },
        pvp = {
            master = 0.75,
            music = 0.0,
            sfx = 0.25,
            ambience = 0.0,
            dialog = 0.25,
        },
        interior = {
            master = 0.35,
            music = 0.2,
            sfx = 0.25,
            ambience = 0.25,
            dialog = 0.3,
        },
        neighborhood = {
            master = 0.35,
            music = 0.2,
            sfx = 0.25,
            ambience = 0.25,
            dialog = 0.3,
        },
    },
    order = {
        instanceTypes = {
            "none",
            "party",
            "raid",
            "scenario",
            "arena",
            "pvp",
            "interior",
            "neighborhood",
        },
        channels = { "master", "music", "sfx", "ambience", "dialog" },
    },
}

-----------------------------------------------------------
-- Utility
-----------------------------------------------------------

local function Print(msg)
    print("|c00bf40bf" .. IAA.name .. ":|r " .. msg)
end

local function PrintInfo(msg)
    if not IAA.db.verbose then return end

    Print(msg)
end

-----------------------------------------------------------
-- Audio
-----------------------------------------------------------

local function ParseVolume(value)
    local volume = tonumber(value)
    if volume and volume >= 0 and volume <= 1 then return volume end
end

local function WriteVolumes(profile, previewChannel, previewValue)
    for channel, cvar in pairs(CHANNEL_CVARS) do
        local value = profile[channel]
        if channel == previewChannel then value = previewValue end
        SetCVar(cvar, value)
    end
end

local function ApplyAudioConfig(profile)
    -- A profile change ends any live preview. On leaving the world there may
    -- be no next profile, so restore the one that was being previewed.
    local previewProfile = IAA.SoundPanel.CancelEdits()
    local mix = profile or previewProfile
    if mix then WriteVolumes(mix) end
end

local function GetActiveProfile()
    local _, instanceType = IsInInstance()
    local info = INSTANCE_TYPE_INFO[instanceType]

    if info then
        return instanceType, IAA.db.instanceTypes[instanceType], info.name
    end

    return instanceType
end

local function SaveProfileVolume(instanceType, channel, value)
    local volume = ParseVolume(value)
    if volume == nil then return end

    local profile = IAA.db.instanceTypes[instanceType]
    profile[channel] = volume

    if GetActiveProfile() == instanceType then ApplyAudioConfig(profile) end
end

local function VolumeSettingVariable(instanceType, channel)
    return instanceType .. "_" .. channel
end

IAA.Audio = {
    channelCVars = CHANNEL_CVARS,
    channelLabels = CHANNEL_LABELS,
    GetActiveProfile = GetActiveProfile,
    Apply = ApplyAudioConfig,
    Preview = WriteVolumes,
    SaveVolume = function(instanceType, channel, value)
        SaveProfileVolume(instanceType, channel, value)
        -- This edit came from outside the IAA Settings slider.
        Settings.NotifyUpdate(VolumeSettingVariable(instanceType, channel))
    end,
}

local function ApplyZoneProfile()
    local instanceType, profile = GetActiveProfile()
    ApplyAudioConfig(profile)

    if not profile then
        PrintInfo(
            "|c00666666Unable to find config for: "
                .. tostring(instanceType)
                .. "|r"
        )

        return
    end

    PrintInfo("Adjusted audio for instance type: " .. tostring(instanceType))
end

-----------------------------------------------------------
-- DB Initialization
-----------------------------------------------------------

local function InitDB()
    if type(InstancedAudioAdjusterDB) ~= "table" then
        InstancedAudioAdjusterDB = {}
    end

    local db = InstancedAudioAdjusterDB
    IAA.db = db
    if type(db.verbose) ~= "boolean" then db.verbose = IAA.defaults.verbose end

    if type(db.instanceTypes) ~= "table" then
        db.instanceTypes = {}
        PrintInfo(
            "Starting audio profiles from your current sound settings. "
                .. "Use /iaa for changes you want to keep when a profile is reapplied."
        )
    end

    local currentVolumes = {}

    for channel, cvar in pairs(CHANNEL_CVARS) do
        currentVolumes[channel] = ParseVolume(GetCVar(cvar))
    end

    for instanceType, defaults in pairs(IAA.defaults.instanceTypes) do
        local profile = db.instanceTypes[instanceType]

        if type(profile) ~= "table" then
            profile = {}
            db.instanceTypes[instanceType] = profile
        end

        for channel, defaultValue in pairs(defaults) do
            profile[channel] = ParseVolume(profile[channel])
                or currentVolumes[channel]
                or defaultValue
        end
    end
end

-----------------------------------------------------------
-- Options Panel
-----------------------------------------------------------

local function CreateAudioSlider(category, instanceType, channel)
    local info = INSTANCE_TYPE_INFO[instanceType]
    local channelLabel = CHANNEL_LABELS[channel]
    local name = info.name .. " " .. channelLabel
    local defaultValue = IAA.defaults.instanceTypes[instanceType][channel]
    local variable = VolumeSettingVariable(instanceType, channel)
    local step = 0.05
    local tooltip = "Adjust the " .. channelLabel .. " volume for " .. info.name

    local function GetValue()
        return IAA.db.instanceTypes[instanceType][channel]
    end

    local function SetValue(value)
        local rounded = math.floor((value + step / 2) / step) * step
        SaveProfileVolume(instanceType, channel, rounded)
    end

    local setting = Settings.RegisterProxySetting(
        category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )

    local options = Settings.CreateSliderOptions(0, 1, step)

    options:SetLabelFormatter(
        MinimalSliderWithSteppersMixin.Label.Right,
        function(value)
            return string.format("%.0f%%", value * 100)
        end
    )

    Settings.CreateSlider(category, setting, options, tooltip)
end

local function CreateVerboseCheckbox(category)
    local name = "Verbose"
    local variable = "IAA_verbose"
    local defaultValue = true
    local tooltip = "Print to chat when IAA changes your settings."

    local function GetValue()
        return IAA.db.verbose
    end

    local function SetValue(value)
        IAA.db.verbose = value
        Print("turned " .. (IAA.db.verbose and "on" or "off") .. " verbose")
    end

    local setting = Settings.RegisterProxySetting(
        category,
        variable,
        type(defaultValue),
        name,
        defaultValue,
        GetValue,
        SetValue
    )
    Settings.CreateCheckbox(category, setting, tooltip)
end

local function CreateOptionsPanel()
    IAA.category, IAA.layout = Settings.RegisterVerticalLayoutCategory(IAA.name)

    CreateVerboseCheckbox(IAA.category)

    for _, instanceType in ipairs(IAA.defaults.order.instanceTypes) do
        local info = INSTANCE_TYPE_INFO[instanceType]
        local headerInitializer = CreateSettingsListSectionHeaderInitializer(
            info.name,
            info.description
        )
        IAA.layout:AddInitializer(headerInitializer)

        for _, channel in ipairs(IAA.defaults.order.channels) do
            CreateAudioSlider(IAA.category, instanceType, channel)
        end
    end

    Settings.RegisterAddOnCategory(IAA.category)
end

-----------------------------------------------------------
-- Slash Commands
-----------------------------------------------------------

local function OpenSettings()
    Settings.OpenToCategory(IAA.category:GetID())
end

SLASH_IAA1 = "/iaa"

SlashCmdList["IAA"] = function(msg)
    if msg == "v" or msg == "verbose" then
        IAA.db.verbose = not IAA.db.verbose
        Print("turned " .. (IAA.db.verbose and "on" or "off") .. " verbose")

        return
    end

    OpenSettings()
end

-----------------------------------------------------------
-- Event Handling
-----------------------------------------------------------

local frame = CreateFrame("Frame")

local function OnAddonLoaded(_, addon)
    if addon ~= "InstancedAudioAdjuster" then return end

    InitDB()
    CreateOptionsPanel()
    IAA.SoundPanel.Initialize()

    frame:UnregisterEvent("ADDON_LOADED")
    frame:RegisterEvent("PLAYER_LEAVING_WORLD")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

    PrintInfo(
        "Type /iaa for options. |c00666666(Turn off these messages by unchecking 'Verbose')|r"
    )
end

frame:RegisterEvent("ADDON_LOADED")

frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        OnAddonLoaded(_, ...)

        return
    end

    if event == "PLAYER_LEAVING_WORLD" then
        ApplyAudioConfig()
    else
        ApplyZoneProfile()
    end
end)
