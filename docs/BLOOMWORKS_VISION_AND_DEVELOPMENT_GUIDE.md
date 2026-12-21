# Bloomworks — Vision & Development Guide

> **Status:** Working document / brainstorming draft  
> **Version:** 0.1  
> **Date:** 20 December 2026  
> **Repository:** `RavellerH/bloomworks`  
> **Intended location:** `docs/BLOOMWORKS_VISION_AND_DEVELOPMENT_GUIDE.md`  
> **Audience:** Game designer, developers, contributors, and AI development agents

---

## 1. Purpose of this document

This document is the shared creative and technical compass for Bloomworks. It translates the current discussions and project direction into a usable reference for future design and development.

It is not a final specification. It is a **living document**: ideas can evolve, but changes should be deliberate and should preserve the identity of the game.

Use it to:

- Keep new features connected to the intended player experience.
- Help developers and AI agents understand the whole game, not just an isolated task.
- Evaluate whether a proposed feature belongs in Bloomworks.
- Break the vision into systems, milestones, and testable implementation tasks.
- Record unresolved questions rather than silently turning assumptions into facts.

### Relationship to other project documents

- **README:** concise public introduction and project entry point.
- **MASTER_PLAN.md:** implementation status, technical roadmap, and project-level tasks.
- **This document:** creative vision, design principles, experience goals, system relationships, and development guidance.

When these documents disagree, do not silently choose one. Identify the conflict and propose an update to the relevant document.

---

## 2. High-level vision

Bloomworks is a cozy 3D open-world fantasy life-simulation and automation game.

The player is an apprentice witch who inherits an old alchemy workshop on a floating island. What begins as the restoration of a small, neglected place gradually becomes a larger journey: discovering the surrounding world, rebuilding relationships, helping a town thrive, creating useful magical systems, and reaching places beyond the familiar sky.

The player should feel that they are not simply completing a production checklist. They are **creating a life and a place that feel like their own**.

### The central promise

> **Create the life you want through magic, exploration, creativity, friendship, and automation.**

The game should let players move naturally between several satisfying identities:

- **The Witch:** discover strange places, gather ingredients, learn alchemy, and use magic.
- **The Engineer:** design useful production systems, connect machines, and solve logistical problems.
- **The Homemaker / Creator:** shape a home, workshop, island, and personal style.
- **The Friend:** get to know townspeople, help them, and become part of a living community.
- **The Explorer:** travel across biomes, floating islands, and eventually more mysterious layers of the world.

These are not separate classes or mandatory playstyles. They are different ways of enjoying the same world.

---

## 3. The five experience pillars

All five pillars are important. The game should not optimize one at the expense of the others.

### 3.1 Wonder — a world worth discovering

The world should invite curiosity. Players should see distant landmarks, unusual plants, floating structures, hidden paths, and environmental details that make them wonder what lies beyond.

Design implications:

- Exploration should reward curiosity, not only quest completion.
- Landmarks should be readable from a distance and useful for orientation.
- New areas should introduce distinct materials, life, visual identity, and discoveries.
- Flight should create a feeling of freedom and reveal the world's verticality.
- Secrets should feel discoverable rather than randomly scattered.

### 3.2 Satisfaction — systems that feel good to use

Gathering, crafting, brewing, building, and automation should provide clear feedback and satisfying results.

Design implications:

- Players should understand what a machine or production line is doing.
- Inputs, outputs, bottlenecks, and progress should be readable.
- Building and modifying systems should be low-friction.
- Automation should reduce repetitive work and create new possibilities.
- A small, elegant production line should feel as legitimate as a large, complex one.

### 3.3 Attachment — people and places worth returning to

The town should feel like a community rather than a collection of quest dispensers. NPCs need recognizable identities, routines, preferences, and evolving relationships with the player.

Design implications:

- NPCs should have daily rhythms and believable places to be.
- Dialogue should communicate personality, not only deliver instructions.
- Helping residents should visibly improve their lives or surroundings.
- Friendship should grow through meaningful, varied interactions.
- The town should reflect the player's contribution over time.

### 3.4 Creativity — a world that expresses the player

The workshop, home, island, production layout, and character appearance should be ways for players to express themselves.

Design implications:

- Offer meaningful placement and decoration freedom.
- Support different visual themes and functional layouts.
- Avoid one mandatory optimal-looking base.
- Let functional objects contribute to the visual identity of a space.
- Character customization should be a continuing form of expression, not a one-time menu.

### 3.5 Freedom — progress without pressure

Players should be able to choose what they do and how they spend a session. The game should be welcoming to short sessions and long creative sessions alike.

Design implications:

- Avoid punitive timers, exhausting daily chores, and pressure-driven grind.
- Prefer optional goals and clear invitations over constant demands.
- Let players make progress through several activities.
- Do not make one playstyle a compulsory gate for every other playstyle.
- Make it easy to pause, save, and return.

### Experience test

For any major feature, ask:

1. Does it create or support at least one pillar?
2. Does it undermine another pillar?
3. Does it create a meaningful choice for the player?
4. Can the player understand its purpose and feedback?
5. Does it make the world feel more personal, alive, or interesting?

A feature does not need to serve all five pillars equally. The overall game does.

---

## 4. Design principles

1. **Cozy does not mean shallow.** Systems can be deep, but should be understandable and welcoming.
2. **Automation is a creative tool.** It should enable freedom, not turn the game into a production-pressure simulator.
3. **The world is the reward.** New regions should be interesting to inhabit, not just resource nodes to exploit.
4. **Progress should be visible.** Restored buildings, improved services, new routes, and changed NPC routines make progress tangible.
5. **Multiple paths are valid.** Exploration, social play, decoration, alchemy, and engineering should all matter.
6. **Player expression matters.** Avoid systems that force every player into the same layout, outfit, or routine.
7. **Respect the player's time.** Minimize needless repetition and avoid punishment for taking breaks.
8. **Readable before complex.** Introduce complexity gradually and communicate system state clearly.
9. **Build foundations before content volume.** A small number of robust, connected systems is better than many disconnected features.
10. **Preserve the fantasy.** Technology and UI should support the magical world rather than make it feel like an industrial dashboard everywhere.

---

## 5. Core gameplay loop

### Main loop

**Explore → Gather → Craft / Brew / Build → Automate → Customize → Help / Unlock → Explore further**

The loop should be flexible. Players may enter it from any point:

- Explore because a distant island looks interesting.
- Gather because a resident needs a particular ingredient.
- Build because the player has an idea for a workshop layout.
- Automate because repeated crafting has become inconvenient.
- Decorate because the player wants to make the island feel like home.
- Talk to an NPC because they have become a familiar part of the player's routine.

### Supporting loops

| Loop | Player activity | Intended reward |
|---|---|---|
| Exploration | Travel, discover, investigate, collect | Wonder, access, knowledge, rare materials |
| Alchemy | Prepare ingredients, brew, experiment | Useful items, discoveries, progression |
| Factory | Place machines, connect processes, optimize | Convenience, scale, satisfaction |
| Social | Talk, help, give gifts, complete requests | Attachment, stories, town development |
| Home & island | Build, decorate, arrange, personalize | Creativity, comfort, identity |
| Fashion | Customize character and appearance | Self-expression and collection |
| Restoration | Repair places and infrastructure | Visible world change and new opportunities |

No supporting loop should become an isolated minigame with no meaningful relationship to the rest of the world.

---

## 6. The role of automation

Automation is one of Bloomworks' defining systems, but it is not the entire purpose of the game.

The factory should be a form of magical craftsmanship: the player designs systems that make life easier, support the town, and enable larger creative projects.

### Desired progression

- **Manual beginnings:** gather, craft, and brew directly. Learn the materials and recipes.
- **Small assistance:** introduce machines that automate one clear task.
- **Connected workflows:** combine machines and transport to create useful chains.
- **Island infrastructure:** build larger networks that support workshops, farms, and town needs.
- **Sky-scale systems:** later progression may connect distant islands or unusual world layers.

### Automation design rules

- Machines should have understandable inputs, outputs, recipes, and states.
- Players should be able to inspect why a chain is stalled.
- Placement, connection, and dismantling should be predictable.
- Automation should save effort or enable something new; it should not be required for every activity.
- There should be viable small-scale and large-scale approaches.
- Visual presentation should make a working system satisfying to watch.
- Failure should usually be informative and recoverable, not punitive.

### Integration with the rest of the game

Automation can:

- Produce ingredients and goods for alchemy.
- Fulfil town requests and support local businesses.
- Supply materials for restoration and construction.
- Support farms, gardens, and island decoration.
- Unlock more ambitious exploration or transportation projects.

The key question is not only "How much can the player produce?" but also "What does this system make possible in the player's world?"

---

## 7. World structure and exploration

The world is envisioned as a set of connected layers that expand the player's sense of scale.

### Current conceptual layers

1. **Meadow / Home Island** — the inherited workshop, familiar nature, early resources, and the player's first sense of ownership.
2. **Witch Town** — residents, shops, services, requests, stories, and a visible community to help restore.
3. **Wild Biomes** — distinct environments with unique resources, creatures, environmental puzzles, and discoveries.
4. **Sky Islands** — vertical exploration, flight routes, unusual settlements, and more advanced resources.
5. **Astral / Space Layer** — a late-game or long-term possibility that expands the fantasy beyond ordinary geography.

These are conceptual world layers, not a commitment to build all of them immediately.

### Exploration principles

- Use visual landmarks and environmental storytelling.
- Make travel itself enjoyable, especially broom flight.
- Give each region a clear identity and reason to revisit.
- Mix obvious destinations with optional discoveries.
- Let exploration reveal resources, stories, shortcuts, recipes, and world history.
- Avoid making every discovery dependent on a quest marker.

### Flight

Broom flight should be a signature expression of freedom. It should feel intuitive and pleasurable before it becomes a transportation optimization problem.

Potential design questions to resolve later:

- Is flight available from the beginning or unlocked early?
- What limits flight, if any, and do those limits feel natural rather than restrictive?
- How do landing, takeoff, camera control, and interaction work?
- Are there flight challenges, routes, or discoveries that reward skill without making flight stressful?

---

## 8. Town, NPCs, and social life

The town gives the player's work emotional context. Its residents should have lives and needs beyond asking the player for items.

The current project includes NPC concepts such as:

- Pim Bramblecake — Baker
- Odile Thimbleworth — Tailor
- Marlow Finch — Merchant
- Vesper Vale — Guildmaster
- Wren Pepperpot — Milliner
- Juniper Moss — Gardener

Treat these as established project concepts, while allowing names, roles, and details to evolve through deliberate design.

### NPC design goals

Each important NPC should eventually have:

- A recognizable personality and voice.
- A home or meaningful location.
- A daily or weekly routine.
- Preferences, interests, or favorite gifts where appropriate.
- Personal goals or story threads.
- A relationship state that can change over time.
- A connection to the town's development.

### Town restoration

Town progression should be visible and systemic:

- Repairing a building should change its appearance and function.
- Restoring a service should create new player opportunities.
- Helping a resident may change their routine or dialogue.
- Community milestones should make the town feel more alive.
- Player-built infrastructure may support town services, where it makes design sense.

Avoid turning friendship into a repetitive gift-delivery meter. Gifts can be one expression of care, but conversations, help, shared events, and story choices should also matter.

---

## 9. Alchemy, gathering, and crafting

Alchemy is central to the witch fantasy and should connect exploration, resources, experimentation, and automation.

### Intended experience

- Gathering should make the player pay attention to the environment.
- Ingredients should have identities and understandable uses.
- Brewing should feel tactile, magical, and rewarding.
- Recipes should be discoverable through play as well as explicit instruction.
- Crafting should connect to exploration, construction, social requests, and automation.

### Design questions for future iteration

- How much experimentation should recipes allow?
- Can ingredient quality, season, location, or time affect results?
- Which recipes are primarily useful, and which are expressive or decorative?
- How does manual brewing remain enjoyable after automated production becomes available?
- Can players create discoveries without being punished for experimentation?

Do not finalize these mechanics until the core gathering and brewing loop has been prototyped and tested.

---

## 10. Home, workshop, building, and customization

The inherited workshop is more than a crafting station. It is the player's home, creative space, and visible record of progress.

### Spaces to support

- Personal home and living space.
- Alchemy workshop.
- Production and logistics areas.
- Gardens and cultivation areas.
- Outdoor decoration and social spaces.
- Future expansion areas across the island or other locations.

### Design goals

- Functional and decorative objects should coexist.
- Players should have room to create distinct layouts.
- Building should be easy to enter, understand, revise, and undo.
- The game should communicate placement validity and resource costs clearly.
- Progression should expand creative possibilities rather than simply increase numerical output.

### Character customization

Character appearance is part of the player's identity in the world. Outfit changes, colors, accessories, and future cosmetic options should be treated as meaningful expression.

Customization should not be framed as a competitive status system.

---

## 11. Progression and long-term motivation

The current design direction includes several complementary progression dimensions:

- **Workshop Rank:** growth of the player's craft, tools, and production capability.
- **Town Heart:** community restoration and the town's overall vitality.
- **Explorer Stars:** discoveries, regions, landmarks, and exploration achievements.
- **Factory Milestones:** automation capability and larger infrastructure.

These should complement one another rather than become four versions of the same level bar.

### Progression principles

- Unlocks should create new options, not only larger numbers.
- Progress should be visible in the world.
- Different player activities should contribute to long-term growth.
- Avoid requiring mastery of one pillar to access all the others.
- Make the next meaningful goal understandable without making it mandatory.

### Narrative direction

The current story foundation includes the inherited workshop, a grimoire, early potion-making, helping Pim, a guild request, restoring the fountain, discovering a moon gate, and unlocking a sky route.

Treat these as existing story-state concepts, not a finalized narrative outline. Their pacing, emotional meaning, and relationship to the larger world need further design.

---

## 12. Tone, pacing, and player well-being

Bloomworks should be warm, curious, gentle, and quietly adventurous.

It can include mystery, melancholy, ancient ruins, or moments of danger, but the overall experience should remain welcoming rather than hostile.

### Avoid

- Punishing players for missing a day.
- Excessive mandatory chores.
- Artificial urgency as the main source of motivation.
- Grind that exists only to inflate playtime.
- Overwhelming UI and unexplained systems.
- Making every activity serve a single optimal production strategy.

### Prefer

- Optional goals and self-directed play.
- Clear feedback and forgiving experimentation.
- Small moments of delight.
- Discoveries that reward attention.
- Progress that remains meaningful at different play speeds.
- Quiet spaces where players can simply exist in the world.

---

## 13. Technical and implementation principles

The project currently targets **Godot 4.8**, with Blender and VRoid/VRM in the planned content pipeline. The existing codebase already separates several data and presentation responsibilities; preserve and strengthen that separation.

### Architecture principles

1. Keep simulation/state logic separate from visual presentation wherever practical.
2. Prefer explicit data models for recipes, items, machines, NPCs, quests, and progression.
3. Keep save/load responsibilities clear and version saved data as the project grows.
4. Make systems testable without requiring the entire 3D world to run.
5. Avoid putting all game logic into a single scene or oversized script.
6. Use signals/events or clear interfaces to reduce unnecessary coupling.
7. Make UI a presentation and interaction layer, not the owner of core game rules.
8. Profile before optimizing, but design data-heavy systems with growth in mind.
9. Keep debug tools and demo modes useful without allowing them to leak into normal player flow.
10. Document important architectural decisions when a choice will constrain future development.

### Existing system areas to preserve and evolve

Based on the current repository review, the project already has foundations for:

- Factory simulation and a separate factory visual layer.
- Building, placement, dismantling, and resource costs.
- Structures and world environment.
- Player movement, first-person/third-person modes, broom flight, and outfit tinting.
- Town state, NPC schedules, dialogue, and friendship.
- Story flags, quests, and save/load.
- HUD, build UI, minimap, dialogue UI, and recipe selection.

This list is a snapshot from the current project review, not a guarantee that every feature is production-ready. Verify actual implementation and tests before planning dependent work.

### Quality gates

Before considering a system complete, verify:

- Normal gameplay works from a clean save.
- Save/load preserves the system's important state.
- Invalid actions are handled safely and clearly.
- The system works with adjacent systems, not only in isolation.
- UI communicates state and errors.
- Performance is acceptable at a representative scale.
- The feature supports at least one experience pillar.

---

## 14. Development priorities and scope control

The vision is intentionally ambitious. Development must remain incremental.

### Suggested order of work

**Phase A — Reliable foundation**
- Stabilize project structure and core player/world loop.
- Confirm save/load behavior and data ownership.
- Establish repeatable test scenes and debugging workflows.
- Ensure building, gathering, and basic crafting feel good.

**Phase B — The cozy life loop**
- Make the workshop feel like a home and functional base.
- Connect gathering, alchemy, building, and simple requests.
- Improve character interaction and town readability.
- Establish a small but satisfying playable region.

**Phase C — Meaningful automation**
- Expand machine recipes, transport, and inspectable production state.
- Add clear bottleneck feedback and recovery.
- Connect production to alchemy, restoration, and town needs.
- Test small and larger factory layouts.

**Phase D — A living town**
- Deepen NPC schedules, dialogue, relationships, and personal arcs.
- Make restoration visible and persistent.
- Connect player contributions to town services and opportunities.

**Phase E — World expansion**
- Add distinct biomes and exploration discoveries.
- Expand flight and vertical traversal.
- Introduce new world layers only when the core loop is stable.

**Phase F — Polish and depth**
- Improve animation, sound, effects, accessibility, onboarding, and UI.
- Add more recipes, objects, NPC stories, and customization.
- Profile and optimize representative late-game scenarios.

This is a proposed sequence, not a fixed deadline or a claim that earlier phases are fully complete.

### Scope filter

Before adding a feature, ask:

- Which player experience does it improve?
- Which existing system does it connect to?
- What is the smallest playable version?
- What new maintenance or complexity does it introduce?
- Can it wait until the core loop proves itself?

If a feature does not strengthen the vision or connect meaningfully to the game, defer it.

---

## 15. Guidance for AI development agents

AI agents working in this repository should treat this document as product context, not as permission to redesign the game freely.

### Before making changes

1. Read `README.md`, this guide, and the relevant sections of `docs/MASTER_PLAN.md`.
2. Inspect the existing implementation before proposing a replacement.
3. Identify the systems, scenes, resources, and save data affected.
4. State assumptions and unresolved questions.
5. Prefer a small, coherent change over a broad speculative rewrite.

### While implementing

- Preserve established gameplay and architectural boundaries unless a change is explicitly justified.
- Do not introduce a new framework, plugin, or large dependency without explaining why it is needed.
- Avoid duplicating existing systems.
- Keep data, simulation, presentation, and UI responsibilities clear.
- Preserve compatibility with existing saves where practical; if not, document the migration or reset requirement.
- Do not silently remove working features to simplify a task.
- Use project conventions and existing naming patterns.
- Add or update tests, debug checks, and documentation where appropriate.
- Do not claim a feature is tested unless it was actually run and verified.

### Before finishing a task

Provide a concise report containing:

- What changed.
- Why it supports the game vision.
- Files and systems affected.
- Tests or runtime checks performed.
- Known limitations and follow-up work.
- Any changes needed in `MASTER_PLAN.md` or this guide.

### Decision rule

When implementation convenience conflicts with the intended player experience, surface the trade-off instead of silently sacrificing the experience.

---

## 16. Open questions — intentionally unresolved

These questions should be answered through prototypes, playtests, and further brainstorming. Do not invent final answers when implementing adjacent features.

### Player experience
- How much of the game should be available in a relaxed 15–30 minute session?
- What should a player naturally want to do after finishing the first major restoration?
- How much structure should quests provide versus self-directed goals?

### World and narrative
- What happened to the grandmother, and how much of that story should be central?
- What is the deeper meaning of the moon gate and astral layer?
- How large should the initial explorable region be?
- What makes each biome memorable beyond its resource list?

### Automation
- How much logistics complexity is fun before it becomes friction?
- What are the core machine connection rules?
- How should players inspect, debug, and redesign a production chain?
- How can automation remain optional but deeply rewarding?

### Social systems
- How do friendships evolve beyond gifts and quest completion?
- Can NPCs visibly use or benefit from player-built systems?
- What does town restoration change mechanically and emotionally?

### Alchemy and progression
- How experimental should potion crafting be?
- How should recipes be discovered and recorded?
- How do the four progression dimensions interact without becoming repetitive?

### Technical and production
- What is the minimum target hardware?
- What are the performance budgets for NPCs, machines, world objects, and rendering?
- What is the preferred automated test strategy for Godot?
- What is the long-term content data workflow?

---

## 17. Definition of a successful Bloomworks experience

A successful session does not have to end with a quest completed or a machine optimized.

A player might finish a session having:

- Discovered a beautiful place they want to revisit.
- Made a production line work in a way that feels elegant.
- Helped an NPC and learned something about them.
- Changed the workshop until it feels more like home.
- Found a new ingredient and wondered what it can become.
- Simply flown around their island and enjoyed being there.

The strongest outcome is that the player has a reason to return that comes from **curiosity, affection, satisfaction, or a personal creative idea**, rather than fear of falling behind.

---

## 18. How to maintain this document

Update this guide when a design decision meaningfully changes:

- The core fantasy or experience pillars.
- The main gameplay loop.
- The role of automation.
- World structure or progression.
- The relationship between town, story, and player systems.
- Technical principles that constrain future implementation.

For smaller implementation details, update `MASTER_PLAN.md` or the relevant system document instead.

When changing a principle, include:
- The previous assumption.
- The new decision.
- Why it changed.
- Which systems or documents are affected.

**This document should help Bloomworks grow without losing the feeling that made it worth building.**
