function C_N_from_A = hybrid_rotation(attitudeRad)
    %HYBRID_ROTATION Right-handed active 3-2-1: C_NA=Rz(yaw)*Ry(pitch)*Rx(roll).
    % Leitura guiada:
    %   Monta a rotacao corporal A para navegacao N a partir dos angulos.
    %   Recebe linhas [roll pitch yaw] em radianos; devolve matrizes 3x3xN.
    %   Usa C_N_from_A=Rz(yaw)*Ry(pitch)*Rx(roll), com convencao de vetores coluna.

    assert(size(attitudeRad,2) == 3);
    r = attitudeRad(:,1); p = attitudeRad(:,2); y = attitudeRad(:,3);
    cr = cos(r); sr = sin(r); cp = cos(p); sp = sin(p); cy = cos(y); sy = sin(y);
    C_N_from_A = zeros(3,3,size(attitudeRad,1));
    C_N_from_A(1,1,:) = cy.*cp;
    C_N_from_A(1,2,:) = cy.*sp.*sr-sy.*cr;
    C_N_from_A(1,3,:) = cy.*sp.*cr+sy.*sr;
    C_N_from_A(2,1,:) = sy.*cp;
    C_N_from_A(2,2,:) = sy.*sp.*sr+cy.*cr;
    C_N_from_A(2,3,:) = sy.*sp.*cr-cy.*sr;
    C_N_from_A(3,1,:) = -sp;
    C_N_from_A(3,2,:) = cp.*sr;
    C_N_from_A(3,3,:) = cp.*cr;
end
