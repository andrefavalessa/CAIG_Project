function omegaARadPerSec = hybrid_bodyRate(timeSec, s)
    % Provenance: Zhang-derived level-2 sway and 3-2-1 body-rate mapping; inherited isolated rotation assumption.
    % Source: experiments/zhang_2019/motion/figrepro_motion.m
    % Refactor: Only active triaxial-sway branch retained; unused constant-speed branch and case argument removed.
    %HYBRID_BODYRATE Active sway body-rate mapping, rows in A.
    % Leitura guiada:
    %   Converte derivadas de Euler 3-2-1 em velocidade angular corporal.
    %   Recebe tempos e parametros de oscilacao; devolve linhas [omega_x omega_y omega_z].
    %   Preserva os acoplamentos de roll/pitch/yaw; derivadas de Euler nao sao taxas corporais.

    t = timeSec(:);
    % Existing level-2 waveform: exact 3-2-1 Euler-rate to body-rate mapping.
    % Isolated prescribed rotation; no Earth/transport rate added in this case.
    a = s.swayAmplitudeRad;
    w = 2 * pi ./ s.swayPeriodSec;

    roll = a(1) * sin(w(1) * t);
    pitch = a(2) * sin(w(2) * t);
    rollDot = a(1) * w(1) * cos(w(1) * t);
    pitchDot = a(2) * w(2) * cos(w(2) * t);
    headingDot = a(3) * w(3) * cos(w(3) * t);

    % Body rates include Euler-angle coupling, not just angle derivatives.
    omegaARadPerSec = [rollDot-headingDot.*sin(pitch), ...
        pitchDot.*cos(roll)+headingDot.*sin(roll).*cos(pitch), ...
        -pitchDot.*sin(roll)+headingDot.*cos(roll).*cos(pitch)];
end
