function hybrid_paths(root)
    %HYBRID_PATHS Add only this experiment's directories; caller restores its path.
    % Reading guide:
    %   Makes only this experiment available on the MATLAB path.
    %   Accepts the hybrid_platform root and adds its subdirectories, without Zhang/Wang paths.
    %   The caller restores the previous path through onCleanup.

    addpath(root);
    for folder = {'config','motion','sensors','reconstruction','synchronization', ...
            'estimation','branches','navigation','validation','plotting'}
        addpath(fullfile(root,folder{1}));
    end
end
