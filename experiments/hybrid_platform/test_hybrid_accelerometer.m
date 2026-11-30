function report = test_hybrid_accelerometer
    %TEST_HYBRID_ACCELEROMETER Local algebra, statistics and failure checks.
    % Provenance: inherited project tests from wang_2023/test_wang_experiment.m.
    % Wang-derived inverse equations and bias correction are tested independently.
    % New hybrid-platform adaptation: use the actual common motion and offset clock
    % in place of the standalone Gaussian-motion simulator. No external tests run.
    % Leitura guiada:
    %   Testa algebra de franjas, estatisticas, posterior Kalman e rejeicao de entradas.
    %   Nao recebe argumentos; usa fixtures locais e devolve report.
    %   Inclui falha intencional de franja para garantir que a verdade nao repare escolhas erradas.

    root = fileparts(mfilename('fullpath'));
    priorPath = path;
    guard = onCleanup(@() path(priorPath));
    hybrid_paths(root);
    cfg = hybrid_config;
    cfg.durationSec = 20;
    cfg.zhang.durationSec = cfg.durationSec;
    cfg.wang.durationSec = cfg.durationSec;
    globalBefore = rng;
    motion = hybrid_motion(cfg);
    a = hybrid_generate(motion,cfg);
    b = hybrid_generate(motion,cfg);
    assert(isequaln(a,b) && isequal(rng,globalBefore));
    report.reproducibilityAndGlobalRng = true;
    settings = hybrid_accelSettings(cfg.wang);
    for axisIndex = 1:3
        axis = a.accelerometer(axisIndex);
        processed = hybrid_processAccel(axis.classical,axis.quantum,a.quantumIndex,settings);
        probe.cfg = cfg.wang;
        probe.truth.timeSec = axis.classical.timeSec;
        probe.truth.accelerationMps2 = motion.specificForceA(a.mapping.classicalTruthIndex,axisIndex);
        probe.truth.navigation = hybrid_integrate(probe.truth.timeSec, ...
            probe.truth.accelerationMps2,cfg.wang.initial);
        probe.classical = axis.classical;
        probe.classicalLatent = axis.classicalLatent;
        probe.quantum = axis.quantum;
        probe.quantumLatent = axis.quantumLatent;
        probe.quantumIndex = a.quantumIndex;
        probe.resolved = processed.resolved;
        probe.estimate = processed.estimate;
        probe.navigation.classical = hybrid_integrate(probe.truth.timeSec, ...
            axis.classical.accelerationMps2,cfg.wang.initial);
        probe.navigation.fusion = hybrid_integrate(probe.truth.timeSec, ...
            processed.estimate.fusedAccelerationMps2,cfg.wang.initial);
        report.stageValidation(axisIndex) = hybrid_validateAccel(probe);
    end
    report.sensorStatistics = hybrid_sensorStatistics(cfg.wang);

    % Construct known phases independently of the implementation under test.
    integers = [-20;0;17;-13;2;19];
    signs = [1;1;1;-1;-1;-1];
    phase = .35+2*pi*integers;
    negative = signs == -1;
    phase(negative) = (2*integers(negative)+1)*pi-.35;
    truth = phase/cfg.wang.quantum.scale;
    q.signal = cfg.wang.quantum.atomCount*sin(phase);
    q.timeSec = (0:5).';
    resolved = hybrid_resolveAcceleration(truth,q,cfg.wang.quantum, ...
        settings.classical,settings.resolution);
    assert(max(abs(resolved.accelerationMps2-truth)) < 1e-12);
    assert(isequal(resolved.sign,signs) && isequal(resolved.integer,integers));
    report.knownBranchesAndIntegers = true;
    period = 2*pi/cfg.wang.quantum.scale;
    wrong = hybrid_resolveAcceleration(truth+period,q,cfg.wang.quantum, ...
        settings.classical,settings.resolution);
    assert(max(abs(wrong.accelerationMps2-truth-period)) < 1e-12);
    report.largeClassicalErrorIsNotOracleRepaired = true;

    % Independent scalar total-bias posterior, including covariance.
    c.timeSec = [0;1];
    c.accelerationMps2 = [.002;.002];
    resolved.accelerationMps2 = 0;
    e = hybrid_accelerometerBias(c,resolved,1,settings);
    priorVariance = sum(settings.filter.initialStdMps2.^2);
    R = settings.classical.noiseStdMps2^2+hybrid_shotStd(settings.quantum)^2;
    expectedMean = priorVariance/(priorVariance+R)*.002;
    expectedVariance = priorVariance*R/(priorVariance+R);
    assert(abs(e.biasMps2(1)-expectedMean) < 1e-15);
    assert(abs(e.biasVariance(1)-expectedVariance) < 1e-18);
    report.scalarKalmanPosterior = true;

    bad = settings.quantum;
    bad.phi0Rad = .1;
    report.nonzeroPhaseRejected = rejects( ...
        @() hybrid_accelerationCandidates(0,1,0,bad),'hybrid:PhaseConvention');
    report.invalidSignalRejected = rejects( ...
        @() hybrid_accelerationCandidates(2*bad.atomCount,1,0,settings.quantum), ...
        'hybrid:SignalRange');
    assert(report.nonzeroPhaseRejected && report.invalidSignalRejected);
    assert(isequal(rng,globalBefore));
    report.allChecksPassed = true;
end

function yes = rejects(f,identifier)
    yes = false;
    try
        f();
    catch issue
        if strcmp(issue.identifier,identifier), yes = true; else, rethrow(issue); end
    end
end
