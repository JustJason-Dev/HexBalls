Hex-Balls

A standalone FiveM resource featuring 10 elemental and supernatural projectile abilities using native GTA V particles, props, markers, and dynamic lighting.

## Installation

- Requires OneSync.
- Place `hex-balls` in your resources folder.
- Add `ensure hex-balls` to your `server.cfg`.
- Disable separate resources using conflicting spell commands.

## Commands

| Command       | Ability                                     | Targeting Color |
| ------------- | ------------------------------------------- | --------------- |
| `/shadowball` | Shadow smoke projectile                     | Purple          |
| `/fireball`   | Fiery projectile                            | Orange          |
| `/waterball`  | Water projectile                            | Blue            |
| `/bloodball`  | Blood projectile                            | Red             |
| `/zapball`    | Electrical projectile                       | White           |
| `/lightball`  | Glowing orb with a bright impact flash      | White           |
| `/leafball`   | Swirling vegetation particles               | Green           |
| `/rockball`   | Rock projectile with impact debris          | Brown           |
| `/voidball`   | Dark orb with purple energy and heavy smoke | Black           |
| `/iceball`    | Ice projectile with a large snow burst      | Ice Blue        |

## Controls

- **Spell command:** Activate targeting preview.
- **E:** Cast the selected spell.
- **Z:** Switch between Free Aim and Entity Lock during preview.
- **Backspace:** Cancel targeting preview.
- **Repeat command:** Cancel the active spell.
- **Different spell command:** Switch abilities.
- **Right-click:** Normal aiming.

## Features

- Standalone functionality with no framework dependency.
- Native GTA V visual effects.
- Individual hand, projectile, and impact effects.
- Translucent targeting orbs matching the damage area in Free Aim and fixed at 1 meter in Entity Lock.
- Server-side area-of-effect damage.
- Routing bucket compatibility.
- Damage applied to all eligible networked entities within the impact area.
- No target limit or damage splitting.
- Configurable self-damage and cooldowns.
- Optional ACE permission restrictions.

## Damage System

Each spell has independently configurable damage and impact diameter.

Default settings:

- **Damage:** 150 HP per target.
- **Damage diameter:** 2.0 meters.
- **Vertical tolerance:** 1.5 meters.
- **Self-damage:** Enabled.
- **Targeting orb opacity:** Approximately 17%.

Damage applies to eligible networked players, NPCs, vehicles, and objects within the impact area. Vehicles receive body damage. Static geometry and non-networked entities are excluded.

Visual particles do not independently cause damage. Damage is handled through the shared damage system.

## Configuration

Customize individual abilities through `Config.Spells` in `config.lua`.

Available settings include:

- Damage and damage diameter.
- Cooldowns.
- Particle sizes and intervals.
- Projectile and impact effects.
- Hand preview sizes and opacity.
- Dynamic light intensity and range.
- Impact flash intensity and duration.
- Smoke size and intensity.
- Rock models and impact debris.
- Self-damage.
- ACE permission requirements.

Available visual settings vary by spell.

## Permissions

Optional ACE permission: `hex.balls`

Permission restrictions can be enabled or disabled in `config.lua`.

## Targeting modes

Set `TargetingMode` per spell to `free` or `entity` in `config.lua`. All default to free aim. When `AllowTargetingModeSwitch = true` (default), players can press Z during preview or override with `/waterball entity` or `/waterball free`. Set it to `false` per spell to lock the configured mode; Z and command overrides cannot switch it, and the server rejects casts using the other mode. Entity mode selects the nearest visible living ped other than yourself; arrow keys cycle targets, R selects the next target (reload is blocked in Entity Lock), E casts, Backspace cancels. Targets must be on screen, in range and unobstructed. Entity Lock projectiles home in on the selected networked character. The targeting orb is fixed at 1 meter in diameter, independent of damage diameter.
