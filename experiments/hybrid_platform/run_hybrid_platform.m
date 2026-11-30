function result = run_hybrid_platform(varargin)
    %RUN_HYBRID_PLATFORM Self-contained common-platform experiment entrypoint.
    % New hybrid-platform assumption: independent angular/linear estimators share
    % one prescribed motion, with known attitude used for navigation.
    % Reading guide:
    %   Local entrypoint for the self-contained experiment.
    %   Accepts optional configuration/output arguments and returns the result structure.
    %   Delegates execution to hybrid_run; no sensor equations are implemented here.

    result = hybrid_run(varargin{:});
end
