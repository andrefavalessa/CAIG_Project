function resolved = hybrid_resolveAcceleration(classicalAtEpoch, quantum, p, classical, options)
    % Provenance: Wang-derived Eqs. (3.3)-(3.4); inherited project equal-prior Gaussian likelihood and integer radius.
    % Source: experiments/wang_2023/reconstruction/wang_resolve.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_RESOLVEACCELERATION Eqs. (3.3)-(3.4), observations only: no latent/truth arguments.
    % Leitura guiada:
    %   Escolhe sinal e inteiro da medida quantica usando a referencia classica.
    %   Recebe observacoes coincidentes e parametros; devolve forca resolvida e diagnosticos ML.
    %   A escolha usa apenas medidas; rotulos verdadeiros de franja aparecem somente na validacao.

    assert(isequal(size(classicalAtEpoch), size(quantum.signal)));
    assert(p.phi0Rad == 0 && options.integerRadius >= 0 && ...
        options.integerRadius == round(options.integerRadius));

    % Inversao principal do seno: ainda existem duas familias e infinitos inteiros.
    alpha = asin(quantum.signal / p.atomCount);
    roughPlus = round((p.scale * classicalAtEpoch - alpha) / (2 * pi));
    roughMinus = round((p.scale * classicalAtEpoch + alpha) / (2 * pi) - 0.5);

    % Busque na vizinhanca declarada de cada inteiro aproximado; nao use o rotulo verdadeiro.
    offsets = -options.integerRadius:options.integerRadius;
    integer = [roughPlus + offsets, roughMinus + offsets];
    signBranch = repmat([ones(size(offsets)), -ones(size(offsets))], size(alpha, 1), 1);
    signal = repmat(quantum.signal, 1, size(integer, 2));
    candidate = hybrid_accelerationCandidates(signal, signBranch, integer, p);
    % PROJECT Gaussian likelihood with equal branch priors. Maximizing it selects
    % the nearest classical observation, as Wang specifies; bias is not subtracted.
    variance = classical.noiseStdMps2^2 + hybrid_shotStd(p)^2;
    logLikelihood = -(candidate - classicalAtEpoch).^2 / (2 * variance);

    % Com variancia comum, maximizar a verossimilhanca seleciona o candidato mais proximo do classico.
    [best, column] = max(logLikelihood, [], 2);
    selected = sub2ind(size(candidate), (1:size(candidate, 1)).', column);
    resolved.accelerationMps2 = candidate(selected);
    resolved.sign = signBranch(selected);
    resolved.integer = integer(selected);
    resolved.timeSec = quantum.timeSec;
    resolved.logLikelihood = best;
    sorted = sort(logLikelihood, 2, 'descend');
    resolved.logLikelihoodMargin = sorted(:, 1) - sorted(:, 2);
    resolved.roughPlus = roughPlus;
    resolved.roughMinus = roughMinus;
    resolved.principalAccelerationMps2 = alpha / p.scale;
end
