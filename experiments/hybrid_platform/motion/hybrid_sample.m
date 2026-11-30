function sampled = hybrid_sample(motion, timeSec)
    %HYBRID_SAMPLE Exact grid selection, with explicit rejection of unsupported times.
    % Leitura guiada:
    %   Seleciona a verdade exatamente nas epocas de um sensor.
    %   Recebe a estrutura de movimento e tempos; devolve amostras e indices de origem.
    %   Rejeita extrapolacao e tempos fora da grade; nao interpola nem modifica o movimento.

    timeSec = timeSec(:);
    dt = motion.timeSec(2)-motion.timeSec(1);
    index = round((timeSec-motion.timeSec(1))/dt)+1;
    assert(all(index >= 1 & index <= numel(motion.timeSec)), ...
        'hybrid:Extrapolation','Sensor epoch outside platform truth.');
    assert(all(abs(motion.timeSec(index)-timeSec) < 1e-10), ...
        'hybrid:OffGrid','Sensor epochs must lie on the declared platform grid.');
    assert(all(diff(timeSec) > 0), 'hybrid:TimeOrder','Sensor epochs must increase.');
    sampled.timeSec = timeSec;
    sampled.truthIndex = index;
    for field = {'positionN','velocityN','accelerationN','attitudeRad','omegaA','specificForceA'}
        sampled.(field{1}) = motion.(field{1})(index,:);
    end
    sampled.C_N_from_A = motion.C_N_from_A(:,:,index);
end
