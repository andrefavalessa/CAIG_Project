function out = hybrid_transform(vector, C_N_from_A, direction)
    %HYBRID_TRANSFORM Row-vector storage, column-vector rotation convention.
    % Reading guide:
    %   Transforms components between A and N without changing the physical vector.
    %   Accepts row vectors, C_N_from_A matrices and the AtoN/NtoA direction.
    %   The equivalent column-vector multiplication uses C or its transpose.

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
