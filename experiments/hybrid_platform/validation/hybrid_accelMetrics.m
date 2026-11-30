function m = hybrid_accelMetrics(r)
    % Provenance: Inherited project truth-only RMSE and noisy-phase oracle diagnostics; no estimator feedback.
    % Source: experiments/wang_2023/validation/wang_metrics.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_ACCELMETRICS Truth-assisted evaluation only; never fed back to reconstruction.
    % Leitura guiada:
    %   Quantifica erro de forca, vies e escolhas de ambiguidade.
    %   Recebe resultado escalar com verdade; devolve RMSE e contagens de erros.
    %   O oraculo da fase ruidosa serve apenas para contar erros; nao corrige decisoes do resolvedor.

    idx = r.quantumIndex;
    t = r.truth.timeSec;
    a = r.truth.accelerationMps2;
    rmse = @(x) sqrt(mean(x.^2));
    m.accelerationRmseMps2.classical = rmse(r.classical.accelerationMps2 - a);
    m.accelerationRmseMps2.quantumResolved = rmse(r.resolved.accelerationMps2 - a(idx));
    m.accelerationRmseMps2.quantumPrincipal = rmse(r.resolved.principalAccelerationMps2 - a(idx));
    m.accelerationRmseMps2.fusion = rmse(r.estimate.fusedAccelerationMps2 - a);
    m.biasRmseMps2 = rmse(r.estimate.biasMps2 - r.classicalLatent.biasMps2);
    late = t >= t(end) / 2;
    m.lateBiasRmseMps2 = rmse(r.estimate.biasMps2(late) - r.classicalLatent.biasMps2(late));
    for name = {'classical', 'fusion'}
        key = name{1};
        dv = r.navigation.(key).velocityMps - r.truth.navigation.velocityMps;
        dp = r.navigation.(key).positionM - r.truth.navigation.positionM;
        m.velocityRmseMps.(key) = rmse(dv);
        m.positionRmseM.(key) = rmse(dp);
        m.finalVelocityErrorMps.(key) = dv(end);
        m.finalPositionErrorM.(key) = dp(end);
    end
    % ORACLE labels of the noisy forward phase, only to count ML decisions.
    phase = r.quantumLatent.noisyPhaseRad;
    alpha = asin(r.quantum.signal / r.cfg.quantum.atomCount);
    oracleSign = ones(size(phase));
    oracleSign(cos(phase) < 0) = -1;
    oracleN = round((phase - alpha) / (2 * pi));
    negative = oracleSign == -1;
    oracleN(negative) = round((phase(negative) + alpha(negative) - pi) / (2 * pi));
    wrongSign = r.resolved.sign ~= oracleSign;
    wrongInteger = r.resolved.integer ~= oracleN;
    m.quantumShots = numel(phase);
    m.signErrors = nnz(wrongSign);
    m.integerErrors = nnz(wrongInteger);
    m.branchPairErrors = nnz(wrongSign | wrongInteger);
    m.branchPairErrorFraction = m.branchPairErrors / m.quantumShots;
    m.maxResolvedToNoisyTruthErrorMps2 = ...
        max(abs(r.resolved.accelerationMps2 - r.quantumLatent.noisyAccelerationMps2));
    m.shotNoiseStdMps2 = hybrid_shotStd(r.cfg.quantum);
    m.minimumLikelihoodMargin = min(r.resolved.logLikelihoodMargin);
end
