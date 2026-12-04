# Instanced Audio Adjuster

Instanced Audio Adjuster automatically applies separate audio settings for each type of content, making it easy to emphasize encounter sounds in raids, quiet the open world, or tailor audio for PvP.

## Features

- Automatically switches profiles when entering the open world, dungeons, raids, scenarios, arenas, battlegrounds, Neighborhood interiors, and Neighborhood outdoor areas
- Independent Master, Music, SFX, Ambience, and Dialog volume controls for every profile
- Editing a slider in the active profile immediately reapplies all five saved volumes
- Optional chat messages when a profile is applied
- Account-wide settings

## Usage

Open the addon settings with `/iaa`. On first run, every profile is initialized from your current game audio settings; adjust each profile from the addon panel afterward.

Use `/iaa verbose` or `/iaa v` to toggle profile-change messages directly.

When you release a volume slider or use its stepper in WoW's Sound settings,
you can hear the new level while IAA asks whether to save it. For example,
**Save to Dungeon** updates only that channel in your Dungeon profile.
**Keep saved profile**, Escape, or closing the prompt restores the saved mix.
Either way, IAA reapplies all five volumes. If you preview another channel,
the first returns to its saved level. Changing zones discards the preview and
applies the destination's profile.

## Compatibility

This release targets World of Warcraft Retail 12.1.7 and the Forever 1.60.1 client.
