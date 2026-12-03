# LevelBubble

LevelBubble is one level on the level-select screen of Hexa Fit and Hexa Sort.

**Provide:** `level` (number), `state` (`locked`, `available`, `done`), `stars` (0–3 when done), `onClick`.

- A 62×72 hexagon (the playable shape) with the number in `subtitle`; `space-8` above its StarRow.
- Available: `primary` (lilac) with a 3 px `ink` outline. Done: `success` (mint). Locked: `cell-locked` + padlock, no stars.
- In the app (HS-01): the level the play button opens is `selected` and also has the `ink` outline, so choosing a done level shows; each bubble has a spoken `label`; a locked one can be tapped, and the screen says what opens it. The StarRow arrives with HF-01.
