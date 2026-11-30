function generated = hybrid_generate(motion, cfg)
    %HYBRID_GENERATE Sensor generation only; retain latent data in separate fields.
    % Reading guide:
    %   Generates all four sensor types from the same platform truth.
    %   Accepts motion/cfg; returns observations, latent data and temporal mappings.
    %   Latent data remain separate; local seeds do not change the global random stream.

    z = cfg.zhang;

    % Build angular clocks: effective epoch and availability are distinct quantities.
    tFog = (0:1/z.fog.sampleRateHz:cfg.durationSec).';
    start = (0:1/z.caig.sampleRateHz:cfg.durationSec-1/z.caig.sampleRateHz).';
    effective = start+z.caig.Tsec;
    last = start+2*z.caig.Tsec;
    available = last+z.caig.readoutSec;
    shots = timetable(seconds(available),effective,start,last,available, ...
        'VariableNames',{'EffectiveSec','FirstPulseSec','LastPulseSec','AvailableSec'});

    % Select physical inputs on the common 1 ms grid, without extrapolation.
    fogTruth = hybrid_sample(motion,tFog);
    caigTruth = hybrid_sample(motion,effective);
    [generated.gyro.fog,generated.gyro.fogSimulation] = ...
        hybrid_fog(tFog,fogTruth.omegaA,z.fog,z.simulation);
    % Preserve the validated fixed-gravity CAIG fixture; no translation/tilt term
    % is inserted into its phase equations. This is a documented model boundary.
    [generated.gyro.probabilities,generated.gyro.latentCAIG] = ...
        hybrid_caig(shots,caigTruth.omegaA,z.caig);
    generated.mapping.fogTruthIndex = fogTruth.truthIndex;
    generated.mapping.caigTruthIndex = caigTruth.truthIndex;

    % Build linear clocks; the quantum offset must coincide with a classical sample.
    tClassical = (0:1/cfg.wang.classical.rateHz:cfg.durationSec).';
    tQuantum = (cfg.quantumOffsetSec:1/cfg.wang.quantum.rateHz:cfg.durationSec).';
    classicalTruth = hybrid_sample(motion,tClassical);
    quantumTruth = hybrid_sample(motion,tQuantum);
    quantumIndex = round(tQuantum*cfg.wang.classical.rateHz)+1;
    assert(all(abs(tClassical(quantumIndex)-tQuantum) < 1e-10));
    generated.mapping.classicalTruthIndex = classicalTruth.truthIndex;
    generated.mapping.quantumTruthIndex = quantumTruth.truthIndex;
    generated.quantumIndex = quantumIndex;

    % Each axis uses a local random stream; latent data are not part of the measurement interface.
    for axisIndex = 1:3
        stream = RandStream('mt19937ar','Seed',cfg.accelerometerSeeds(axisIndex));
        [axis.classical,axis.classicalLatent] = hybrid_classicalAccelerometer(tClassical, ...
            classicalTruth.specificForceA(:,axisIndex),cfg.wang.classical,stream);
        [axis.quantum,axis.quantumLatent] = hybrid_quantumAccelerometer(tQuantum, ...
            quantumTruth.specificForceA(:,axisIndex),cfg.wang.quantum,stream);
        generated.accelerometer(axisIndex) = axis;
    end
end
