function branch = hybrid_processGyro(fog, probabilities, sampleSigma, inverseSettings, filterSettings)
    %HYBRID_PROCESSGYRO Measurement-only reuse; no simulation injection structure.
    % Reading guide:
    %   Runs angular processing using only observations and calibration.
    %   Accepts FOG, CAIG probabilities, noise and settings; returns reconstruction, synchronization and estimates.
    %   No latent phase, injected mounting angles or true angular rates enter this processing.

    branch.caig = hybrid_reconstructCaig(probabilities,inverseSettings);
    branch.synchronized = hybrid_synchronizeGyro(fog,branch.caig,sampleSigma);
    branch.estimate = hybrid_gyroCalibration(branch.synchronized,filterSettings);
end
