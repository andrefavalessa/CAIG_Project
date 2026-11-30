function motion = hybrid_motion(cfg)
    %HYBRID_MOTION One kinematically consistent deterministic platform in local ENU.
    % Leitura guiada:
    %   Constroi a verdade cinematica da plataforma no referencial ENU.
    %   Recebe cfg; devolve posicao, velocidade, aceleracao, atitude, taxa e forca especifica.
    %   A translacao e nova do hibrido; a oscilacao angular segue o cenario Zhang herdado.

    t = (0:1/cfg.platform.rateHz:cfg.durationSec).';
    p = cfg.platform;
    A = p.accelerationAmplitudeN;
    w = 2*pi./p.accelerationPeriodSec;
    phase = p.accelerationPhaseRad;
    u = t*w + phase;
    motion.timeSec = t;

    % Prescreva a aceleracao ENU. As duas expressoes seguintes sao suas integrais analiticas.
    motion.accelerationN = p.accelerationOffsetN + A.*sin(u);
    motion.velocityN = p.initialVelocityN + t*p.accelerationOffsetN + ...
        (A./w).*(cos(phase)-cos(u));
    motion.positionN = p.initialPositionN + t*p.initialVelocityN + ...
        .5*t.^2*p.accelerationOffsetN + t*((A./w).*cos(phase)) - ...
        (A./w.^2).*(sin(u)-sin(phase));
    % Attitude and rate share exactly the existing Zhang 3-2-1 sway definition.

    % A mesma atitude deve gerar tanto a taxa corporal quanto a projecao da forca.
    s = cfg.zhang.simulation;
    motion.attitudeRad = s.swayAmplitudeRad.*sin(t*(2*pi./s.swayPeriodSec));
    motion.omegaA = hybrid_bodyRate(t,s);

    % Converta aceleracao cinematica para a forca que um acelerometro corporal observaria.
    [motion.specificForceA,motion.C_N_from_A] = ...
        hybrid_specificForce(motion.accelerationN,motion.attitudeRad,p.gravityN);
    motion.gravityN = p.gravityN;
    motion.frameN = 'Fixed local East-North-Up, Earth/transport rotation omitted';
    motion.frameA = 'Body forward-left-up; A coincides with N at zero attitude';
    motion.attitudeOrder = 'roll,pitch,yaw; C_N_from_A=Rz(yaw)*Ry(pitch)*Rx(roll)';
end
