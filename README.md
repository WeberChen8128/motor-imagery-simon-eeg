# Cross-Block Motor Imagery EEG Decoding in a Simon Paradigm

Can a motor imagery (MI) decoder calibrated during initial practice still discriminate left- versus right-hand imagery in a delayed post-test without recalibration? This repository implements an offline MATLAB/EEGLAB decoding pipeline designed for a four-block study on motor imagery and spatial compatibility ([experimental design](docs/experiment_design.md)).

The primary pipeline trains shrinkage-regularized Common Spatial Patterns (CSP) and a regularized Linear Discriminant Analysis (LDA) classifier on Block 1 (`B1`, initial MI training) and evaluates zero-recalibration transfer to Block 4 (`B4`, post-test retention) after intervening Simon task blocks. Two within-block chronological holdout baselines on `B1` provide reference performance.

## Decoding Pipelines

| Pipeline | Signal & Feature Representation | Classifier & Evaluation Split |
|---|---|---|
| [Cross-block transfer](analysis/cross_block/b1_b4_csp.m) | 8–30 Hz FIR band-pass, CAR, `0.2–3.0 s` post-cue, 3 regularized CSP pairs (6 log-variance features) | Regularized LDA ($\gamma = 0.1$); train on `B1`, test on `B4` |
| [Within-block CSP baseline](analysis/csp_lda/cspmi.m) | 8–30 Hz FIR band-pass, CAR, `0.2–3.0 s` post-cue, 2 regularized CSP pairs (4 log-variance features) | Regularized LDA ($\gamma = 0.2$); chronological `B1` split (first 80% train, last 20% test) |
| [Within-block spectral baseline](analysis/bandpower/freqbd.m) | 1–45 Hz FIR band-pass, CAR, `0.5–3.5 s` post-cue, per-channel mean log-PSD (`dB`) in $\theta$ (4–7 Hz), $\alpha/\mu$ (8–12 Hz), $\beta$ (13–29 Hz), and low-$\gamma$ (30–45 Hz) | Linear SVM; chronological `B1` split (first 80% train, last 20% test) |

## Repository Structure

```text
├── analysis/
│   ├── cross_block/b1_b4_csp.m     # Primary B1 -> B4 transfer analysis
│   ├── csp_lda/cspmi.m             # Within-B1 chronological CSP-LDA baseline
│   ├── bandpower/freqbd.m          # Within-B1 canonical log-PSD + SVM baseline
│   └── utils/                      # Shared validation, trial slicing, CSP & scaling
├── demo/
│   ├── generate_synthetic_eeg.m    # Synthetic 12-ch contralateral ERD/ERS .set generator
│   └── run_synthetic_demo.m        # Guard unit assertions + end-to-end demo runner
└── docs/
    ├── experiment_design.md        # Four-block experimental context (B1-B4)
    └── event_mapping.md            # Trigger conventions & protocol collision checks
```

## Quick Start (Synthetic Demo — No Participant Data Needed)

Requirements: MATLAB with **EEGLAB** (including `firfilt` / `pop_eegfiltnew`) and **Statistics and Machine Learning Toolbox**.

```matlab
eeglab nogui;
summary = run_synthetic_demo(); % Run from the demo/ folder or add demo/ to path
```

`demo/run_synthetic_demo.m` executes four automated assertions on the trigger/boundary guards, synthesizes a 12-channel, 250 Hz continuous recording (`local/synthetic_mi_simon.set`, ignored by Git) modeling contralateral `C3`/`C4` mu and beta event-related desynchronization (ERD) with mild cross-block spatial drift, and runs all three pipelines end-to-end.

## Running on a Local Recording

1. Verify that the recording follows the two-condition trigger table in [docs/event_mapping.md](docs/event_mapping.md) (`111`/`112` in `B1`, `141`/`142` in `B4`).
2. Call any pipeline directly as a function from the MATLAB Command Window:
   ```matlab
   eeglab nogui;
   addpath('analysis/cross_block');
   results = b1_b4_csp('/path/to/recording.set', true);
   ```
   Alternatively, open a script in the MATLAB Editor, set `data_file` and `event_mapping_confirmed = true` in the top configuration block, and click **Run**.

## Methodological & Engineering Notes

* **Shrinkage CSP ([`mi_fit_csp.m`](analysis/utils/mi_fit_csp.m))**: Trial covariance matrices are temporally centered, trace-normalized, averaged per class on training trials only, and regularized toward a scaled identity target $(\text{tr}(C)/N_{\text{chan}})I$ following Blankertz et al. (2008) before generalized eigendecomposition.
* **Leakage-free evaluation ([`mi_standardize.m`](analysis/utils/mi_standardize.m))**: Spatial filters, feature means, and feature standard deviations are estimated strictly on training splits. Within-block baselines use a chronological `80% / 20%` split rather than random trial shuffling to respect temporal autocorrelation. Continuous recordings are zero-phase FIR filtered prior to epoching; in `B1 -> B4` transfer, training and test blocks are separated by intervening task blocks, whereas in within-block splits only the single train/test boundary transitions directly.
* **Recording & protocol guards ([`mi_check_input.m`](analysis/utils/mi_check_input.m), [`mi_window_valid.m`](analysis/utils/mi_window_valid.m))**: Input checks verify Nyquist adequacy, normalize BioSemi 16-bit status offsets (`65280–65535`), reject epochs spanning EEGLAB `boundary` discontinuities, and abort if markers from an incompatible four-condition trigger layout (`113/114`, `143/144`) are detected.

## Data Privacy & Attribution

This repository contains standalone signal-processing and machine-learning analysis code together with a synthetic EEG forward generator for reproducible verification. **No human-subject EEG recordings, behavioral logs, stimulus-presentation scripts, participant identifiers, or empirical study results are included.**
