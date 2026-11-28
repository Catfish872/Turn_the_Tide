# Combat and search SFX rebuild

Run Python 3 with NumPy, SciPy and FFmpeg/libvorbis. The working directory must contain the unpacked CC0 sources listed below. Archives are not checked into this project; only the finished Ogg files and their per-cue source/edit manifest are shipped.

| Download | Extract in |
|---|---|
| [swoshes.7z](https://opengameart.org/sites/default/files/swoshes.7z) | `src/swoshes/` |
| [independent_nu_ljudbank-hits_and_punches.7z](https://opengameart.org/sites/default/files/independent_nu_ljudbank-hits_and_punches.7z) | `src/independent_nu_ljudbank-hits_and_punches/` |
| [sword_-_starninjas.zip](https://opengameart.org/sites/default/files/sword_-_starninjas.zip) | `src/` (retains inner `sword - StarNinjas/`) |
| [impact_-_starninjas.zip](https://opengameart.org/sites/default/files/impact_-_starninjas.zip) | `src/` |
| [RPGsounds_Kenney.zip](https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip) | `src/` (retains inner `OGG/`) |
| [kenney_interfaceSounds.zip](https://opengameart.org/sites/default/files/kenney_interfaceSounds.zip) | `src/kenney_interfaceSounds/` (retains inner `Audio/`) |
| [jingleSounds_Kenney.zip](https://opengameart.org/sites/default/files/jingleSounds_Kenney.zip) | `src/jingleSounds_Kenney/` (retains inner `OGG/`) |
| [Spring Spring: Various Sound Effects](https://opengameart.org/content/various-sound-effects-0) (`break_stone.wav` and `small_rock_impact.wav`) | `src/spring/` |
| [Magic Spell SFX](https://opengameart.org/content/magic-spell-sfx) (individual `magical_1.ogg` through `magical_7.ogg`) | Working directory |

The renderer locates the original files by exact member name. If a 7z tool expands a nested directory, use just the original filename under the designated extraction directory.

```sh
python /path/to/checkout/tools/audio/render_combat_sfx.py /path/to/checkout/assets/audio/effects
```

Optional trailing cue names render only those cues and leave the full license manifest unchanged. Full generation produces the cue ledger in `CREDITS.md` beside the Ogg files.
