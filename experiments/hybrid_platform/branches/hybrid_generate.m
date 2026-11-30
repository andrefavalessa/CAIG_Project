function generated = hybrid_generate(motion, cfg)
    %HYBRID_GENERATE Sensor generation only; retain latent data in separate fields.
    % Leitura guiada:
    %   Gera observacoes dos quatro sensores a partir da mesma verdade.
    %   Recebe movimento/cfg; devolve medidas, dados latentes e mapeamentos temporais.
    %   Os dados latentes ficam separados; sementes locais nao alteram o gerador aleatorio global.

    z = cfg.zhang;

    % Monte relogios angulares: epoca efetiva e disponibilidade sao grandezas distintas.
    tFog = (0:1/z.fog.sampleRateHz:cfg.durationSec).';
    start = (0:1/z.caig.sampleRateHz:cfg.durationSec-1/z.caig.sampleRateHz).';
    effective = start+z.caig.Tsec;
    last = start+2*z.caig.Tsec;
    available = last+z.caig.readoutSec;
    shots = timetable(seconds(available),effective,start,last,available, ...
        'VariableNames',{'EffectiveSec','FirstPulseSec','LastPulseSec','AvailableSec'});

    % Selecione entradas fisicas na grade comum de 1 ms, sem extrapolar.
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

    % Monte relogios lineares; o deslocamento quantico precisa coincidir com uma amostra classica.
    tClassical = (0:1/cfg.wang.classical.rateHz:cfg.durationSec).';
    tQuantum = (cfg.quantumOffsetSec:1/cfg.wang.quantum.rateHz:cfg.durationSec).';
    classicalTruth = hybrid_sample(motion,tClassical);
    quantumTruth = hybrid_sample(motion,tQuantum);
    quantumIndex = round(tQuantum*cfg.wang.classical.rateHz)+1;
    assert(all(abs(tClassical(quantumIndex)-tQuantum) < 1e-10));
    generated.mapping.classicalTruthIndex = classicalTruth.truthIndex;
    generated.mapping.quantumTruthIndex = quantumTruth.truthIndex;
    generated.quantumIndex = quantumIndex;

    % Cada eixo usa um fluxo aleatorio local; latentes nao integram a interface medida.
    for axisIndex = 1:3
        stream = RandStream('mt19937ar','Seed',cfg.accelerometerSeeds(axisIndex));
        [axis.classical,axis.classicalLatent] = hybrid_classicalAccelerometer(tClassical, ...
            classicalTruth.specificForceA(:,axisIndex),cfg.wang.classical,stream);
        [axis.quantum,axis.quantumLatent] = hybrid_quantumAccelerometer(tQuantum, ...
            quantumTruth.specificForceA(:,axisIndex),cfg.wang.quantum,stream);
        generated.accelerometer(axisIndex) = axis;
    end
end
