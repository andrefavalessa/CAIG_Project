function settings = hybrid_accelSettings(wang)
    %HYBRID_ACCELSETTINGS Whitelist calibration/noise/prior fields, excluding true bias.
    % Leitura guiada:
    %   Separa parametros permitidos ao estimador das injecoes de simulacao.
    %   Recebe configuracao Wang; devolve ruido, processo, prior e calibracao quantica.
    %   O vies constante verdadeiro e campos de movimento nao sao repassados ao filtro.

    settings.classical.noiseStdMps2 = wang.classical.noiseStdMps2;
    settings.classical.randomBiasStdMps2 = wang.classical.randomBiasStdMps2;
    settings.classical.biasTimeConstantSec = wang.classical.biasTimeConstantSec;
    settings.quantum = wang.quantum;
    settings.filter = wang.filter;
    settings.resolution = wang.resolution;
end
