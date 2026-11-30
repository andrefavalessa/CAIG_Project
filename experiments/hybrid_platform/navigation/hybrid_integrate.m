function nav = hybrid_integrate(t, acceleration, initial)
    % Provenance: Inherited project numerical method: two cumulative trapezoidal integrations; Wang-derived navigation comparison.
    % Source: experiments/wang_2023/navigation/wang_integrate.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_INTEGRATE Same cumulative trapezoidal rule for every 1D navigation path.
    % Leitura guiada:
    %   Integra numericamente um canal com a mesma regra para todas as solucoes.
    %   Recebe tempos crescentes, aceleracao e condicoes iniciais; devolve velocidade e posicao.
    %   Usa duas integrais trapezoidais cumulativas; posicao e relativa a condicao inicial.

    assert(iscolumn(t) && isequal(size(t), size(acceleration)) && all(diff(t) > 0));
    nav.velocityMps = initial.velocityMps + cumtrapz(t, acceleration);
    nav.positionM = initial.positionM + cumtrapz(t, nav.velocityMps);
end
