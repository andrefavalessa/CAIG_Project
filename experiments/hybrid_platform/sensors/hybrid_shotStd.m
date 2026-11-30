function sigma = hybrid_shotStd(p)
    % Provenance: Wang-derived Eq. (3.2); inherited project explicit formula versus reported-value selection.
    % Source: experiments/wang_2023/sensors/wang_shotStd.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_SHOTSTD Keep the published formula/report discrepancy explicit.
    % Leitura guiada:
    %   Seleciona explicitamente a convencao de ruido quantico.
    %   Recebe parametros quanticos; devolve desvio padrao equivalente em m/s^2.
    %   Mantem separadas a formula de Wang e a alternativa numerica reportada no artigo.

    switch p.shotNoiseMode
        case 'formula'
            sigma = p.formulaShotStdMps2;
        case 'reported'
            sigma = p.reportedShotStdMps2;
        otherwise
            error('hybrid:ShotNoiseMode', 'Use formula or reported shot noise.');
    end
end
