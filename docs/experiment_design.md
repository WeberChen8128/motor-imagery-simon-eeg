# Experimental Design Context

The broader paradigm investigates spatial stimulus–response compatibility (the Simon effect) across imagined and overt actions. Visual cues carry both a task-relevant movement instruction (left vs. right hand) and a spatial screen location, enabling separation of spatial compatibility effects from movement-direction representations.

| Block | Task | Role in This Repository |
|---|---|---|
| `B1` | Motor imagery practice | Calibration block used to learn left vs. right imagery decoders (and within-block holdout baselines). |
| `B2` | Motor imagery Simon task | Intervening block varying cue spatial compatibility during motor imagery (not decoded here). |
| `B3` | Overt-response Simon task | Intervening block measuring behavioral/neural spatial compatibility with overt keypresses (not decoded here). |
| `B4` | Motor imagery post-test | Delayed retention block used to test zero-recalibration cross-block decoder transfer from `B1`. |

The pipelines in `analysis/` specifically evaluate **motor imagery direction decoding** (`Left` vs. `Right`) within `B1` and across `B1 -> B4`. Testing behavioral or neural Simon compatibility effects requires within-participant contrasts across congruent and incongruent cue locations in `B2`/`B3`. Because trigger assignments vary across experimental builds, verify event codes against [event_mapping.md](event_mapping.md) before analysis.
