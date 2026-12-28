# Coastline '94 — Online / Multiplayer Architecture (Design Blueprint)

**Status:** Approved Design Spec (Implementation deferred — single-player content comes first)  
**Target Experience:** 2–4 Player Co-op Friend Convoy (`P2P`)  
**Engine:** Godot 4.7.2 (`ENetMultiplayerPeer` first, `GodotSteam` adapter later)

---

## 1. Core Design Decisions
- **Mode:** 2–4 player Co-op Convoy on the same `world_seed` Grand Tour highway. Each player drives their own wagon, can stop together at gas stations/motels to repair/refuel/load cargo, and can ride as a passenger in later phases.
- **Transport Strategy:** Start with **Godot `ENetMultiplayerPeer` (LAN / direct IP)** behind a thin transport-agnostic `NetworkManager` autoload interface. Keep Steamworks (**GodotSteam P2P / Lobbies**) in mind so swapping transport requires only a single adapter class later without touching gameplay scripts.
- **Authority Model (Hybrid):**
  - **Client-Authoritative Player Vehicles:** Each peer simulates its own `CarController` locally for zero input latency. Remote peers receive interpolated transform, wheel spin/steer, brake/headlights, tailgate/door/hood state, horn, and smoke/vice visual flags (~15–20 Hz unreliable ordered).
  - **Host-Authoritative World State:** Time of day, weather, traffic spline spawns/offsets, shared economy/deliveries, and unheld/world-placed cargo items are owned by the Host.
- **Chunk Streaming & Separation:**
  - Each peer runs **independent local chunk streaming** (`[-2 .. +5]` chunks around its own car) so memory never balloons when friends split up.
  - Because `GrandTourRules` is deterministic from `world_seed`, all peers generate identical road geometry, biomes, openness `O(s)`, dynamic water side, and service stops without sending terrain meshes over the wire.
  - A subtle convoy distance/direction indicator appears on the HUD/Roadbook edge when separated, with an optional **"Teleport to Convoy"** action.

---

## 2. Proposed Transport Abstraction (`NetworkManager`)
```text
NetworkManager (Autoload)
├── transport: NetworkTransport (abstract RefCounted interface)
│   ├── ENetTransport (Phase 1 — LAN / IP host & join, zero deps)
│   └── SteamP2PTransport (Future — GodotSteam lobbies & invites)
├── Sync Channels:
│   ├── peer_roster      (reliable: peer_id, display_name, wagon_color, seed)
│   ├── vehicle_state    (unreliable @ 15–20 Hz: pos, rot, vel, steer, lights, doors)
│   ├── character_state  (unreliable @ 12–15 Hz: on-foot pos, yaw, state, held prop)
│   ├── world_clock      (reliable @ 0.5 Hz: time_of_day, weather, seed)
│   └── gameplay_events  (reliable RPC: horn, cargo pick/drop/deliver, fuel/repair)
```

---

## 3. Single-Player Coding Hygiene (Future-Proofing)
While continuing single-player development, keep these light invariants so multiplayer plugs in cleanly later:
1. Keep `GrandTourRules` 100% deterministic from `world_seed` (no unseeded `randf()` or frame-dependent world gen).
2. Route economy, fuel, time/weather, and job completion through `GameState` signals instead of direct scene references.
3. Keep `CarController` visual outputs (headlights, brake lights, steering wheel, doors, tailgate) cleanly separable from local `Input` polling.
4. Preserve a clean unique `stop_id` / `chunk_idx` addressing scheme for service stops and cargo items.

---

## 4. Phased Implementation Roadmap (When Ready)
- **Phase 1 — Convoy Presence MVP:** `ENet` Host/Join menu, `world_seed` handshake, remote wagon puppet (color, steering, wheel spin, lights, doors, horn), remote silhouette on-foot avatar, shared clock/weather, convoy distance indicator & teleport.
- **Phase 2 — Shared Highway & Co-op Economy:** Host-authoritative traffic cars, synced cargo crate pickup/drop/trunk locking, shared delivery payouts, co-op refueling/repairing/pushing another player's wagon.
- **Phase 3 — Road-Trip Social Polish:** Passenger seat riding (co-driver reading the Roadbook), sharing thermos/cigarettes/drinks, proximity voice chat or synced radio cassette station, **GodotSteam** P2P adapter.
