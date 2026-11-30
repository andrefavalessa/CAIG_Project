function motion = hybrid_motion(cfg)
    %HYBRID_MOTION One kinematically consistent deterministic platform in local ENU.
    % Reading guide:
    %   Constructs kinematically consistent platform truth in local ENU.
    %   Accepts cfg; returns position, velocity, acceleration, attitude, rate and specific force.
    %   Translation is a new hybrid choice; angular sway follows the inherited Zhang scenario.

    t = (0:1/cfg.platform.rateHz:cfg.durationSec).';
    p = cfg.platform;
    A = p.accelerationAmplitudeN;
    w = 2*pi./p.accelerationPeriodSec;
    phase = p.accelerationPhaseRad;
    u = t*w + phase;
    motion.timeSec = t;

    % Prescribe ENU acceleration. The next two expressions are its analytical integrals.
    motion.accelerationN = p.accelerationOffsetN + A.*sin(u);
    motion.velocityN = p.initialVelocityN + t*p.accelerationOffsetN + ...
        (A./w).*(cos(phase)-cos(u));
    motion.positionN = p.initialPositionN + t*p.initialVelocityN + ...
        .5*t.^2*p.accelerationOffsetN + t*((A./w).*cos(phase)) - ...
        (A./w.^2).*(sin(u)-sin(phase));
    % Attitude and rate share exactly the existing Zhang 3-2-1 sway definition.

    % The same attitude must generate both body angular rate and force projection.
    s = cfg.zhang.simulation;
    motion.attitudeRad = s.swayAmplitudeRad.*sin(t*(2*pi./s.swayPeriodSec));
    motion.omegaA = hybrid_bodyRate(t,s);

    % Convert kinematic acceleration to the force observed by a body-mounted accelerometer.
    [motion.specificForceA,motion.C_N_from_A] = ...
        hybrid_specificForce(motion.accelerationN,motion.attitudeRad,p.gravityN);
    motion.gravityN = p.gravityN;
    motion.frameN = 'Fixed local East-North-Up, Earth/transport rotation omitted';
    motion.frameA = 'Body forward-left-up; A coincides with N at zero attitude';
    motion.attitudeOrder = 'roll,pitch,yaw; C_N_from_A=Rz(yaw)*Ry(pitch)*Rx(roll)';
end
