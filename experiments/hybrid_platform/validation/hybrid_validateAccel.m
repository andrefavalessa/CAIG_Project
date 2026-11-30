function v = hybrid_validateAccel(r)
    % Provenance: Inherited project stage A-H checks of Wang-derived sensor/reconstruction equations and filter causality.
    % Source: experiments/wang_2023/validation/wang_validate.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_VALIDATEACCEL Stages A-H, analytic checks and explicit failure diagnostics.
    % Leitura guiada:
    %   Executa verificacoes A-H da cadeia linear em um canal.
    %   Recebe resultado escalar e verdade para avaliacao; devolve testes e metricas.
    %   Integrais auxiliares de forca corporal sao testes de software, nao navegacao fisica em ENU.

    cfg = r.cfg;
    t = r.truth.timeSec;
    idx = r.quantumIndex;
    zero.velocityMps = 0;
    zero.positionM = 0;
    testTime = (0:.01:10).';
    constant = hybrid_integrate(testTime, 2 * ones(size(testTime)), zero);
    assert(max(abs(constant.velocityMps - 2 * testTime)) < 1e-12);
    assert(max(abs(constant.positionM - testTime.^2)) < 1e-11);
    linear = hybrid_integrate(testTime, 3 * testTime, zero);
    assert(max(abs(linear.velocityMps - 1.5 * testTime.^2)) < 1e-11);
    % Double trapezoidal integration of a ramp has the known dt^2*t/4 error.
    assert(max(abs(linear.positionM - .5 * testTime.^3 - .01^2 * testTime / 4)) < 1e-10);
    assert(r.truth.navigation.velocityMps(1) == 0 && r.truth.navigation.positionM(1) == 0);
    v.stageA = 'PASS: common trapezoidal integration and analytic constant/ramp checks';
    residual = r.classical.accelerationMps2 - r.truth.accelerationMps2 - ...
        r.classicalLatent.biasMps2 - r.classicalLatent.noiseMps2;
    v.classicalDecompositionMaxError = max(abs(residual));
    assert(v.classicalDecompositionMaxError < 1e-12);
    v.classicalNoiseEmpiricalStdMps2 = std(r.classicalLatent.noiseMps2);
    assert(abs(v.classicalNoiseEmpiricalStdMps2 / cfg.classical.noiseStdMps2 - 1) < ...
        6 / sqrt(2 * numel(t)));
    v.stageB = 'PASS: only declared bias and noise in classical error';
    assert(isequal(r.quantumLatent.truePhaseRad, cfg.quantum.scale * r.truth.accelerationMps2(idx)));
    assert(isequal(r.quantumLatent.idealSignal, ...
        cfg.quantum.atomCount * sin(r.quantumLatent.truePhaseRad)));
    assert(isequal(r.quantum.signal, cfg.quantum.atomCount * sin(r.quantumLatent.noisyPhaseRad)));
    v.stageC = 'PASS: ideal equation and documented forward shot-noise realization';
    signal = .45 * cfg.quantum.atomCount;
    integers = [-2:2 -2:2];
    signs = [ones(1,5), -ones(1,5)];
    candidates = hybrid_accelerationCandidates(repmat(signal, 1,10), signs, integers, cfg.quantum);
    v.ambiguity.signalNormalized = .45;
    v.ambiguity.candidateAccelerationMps2 = candidates;
    v.ambiguity.sign = signs;
    v.ambiguity.integer = integers;
    v.ambiguity.forwardResidual = max(abs(sin(cfg.quantum.scale * candidates) - .45));
    assert(numel(unique(candidates)) == 10 && v.ambiguity.forwardResidual < 1e-13);
    v.stageD = 'PASS: ten distinct accelerations yield the same signal';
    testAcceleration = linspace(-1000,1000,10001).';
    q.timeSec = (0:numel(testAcceleration)-1).';
    q.signal = cfg.quantum.atomCount * sin(cfg.quantum.scale * testAcceleration);
    noiseless = hybrid_resolveAcceleration(testAcceleration, q, cfg.quantum, cfg.classical, cfg.resolution);
    v.noiselessWideRangeMaxErrorMps2 = max(abs(noiseless.accelerationMps2 - testAcceleration));
    assert(v.noiselessWideRangeMaxErrorMps2 < 1e-8);
    recomputed = hybrid_resolveAcceleration(r.classical.accelerationMps2(idx), r.quantum, ...
        cfg.quantum, cfg.classical, cfg.resolution);
    assert(isequaln(recomputed, r.resolved));
    v.stageE = 'PASS: noiseless wide-range ML; noisy errors reported without repair';
    cut = min(20, numel(idx)-1);
    alteredClassical = r.classical;
    alteredClassical.accelerationMps2(idx(cut+1):end) = 1e6;
    alteredResolved = r.resolved;
    alteredResolved.accelerationMps2(cut+1:end) = -1e6;
    prefix = hybrid_accelerometerBias(alteredClassical, alteredResolved, idx, cfg);
    v.causalPrefixMaxBiasDifference = max(abs(prefix.biasMps2(1:idx(cut+1)-1) - ...
        r.estimate.biasMps2(1:idx(cut+1)-1)));
    assert(v.causalPrefixMaxBiasDifference == 0);
    v.minimumCovarianceEigenvalue = inf;
    for k = 1:numel(idx)
        P = r.estimate.covarianceAtQuantum(:,:,k);
        assert(norm(P-P.', 'fro') < 1e-15);
        v.minimumCovarianceEigenvalue = min(v.minimumCovarianceEigenvalue, min(eig(P)));
    end
    assert(v.minimumCovarianceEigenvalue >= -1e-18 && all(r.estimate.biasVariance >= 0));
    v.stageF = 'PASS: causal bias filter and symmetric positive covariance; bias error reported';
    assert(isequal(r.estimate.fusedAccelerationMps2, ...
        r.classical.accelerationMps2 - r.estimate.biasMps2));
    v.stageG = 'PASS: Eq. (3.5) available at all classical epochs';
    assert(isequal(r.navigation.classical, hybrid_integrate(t, r.classical.accelerationMps2, cfg.initial)));
    assert(isequal(r.navigation.fusion, hybrid_integrate(t, r.estimate.fusedAccelerationMps2, cfg.initial)));
    v.stageH = 'PASS: same integration rule for all solutions; navigation errors reported';
    v.metrics = hybrid_accelMetrics(r);
    v.allChecksPassed = true;
end
