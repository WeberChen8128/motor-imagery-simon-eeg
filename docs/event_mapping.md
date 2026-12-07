# Event Mapping & Protocol Safeguards

Enable `event_mapping_confirmed = true` only after verifying that the target recording matches the two-condition trigger table below:

| Block | Left-Hand Imagery | Right-Hand Imagery |
|---|---:|---:|
| `B1` (Calibration / Practice) | `111` | `112` |
| `B4` (Post-Test / Retention) | `141` | `142` |

## Why Trigger Verification Matters

A separate expanded protocol variant assigns four codes per block to cross imagery direction with cue location:
* `111`: Left imagery, lateralized cue
* `112`: Left imagery, central cue
* `113` / `114`: Right imagery conditions (with analogous `141–144` and `151–154` families in later blocks)

Applying the binary `111` vs. `112` mapping to a four-condition recording would inadvertently classify **visual cue position** within left-hand imagery rather than left- versus right-hand motor imagery.

## Automated Checks in `mi_check_input` and `mi_window_valid`

* Accepts integer event markers or numeric strings while preserving EEGLAB `'boundary'` events.
* Normalizes BioSemi 16-bit status channel offsets (`65280–65535` mapped to `0–255`).
* Rejects datasets containing four-condition markers (`113`, `114`, `143`, `144`, `151–154`). Because a truncated recording could still lack those extra codes, manual log confirmation remains required.
* Excludes analysis windows that fall outside sample bounds or cross an EEGLAB `'boundary'` discontinuity.
