# SL Widgets SSE

A HUD mod that shows SexLab-related status icons for the player and up to eight NPCs at once: 210+ icons across 16 mod ecosystems, plus a stack of meters.

!!! warning "Adult mod — reference documentation"
    SL Widgets is a mature (18+) HUD add-on that displays status from SexLab-ecosystem mods. **These pages are reference documentation:** they describe the widgets, icons, and settings so players can configure it and authors can integrate with it. They contain no pornographic media and exist to document software behaviour. Install and use the mod only where appropriate for your age and local laws.

Two display mechanics:

- **Stage icons**: 9-state fills that update dynamically (arousal, milk level, cum pool, wear & tear, needs, and since 3.0.0 survival, hygiene, hair, baby health, stress, injuries and diseases)
- **Toggle icons**: appear and disappear on a condition (pregnancy states, parasites, defeat)

---

## Quick links

**For players**

- [Getting Started](getting-started.md) — requirements, installation, first-time setup
- [Supported Mods](supported-mods.md) — every supported plugin and what icons it shows
- [NPC Tracking](npc-tracking.md): how to watch up to eight NPCs alongside yourself
- [SKSE Menu](position-editor.md): every setting explained
- [MCM Reference](mcm-reference.md): the state and the dependency check the MCM shows
- [Customization](customization.md) — icon packs, color presets, settings presets
- [Prisma Renderer](prisma.md) — optional Flash-free renderer: sharper icons, animated GIFs, ultrawide positions
- [Troubleshooting](troubleshooting.md) — common problems and fixes

---

## At a glance

| Feature | Detail |
|---------|--------|
| Tracked targets | Player + up to 8 NPCs (3 before 4.0.0) |
| Supported mods | 27+ soft dependencies |
| Icon count | 210+ |
| Icon types | 9-stage fills + conditional toggles |
| Icon styles | Ring (3.0.0), classic or diamond (3.4.5), chosen in the installer |
| Configuration | SKSE Menu Framework pages, with save/load presets; the MCM shows the state |
| HUD framework | Its own status bars since 4.0.0, drawn through iWant Widgets (Flash, or the optional [Prisma renderer](prisma.md)) |

---

[Releases & Changelog :material-arrow-right:](https://github.com/crajjjj/slwidgets/releases){ .md-button }
