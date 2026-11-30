function cfg = hybrid_config
    %HYBRID_CONFIG Local validated parameters; new integration choices are marked.
    % Leitura guiada:
    %   Reune os parametros herdados e as escolhas da plataforma comum.
    %   Devolve cfg com movimento, sensores, sementes, temporizacao e graficos.
    %   A duracao comum sobrescreve a duracao Wang; metadados de Monte Carlo nao executam estudos.

    priorPath = path;
    guard = onCleanup(@() path(priorPath));
    hybrid_paths(fileparts(mfilename('fullpath')));
    cfg.zhang = hybrid_gyroConfig('triaxial_sway');
    cfg.wang = hybrid_accelerometerConfig;
    cfg.durationSec = cfg.zhang.durationSec;   % Reused project duration: 600 s.
    cfg.wang.durationSec = cfg.durationSec;    % NEW: shared duration, no Wang MC here.
    cfg.platform.rateHz = 1000;               % NEW: exact 1 ms truth grid.
    cfg.platform.gravityN = [0 0 -9.80665];    % Reused magnitude; NEW local ENU model.
    cfg.platform.initialPositionN = [0 0 0];  % NEW initial reference-frame position.
    cfg.platform.initialVelocityN = [0 0 0];  % Wang zero-initial-condition choice.
    cfg.platform.accelerationOffsetN = [2e-4 0 0]; % NEW controlled translation.
    cfg.platform.accelerationAmplitudeN = [.05 .02 .01];
    cfg.platform.accelerationPeriodSec = [60 90 120];
    cfg.platform.accelerationPhaseRad = [0 pi/3 -pi/4];
    cfg.quantumOffsetSec = .025;              % NEW: offset quantum clock, on 200 Hz grid.
    cfg.accelerometerSeeds = cfg.wang.seed + [101 202 303]; % NEW independent axes.
    cfg.plot.visible = 'off';                % This experiment's own plots only.
    cfg.plot.dpi = 160;
end
