function [specificForceA, C_N_from_A] = hybrid_specificForce(accelerationN, attitudeRad, gravityN)
    %HYBRID_SPECIFICFORCE f_A=C_AN*(a_N-g_N); gravity is downward in local ENU.
    % At rest and level, f_A=[0,0,+g]; free fall a_N=g_N gives zero specific force.
    % Leitura guiada:
    %   Calcula o que um acelerometro ideal observaria nos eixos corporais.
    %   Recebe aceleracao N, atitude e gravidade N; devolve f_A e C_N_from_A.
    %   Aplica f_A=C_A_from_N*(a_N-g_N): apoio nivelado fornece +g; queda livre fornece zero.

    C_N_from_A = hybrid_rotation(attitudeRad);
    specificForceA = hybrid_transform(accelerationN-gravityN,C_N_from_A,'NtoA');
end
