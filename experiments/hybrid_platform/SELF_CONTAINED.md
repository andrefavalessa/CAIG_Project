# Self-contained experiment refactor

The hybrid experiment and its test suite now resolve all project code inside
this directory tree. `hybrid_paths` adds only local subdirectories. The root
repository wrapper remains a convenience; `hybrid_platform/run_hybrid_platform.m`
is the independent entrypoint. MATLAB and the existing `gyroparams`/`imuSensor`
toolbox capabilities remain required.

No trajectory, sensor parameter, seed, cadence, frame convention, noise
convention, prior, state equation, observation equation or navigation integration
rule was changed. The two local configuration snapshots retain the original
fields, including inactive standalone study metadata, to preserve the existing
configuration interface and numerical reference. No standalone Monte Carlo or
standalone motion simulator is executed.

## Previous external dependencies and local replacements

All source paths below are relative to `experiments/`. All replacements are
relative to `hybrid_platform/`. Each implementation header records its source,
classification and adaptation. The original names identify provenance only.

| Previous external source | Hybrid-local replacement | Scientific classification |
|---|---|---|
| `zhang_2019/config/figrepro_config.m` | `config/hybrid_gyroConfig.m` | Zhang-derived parameters; inherited project branch, noise and prior choices |
| `zhang_2019/motion/figrepro_motion.m` | `motion/hybrid_bodyRate.m` | Zhang-derived sway and body-rate mapping; inherited isolated-rotation fixture |
| `zhang_2019/sensors/figrepro_fog.m` | `sensors/hybrid_fog.m` | Inherited project finite mounting rotation and MATLAB noise realization; Zhang-derived injections |
| `zhang_2019/sensors/figrepro_caig.m` | `sensors/hybrid_caig.m` | Zhang-derived Eqs. (6)-(10); inherited virtual axes, fixed gravity and ideal readout/control |
| `zhang_2019/sensors/figrepro_reconstruct.m` | `reconstruction/hybrid_reconstructCaig.m` | Zhang-derived probability/rate chain; inherited principal-branch inverse |
| `zhang_2019/synchronization/figrepro_synchronize.m` | `synchronization/hybrid_synchronizeGyro.m` | Inherited project effective/availability timing, interpolation and noise propagation |
| `zhang_2019/estimation/figrepro_zhang.m` | `estimation/hybrid_gyroCalibration.m` | Zhang-derived six-state observation model; inherited prior, Joseph update and rank diagnostics |
| `zhang_2019/figrepro_verify.m` | `validation/hybrid_validateGyro.m` | Inherited project physics, interface, causality, covariance and excitation checks |
| `wang_2023/config/wang_config.m` | `config/hybrid_accelerometerConfig.m` | Wang-derived parameters; inherited project noise, ambiguity and filter choices |
| `wang_2023/sensors/wang_classical.m` | `sensors/hybrid_classicalAccelerometer.m` | Wang-derived Eqs. (3.6)-(3.7); inherited stationary GM initialization and random draws |
| `wang_2023/sensors/wang_quantum.m` | `sensors/hybrid_quantumAccelerometer.m` | Wang-derived Eqs. (2.1)-(2.2), (3.2); inherited Gaussian force noise before sine |
| `wang_2023/sensors/wang_shotStd.m` | `sensors/hybrid_shotStd.m` | Wang-derived shot-noise equation; inherited formula/report selection |
| `wang_2023/reconstruction/wang_candidates.m` | `reconstruction/hybrid_accelerationCandidates.m` | Wang-derived sine branches; inherited phi0=0 restriction |
| `wang_2023/reconstruction/wang_resolve.m` | `reconstruction/hybrid_resolveAcceleration.m` | Wang-derived Eqs. (3.3)-(3.4); inherited candidate radius and Gaussian likelihood |
| `wang_2023/estimation/wang_biasFilter.m` | `estimation/hybrid_accelerometerBias.m` | Wang-derived bias subtraction; inherited project two-state F/Q/R, prior and Joseph update |
| `wang_2023/navigation/wang_integrate.m` | `navigation/hybrid_integrate.m` | Inherited project cumulative trapezoidal method |
| `wang_2023/validation/wang_validate.m` | `validation/hybrid_validateAccel.m` | Inherited project stage A-H validation |
| `wang_2023/validation/wang_metrics.m` | `validation/hybrid_accelMetrics.m` | Inherited project RMSE and validation-only noisy-phase oracle counts |
| `wang_2023/validation/wang_sensorStatistics.m` | `validation/hybrid_sensorStatistics.m` | Inherited project stationary-noise/statistics check |
| `wang_2023/test_wang_experiment.m` | `test_hybrid_accelerometer.m`, invoked by `test_hybrid_platform.m` | Inherited algebra, statistical and failure tests; new hybrid fixture adaptation |
| `wang_2023/wang_simulate.m` | Removed from test dependency graph; fixture assembled locally in `test_hybrid_accelerometer.m` | New hybrid-platform test fixture using the actual common platform and offset clock |
| `wang_2023/motion/wang_motion.m` | Removed; tests use existing `hybrid_motion.m` | New hybrid-platform analytic translation and Zhang-derived sway, unchanged |

The first eight Zhang functions and the Wang configuration, generators,
resolver, bias filter and integrator were direct runtime dependencies. Shot
standard deviation and candidate generation were transitive dependencies.
Validation also called the external verification/validation helpers and metrics.
The standalone Wang test introduced its simulator, Gaussian motion and sensor
statistics dependencies. No external Zhang standalone test was called.

The former path helper added the Zhang root plus `config`, `motion`, `sensors`,
`synchronization`, `estimation`, and the Wang root plus `config`, `sensors`,
`reconstruction`, `estimation`, `navigation`, `validation`. All those external
`addpath` calls were removed. Local directories with corresponding roles now
hold the required code.

The replacement implementations preserve operation order and random draws.
Only active sway functionality was retained from the angular motion source;
its unused constant-speed branch was omitted. The local gyro validator likewise
retains the active sway checks; the hybrid weak-excitation fixture independently
tests rank 3 and unchanged alignment covariance. Two unnecessary commas in
the copied validator were removed to satisfy Code Analyzer. Function names and
error identifiers were changed to the hybrid namespace. These edits do not
change any equation or successful numerical result.

The existing hybrid-specific force/frame transformations, independent triad,
25 ms prior-only prefix, common timing and known-attitude navigation remain
new hybrid-platform assumptions. They are documented in [PROVENANCE.md](PROVENANCE.md).

## Independence and regression procedure

1. A fresh execution of the original hybrid implementation was compared with
   the previously saved validated 600 s run. Every scientific/configuration
   field was exactly equal; that result became `before.mat`.
2. The refactored local unit suite, all source-file Code Analyzer checks and
   MATLAB required-file dependency analysis were run from a clean path.
3. The hybrid tree was copied outside the repository, excluding output files.
   Neither standalone experiment was copied.
4. Both original experiment directories were temporarily renamed, making their
   original locations unavailable. A PowerShell `finally` block restored them.
5. A fresh MATLAB process executed `restoredefaultpath`, added only the copied
   hybrid tree and its subdirectories, verified every former external function
   was unresolvable, and ran exactly `result = run_hybrid_platform;` followed by
   `test_hybrid_platform`.
6. Configuration, common motion, all observations/latent data, reconstructed
   rates/branches, synchronization, estimator settings, complete state and
   covariance histories, bias estimates, fused force, navigation and validation
   were compared with `before.mat`. Only output locations/figure filenames,
   which necessarily identify the new run, were excluded.
7. SHA-256 hashes and the complete file inventory of both original experiment
   trees were compared after their names were restored.

Audit harnesses, MAT references, JSON reports and the isolated run are saved
outside the repository under
`D:/carto/intercambio/output/hybrid_selfcontained_audit/`. They are evidence,
not dependencies of the experiment or its tests.

## Results

Executed on 2026-09-29 with MATLAB R2025a Update 1. The copied-tree run and the
entire hybrid suite passed while both original experiment locations were absent.
No repository directory was on the MATLAB path, the local entrypoint resolved
inside the copy, and all 22 former external functions were unresolvable. The
runner and tests restored the path and left the global RNG unchanged.

All ten comparison groups were **exactly equal** (`isequaln`), exceeding the
requested numerical-tolerance criterion. In total, 25,482,173 numeric/logical
values were compared, with maximum absolute difference **0**. Timetable contents,
metadata and nonnumeric fields were also included in the equality comparisons.

| Comparison group | Numeric/logical values | Maximum absolute difference |
|---|---:|---:|
| Configuration | 210 | 0 |
| Common platform motion | 16,800,031 | 0 |
| Gyro observations, reconstruction, synchronization and complete estimator | 1,134,077 | 0 |
| Sampling mapping | 183,602 | 0 |
| Quantum indices | 600 | 0 |
| Estimator settings | 107 | 0 |
| All three accelerometer branches, latent data, ambiguity decisions and filters | 2,923,227 | 0 |
| Aggregate specific force | 1,200,010 | 0 |
| Classical, fused and ideal-force navigation histories | 3,240,027 | 0 |
| Full scientific validation | 282 | 0 |

Selected before/after results are identical:

| Quantity | Before | After |
|---|---|---|
| Zhang sensitivity rank | 6/6 | 6/6 |
| Misalignment, deg | [0.996645421711, 2.016627259581, 2.986615718878] | Same |
| FOG bias, deg/h | [0.100959640777, 0.101036900507, 0.097474841568] | Same |
| Quantum branch-pair errors, x/y/z | [0, 3, 0] of 600 each | Same |
| Bias-estimate RMSE, m/s^2 | [0.000160095512231, 0.000186850625206, 0.000174064028321] | Same |
| Final bias estimates, m/s^2 | [0.000841812205001, -0.000351389140970, -0.000336260598876] | Same |
| Classical/fused vector force RMSE, m/s^2 | 0.002571367733 / 0.002442873826 | Same |
| Classical/fused final velocity error norm, m/s | 0.456187152834 / 0.067703469977 | Same |
| Classical/fused final position error norm, m | 153.494725907800 / 24.710976456787 | Same |

All state/covariance histories, sign/integer choices, likelihoods and bias
estimates match, not just the displayed final summaries. The tiny unfavorable
y-axis force-RMSE change and all three ambiguity errors remain in the results.
The eight PNG/FIG figure pairs and complete MAT/JSON results were produced by
the independent runner.

The suite includes frame/force and kinematic checks, sampling rejection, common
sensor-input ownership, reproducibility, prior-only offset-clock propagation,
future-data interventions, rank-3 weak excitation, independent known sine
branches/integers, an unrepaired wrong-fringe fixture, scalar Kalman posterior
algebra, stationary sensor statistics, invalid-input rejection and local stage
A-H validation for all three accelerometer axes. Code Analyzer reported no
issues in all **39** MATLAB files in this experiment tree. MATLAB dependency
analysis returned only hybrid-local files and MATLAB installation dependencies.
A static scan found no executable `figrepro_*` or `wang_*` references; those
names remain only in provenance comments and documentation.

Both original directory names were restored. Their complete inventories and
SHA-256 contents match the pre-refactor snapshot: **465 files byte-for-byte
unchanged**, including the user's pre-existing Zhang configuration edit. The
tested copy's 39 MATLAB source files also match the final repository sources
byte-for-byte. No original outputs were regenerated or overwritten. No commit
or push occurred.

The audit directory contains:

| Evidence | File |
|---|---|
| Fresh pre-refactor result | `before.mat`, `before.log` |
| Original source-to-local mapping and source hashes | `source_mapping.json` |
| Local tests, analyzer and dependency closure | `local_check.json`, `local_check.log` |
| Independent run, tests, paths and complete regression comparison | `independence_report.json`, `independence.log` |
| Original-tree preservation and executable-reference scan | `final_audit.json`, `original_hashes.json` |
| Reproducible clean-path/rename harness | `independence.m`, `run_independence.ps1` |

The independent output is under
`isolated_hybrid/outputs/runs/tpc47abeb7_a654_46d5_8d80_27dc02456fe6/`.
The original numerical reference remains in [VALIDATION.md](VALIDATION.md).
