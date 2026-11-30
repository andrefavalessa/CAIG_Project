function hybrid_paths(root)
    %HYBRID_PATHS Add only this experiment's directories; caller restores its path.
    % Leitura guiada:
    %   Disponibiliza somente as funcoes deste experimento no caminho MATLAB.
    %   Recebe a raiz de hybrid_platform; adiciona suas subpastas, sem acessar Zhang/Wang.
    %   O chamador restaura o caminho anterior usando onCleanup.

    addpath(root);
    for folder = {'config','motion','sensors','reconstruction','synchronization', ...
            'estimation','branches','navigation','validation','plotting'}
        addpath(fullfile(root,folder{1}));
    end
end
