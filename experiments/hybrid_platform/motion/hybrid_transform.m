function out = hybrid_transform(vector, C_N_from_A, direction)
    %HYBRID_TRANSFORM Row-vector storage, column-vector rotation convention.
    % Leitura guiada:
    %   Transforma componentes entre A e N sem mudar o vetor fisico.
    %   Recebe vetores em linhas, matrizes C_N_from_A e sentido AtoN/NtoA.
    %   A multiplicacao equivalente em vetores coluna usa C ou sua transposta.

    assert(size(vector,2) == 3 && size(C_N_from_A,3) == size(vector,1));
    out = zeros(size(vector));
    for axisIndex = 1:3
        switch direction
            case 'AtoN'
                coefficients = reshape(C_N_from_A(axisIndex,:,:),3,[]).';
            case 'NtoA'
                coefficients = reshape(C_N_from_A(:,axisIndex,:),3,[]).';
            otherwise
                error('hybrid:FrameDirection','Use AtoN or NtoA.');
        end
        out(:,axisIndex) = sum(coefficients.*vector,2);
    end
end
