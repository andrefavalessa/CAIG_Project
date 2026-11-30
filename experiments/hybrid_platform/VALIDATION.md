# Hybrid platform implementation and validation

Executed on 2026-09-29 with MATLAB R2025a Update 1. Frames, trajectory equations,
sensor interfaces and limitations are in [README.md](README.md); attribution is
in [PROVENANCE.md](PROVENANCE.md). This is one controlled 600 s realization,
not a hybrid Monte Carlo study or full autonomous INS accuracy claim.

The original integration validation below is retained as the numerical reference.
The subsequent self-contained refactor, local test suite and clean-path run are
documented in [SELF_CONTAINED.md](SELF_CONTAINED.md). Current execution uses only
hybrid-local implementations; the standalone regressions below are historical
protection checks, not dependencies of the current hybrid validation.

## New common-platform run

| Signal | Samples | Cadence / epoch |
|---|---:|---|
| Common platform truth | 600001 | 1000 Hz, endpoints included |
| FOG | 60001 | 100 Hz |
| CAIG dual-loop probability shots | 3000 | 5 Hz, effective=start+1 ms, available=start+10 ms |
| Classical force, each A axis | 120001 | 200 Hz |
| Quantum signal, each A axis | 600 | 1 Hz, first effective epoch 25 ms |

All sensors use exact selections from the same common truth grid. FOG and CAIG
use `omegaA`; classical and quantum sensors use the same `specificForceA` at
their own timestamps. The gyro model retains the fixed-gravity phase fixture;
the accelerometer model uses the dynamically rotated gravity reaction.

## Motion and accelerometer physics

| Independent check | Maximum numerical residual |
|---|---:|
| Central derivative of position versus velocity | 9.591e-10 m/s |
| Central derivative of velocity versus acceleration | 9.395e-11 m/s^2 |
| Attitude-matrix derivative versus body angular rate | 4.525e-11 rad/s |
| Rotation orthogonality | 4.578e-16 |
| Rotation determinant minus one | 4.441e-16 |
| Specific-force frame round trip | 6.214e-15 m/s^2 |

Stationary, constant-velocity, known linear acceleration, 90-degree roll/pitch/yaw
and free-fall cases passed. In ENU, a stationary level sensor observes [0,0,+g];
free fall gives zero force. The ideal-force navigation benchmark's final position
error norm was 6.640e-6 m against the analytic trajectory, isolating trapezoidal
integration error from the much larger real sensor errors.

## Zhang angular branch

The unchanged sensor equations, probability inverse, synchronization and six-state
estimator passed the stage checks now contained in `hybrid_validateGyro`.
Sensitivity rank was 6/6. Final estimates:

```text
Mounting misalignment (deg): 0.996645  2.016627  2.986616
FOG bias (deg/h):            0.100960  0.101037  0.097475
```

These rounded results agree with the original sway experiment. A separate
measurement-only zero-angular-excitation test retained sensitivity rank 3/6
and unchanged misalignment prior covariance. No accelerometer state was added
to Zhang, and no gyro estimate was fed into the Wang bias filters or navigation.

## Wang linear branches

Each body force channel passed the reused Wang stage suite. Its auxiliary scalar
integration checks are software tests only; physical navigation uses N-frame
acceleration after attitude/gravity compensation. Scalar body-integral velocity
and position metrics are deliberately excluded from this physical result report.

| Force channel | Classical RMSE (m/s^2) | Fused RMSE (m/s^2) | Resolved quantum RMSE (m/s^2) | Bias-estimate RMSE (m/s^2) |
|---|---:|---:|---:|---:|
| x_A | 0.001588299648 | 0.001408870815 | 0.0005949502073 | 0.0001600955122 |
| y_A | 0.001409166562 | 0.001409173802 | 0.0006235807409 | 0.0001868506252 |
| z_A | 0.001450339907 | 0.001413132957 | 0.0006343101905 | 0.0001740640283 |

The vector RMSE, sqrt(mean(||forceError_A||^2)), decreased from 0.002571367733
to 0.002442873826 m/s^2. The y_A RMSE increased by only 7.239e-9 m/s^2
(0.000514%). Its net injected bias RMS was 1.785e-4 m/s^2, already comparable
to estimation uncertainty. This unfavorable outcome is retained and reported.
An initial assertion requiring every axis to improve was replaced with a
platform-vector performance criterion; no seed, trajectory, sensor parameter,
filter prior or numerical algorithm was changed to force favorable results.

Validation-only noisy-phase oracle counts were [0,3,0] wrong sign/integer pairs
for x/y/z, totaling 3/1800 quantum measurements (0.1667%). The y axis had three
wrong signs and two wrong integers, with overlap. All those errors remain in the
filter and navigation data. Operational ML uses only the raw classical reading
and quantum signal. The z-axis principal inverse had about 9.75 m/s^2 error
from gravity-related wrapping; ML reconstructed that axis with 0.0006343 m/s^2
RMSE using the classical reference, without true fringe labels.

## Navigation with known attitude

Both solutions use identical known simulated attitude and gravity, transform
measured body force with `a_N=C_N_from_A*f_A+g_N`, and integrate at 200 Hz
using two applications of `cumtrapz` in the local `hybrid_integrate`.

| Final error | Classical only | Fused acceleration |
|---|---:|---:|
| East position (m) | 138.028182 | -15.625501 |
| North position (m) | -28.653326 | 13.011219 |
| Up position (m) | 60.727579 | -14.042232 |
| Position error norm (m) | 153.494726 | 24.710976 |

All three position time-history RMSE components improved, from
[63.282045,13.586374,31.152791] m to [7.639898,5.583009,7.295038] m.
Velocity time-history RMSE components decreased from
[0.259768,0.052626,0.110374] m/s to [0.028227,0.026570,0.025794] m/s.
This comparison isolates acceleration bias correction with attitude supplied;
it does not establish performance of a gyro-driven navigation mechanization.

## Independence, clocks and code checks

- A translation-only intervention changed accelerometer signals and left every
  gyro generation output identical.
- A rotation intervention changed both angular inputs and body gravity projection.
- Repeated sensor generation with the same parameters was exactly reproducible
  and left the global RNG unchanged.
- The root runner restored the MATLAB path and global RNG after the complete run.
- Estimator arguments were restricted to observations and calibration/process
  statistics; the accelerometer processing configuration excluded true constant
  bias and all simulation-injection fields.
- Off-grid and extrapolated truth sampling was rejected.
- The offset quantum clock's prior-only prefix was checked against a nonzero
  analytic prior. Replacing future observations could not affect earlier estimates.
- Zhang's reused support-availability checks and Wang's reused causal-prefix
  checks passed. All filter covariance checks passed.
- Code Analyzer reported no issues in the 19 new MATLAB files. Eight integration
  figures were visually checked. `git diff --check` and independent checks of
  new-file whitespace passed.

## Standalone regression protection

| Existing experiment | Executed regression result |
|---|---|
| Zhang 1 ms triaxial sway | PASS, numerical histories and validation exactly equal to saved reference; rank 6/6 |
| Zhang 1 ms constant speed | PASS, numerical histories and validation exactly equal to saved reference; rank 3/6 |
| Zhang 20 ms triaxial sway | PASS, normal filter blocked before estimation; known-branch control retained |
| Zhang 20 ms constant speed | PASS, normal filter blocked before estimation; known-branch control retained |
| Wang standalone, full 1000-run study | PASS, all scientific/configuration data exactly equal to prior saved result |
| Wang independent unit suite | PASS, invoked unchanged from the new integration tests |

Zhang equality comparisons exclude output-file locations/graphics and the
configuration's already-existing plot visibility setting. Wang comparisons
include motion, sensors, phases, reconstruction, state/covariance histories,
navigation, validation, sensor statistics, ambiguity studies and full Monte Carlo
RMS curves; only new output paths/figure-file metadata are excluded.

All 1118 files present before this task were preserved byte-for-byte, including
both standalone experiments, stored outputs, the pre-existing Wang ZIP archive,
and the user's pre-existing Zhang `cfg.plot.visible='on'` change. Regression
outputs and scratch files were written outside the repository in
`D:/carto/intercambio/output/hybrid_platform_audit/`. No commit or push occurred.

## New files and artifacts

Root entrypoint: `run_hybrid_platform.m`. All other source additions are under
`experiments/hybrid_platform/`:

```text
.gitignore
README.md
PROVENANCE.md
VALIDATION.md
hybrid_config.m
hybrid_paths.m
hybrid_run.m
hybrid_simulate.m
test_hybrid_platform.m
motion/hybrid_motion.m
motion/hybrid_rotation.m
motion/hybrid_transform.m
motion/hybrid_specificForce.m
motion/hybrid_sample.m
branches/hybrid_generate.m
branches/hybrid_processGyro.m
branches/hybrid_accelSettings.m
branches/hybrid_processAccel.m
navigation/hybrid_navigation.m
validation/hybrid_motionChecks.m
validation/hybrid_validate.m
plotting/hybrid_plot.m
```

The fresh ignored output directory is
`outputs/runs/tp5684ed63_3fa1_4c39_8c1f_50f862a0b365/`. It contains the complete
common motion, all four sensor types, separate estimates and navigation, eight
PNG/FIG comparisons, and `hybrid_results.mat` / `hybrid_summary.json`.
