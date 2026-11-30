function [measurement, latent] = hybrid_classicalAccelerometer(t, acceleration, p, stream)
    % Provenance: Wang-derived Eqs. (3.6)-(3.7); inherited project stationary Gauss-Markov initialization and random draws.
    % Source: experiments/wang_2023/sensors/wang_classical.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_CLASSICALACCELEROMETER Eq. (3.6)-(3.7): a_c = a + constant bias + GM bias + noise.
    % Reading guide:
    %   Simulates specific force with constant bias, correlated bias and white noise.
    %   Accepts times, true force, parameters and RandStream; returns measurements and latent errors.
    %   The Gauss-Markov process starts in stationarity; random-draw order is preserved.

    dt = t(2) - t(1);
    rho = exp(-dt / p.biasTimeConstantSec);
    innovation = p.randomBiasStdMps2 * sqrt(1 - rho^2) * randn(stream, size(t));
    innovation(1) = p.randomBiasStdMps2 * randn(stream); % Stationary initialization.
    latent.randomBiasMps2 = filter(1, [1 -rho], innovation);
    latent.biasMps2 = p.constantBiasMps2 + latent.randomBiasMps2;
    latent.noiseMps2 = p.noiseStdMps2 * randn(stream, size(t));
    measurement.timeSec = t;
    measurement.accelerationMps2 = acceleration + latent.biasMps2 + latent.noiseMps2;
end
