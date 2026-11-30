function nav = hybrid_integrate(t, acceleration, initial)
    % Provenance: Inherited project numerical method: two cumulative trapezoidal integrations; Wang-derived navigation comparison.
    % Source: experiments/wang_2023/navigation/wang_integrate.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_INTEGRATE Same cumulative trapezoidal rule for every 1D navigation path.
    % Reading guide:
    %   Numerically integrates one channel using the same rule for all solutions.
    %   Accepts increasing times, acceleration and initial conditions; returns velocity and position.
    %   Uses two cumulative trapezoidal integrals; position is relative to the initial condition.

    assert(iscolumn(t) && isequal(size(t), size(acceleration)) && all(diff(t) > 0));
    nav.velocityMps = initial.velocityMps + cumtrapz(t, acceleration);
    nav.positionM = initial.positionM + cumtrapz(t, nav.velocityMps);
end
