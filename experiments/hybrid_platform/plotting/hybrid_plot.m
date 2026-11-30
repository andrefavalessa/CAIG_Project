function files = hybrid_plot(r,out)
    %HYBRID_PLOT Eight integration figures; true injections are display-only.
    % Leitura guiada:
    %   Produz oito comparacoes graficas sem alterar os historicos calculados.
    %   Recebe resultado/destino; devolve caminhos PNG/FIG e fecha figuras apos exportar.
    %   A reducao de pontos vale apenas para exibicao; erros usam referencia verdadeira nas mesmas epocas.

    cfg = r.cfg;
    t = r.motion.timeSec;
    thin = 1:100:numel(t); % 10 Hz display; all saved arrays retain their own rates.
    tc = r.linear.timeSec;
    cthin = 1:20:numel(tc);
    labels = {'x_A','y_A','z_A'};
    files = cell(1,16);
    f = newFigure(cfg);
    tiledlayout(2,1);
    nexttile;
    plot3(r.motion.positionN(thin,1),r.motion.positionN(thin,2),r.motion.positionN(thin,3),'LineWidth',1.4);
    xlabel('East (m)'); ylabel('North (m)'); zlabel('Up (m)'); grid on;
    title('One controlled platform trajectory in local ENU');
    nexttile;
    plot(t(thin),r.motion.positionN(thin,:),'LineWidth',1.2);
    legend('East','North','Up','Location','best'); xlabel('Time (s)'); ylabel('Position (m)'); grid on;
    files(1:2) = saveFigure(f,'01_platform_position',out,cfg);

    f = newFigure(cfg);
    plot(t(thin),r.motion.accelerationN(thin,:),'LineWidth',1.2);
    legend('East','North','Up','Location','best'); xlabel('Time (s)');
    ylabel('Kinematic acceleration N (m/s^2)'); grid on;
    title('Smooth translation; gravity is accounted for separately');
    files(3:4) = saveFigure(f,'02_kinematic_acceleration',out,cfg);

    f = newFigure(cfg);
    plot(t(thin),rad2deg(r.motion.omegaA(thin,:)),'LineWidth',1.1);
    legend('x_A','y_A','z_A','Location','best'); xlabel('Time (s)'); ylabel('Body angular rate (deg/s)'); grid on;
    title('Common attitude-consistent Zhang triaxial sway');
    files(5:6) = saveFigure(f,'03_platform_angular_rate',out,cfg);

    f = newFigure(cfg);
    tiledlayout(3,1);
    for axisIndex = 1:3
        nexttile;
        plot(r.gyro.synchronized.EffectiveSec,rad2deg(r.gyro.synchronized.RateFRadPerSec(:,axisIndex))); hold on;
        plot(r.gyro.synchronized.EffectiveSec,rad2deg(r.gyro.caig.RateARadPerSec(:,axisIndex)));
        legend('FOG raw F component','CAIG reconstructed A component','Location','best');
        xlabel('Effective epoch (s)'); ylabel(sprintf('Axis %d rate (deg/s)',axisIndex)); grid on;
    end
    sgtitle('Near-parallel F/A components: mounting rotation remains in FOG');
    files(7:8) = saveFigure(f,'04_gyro_measurements',out,cfg);

    f = newFigure(cfg);
    tiledlayout(3,1);
    for axisIndex = 1:3
        nexttile;
        plot(tc(cthin),r.linear.specificForceTruthA(cthin,axisIndex),'k','LineWidth',1.3); hold on;
        plot(tc(cthin),r.linear.specificForceClassicalA(cthin,axisIndex));
        plot(tc(cthin),r.linear.specificForceFusionA(cthin,axisIndex));
        legend('True force','Classical','Wang fused','Location','best');
        xlabel('Time (s)'); ylabel(sprintf('%s force (m/s^2)',labels{axisIndex})); grid on;
    end
    sgtitle('Body specific force includes gravity projected by the common attitude');
    files(9:10) = saveFigure(f,'05_body_specific_force',out,cfg);

    f = newFigure(cfg);
    tiledlayout(3,1);
    for axisIndex = 1:3
        nexttile;
        plot(tc(cthin),r.accelerometer(axisIndex).classicalLatent.biasMps2(cthin),'k','LineWidth',1.3); hold on;
        plot(tc(cthin),r.accelerometer(axisIndex).estimate.biasMps2(cthin),'LineWidth',1.1);
        legend('Injected total bias','Estimated total bias','Location','best');
        xlabel('Time (s)'); ylabel(sprintf('%s bias (m/s^2)',labels{axisIndex})); grid on;
    end
    sgtitle('Three independent scalar Wang bias filters');
    files(11:12) = saveFigure(f,'06_accelerometer_bias',out,cfg);

    f = newFigure(cfg);
    tiledlayout(2,1);
    nexttile;
    plot(r.gyro.estimate.availableSec,rad2deg(r.gyro.estimate.state(:,1:3)),'LineWidth',1.2); hold on;
    for k = 1:3, yline(rad2deg(cfg.zhang.simulation.misalignmentRad(k)),'k--'); end
    legend('phi_x estimate','phi_y estimate','phi_z estimate','Location','best');
    xlabel('Availability epoch (s)'); ylabel('Mounting misalignment (deg)'); grid on;
    title('Dashed lines show the injected angles for validation');
    nexttile;
    plot(r.gyro.estimate.availableSec,rad2deg(r.gyro.estimate.state(:,4:6))*3600,'LineWidth',1.2); hold on;
    yline(rad2deg(cfg.zhang.simulation.biasFRadPerSec(1))*3600,'k--');
    legend('b_x estimate','b_y estimate','b_z estimate','Injected bias','Location','best');
    xlabel('Availability epoch (s)'); ylabel('FOG bias (deg/h)'); grid on;
    files(13:14) = saveFigure(f,'07_zhang_calibration',out,cfg);

    f = newFigure(cfg);
    tiledlayout(2,1);
    truthIndex = r.mapping.classicalTruthIndex;
    nexttile;
    for name = {'classical','fusion'}
        dp = r.navigation.(name{1}).positionN-r.motion.positionN(truthIndex,:);
        plot(tc(cthin),vecnorm(dp(cthin,:),2,2),'LineWidth',1.3); hold on;
    end
    legend('Classical only','Hybrid acceleration','Location','best');
    xlabel('Time (s)'); ylabel('Position error norm (m)'); grid on;
    title('Known simulated attitude used by both navigation solutions');
    nexttile;
    for name = {'classical','fusion'}
        dv = r.navigation.(name{1}).velocityN-r.motion.velocityN(truthIndex,:);
        plot(tc(cthin),vecnorm(dv(cthin,:),2,2),'LineWidth',1.3); hold on;
    end
    legend('Classical only','Hybrid acceleration','Location','best');
    xlabel('Time (s)'); ylabel('Velocity error norm (m/s)'); grid on;
    files(15:16) = saveFigure(f,'08_navigation_error',out,cfg);
end

function f = newFigure(cfg)
    f = figure('Visible',cfg.plot.visible,'Color','w','Position',[100 100 1100 750]);
end

function files = saveFigure(f,stem,out,cfg)
    guard = onCleanup(@() close(f));
    files = {fullfile(out,[stem '.png']),fullfile(out,[stem '.fig'])};
    exportgraphics(f,files{1},'Resolution',cfg.plot.dpi);
    savefig(f,files{2});
end
