# Common-platform Zhang/Wang integration experiment

## Reading the MATLAB code

The MATLAB functions include Portuguese guided comments describing inputs,
outputs, frames, estimator boundaries and the purpose of each processing stage.
Start with `run_hybrid_platform.m`, follow `hybrid_run.m`, and then read
`hybrid_simulate.m` to see how the branches connect. Function bodies and control
blocks use four-space indentation. Original scientific provenance is retained.

The readability review changed only full-line comments and leading whitespace;
equations, parameters, random draws and execution order were preserved. See
[READABILITY_VALIDATION.md](READABILITY_VALIDATION.md) for verification results.

This experiment places a Zhang angular sensor-calibration branch and independent
Wang acceleration-fusion branches on one simulated platform. It is **not yet a
full hybrid INS**. The gyro estimates do not propagate navigation attitude, and
there is no combined Kalman state, cross-sensor state update or joint covariance.
All required implementations are physically contained in this directory tree,
with hybrid-specific names and source attribution. Neither `zhang_2019` nor
`wang_2023` is required at runtime or by the test suite. Both original experiments
remain unchanged. See [SELF_CONTAINED.md](SELF_CONTAINED.md) for the dependency
inventory, local replacements and numerical independence evidence.

## Run

From the repository root in MATLAB, the existing convenience wrapper works:

```matlab
result = run_hybrid_platform;
```

The experiment also contains its own `run_hybrid_platform.m`. From an unrelated
working directory with a clean MATLAB path, add only this experiment:

```matlab
restoredefaultpath;
addpath('D:/carto/intercambio/CAIG_Project/experiments/hybrid_platform');
result = run_hybrid_platform;
report = test_hybrid_platform;
```

The runner and tests temporarily add only their own subdirectories. MATLAB's
current folder takes precedence over the path, so use an unrelated working
directory to verify the local entrypoint independently of the root wrapper.

The default is a deterministic 600 s trajectory with seeded sensor errors.
Base MATLAB and the `imuSensor`/`gyroparams` capabilities required by the original
Zhang experiment are needed. Each run saves eight PNG/FIG plots, complete MAT
data and a JSON summary into a new, ignored directory under `outputs/runs/`.
An explicit second argument selects an empty destination; nonempty destinations
are rejected. No standalone experiment output is overwritten. Paths are restored
after execution; sensor randomness is local and reproducible.

Independent tests:

```matlab
addpath('experiments/hybrid_platform');
report = test_hybrid_platform;
```

See [VALIDATION.md](VALIDATION.md) for executed numerical and regression results,
and [PROVENANCE.md](PROVENANCE.md) for classification of all model choices.

## Common state and frames

All vector time histories are rows, one sample per row. Rotation matrices use
the column-vector convention and are stored as 3-by-3-by-time arrays.

| Motion field | Meaning and units |
|---|---|
| `timeSec` | Common 1000 Hz grid, 0 through 600 s |
| `positionN` | Position in fixed local reference N, m |
| `velocityN` | Velocity in N, m/s |
| `accelerationN` | Kinematic translational acceleration in N, m/s^2 |
| `attitudeRad` | [roll,pitch,yaw], right-handed 3-2-1 Euler angles |
| `C_N_from_A` | Rotates body A components into N |
| `omegaA` | Angular velocity of A relative to N, resolved in A, rad/s |
| `specificForceA` | Accelerometer specific force in A, m/s^2 |
| `gravityN` | [0,0,-9.80665] m/s^2, downward local gravity |

N is local East-North-Up, treated as nonrotating for this controlled test.
A is right-handed body forward-left-up. At zero attitude A coincides with N,
so forward initially points East. `C_N_from_A=Rz(yaw)*Ry(pitch)*Rx(roll)`;
`C_A_from_N=C_N_from_A'`. Angle signs follow right-handed rotations, not an
implicit aircraft NED convention. Earth and transport rotation are omitted,
consistent with the existing isolated Zhang sway fixture.

## Controlled trajectory

Translation is defined analytically, not by independent position/velocity inputs.
For each N axis, with amplitude A, angular frequency w and phase psi:

```text
a(t) = a0 + A*sin(w*t+psi)
v(t) = v0 + a0*t + (A/w)*(cos(psi)-cos(w*t+psi))
p(t) = p0 + v0*t + a0*t^2/2 + (A/w)*cos(psi)*t
       - (A/w^2)*(sin(w*t+psi)-sin(psi))
```

The new translation parameters are a0=[0.0002,0,0] m/s^2,
A=[0.05,0.02,0.01] m/s^2, periods [60,90,120] s and phases [0,pi/3,-pi/4].
Initial velocity and position are zero. Body roll/pitch/yaw use the unchanged
Zhang level-2 amplitudes [0.5,0.2,0.3] deg and periods [20,30,30] s.
`hybrid_bodyRate` supplies the exact coupled Euler-to-body rate mapping for that
same attitude waveform. Finite-difference derivatives independently verify
position/velocity/acceleration and `Cdot=C_N_from_A*[omegaA]_x` consistency.

## Specific force and navigation

In the local nonrotating model, an ideal accelerometer observes nongravitational
specific force. Newton's relation is `a_N=g_N+C_N_from_A*f_A`, hence

```text
f_A = C_A_from_N*(a_N-g_N)
a_N = C_N_from_A*f_A+g_N
```

At rest and level, f_A=[0,0,+g]. Constant velocity gives the same force.
Free fall a_N=g_N gives f_A=0. Tilt rotates the gravity reaction into body
axes; tests check 90-degree roll, pitch and yaw explicitly. Kinematic
acceleration, gravity and specific force remain distinct saved quantities.

Both navigation solutions rotate measured body specific force into N using
the **known simulated attitude**, then add the same known gravity vector.
`hybrid_integrate` retains the existing numerical rule per N component, applying
`cumtrapz` twice at 200 Hz.
Classical and fused solutions share the same attitude, gravity, initial state
and integration method. An ideal-force benchmark quantifies numerical integration
error against the analytically generated trajectory. No true force or true
sensor bias corrects either operational navigation solution.

## Four sensors and independent processing

| Sensor | Generator input from common truth | Local generator and processing |
|---|---|---|
| FOG | `omegaA` at FOG times | `hybrid_fog`: one A-to-F mounting rotation, F-frame bias/noise |
| CAIG | `omegaA` at shot effective times | `hybrid_caig` -> P1/P2 -> `hybrid_reconstructCaig` -> `hybrid_synchronizeGyro` -> `hybrid_gyroCalibration` |
| Classical accelerometers | Each component of `specificForceA` at classical times | Three calls to `hybrid_classicalAccelerometer` with independent seeded errors |
| Quantum accelerometers | Same force components at quantum times | Three calls to `hybrid_quantumAccelerometer` -> `hybrid_resolveAcceleration` -> `hybrid_accelerometerBias` |

The three linear channels are an explicitly new integration assumption: three
independent, aligned copies of the validated 1D Wang model. They do not turn
Wang's publication into a published 3D navigation or coupled filter result.
The reused scalar interfaces retain names such as `accelerationMps2`; in this
adapter those scalar values mean body-axis specific force, not N-frame kinematic
acceleration. The aggregate outputs use explicit `specificForce...A` names.
The filters each retain `[constant bias; Gauss-Markov bias]`; Zhang retains
`[misalignment_x,y,z; FOG_bias_x,y,z]`. There is no combined estimator.

Simulation injections and latent signals remain outside the measurement interfaces.
`hybrid_processGyro` receives only FOG/quantum probabilities, noise calibration
and inverse/filter settings. `hybrid_accelSettings` excludes the true constant
bias and all motion/injection fields; each `hybrid_processAccel` receives only
classical/quantum observations, epoch indices, noise/process statistics and prior.
Validation-only oracle labels count mistakes; they do not select or repair them.

## Sampling and availability

| Quantity | Cadence | Epoch convention |
|---|---:|---|
| Platform truth | 1000 Hz | Uniform 1 ms grid |
| FOG | 100 Hz | 0, 0.01, ..., 600 s |
| CAIG | 5 Hz | First pulse every 0.2 s; effective at start+1 ms |
| CAIG availability | 5 Hz | Last pulse=start+2 ms, readout available at start+10 ms |
| Classical accelerometers | 200 Hz | 0, 0.005, ..., 600 s |
| Quantum accelerometers | 1 Hz | 0.025,1.025,...,599.025 s; immediate model availability |

All sensor truth epochs lie on the common grid; `hybrid_sample` selects those
samples exactly and rejects off-grid/extrapolated requests. It does not assume
sensor sample sequences are simultaneous. Quantum epochs coincide with selected
classical samples, permitting Wang's direct comparison without interpolation.
The local Zhang-derived synchronizer uses actual left/right FOG supports, checks
availability, and propagates white noise through its interpolation weights.

Before the first offset quantum epoch, the Wang adapter supplies only the
declared prior mean and covariance, propagated through its existing constant/GM
model. After that epoch, all updates and subsequent propagation come from the
local `hybrid_accelerometerBias`. The standalone runner and its t=0 behavior remain
unchanged. Independent future-suffix tests verify the offset-clock causality.

## Scientific boundaries

The CAIG phase equations retain their original virtual geometry, fixed
`gravityA=[0,0,-9.80665]`, ideal static compensation, 1 ms branch certification
and noiseless probability readout. They do **not** use the platform's time-varying
body gravity or translational acceleration. Consequently, the gyro branch models
the common angular input while retaining the validated reproduction's phase
approximation. This limitation is explicit; no undocumented translational phase
coupling is introduced.

Wang's equation-derived shot-noise convention is retained: sigma_q=1/(K*sqrt(N))
=6.20704e-4 m/s^2. Its published numeric value of 3.1e-4 is a documented
alternative, not silently inserted. Gaussian acceleration-equivalent noise is
generated before the sinusoidal mapping, exactly as in the validated project
implementation. Three-axis sensor alignment, co-location, negligible lever arms,
instantaneous specific-force samples and ideal quantum availability are new
integration assumptions. Finite interrogation dynamics, rotation-induced quantum
accelerometer phase terms and physical atom-count noise are not modeled.

The known-attitude navigation comparison isolates acceleration bias correction;
it does not test attitude estimation, gyro-driven mechanization, Earth geometry
or gravity errors. Remaining classical white noise, ambiguity mistakes, filter
transients and first-order gyro-model discrepancy remain in the reported errors.
Per-axis improvements are reported separately: a channel whose injected net
bias is already close to zero can have slightly larger RMSE after correction.
The platform-level criterion uses vector acceleration RMSE and final position
error, rather than requiring improvement on every axis of one noisy realization.
No 20 ms acquisition, joint attitude/velocity/position filter or full strapdown
navigation mechanization is implemented here.
