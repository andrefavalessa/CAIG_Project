function cfg = hybrid_accelerometerConfig
    % Provenance: Wang-derived parameters; inherited project formula/report choice, noise, ambiguity and filter assumptions.
    % Source: experiments/wang_2023/config/wang_config.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_ACCELEROMETERCONFIG Wang (2023), DOI 10.1017/S0373463322000637; see PROVENANCE.md.
    % Leitura guiada:
    %   Define parametros locais dos sensores e da fusao derivados de Wang.
    %   Devolve taxas, ruido, vieses simulados, calibracao e prior do filtro linear.
    %   Campos do estudo independente sao mantidos; hybrid_config seleciona o cenario hibrido ativo.

    cfg.durationSec = 1000;                 % Section 4 / Figure 5.
    cfg.classical.rateHz = 200;              % Sections 3-4 / Figure 2.
    cfg.classical.constantBiasMps2 = 1e-3;    % Section 3, p. 96.
    cfg.classical.randomBiasStdMps2 = 1e-3;   % Stationary std, Section 3, p. 96.
    cfg.classical.biasTimeConstantSec = 2000; % Section 3, p. 96.
    cfg.classical.noiseStdMps2 = 1.4e-3;      % Eq. (3.7), p. 96.
    cfg.quantum.rateHz = 1;                  % Sections 3-4.
    cfg.quantum.lambdaM = 780e-9;             % Section 4, p. 98.
    cfg.quantum.kEffPerM = 4 * pi / cfg.quantum.lambdaM; % Eq. (2.1).
    cfg.quantum.Tsec = 1e-3;                 % HALF interrogation time, p. 98.
    cfg.quantum.pulseWidthSec = 1e-6;         % Recorded; ideal short-pulse equation.
    cfg.quantum.atomCount = 10000;           % Navigation, NOT Figure 1's 1000.
    cfg.quantum.phi0Rad = 0;                 % Section 3, p. 94.
    cfg.quantum.scale = cfg.quantum.kEffPerM * cfg.quantum.Tsec^2;
    cfg.quantum.formulaShotStdMps2 = ...
        1 / (cfg.quantum.scale * sqrt(cfg.quantum.atomCount)); % Eq. (3.2).
    cfg.quantum.reportedShotStdMps2 = 3.1e-4; % Conflicts with formula, p. 98.
    cfg.quantum.shotNoiseMode = 'formula';    % Project choice: prioritize equation.
    cfg.motion.stdMps2 = 1;                  % Section 4 Gaussian specific force.
    cfg.motion.correlationSec = 5;           % PROJECT: temporal spectrum unspecified.
    cfg.initial.velocityMps = 0;             % Section 4.
    cfg.initial.positionM = 0;               % Section 4.
    cfg.seed = 20230901;                     % PROJECT: reproducible independent runs.
    cfg.resolution.integerRadius = 1;        % PROJECT: three integers per branch.
    cfg.filter.initialState = [0; 0];        % PROJECT: [constant bias; random bias].
    cfg.filter.initialStdMps2 = [1e-3; 1e-3]; % PROJECT: prior uncertainty, not truth.
    cfg.monteCarlo.navigationRuns = 1000;    % Figures 6-8.
    cfg.monteCarlo.ambiguityTrials = 10000;   % Figures 3-4.
    cfg.monteCarlo.accelerationRangesMps2 = [10 1000]; % Figures 3-4.
    cfg.plot.visible = 'off';
    cfg.plot.dpi = 160;
end
