function result = hybrid_run(cfg,out)
    %HYBRID_RUN Independent integration experiment; never writes standalone outputs.
    % Reading guide:
    %   Orchestrates configuration, simulation, validation and export.
    %   Accepts optional cfg and an empty output directory; returns result and saves MAT/JSON/PNG/FIG.
    %   Outputs go to a new directory; the previous MATLAB path is restored on exit.

    root = fileparts(mfilename('fullpath'));
    priorPath = path;
    pathGuard = onCleanup(@() path(priorPath));
    hybrid_paths(root);
    if nargin < 1 || isempty(cfg), cfg = hybrid_config; end
    if nargin < 2 || isempty(out)
        parent = fullfile(root,'outputs','runs');
        if ~isfolder(parent), mkdir(parent); end
        out = tempname(parent);
    end
    if isfolder(out)
        entries = dir(out);
        assert(all(ismember({entries.name},{'.','..'})), ...
            'hybrid:OutputExists','Output directory must be empty.');
    else
        [ok,msg] = mkdir(out);
        assert(ok,'hybrid:OutputDirectory','%s',msg);
    end
    assert(cfg.quantumOffsetSec >= 0 && cfg.quantumOffsetSec < 1/cfg.wang.quantum.rateHz);

    % Only after estimation: validate against truth, plot and save results.
    result = hybrid_simulate(cfg);
    result.validation = hybrid_validate(result);
    result.outputDirectory = out;
    result.figureFiles = hybrid_plot(result,out);

    % The MAT preserves full histories; the JSON below summarizes configuration and validation.
    save(fullfile(out,'hybrid_results.mat'),'result','-v7.3');
    summary.matlabVersion = version;
    summary.configuration = cfg;
    summary.validation = result.validation;
    summary.sampleCounts.platform = numel(result.motion.timeSec);
    summary.sampleCounts.fog = height(result.gyro.fog);
    summary.sampleCounts.caig = height(result.gyro.probabilities);
    summary.sampleCounts.classical = numel(result.linear.timeSec);
    summary.sampleCounts.quantumPerAxis = numel(result.accelerometer(1).quantum.timeSec);
    fid = fopen(fullfile(out,'hybrid_summary.json'),'w');
    assert(fid >= 0);
    fileGuard = onCleanup(@() fclose(fid));
    fprintf(fid,'%s\n',jsonencode(summary,'PrettyPrint',true));
    fprintf('Hybrid platform: %.0f s; truth %.0f Hz; FOG %.0f Hz; CAIG %.0f Hz; classical %.0f Hz; quantum %.0f Hz.\n', ...
    cfg.durationSec,cfg.platform.rateHz,cfg.zhang.fog.sampleRateHz,cfg.zhang.caig.sampleRateHz, ...
        cfg.wang.classical.rateHz,cfg.wang.quantum.rateHz);
    fprintf('Zhang rank %d/6; alignment [deg]: %.6f %.6f %.6f; FOG bias [deg/h]: %.6f %.6f %.6f\n', ...
    result.gyro.estimate.sensitivityRank,result.validation.gyro.finalMisalignmentDeg,result.validation.gyro.finalBiasDegH);
    disp(result.validation.accelerationRmseMps2);
    fprintf('Final position error norm: classical %.6f m; fusion %.6f m.\n', ...
    result.validation.navigation.classical.finalPositionErrorNormM,result.validation.navigation.fusion.finalPositionErrorNormM);
    fprintf('Hybrid platform validation passed; new outputs: %s\n',out);
end
