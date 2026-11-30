function nav = hybrid_navigation(timeSec, specificForceA, C_N_from_A, gravityN, initial)
    %HYBRID_NAVIGATION Known-attitude aid: a_N=C_NA*f_A+g_N, then integrate.
    % No gyro estimate enters attitude. This is not a self-contained strapdown INS.
    % Reading guide:
    %   Transforms measured force into ENU acceleration and integrates velocity/position.
    %   Accepts f_A, known attitude, gravity and initial conditions; returns N-frame histories.
    %   Does not use gyro-estimated attitude; this experiment is not a complete autonomous INS.

    nav.accelerationN = hybrid_transform(specificForceA,C_N_from_A,'AtoN')+gravityN;
    nav.velocityN = zeros(size(specificForceA));
    nav.positionN = zeros(size(specificForceA));
    for axisIndex = 1:3
        scalarInitial.velocityMps = initial.velocityN(axisIndex);
        scalarInitial.positionM = initial.positionN(axisIndex);
        scalar = hybrid_integrate(timeSec,nav.accelerationN(:,axisIndex),scalarInitial);
        nav.velocityN(:,axisIndex) = scalar.velocityMps;
        nav.positionN(:,axisIndex) = scalar.positionM;
    end
    nav.attitudeSource = 'Known simulated attitude, not estimated gyro attitude';
end
