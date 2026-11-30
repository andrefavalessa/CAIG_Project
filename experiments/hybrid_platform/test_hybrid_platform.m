function report = test_hybrid_platform
    %TEST_HYBRID_PLATFORM Independent frame, clock, ownership and failure tests.
    % Leitura guiada:
    %   Executa testes locais de movimento, interfaces, reproducibilidade e causalidade.
    %   Nao recebe argumentos; devolve report e falha por assert quando uma propriedade quebra.
    %   Inclui intervencoes na translacao/rotacao e chama somente testes locais de acelerometros.

    root = fileparts(mfilename('fullpath'));
    priorPath = path;
    guard = onCleanup(@() path(priorPath));
    hybrid_paths(root);
    beforeConfig = path;
    cfg = hybrid_config;
    assert(isequal(path,beforeConfig));
    cfg.durationSec = 2;
    cfg.zhang.durationSec = cfg.durationSec;
    cfg.wang.durationSec = cfg.durationSec;
    globalBefore = rng;
    motion = hybrid_motion(cfg);
    report.motion = hybrid_motionChecks(motion,cfg);
    generation = hybrid_generate(motion,cfg);
    repeat = hybrid_generate(motion,cfg);
    assert(isequaln(generation,repeat) && isequal(rng,globalBefore));
    report.reproducibilityAndGlobalRng = true;

    % Translation intervention: changes acceleration physics, never gyro input.
    perturbed = cfg;
    perturbed.platform.accelerationOffsetN = cfg.platform.accelerationOffsetN+[.2 -.3 .1];
    otherMotion = hybrid_motion(perturbed);
    other = hybrid_generate(otherMotion,perturbed);
    assert(isequaln(generation.gyro,other.gyro));
    assert(~isequal(generation.accelerometer(1).classical,other.accelerometer(1).classical));
    report.translationChangesAccelerometersOnly = true;

    rotated = cfg;
    rotated.zhang.simulation.swayAmplitudeRad(1) = cfg.zhang.simulation.swayAmplitudeRad(1)/2;
    rotatedMotion = hybrid_motion(rotated);
    rotatedSensors = hybrid_generate(rotatedMotion,rotated);
    assert(~isequal(generation.gyro.fogSimulation.omegaARadPerSec, ...
        rotatedSensors.gyro.fogSimulation.omegaARadPerSec));
    assert(~isequal(generation.accelerometer(2).quantumLatent.trueAccelerationMps2, ...
        rotatedSensors.accelerometer(2).quantumLatent.trueAccelerationMps2));
    report.rotationChangesAngularInputAndGravityProjection = true;

    % An independent known yaw rotation checks transpose/sign conventions.
    f = hybrid_specificForce([2 0 0],[0 0 pi/2],cfg.platform.gravityN);
    assert(norm(f-[0 -2 9.80665]) < 1e-12);
    report.yawAndGravitySign = true;
    report.offGridRejected = rejects(@() hybrid_sample(motion,.0005),'hybrid:OffGrid');
    report.extrapolationRejected = rejects(@() hybrid_sample(motion,3),'hybrid:Extrapolation');
    assert(report.offGridRejected && report.extrapolationRejected);

    settings = hybrid_accelSettings(cfg.wang);
    settings.filter.initialState = [.001;-.0005];
    c.timeSec = (0:1/cfg.wang.classical.rateHz:2).';
    c.accelerationMps2 = .004*ones(size(c.timeSec));
    q.timeSec = [cfg.quantumOffsetSec;1+cfg.quantumOffsetSec];
    q.signal = zeros(2,1);
    qIndex = round(q.timeSec*cfg.wang.classical.rateHz)+1;
    processed = hybrid_processAccel(c,q,qIndex,settings);
    prefix = 1:qIndex(1)-1;
    rho = exp(-c.timeSec(prefix)/cfg.wang.classical.biasTimeConstantSec);
    expectedPrior = .001-.0005*rho;
    assert(max(abs(processed.estimate.biasMps2(prefix)-expectedPrior)) < 1e-15);
    assert(all(processed.estimate.biasVariance(prefix) > 0));
    report.offsetClockUsesPriorOnly = true;
    futureC = c;
    futureC.accelerationMps2(qIndex(2):end) = 1e3;
    futureQ = q;
    futureQ.signal(2) = .8*cfg.wang.quantum.atomCount;
    altered = hybrid_processAccel(futureC,futureQ,qIndex,settings);
    assert(isequal(processed.estimate.biasMps2(1:qIndex(2)-1), ...
        altered.estimate.biasMps2(1:qIndex(2)-1)));
    report.offsetClockCausality = true;

    % Measurement-only weak-excitation fixture checks Zhang's expected rank 3.
    gyro = hybrid_processGyro(generation.gyro.fog,generation.gyro.probabilities, ...
        generation.gyro.fogSimulation.sampleSigmaRadPerSec,cfg.zhang.inverse,cfg.zhang.filter);
    weak = gyro.synchronized;
    weak.RateARadPerSec(:) = 0;
    weak.RateFRadPerSec(:) = 0;
    weakEstimate = hybrid_gyroCalibration(weak,cfg.zhang.filter);
    assert(weakEstimate.sensitivityRank == 3);
    assert(isequal(weakEstimate.covariance(1:3,1:3,end),diag(cfg.zhang.filter.priorStd(1:3).^2)));
    report.weakExcitationRank = weakEstimate.sensitivityRank;
    report.estimatorHasNoTrueConstantBiasField = ~isfield(settings.classical,'constantBiasMps2');
    assert(report.estimatorHasNoTrueConstantBiasField);
    report.accelerometerUnitSuite = test_hybrid_accelerometer;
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
