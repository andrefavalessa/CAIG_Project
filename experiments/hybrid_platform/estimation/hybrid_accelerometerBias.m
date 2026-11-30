function estimate = hybrid_accelerometerBias(classical, quantumResolved, quantumIndex, cfg)
    % Provenance: Wang-derived bias correction Eq. (3.5); inherited project two-state F/Q/R, prior and Joseph realization.
    % Source: experiments/wang_2023/estimation/wang_biasFilter.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_ACCELEROMETERBIAS Explicit project realization of Wang's bias error-state KF.
    % State [b_constant; b_GM], measurement z=a_c-a_q=[1 1]*x+noise.
    % F=diag(1,exp(-dt/tau)), Q=diag(0,sigma_GM^2*(1-exp(-2dt/tau))).
    % Wang cites Groves but does not publish these matrices or initialization.
    % Leitura guiada:
    %   Estima vies constante e Gauss-Markov de um acelerometro classico.
    %   Recebe classico, quantico resolvido, indices e parametros; devolve vies e forca corrigida.
    %   Atualiza nas epocas quanticas e propaga causalmente entre elas; nao remove todo ruido branco.

    t = classical.timeSec;
    x = cfg.filter.initialState;
    P = diag(cfg.filter.initialStdMps2.^2);
    H = [1 1];
    R = cfg.classical.noiseStdMps2^2 + hybrid_shotStd(cfg.quantum)^2;
    estimate.biasMps2 = zeros(size(t));
    estimate.biasVariance = zeros(size(t));
    estimate.stateAtQuantum = zeros(numel(quantumIndex), 2);
    estimate.covarianceAtQuantum = zeros(2, 2, numel(quantumIndex));
    estimate.innovation = zeros(numel(quantumIndex), 1);
    lastTime = t(1);

    % Atualize somente nas epocas quanticas; dt tambem contempla o primeiro disparo deslocado.
    for k = 1:numel(quantumIndex)
        idx = quantumIndex(k);
        dt = t(idx) - lastTime;
        rho = exp(-dt / cfg.classical.biasTimeConstantSec);
        F = diag([1 rho]);
        Q = diag([0 cfg.classical.randomBiasStdMps2^2 * (1 - rho^2)]);
        x = F * x;
        P = F * P * F.' + Q;

        % A diferenca cancela aproximadamente a forca comum e observa a soma dos dois vieses.
        z = classical.accelerationMps2(idx) - quantumResolved.accelerationMps2(k);
        innovation = z - H * x;
        K = (P * H.') / (H * P * H.' + R);
        x = x + K * innovation;
        J = eye(2) - K * H;
        P = J * P * J.' + K * R * K.';
        P = (P + P.') / 2;
        estimate.stateAtQuantum(k,:) = x.';
        estimate.covarianceAtQuantum(:,:,k) = P;
        estimate.innovation(k) = innovation;
        % Causal propagation to high-rate epochs until the next quantum update.
        if k < numel(quantumIndex)
            stop = quantumIndex(k + 1) - 1;
        else
            stop = numel(t);
        end
        segment = idx:stop;
        decay = exp(-(t(segment) - t(idx)) / cfg.classical.biasTimeConstantSec);
        estimate.biasMps2(segment) = x(1) + decay * x(2);
        estimate.biasVariance(segment) = P(1,1) + 2 * decay * P(1,2) + ...
            decay.^2 * P(2,2) + cfg.classical.randomBiasStdMps2^2 * (1 - decay.^2);
        lastTime = t(idx);
    end

    % A correcao subtrai vies estimado; o ruido branco classico permanece na saida.
    estimate.fusedAccelerationMps2 = classical.accelerationMps2 - estimate.biasMps2;
    estimate.measurementVariance = R;
end
