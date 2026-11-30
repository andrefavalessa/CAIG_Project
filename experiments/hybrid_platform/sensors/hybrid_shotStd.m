function sigma = hybrid_shotStd(p)
    % Provenance: Wang-derived Eq. (3.2); inherited project explicit formula versus reported-value selection.
    % Source: experiments/wang_2023/sensors/wang_shotStd.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_SHOTSTD Keep the published formula/report discrepancy explicit.
    % Reading guide:
    %   Explicitly selects the quantum-noise convention.
    %   Accepts quantum parameters; returns equivalent standard deviation in m/s^2.
    %   Keeps the Wang formula separate from the alternative numerical value reported in the paper.

    switch p.shotNoiseMode
        case 'formula'
            sigma = p.formulaShotStdMps2;
        case 'reported'
            sigma = p.reportedShotStdMps2;
        otherwise
            error('hybrid:ShotNoiseMode', 'Use formula or reported shot noise.');
    end
end
