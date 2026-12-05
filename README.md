# SwarmCannon 3D (Godot 4.7.2)

Lightweight, 100% procedural **3D SwarmCannon** (*Mob Control* hybrid) built in **Godot 4.7.2** and specifically tuned for **60 FPS on entry-level ₹10K Android devices** using the **GL Compatibility** (OpenGL ES 3.0) renderer and GPU-instanced `MultiMeshInstance3D` batching.

## Architecture & Mobile Optimizations

- **Renderer (`project.godot`):** `GL Compatibility` (`gl_compatibility` on both desktop and mobile), ETC2/ASTC VRAM compression, MSAA disabled, `420×720` portrait viewport (`canvas_items`, `keep_width`).
- **Pure GDScript SoA / Pooled Simulation (`scripts/swarm_engine.gd`):**
  - Pre-allocated Structure-of-Arrays (`PackedFloat32Array` & `PackedInt32Array`) supporting up to **1,024 simultaneous units** with **zero per-tick allocations**.
  - Fixed `60Hz` deterministic simulation step with a pre-allocated `14×24` linked-list spatial hash (`336` cells) for same-team separation and opposing-team melee clash.
  - `last_gate_id` single-pass anti-infinite-multiply guard (`×2`, `×3`, `+10`, `÷2`).
  - Rotating **Revolving Doors**, faceted **Splitter Prisms**, **Champion Colossus** charge (`0..100%`), Enemy Stronghold HP, **5-second Gold Vault Loot Frenzy**, and **10 handcrafted stages + Endless mode** across 5 biomes.
- **Ultra-Fast Mobile 3D Rendering (`scripts/swarm_renderer_3d.gd`):**
  - Batches troopers, champions, particles, rails, cannon, revolving doors, stronghold/vault, holographic gate panels, and splitter prisms into **7 `MultiMeshInstance3D` nodes + 1 Arena Deck + 2–4 `Label3D` gate readouts** (**10–12 total 3D draw calls** even with 450+ active 3D units!).
  - Live **Quality Preset Toggle (`Low / Med / High`)**: `Low` disables `DirectionalLight3D` shadows and switches opaque meshes to `UNSHADED` for entry-level Android GPUs; `Med`/`High` enables crisp shadows, per-pixel lighting, fog, and glow.
- **Procedural Audio (`scripts/audio_synth.gd`):** Polyphonic `AudioStreamGenerator` synthesizer (cannon thump, gate chime, clash pop, Colossus horn, rising-pitch Gold Vault coin cascade) with mute toggle.
- **Live Benchmark HUD (`scripts/main.gd`):** Real-time FPS, Frame ms, Draw Calls (`RENDER_TOTAL_DRAW_CALLS_IN_FRAME`), Active 3D Units, Stage/HP/Coins, Champion button, and `Low/Med/High` quality toggle.

## Controls

- **Touch / Mouse:** Drag or hold horizontally anywhere on the arena to steer & fire the cannon.
- **Keyboard:** `A`/`D` or `←`/`→` to steer, `Space` to fire, `E` to launch Colossus Champion, `Q` to cycle `Low/Med/High` graphics, `M` to toggle SFX mute, `R` to restart stage, `Enter`/`N` for next stage on victory.

## Run & Headless Verification

Open the project in **Godot 4.7.2**, or run the headless verification & 450-unit benchmark directly:

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/benchmark.gd
```
