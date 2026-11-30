function report = hybrid_sensorStatistics(cfg)
    % Provenance: Inherited project decorrelating-grid statistical test of the Wang-derived classical sensor.
    % Source: experiments/wang_2023/validation/wang_sensorStatistics.m
    % Refactor: Names and error identifiers only; numerical operations preserved.
    % Hybrid adapter: scalar acceleration fields carry body specific force when used here.
    %HYBRID_SENSORSTATISTICS Test the actual classical generator on a decorrelating grid.
    % Leitura guiada:
    %   Testa as estatisticas do gerador classico em uma grade descorrelacionante.
    %   Recebe configuracao; devolve desvios, inovacoes, correlacao e verificacoes.
    %   O intervalo tau reduz dependencia entre amostras no teste da variancia estacionaria.

    stream = RandStream('mt19937ar', 'Seed', cfg.seed + 900000);
    count = cfg.monteCarlo.ambiguityTrials;
    % A long stationary record at dt=tau tests sigma_b without treating the
    % consecutive 200 Hz samples over 1000 s as independent bias draws.
    t = (0:count-1).' * cfg.classical.biasTimeConstantSec;
    [~,latent] = hybrid_classicalAccelerometer(t,zeros(size(t)),cfg.classical,stream);
    rho = exp(-1);
    b = latent.randomBiasMps2;
    innovation = b(2:end)-rho*b(1:end-1);
    report.stationaryRandomBiasStdMps2 = std(b);
    report.innovationStdMps2 = std(innovation);
    report.theoryInnovationStdMps2 = cfg.classical.randomBiasStdMps2 * sqrt(1-rho^2);
    report.classicalNoiseStdMps2 = std(latent.noiseMps2);
    report.lagOneCorrelation = corrcoef(b(1:end-1),b(2:end));
    report.lagOneCorrelation = report.lagOneCorrelation(1,2);
    stdTolerance = 6 / sqrt(2*count) * sqrt((1+rho^2)/(1-rho^2));
    assert(abs(std(b)/cfg.classical.randomBiasStdMps2-1) < stdTolerance);
    assert(abs(std(innovation)/report.theoryInnovationStdMps2-1) < 6/sqrt(2*(count-1)));
    assert(abs(std(latent.noiseMps2)/cfg.classical.noiseStdMps2-1) < 6/sqrt(2*count));
    assert(abs(report.lagOneCorrelation-rho) < 6/sqrt(count));
    report.allChecksPassed = true;
end
