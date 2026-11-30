# Common-platform provenance

The experiment contains local, hybrid-named implementations of the required
standalone functionality. The source-to-local function mapping and adaptations
are listed in [SELF_CONTAINED.md](SELF_CONTAINED.md); every adapted source file
also records its original path and scientific classification in its header.
Original function names below identify provenance, never runtime dependencies. Primary
scientific sources remain Zhang et al. (2019), DOI 10.3390/s19020222, and Wang
et al. (2023), DOI 10.1017/S0373463322000637. The original experiment traceability
documents remain authoritative for their equations and adopted sensor parameters.

| Component or parameter | Classification | Source / integration interpretation |
|---|---|---|
| 3-2-1 Euler/body-rate mapping | Zhang-derived model, reused implementation | `figrepro_motion`, unchanged |
| Sway amplitudes [0.5,0.2,0.3] deg, periods [20,30,30] s | Zhang-derived | Original level-2 motion configuration |
| Dual-loop phases, P1/P2, probability inverse | Zhang-derived equations with reused project assumptions | `figrepro_caig`, `figrepro_reconstruct`; original traceability applies |
| Six-state H=[skew(omega_A_rec),I], Joseph update | Zhang-derived estimator, reused implementation | `figrepro_zhang` |
| FOG finite mounting rotation, white noise, fixed bias | Reused project assumptions | `figrepro_fog`; [1,2,3] deg rotation-vector injection, 0.1 deg/h bias per F axis |
| FOG ARW 0.002 deg/sqrt(hour), seed 5606 | Reused project assumptions | Original adopted EMCORE parameter and deterministic realization |
| FOG rate 100 Hz; CAIG rate 5 Hz | Zhang-derived simulation cadences | Existing project configuration; not hardware capability claims |
| Gyro atomic speed 2.79 m/s; wavelength 780.241209686 nm | Reused project assumptions | Adopted Tackmann/Steck parameters in Zhang experiment |
| CAIG T=1 ms; readout=8 ms | Reused project assumptions | Existing low-T branch test; effective/availability conventions unchanged |
| CAIG fixed A gravity, static compensation, ideal detection | Reused project assumptions | Preserved original virtual-triad fixture; no translation/tilt phase coupling |
| Classical force model a+b+w | Wang-derived equation | `wang_classical`, Eq. (3.6)-(3.7) |
| Classical rate 200 Hz; quantum rate 1 Hz | Wang-derived | Sections 3-4 |
| Constant bias +1e-3 m/s^2; stationary GM std 1e-3 m/s^2; tau=2000 s | Wang-derived parameters with reused stationary initialization | Existing Wang configuration and generator |
| Classical noise std 1.4e-3 m/s^2 | Wang-derived | Eq. (3.7); per-sample noise |
| Quantum lambda=780 nm, k_eff=4*pi/lambda, T=1 ms, N=10000, phi0=0 | Wang-derived | Existing Wang configuration and Eq. (2.1)-(2.2) |
| sigma_q=1/(k_eff*T^2*sqrt(N)) | Wang-derived equation | Formula default 6.20704e-4; reported 3.1e-4 discrepancy retained |
| Acceleration-equivalent Gaussian noise before sine | Reused project assumption | Existing `wang_quantum`; not atom-count noise |
| Both sine branches and integer families | Wang-derived | Eq. (3.1), phi0=0; existing inverse conventions preserved |
| Rounded integer estimates; ML nearest-classical selection | Wang-derived procedure | Eqs. (3.3)-(3.4), `wang_resolve` |
| Candidate radius +/-1, common Gaussian likelihood variance | Reused project assumptions | Existing Wang resolver |
| KF state [constant bias; GM bias], F/Q/R, zero prior mean, 1e-3 prior std | Reused project assumptions | Existing Wang filter realization; matrices are not published by Wang |
| Fusion fClassical-biasEstimate | Wang-derived equation | Eq. (3.5), `wang_biasFilter` |
| Three aligned, independent scalar Wang channels | New common-platform assumption | Replicate existing 1D pipeline per A axis; no coupled 3D filter |
| Independent accelerometer seeds 20231002,20231103,20231204 | New common-platform assumption | Base Wang seed plus [101,202,303] |
| Fixed local ENU N, body forward-left-up A | New common-platform assumption | Explicit right-handed 3-2-1 rotation convention |
| Gravity magnitude 9.80665 m/s^2 | Reused project assumption | Existing gyro fixture magnitude |
| Constant gravity vector N=[0,0,-g], rotated for accelerometer force | New common-platform assumption | Local Newtonian relation f_A=C_AN*(a_N-g_N) |
| Earth/transport rotation omitted | Reused project assumption in new reference frame | Matches isolated Zhang sway; no Earth-fixed navigation claim |
| Analytical sinusoidal translational trajectory and its parameters | New common-platform assumption | `hybrid_motion`; no attribution to either paper |
| Zero initial position/velocity | Wang-derived scenario choice | Applied in new N frame |
| Duration 600 s | Reused project assumption | Zhang test duration, replacing Wang's 1000 s for this shared run |
| Platform truth rate 1000 Hz | New common-platform assumption | All required sensor epochs lie on 1 ms grid |
| Exact grid selection, off-grid rejection | New common-platform assumption | No truth interpolation error; unsupported clocks rejected |
| FOG effective-time interpolation and causal support checks | Reused project synchronization | `figrepro_synchronize`, including squared-weight noise propagation |
| Quantum epoch offset 25 ms, immediate availability | New common-platform assumption | On classical grid; no physical atom-cycle latency claim |
| Prior-only prefix before first quantum update | New common-platform adapter | Existing constant/GM prior propagated analytically; old filter unchanged |
| Navigation uses known simulated attitude and gravity | New common-platform assumption | Explicit aid, not gyro-derived attitude or autonomous INS |
| Componentwise cumulative trapezoidal integration | Reused project numerical method | `wang_integrate`, same method for both solutions and ideal benchmark |
| Sensors co-located, zero lever arms and cross-axis coupling | New common-platform assumption | No rotational lever-arm acceleration or misaligned accelerometer triads |

See [README.md](README.md) for frames, derivation, timing and limitations, and
[VALIDATION.md](VALIDATION.md) for actual numerical behavior and regressions.
