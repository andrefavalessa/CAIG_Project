function settings = hybrid_accelSettings(wang)
    %HYBRID_ACCELSETTINGS Whitelist calibration/noise/prior fields, excluding true bias.
    % Reading guide:
    %   Separates estimator settings from simulation injections.
    %   Accepts Wang configuration; returns noise, process, prior and quantum calibration settings.
    %   True constant bias and motion fields are not passed to the filter.

    settings.classical.noiseStdMps2 = wang.classical.noiseStdMps2;
    settings.classical.randomBiasStdMps2 = wang.classical.randomBiasStdMps2;
    settings.classical.biasTimeConstantSec = wang.classical.biasTimeConstantSec;
    settings.quantum = wang.quantum;
    settings.filter = wang.filter;
    settings.resolution = wang.resolution;
end
