function v = hybrid_motionChecks(motion, cfg)
    %HYBRID_MOTIONCHECKS Independent kinematic derivatives and frame identities.
    % Leitura guiada:
    %   Verifica a consistencia cinematica e as convencoes de referenciais.
    %   Recebe movimento/cfg; compara derivadas, rotacoes e casos fisicos independentes.
    %   Inclui apoio nivelado, inclinacao, queda livre e velocidade constante como testes de sinal.

    dt = motion.timeSec(2)-motion.timeSec(1);
    inner = 2:numel(motion.timeSec)-1;
    velocityFromPosition = (motion.positionN(3:end,:)-motion.positionN(1:end-2,:))/(2*dt);
    accelerationFromVelocity = (motion.velocityN(3:end,:)-motion.velocityN(1:end-2,:))/(2*dt);
    v.positionDerivativeMaxErrorMps = max(abs(velocityFromPosition-motion.velocityN(inner,:)),[],'all');
    v.velocityDerivativeMaxErrorMps2 = max(abs(accelerationFromVelocity-motion.accelerationN(inner,:)),[],'all');
    assert(v.positionDerivativeMaxErrorMps < 1e-7 && v.velocityDerivativeMaxErrorMps2 < 1e-7);
    v.rotationOrthogonalityMaxError = 0;
    v.rotationDeterminantMaxError = 0;
    v.attitudeRateMaxErrorRadPerSec = 0;
    % Cdot=C_NA*[omega_A]_x; vee(C_NA'*Cdot) gives the body angular rate.
    for k = 2:500:numel(motion.timeSec)-1
        C = motion.C_N_from_A(:,:,k);
        Cdot = (motion.C_N_from_A(:,:,k+1)-motion.C_N_from_A(:,:,k-1))/(2*dt);
        B = C.'*Cdot;
        derivedRate = [B(3,2) B(1,3) B(2,1)];
        v.attitudeRateMaxErrorRadPerSec = max(v.attitudeRateMaxErrorRadPerSec, ...
            max(abs(derivedRate-motion.omegaA(k,:))));
        v.rotationOrthogonalityMaxError = max(v.rotationOrthogonalityMaxError,norm(C.'*C-eye(3),'fro'));
        v.rotationDeterminantMaxError = max(v.rotationDeterminantMaxError,abs(det(C)-1));
    end
    assert(v.attitudeRateMaxErrorRadPerSec < 1e-9);
    assert(v.rotationOrthogonalityMaxError < 1e-14 && v.rotationDeterminantMaxError < 1e-14);
    recovered = hybrid_transform(motion.specificForceA,motion.C_N_from_A,'AtoN')+cfg.platform.gravityN;
    v.specificForceRoundTripMaxErrorMps2 = max(abs(recovered-motion.accelerationN),[],'all');
    assert(v.specificForceRoundTripMaxErrorMps2 < 1e-12);

    g = -cfg.platform.gravityN(3);
    level = [0 0 0];
    stationary = hybrid_specificForce([0 0 0],level,cfg.platform.gravityN);
    assert(norm(stationary-[0 0 g]) < 1e-12);
    linear = hybrid_specificForce([2 -3 1],level,cfg.platform.gravityN);
    assert(norm(linear-[2 -3 1+g]) < 1e-12);
    rolled = hybrid_specificForce([0 0 0],[pi/2 0 0],cfg.platform.gravityN);
    pitched = hybrid_specificForce([0 0 0],[0 pi/2 0],cfg.platform.gravityN);
    assert(norm(rolled-[0 g 0]) < 1e-12 && norm(pitched-[-g 0 0]) < 1e-12);
    freeFall = hybrid_specificForce(cfg.platform.gravityN,level,cfg.platform.gravityN);
    assert(norm(freeFall) < 1e-12);
    % A constant-velocity platform has the same specific force as a stationary one.
    c = cfg;
    c.durationSec = 1;
    c.platform.accelerationOffsetN = [0 0 0];
    c.platform.accelerationAmplitudeN = [0 0 0];
    c.zhang.simulation.swayAmplitudeRad = [0 0 0];
    c.platform.initialVelocityN = [3 -2 1];
    constantVelocity = hybrid_motion(c);
    assert(max(abs(constantVelocity.positionN - c.platform.initialPositionN - ...
        constantVelocity.timeSec*c.platform.initialVelocityN),[],'all') < 1e-12);
    assert(max(abs(constantVelocity.specificForceA-stationary),[],'all') < 1e-12);
    v.stationaryConstantVelocityLinearTiltFreeFallPassed = true;
    v.allChecksPassed = true;
end
