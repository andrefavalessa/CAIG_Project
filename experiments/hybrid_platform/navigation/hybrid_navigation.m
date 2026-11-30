function nav = hybrid_navigation(timeSec, specificForceA, C_N_from_A, gravityN, initial)
    %HYBRID_NAVIGATION Known-attitude aid: a_N=C_NA*f_A+g_N, then integrate.
    % No gyro estimate enters attitude. This is not a self-contained strapdown INS.
    % Leitura guiada:
    %   Transforma forca medida em aceleracao ENU e integra velocidade/posicao.
    %   Recebe f_A, atitude conhecida, gravidade e condicoes iniciais; devolve historicos N.
    %   Nao usa a atitude estimada por giroscopios; este experimento nao e um INS autonomo completo.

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
