function [measurement, latent] = hybrid_quantumAccelerometer(t, acceleration, p, stream)
    % Provenance: Wang-derived Eqs. (2.1)-(2.2), (3.2); inherited project Gaussian force noise before sine.
    % Source: experiments/wang_2023/sensors/wang_quantum.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_QUANTUMACCELEROMETER Eqs. (2.1)-(2.2), with Eq. (3.2) acceleration-equivalent noise.
    % PROJECT forward realization: Gaussian acceleration noise BEFORE sine mapping.
    % No extra random draw occurs in reconstruction; this is not atom-count noise.
    % Leitura guiada:
    %   Converte forca especifica em fase e sinal quantico periodico.
    %   Recebe tempos, forca verdadeira, parametros e RandStream; devolve sinal e diagnosticos.
    %   O ruido gaussiano equivalente de forca entra antes do seno; nao e contagem atomica simulada.

    latent.trueAccelerationMps2 = acceleration;
    latent.truePhaseRad = p.scale * acceleration;
    latent.idealSignal = p.atomCount * sin(latent.truePhaseRad + p.phi0Rad);
    latent.shotNoiseMps2 = hybrid_shotStd(p) * randn(stream, size(t));
    latent.noisyAccelerationMps2 = acceleration + latent.shotNoiseMps2;
    latent.noisyPhaseRad = p.scale * latent.noisyAccelerationMps2 + p.phi0Rad;
    measurement.timeSec = t;
    measurement.signal = p.atomCount * sin(latent.noisyPhaseRad);
end
