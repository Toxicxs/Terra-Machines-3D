# DEAD ZONE — Asset Sources

This file records third-party assets staged by the Android build workflow. The game keeps the existing first-person gameplay and loads only selected models into active scenes.

## Imported in the Android build

- **Zombie characters:** Polyy.AI, 3D Zombies Pack — 16 rigged GLB characters and five animation clips. Source: https://polyyai.itch.io/3d-zombies-pack. Package mirror: https://github.com/Toxicxs/Terra-Machines-3D/releases/tag/zombie-assets-v1.
- **Apartment / survival interiors:** Lootable Apartment Interiors — 97 GLB models, CC0 1.0. Source: https://3dassets.dev/packs/suburban-outbreak-interiors. Starter scene: https://cdn.3dassets.dev/assets/20021/v1/model.glb.
- **Medical / recovery props:** Field Medicine and Recovery — 42 GLB models, CC0 1.0. Source: https://3dassets.dev/packs/field-medicine-and-recovery. Starter scene: https://cdn.3dassets.dev/assets/3073/v1/model.glb.
- **Weapons:** FPS Guns and Shooting Range individual models — compact pistol, pump shotgun and assault carbine; each is GLB, CC0 1.0, with weapon-part animation clips. Source: https://3dassets.dev/packs/fps-weapon-set-and-firing-range.
  - Compact pistol: https://cdn.3dassets.dev/assets/19430/v1/model.glb
  - Pump shotgun: https://cdn.3dassets.dev/assets/19439/v1/model.glb
  - Assault carbine: https://cdn.3dassets.dev/assets/19436/v1/model.glb
- **Humanoid animations and mannequin:** KinemIQ Free Game Animations — 35 humanoid animations on a shared skeleton plus mannequin, GLB, CC0 1.0. Source: https://github.com/Kinemiq/free-game-animations/releases/tag/v1.0.


- **Zombie-survival sound effects:** SFXMint Zombie Survival set — 16 CC0 1.0 effects, including zombie growl/roar, gunshots, shotgun, reload, footsteps, heal, heartbeat, door creak and rain. Source and exact selected files: https://sfxmint.com/sets/zombie-survival. The Android workflow imports 12 MP3 cues into `DEAD_ZONE/assets/audio/` and the player/zombie/game scripts load the relevant local files; no network access is used at runtime.

## Planned next integration

- Connect the selected weapon GLBs to the existing pistol / shotgun switching, firing, reload and touch controls.
- Retarget and test the humanoid clips before using them for the player or NPCs.
- Add the selected hospital / urban exterior environment kit after checking scale, materials and Android performance.
- Import and map a compact zombie-survival audio set (footsteps, doors, weapon shots/reloads, creature vocals, ambience and item pickups). Do not include oversized audio archives wholesale.

## Runtime and licensing notes

- 3DAssets.dev assets listed above are CC0 1.0 Universal.
- KinemIQ animation pack is CC0 1.0.
- Keep original package licences / attribution files when extracting archives.
- Asset downloads are build-time inputs; no external network requests are made by the game at runtime.
- Do not instantiate complete display / starter scenes containing every model in a gameplay level. Load only the required individual models to protect Android memory and frame rate.
