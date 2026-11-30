function branch = hybrid_processAccel(classical, quantum, quantumIndex, settings)
    %HYBRID_PROCESSACCEL Three independent copies of the validated 1D Wang chain.
    % Reading guide:
    %   Resolves ambiguity and corrects bias for one specific-force channel.
    %   Accepts classical/quantum observations, coincident indices and truth-free settings.
    %   Before the first quantum shot, uses only the propagated prior; then applies the Wang chain.

    branch.resolved = hybrid_resolveAcceleration(classical.accelerationMps2(quantumIndex),quantum, ...
        settings.quantum,settings.classical,settings.resolution);
    branch.estimate = hybrid_accelerometerBias(classical,branch.resolved,quantumIndex,settings);
    % The standalone Wang runner starts at t=0. An offset quantum clock needs a
    % prior-only prefix: no quantum update or future information exists yet.
    prefix = 1:quantumIndex(1)-1;
    decay = exp(-(classical.timeSec(prefix)-classical.timeSec(1))/ ...
        settings.classical.biasTimeConstantSec);
    x0 = settings.filter.initialState;
    P0 = diag(settings.filter.initialStdMps2.^2);
    branch.estimate.biasMps2(prefix) = x0(1)+decay*x0(2);
    branch.estimate.biasVariance(prefix) = P0(1,1)+2*decay*P0(1,2)+ ...
        decay.^2*P0(2,2)+settings.classical.randomBiasStdMps2^2*(1-decay.^2);
    branch.estimate.fusedAccelerationMps2(prefix) = ...
        classical.accelerationMps2(prefix)-branch.estimate.biasMps2(prefix);
end
