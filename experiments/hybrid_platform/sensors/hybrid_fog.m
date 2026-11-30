function [measurement,simulation] = hybrid_fog(tSec, omegaA, model, injection)
    % Provenance: Inherited project finite mounting rotation and MATLAB FOG noise realization; Zhang-derived injections.
    % Source: experiments/zhang_2019/sensors/figrepro_fog.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    %HYBRID_FOG One exact A-to-F rotation, then bias/noise in F.

    % Mounting misalignment is applied once as a finite frame rotation.
    % Reading guide:
    %   Simulates a finite A-to-F mounting rotation, followed by F-frame bias and noise.
    %   Accepts times, omega_A, model and injections; returns measured timetable and diagnostics.
    %   imuSensor uses its own seeded noise stream; mounting rotation is not applied twice.

    phi = injection.misalignmentRad;
    S = [0 -phi(3) phi(2);phi(3) 0 -phi(1);-phi(2) phi(1) 0];
    C_F_from_A = expm(-S);  % V3 convention; orthogonal finite rotation.
    omegaF = omegaA * C_F_from_A.';

    % MATLAB adds the configured F-frame bias and seeded sensor noise.
    assert(exist('gyroparams', 'class') == 8 && exist('imuSensor', 'class') == 8, ...
        'hybrid:Toolbox', 'This project requires MATLAB gyroparams and imuSensor.');
    params = gyroparams('ConstantBias', injection.biasFRadPerSec, ...
        'NoiseDensity', repmat(model.noiseDensity, 1, 3), 'NoiseType', model.noiseType);
    imu = imuSensor('accel-gyro', 'SampleRate', model.sampleRateHz, 'Gyroscope', params, ...
        'RandomStream', 'mt19937ar with seed', 'Seed', model.seed);
    [~,measuredF] = imu(zeros(size(omegaF)), omegaF);

    % AxesMisalignment is left at its ideal default: frame rotation is already applied.
    measurement = timetable(seconds(tSec), measuredF, 'VariableNames', {'RateFRadPerSec'});

    % Simulation diagnostics stay outside the measured FOG timetable.
    simulation.omegaARadPerSec = omegaA;
    simulation.omegaFRadPerSec = omegaF;
    simulation.C_F_from_A = C_F_from_A;
    simulation.noiseFRadPerSec = measuredF - omegaF - injection.biasFRadPerSec;
    % Single-sided density-to-sample conversion also supplies synchronization R.
    simulation.sampleSigmaRadPerSec = model.noiseDensity * sqrt(model.sampleRateHz);
    simulation.backend = 'MATLAB gyroparams + imuSensor, single-sided';
end
