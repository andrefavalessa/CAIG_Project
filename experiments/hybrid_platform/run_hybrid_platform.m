function result = run_hybrid_platform(varargin)
    %RUN_HYBRID_PLATFORM Self-contained common-platform experiment entrypoint.
    % New hybrid-platform assumption: independent angular/linear estimators share
    % one prescribed motion, with known attitude used for navigation.
    % Leitura guiada:
    %   Ponto de entrada local do experimento autossuficiente.
    %   Recebe configuracao/destino opcionais e devolve a estrutura result.
    %   Encaminha a execucao para hybrid_run; nao implementa equacoes de sensores.

    result = hybrid_run(varargin{:});
end
