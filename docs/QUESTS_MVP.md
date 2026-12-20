# Quests MVP — Bloomworks

> Draft quest spec untuk slice MVP. Format ini bisa dipetakan ke data table (Dictionary/JSON/.tres) nanti.
> Rule: build/custom bebas; requirement resource hanya untuk craft/pabrik/delivery/ritual.

## Quest data schema (usulan)
```gdscript
{
  "id": "main_first_brew",
  "type": "main|side|town_project",
  "giver": "moira_note|pim|vesper|...",
  "title": "...",
  "summary": "...",
  "prereq_flags": [],
  "objectives": [
    {"id":"gather_moonpetal", "kind":"collect", "item":"moonpetal", "count":5},
    {"id":"craft_moon_potion", "kind":"craft", "item":"moon_potion", "count":1},
    {"id":"deliver", "kind":"deliver", "npc":"pim", "item":"sweet_elixir", "count":1}
  ],
  "rewards": {"coins":0, "items":{}, "cosmetics":[], "flags_set":["..."]},
  "repeatable": false
}
```

## Main quests

### MQ-01 The Old Workshop
- Giver: Moira note / grimoire
- Prereq: none
- Objectives:
  1. Reach workshop (spawn/meadow)
  2. Read grimoire note (`interact` grimoire object later)
- Reward: flag `grimoire_read`, unlock tutorial hints

### MQ-02 First Brew
- Giver: grimoire
- Prereq: `grimoire_read`
- Objectives:
  1. Gather 5 Moonpetal
  2. Place/operate cauldron line (factory)
  3. Produce 1 Moon Potion
- Reward: flag `first_potion_brewed`, starter recipe text

### MQ-03 Sweet Delivery
- Giver: Pim
- Prereq: `first_potion_brewed`
- Objectives:
  1. Craft 1 Sweet Elixir
  2. Talk/deliver to Pim
- Reward: coins (later), cafe scene/dialogue, flag `pim_delivery_done`

### MQ-04 Guild Request
- Giver: Vesper
- Prereq: `pim_delivery_done`
- Objectives:
  1. Accept request at guild board
  2. Deliver requested crafted item (rotating)
- Reward: guild rank point (later), flag `guild_request_taken`

### MQ-05 Fix the Fountain
- Giver: Vesper / town project board
- Prereq: `guild_request_taken`
- Objectives:
  1. Craft/deliver 10 Stone + 2 Moon Potion (example)
  2. Trigger fountain repair interaction
- Reward: fountain visual state on, flag `fountain_fixed`, cosmetic unlock

## Side requests (MVP)

### SQ-PIM-01 Cafe Rush
- Need: 3 Sweet Elixir
- Reward: decor recipe / cafe cosmetic

### SQ-ODILE-01 Moonlit Hem
- Need: 2 Moon Potion + 4 Timber (crafting materials placeholder)
- Reward: outfit palette/dye

### SQ-MARLOW-01 Market Crate
- Need: 5 Moon Potion
- Reward: coins + shop stock expansion

### SQ-WREN-01 Ribbon Hat
- Need: 2 Sweet Elixir
- Reward: hat cosmetic

### SQ-JUNIPER-01 Garden Glow
- Need: 6 Moonpetal
- Reward: flower decor / garden scene

## Town project (MVP)
### TP-01 Moonwell Fountain
- State: broken -> repaired
- Cost: craft/factory items only
- Effect: NPC evening gathering spot, ambient glow, story progression

## Puzzle quest hook (next slice)
### PQ-01 The Sleeping Gate
- Prereq: `fountain_fixed`
- Mechanic: place/rotate rune blocks in pattern (build/custom action, no resource cost)
- Reward: `moon_gate_found` / `sky_route_unlocked`

## Notes
- Dialogue should acknowledge completion flags and selected outfit.
- Board requests can reuse factory items to keep scope small.
