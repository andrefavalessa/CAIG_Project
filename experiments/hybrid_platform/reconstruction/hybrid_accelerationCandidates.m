function acceleration = hybrid_accelerationCandidates(signal, signBranch, integer, p)
    % Provenance: Wang-derived Eq. (3.1); inherited project phi0=0 restriction and both sine branches.
    % Source: experiments/wang_2023/reconstruction/wang_candidates.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_ACCELERATIONCANDIDATES Complete Eq. (3.1) at phi0=0, including both sine branches.
    % The publication's nonzero-phi0 inverse conventions are inconsistent; excluded.
    % Leitura guiada:
    %   Gera as duas familias de inversao do seno para inteiros fornecidos.
    %   Recebe sinal, ramo +/-1, inteiro e calibracao; devolve candidatos de forca especifica.
    %   O sinal do ramo nao e o sinal da forca; esta implementacao exige phi0=0.

    assert(p.phi0Rad == 0, 'hybrid:PhaseConvention', 'This reproduction certifies phi0=0 only.');
    assert(all(abs(signal) <= p.atomCount, 'all'), 'hybrid:SignalRange', 'Signal outside [-N,N].');
    assert(all(abs(signBranch) == 1, 'all') && all(integer == round(integer), 'all'));
    alpha = asin(signal / p.atomCount);
    acceleration = (alpha + 2 * pi * integer) / p.scale;
    negative = signBranch == -1;
    alternate = ((2 * integer + 1) * pi - alpha) / p.scale;
    acceleration(negative) = alternate(negative);
end
