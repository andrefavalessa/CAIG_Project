function [specificForceA, C_N_from_A] = hybrid_specificForce(accelerationN, attitudeRad, gravityN)
    %HYBRID_SPECIFICFORCE f_A=C_AN*(a_N-g_N); gravity is downward in local ENU.
    % At rest and level, f_A=[0,0,+g]; free fall a_N=g_N gives zero specific force.
    % Reading guide:
    %   Computes what an ideal accelerometer observes in body axes.
    %   Accepts navigation acceleration, attitude and gravity; returns f_A and C_N_from_A.
    %   Applies f_A=C_A_from_N*(a_N-g_N): level support gives +g; free fall gives zero.

    C_N_from_A = hybrid_rotation(attitudeRad);
    specificForceA = hybrid_transform(accelerationN-gravityN,C_N_from_A,'NtoA');
end
