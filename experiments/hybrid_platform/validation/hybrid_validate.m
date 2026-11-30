function v = hybrid_validate(r)
    %HYBRID_VALIDATE Truth is used here only after both measurement-only estimators.
    % Leitura guiada:
    %   Avalia fisica, interfaces, causalidade e erros apos a estimacao.
    %   Recebe result incluindo verdade; devolve relatorio com verificacoes e metricas.
    %   A verdade e permitida nesta avaliacao, mas nao deve retornar aos estimadores operacionais.

    cfg = r.cfg;
    v.motion = hybrid_motionChecks(r.motion,cfg);
    v.gyro = hybrid_validateGyro(cfg.zhang,r.gyro.fog,r.gyro.fogSimulation, ...
        r.gyro.probabilities,r.gyro.latentCAIG,r.gyro.caig,r.gyro.synchronized,r.gyro.estimate);
    assert(isequal(r.gyro.fogSimulation.omegaARadPerSec,r.motion.omegaA(r.mapping.fogTruthIndex,:)));
    assert(isequal(r.gyro.latentCAIG.omegaARadPerSec,r.motion.omegaA(r.mapping.caigTruthIndex,:)));
    assert(r.gyro.estimate.sensitivityRank == 6);
    assert(isequal(sort(fieldnames(r.estimatorSettings.accelerometer.classical)), ...
        sort({'noiseStdMps2';'randomBiasStdMps2';'biasTimeConstantSec'})));
    assert(~isfield(r.estimatorSettings.accelerometer,'simulation'));
    assert(isequal(r.gyro.fog.Properties.VariableNames,{'RateFRadPerSec'}));
    settings = r.estimatorSettings.accelerometer;
    for axisIndex = 1:3
        axis = r.accelerometer(axisIndex);
        assert(isequal(fieldnames(axis.classical),{'timeSec';'accelerationMps2'}));
        assert(isequal(fieldnames(axis.quantum),{'timeSec';'signal'}));
        truth = r.motion.specificForceA(r.mapping.classicalTruthIndex,axisIndex);
        assert(max(abs(axis.classical.accelerationMps2-truth-axis.classicalLatent.biasMps2- ...
            axis.classicalLatent.noiseMps2)) < 1e-12);
        assert(isequal(axis.quantumLatent.trueAccelerationMps2, ...
            r.motion.specificForceA(r.mapping.quantumTruthIndex,axisIndex)));
        % Run the local Wang-derived stage suite on each scalar force channel. Its scalar
        % integrals are AUXILIARY TESTS, not physical navigation in the rotating A frame.
        probe.cfg = cfg.wang;
        probe.truth.timeSec = axis.classical.timeSec;
        probe.truth.accelerationMps2 = truth;
        probe.truth.navigation = hybrid_integrate(probe.truth.timeSec,truth,cfg.wang.initial);
        probe.classical = axis.classical;
        probe.classicalLatent = axis.classicalLatent;
        probe.quantum = axis.quantum;
        probe.quantumLatent = axis.quantumLatent;
        probe.quantumIndex = r.quantumIndex;
        probe.resolved = axis.resolved;
        probe.estimate = axis.estimate;
        probe.navigation.classical = hybrid_integrate(probe.truth.timeSec,axis.classical.accelerationMps2,cfg.wang.initial);
        probe.navigation.fusion = hybrid_integrate(probe.truth.timeSec,axis.estimate.fusedAccelerationMps2,cfg.wang.initial);
        audit = hybrid_validateAccel(probe);
        % Exclude auxiliary body-force integrals from the physical navigation report.
        audit.metrics = rmfield(audit.metrics,{'velocityRmseMps','positionRmseM', ...
            'finalVelocityErrorMps','finalPositionErrorM'});
        v.accelerometer(axisIndex) = audit;
        prefix = 1:r.quantumIndex(1)-1;
        assert(all(axis.estimate.biasVariance(prefix) > 0));
        assert(all(axis.estimate.biasMps2(prefix) == 0)); % Current declared zero prior.
        again = hybrid_processAccel(axis.classical,axis.quantum,r.quantumIndex,settings);
        assert(isequaln(again.resolved,axis.resolved) && isequaln(again.estimate,axis.estimate));
    end
    v.estimatorInputsMeasurementOnly = true;
    v.sensorInputsMatchCommonMotion = true;
    v.quantumOffsetSec = cfg.quantumOffsetSec;
    v.caigEffectiveOffsetSec = cfg.zhang.caig.Tsec;
    v.caigAvailableOffsetSec = 2*cfg.zhang.caig.Tsec+cfg.zhang.caig.readoutSec;
    v.maximumInterpolationSupportPastAvailabilitySec = ...
        max(r.gyro.synchronized.LastSupportSec-r.gyro.synchronized.AvailableSec);
    assert(v.maximumInterpolationSupportPastAvailabilitySec < 1e-10);
    index = r.mapping.classicalTruthIndex;

    % Alinhe a referencia verdadeira as mesmas epocas das solucoes de navegacao.
    truthV = r.motion.velocityN(index,:);
    truthP = r.motion.positionN(index,:);
    for name = {'classical','fusion','idealSpecificForceBenchmark'}
        key = name{1};
        dv = r.navigation.(key).velocityN-truthV;

        % Erro vetorial de posicao = estimativa menos verdade em ENU; a norma final nao e RMSE temporal.
        dp = r.navigation.(key).positionN-truthP;
        v.navigation.(key).velocityRmseMps = sqrt(mean(dv.^2));
        v.navigation.(key).positionRmseM = sqrt(mean(dp.^2));
        v.navigation.(key).finalVelocityErrorN = dv(end,:);
        v.navigation.(key).finalPositionErrorN = dp(end,:);
        v.navigation.(key).finalPositionErrorNormM = norm(dp(end,:));
    end
    v.accelerationRmseMps2.classical = ...
        sqrt(mean((r.linear.specificForceClassicalA-r.linear.specificForceTruthA).^2));
    v.accelerationRmseMps2.fusion = ...
        sqrt(mean((r.linear.specificForceFusionA-r.linear.specificForceTruthA).^2));
    v.accelerationImprovedByAxis = v.accelerationRmseMps2.fusion < v.accelerationRmseMps2.classical;
    v.aggregateAccelerationRmseMps2.classical = norm(v.accelerationRmseMps2.classical);
    v.aggregateAccelerationRmseMps2.fusion = norm(v.accelerationRmseMps2.fusion);
    v.aggregateAccelerationImproved = v.aggregateAccelerationRmseMps2.fusion < ...
        v.aggregateAccelerationRmseMps2.classical;
    v.finalPositionImproved = v.navigation.fusion.finalPositionErrorNormM < ...
        v.navigation.classical.finalPositionErrorNormM;
    % A nearly zero injected bias on one axis can make its noisy correction worse.
    % Evaluate the platform vector norm; retain every per-axis outcome explicitly.
    assert(v.aggregateAccelerationImproved && v.finalPositionImproved);
    v.allChecksPassed = true;
end
