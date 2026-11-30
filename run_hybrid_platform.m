function result = run_hybrid_platform(varargin)
%RUN_HYBRID_PLATFORM Common motion with separate Zhang and Wang estimators.
root = fullfile(fileparts(mfilename('fullpath')), 'experiments', 'hybrid_platform');
priorPath = path;
guard = onCleanup(@() path(priorPath));
addpath(root);
result = hybrid_run(varargin{:});
end
