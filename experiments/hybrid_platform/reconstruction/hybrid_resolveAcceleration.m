function resolved = hybrid_resolveAcceleration(classicalAtEpoch, quantum, p, classical, options)
    % Provenance: Wang-derived Eqs. (3.3)-(3.4); inherited project equal-prior Gaussian likelihood and integer radius.
    % Source: experiments/wang_2023/reconstruction/wang_resolve.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_RESOLVEACCELERATION Eqs. (3.3)-(3.4), observations only: no latent/truth arguments.
    % Reading guide:
    %   Chooses quantum branch and integer using the classical reference.
    %   Accepts coincident observations and parameters; returns resolved force and ML diagnostics.
    %   Selection uses measurements only; true fringe labels appear exclusively in validation.

    assert(isequal(size(classicalAtEpoch), size(quantum.signal)));
    assert(p.phi0Rad == 0 && options.integerRadius >= 0 && ...
        options.integerRadius == round(options.integerRadius));

    % Principal sine inversion still leaves two families and infinitely many integers.
    alpha = asin(quantum.signal / p.atomCount);
    roughPlus = round((p.scale * classicalAtEpoch - alpha) / (2 * pi));
    roughMinus = round((p.scale * classicalAtEpoch + alpha) / (2 * pi) - 0.5);

    % Search the declared neighborhood of each rough integer; never use the true label.
    offsets = -options.integerRadius:options.integerRadius;
    integer = [roughPlus + offsets, roughMinus + offsets];
    signBranch = repmat([ones(size(offsets)), -ones(size(offsets))], size(alpha, 1), 1);
    signal = repmat(quantum.signal, 1, size(integer, 2));
    candidate = hybrid_accelerationCandidates(signal, signBranch, integer, p);
    % PROJECT Gaussian likelihood with equal branch priors. Maximizing it selects
    % the nearest classical observation, as Wang specifies; bias is not subtracted.
    variance = classical.noiseStdMps2^2 + hybrid_shotStd(p)^2;
    logLikelihood = -(candidate - classicalAtEpoch).^2 / (2 * variance);

    % With common variance, maximum likelihood chooses the candidate nearest the classical reading.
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
