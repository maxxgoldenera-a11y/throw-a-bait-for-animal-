# Throw A Bait For Animal

A Roblox fishing and aura simulator built with Luau and Rojo.

## Requirements

- Roblox Studio
- Rojo 7.x
- Git

## Sync with Roblox Studio

1. Clone this repository.
2. Open a terminal in the repository folder.
3. Run `rojo serve`.
4. In Roblox Studio, install and open the Rojo plugin.
5. Connect the plugin to the running Rojo server.
6. Use **Sync In** to sync the project into the place.

## Project Structure

- `src/shared`: shared configuration and game data.
- `src/server`: server-authoritative game systems.
- `src/client`: client controllers and HUD.
- `src/gui`: GUI assets and templates.

Important rewards, inventory changes, and purchases must be validated on the server.
