function branch = hybrid_processGyro(fog, probabilities, sampleSigma, inverseSettings, filterSettings)
    %HYBRID_PROCESSGYRO Measurement-only reuse; no simulation injection structure.
    % Leitura guiada:
    %   Executa a cadeia angular usando apenas observacoes e calibracao.
    %   Recebe FOG, probabilidades CAIG, ruido e ajustes; devolve reconstrucao, sincronizacao e filtro.
    %   Nenhuma fase latente, montagem injetada ou taxa verdadeira entra neste processamento.

    branch.caig = hybrid_reconstructCaig(probabilities,inverseSettings);
    branch.synchronized = hybrid_synchronizeGyro(fog,branch.caig,sampleSigma);
    branch.estimate = hybrid_gyroCalibration(branch.synchronized,filterSettings);
end
