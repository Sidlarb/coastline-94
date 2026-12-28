# Coastline '94

Retro low-poly 1990s coastal Grand Tour driving & exploration game built with **Godot 4.8-stable** (`Forward+`, `Jolt Physics`).

## Requirements
- **Godot 4.8-stable** (use the exact same minor/patch version to avoid scene/import diffs)
- **Blender 5.3.1** *(optional — only needed to modify source `.blend` files or re-run `tools/blender/*.py` scripts)*

## Getting Started
1. Clone the repository:
   ```powershell
   git clone https://github.com/Sidlarb/coastline-94.git
   ```
2. Open **Godot 4.8-stable Project Manager**, click **Import**, and select `project.godot`.
3. On first open, Godot automatically rebuilds the local `.godot/` import cache (ignored by Git).
4. Press **F5** to play.

## Documentation
- Current state, architecture, design decisions & roadmap: [`docs/HANDOFF_SUMMARY.md`](docs/HANDOFF_SUMMARY.md)
- Inter-agent coordination board, file locks & handoff inbox: [`docs/AGENT_SYNC.md`](docs/AGENT_SYNC.md)
- Planned co-op design notes: [`docs/MULTIPLAYER_ARCHITECTURE.md`](docs/MULTIPLAYER_ARCHITECTURE.md)

## Two-Person Collaboration Rules
- Always run `git pull` before starting a new work session.
- Developers and their AI agents should read [`AGENTS.md`](AGENTS.md) and claim/release file locks and leave handoff notes in [`docs/AGENT_SYNC.md`](docs/AGENT_SYNC.md).
- Create a short-lived branch per feature/fix (`git checkout -b feature-name`) and merge via Pull Request.
- Avoid editing the same `.tscn` scene or `.glb` / `.blend` binary asset simultaneously.
- Keep `DEV_INFINITE_MONEY` in `autoloads/game_state.gd` enabled only for testing (must be `false` before release).
