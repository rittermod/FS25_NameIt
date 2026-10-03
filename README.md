# Name It

> [!IMPORTANT]
> This is a proof of concept experiment. There is no knowing if or when this will become a "proper" mod.

You know that red tractor you've called "Big Boy" since the day you bought it? And the old barn, aptly known as "The Old Barn"? But the game insists on calling them by their brand and model names. That's just rude.

Name It lets you give proper names to your tractors, trailers, implements and other farm equipment. It also lets you rename the buildings the game normally won't let you rename, because a building shouldn't have to settle for Shed 12x18.

> **Note:** This is a proof of concept experiment. Features and keybindings may change.

## Features

- Rename vehicles and implements from the workshop screen: the dealer, your own workshop or the mobile workshop
- A named vehicle shows as "Big Boy (Fendt 724 Vario)" in the HUD, the statistics, the sell dialog and the workshop list, and as "Big Boy" in the map vehicle list
- Rename every building you can select in the construction menu, including the ones the game does not let you rename, such as map buildings and selling points
- A renamed pallet shop shows its name as the shop title
- Names are saved with your savegame
- Multiplayer: every player sees the same names, and players who join later get them too

## Installation

### From GitHub Releases
1. Download the latest release from [Releases](https://github.com/rittermod/FS25_NameIt/releases)
2. Place the `.zip` file in your mods folder:
   - **Windows**: `%USERPROFILE%\Documents\My Games\FarmingSimulator2025\mods\`
   - **macOS**: `~/Library/Application Support/FarmingSimulator2025/mods/`
3. Enable the mod in-game

### Manual Installation
1. Clone or download this repository
2. Copy the `FS25_NameIt` folder to your mods folder
3. Enable the mod in-game

## Usage

**Vehicles and implements:** select a vehicle in the workshop screen, then click **Change Name** or press N. Type the new name and confirm. To remove a name, clear the field and confirm.

**Buildings:** in the construction menu, click a building to open its info dialog, then click **Rename**.

### Keyboard Shortcuts

| Key | Action |
|-----|--------|
| `N` | Rename the selected vehicle in the workshop screen |

## Limitations

- A vehicle name can be at most 50 characters
- Contract (mission) vehicles cannot be renamed
- A leased vehicle loses its name when you return it
- In multiplayer, you can rename only your own farm's vehicles, and only with the Buy Vehicle permission
- Any farm can rename any building, including buildings it does not own
- Some buildings and items cannot be selected in the construction menu, so they cannot be renamed
- A building made of several parts, such as a building with a separate buy point, is renamed one part at a time
- The vehicle details panel in the statistics shows the brand followed by the name, for example "FENDT BIG BOY"
- Change Name has no gamepad binding

## Compatibility

- **Game Version**: Farming Simulator 25
- **Multiplayer**: Supported
- **Platform**: PC (Windows/macOS)

## Changelog

### 0.0.1.0
- Initial experimental release

## License

This mod is provided as-is for personal use with Farming Simulator 25.

## Credits

- **Author**: [Ritter](https://github.com/rittermod)

## Support

Found a bug or have a feature request? [Open an issue](https://github.com/rittermod/FS25_NameIt/issues)
