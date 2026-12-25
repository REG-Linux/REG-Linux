# RetroAchievements unlock sounds

Every sound here is CC0 1.0 (public domain dedication, text in `LICENSE`):
free to ship and modify, no credit required. We credit the authors anyway.
The licence was checked on each source page on 2026-12-25.

| File | Original | Author | Source | Changes |
|---|---|---|---|---|
| `victory.ogg` | `victory sting_0.ogg` ("Victory sting") | congusbongus | https://opengameart.org/content/victory-sting | none |
| `new-item.ogg` | `newthingget_0.ogg` ("New thing get!") | congusbongus | https://opengameart.org/content/new-thing-get | none |
| `vibraphone.ogg` | `WinVibraphone.wav` ("Win Jingle", `winjingle.zip`) | Fupi | https://opengameart.org/content/win-jingle | +8 dB, Ogg Vorbis |
| `chiptune.ogg` | `jingles_NES13.ogg` ("85 Short music jingles") | Kenney (kenney.nl) | https://opengameart.org/content/85-short-music-jingles | none |
| `hit.ogg` | `jingles_HIT15.ogg` (same pack) | Kenney (kenney.nl) | same | none |
| `steel-drum.ogg` | `jingles_STEEL12.ogg` (same pack) | Kenney (kenney.nl) | same | none |
| `coin.ogg` | `Coin01.aif` ("Level up, power up, Coin get (13 Sounds)", `SoundPack01.zip`) | wobbleboxx | https://opengameart.org/content/level-up-power-up-coin-get-13-sounds | +11.5 dB, Ogg Vorbis |
| `rise.ogg` | `Rise06.aif` (same pack) | wobbleboxx | same | +9 dB, Ogg Vorbis |

The three converted files come from:

    ffmpeg -i IN -map_metadata -1 -af volume=GAINdB -ac 2 -ar 44100 -c:a libvorbis -q:a 5 OUT.ogg

## Adding a sound

Only add a sound whose licence lets us redistribute it, with its line in the
table above. No sound taken from a game or a console, even a short one.

Users can add their own in `/userdata/sounds/retroachievements`.
