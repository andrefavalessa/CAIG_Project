function result = hybrid_simulate(cfg)
    %HYBRID_SIMULATE Common truth -> four sensor types -> independent processing.
    % Reading guide:
    %   Connects common truth to sensors and independent estimators.
    %   Accepts cfg; returns motion, observations, estimates and navigation.
    %   Navigation uses true attitude; the Zhang filter does not propagate that attitude.

    % 1. Construct truth for sensor generation, not for estimator inputs.
    result.cfg = cfg;
    result.motion = hybrid_motion(cfg);
    generated = hybrid_generate(result.motion,cfg);

    % 2. Process the angular branch without sharing states with accelerometers.
    gyro = generated.gyro;
    processed = hybrid_processGyro(gyro.fog,gyro.probabilities, ...
        gyro.fogSimulation.sampleSigmaRadPerSec,cfg.zhang.inverse,cfg.zhang.filter);
    result.gyro = gyro;
    result.gyro.caig = processed.caig;
    result.gyro.synchronized = processed.synchronized;
    result.gyro.estimate = processed.estimate;
    result.mapping = generated.mapping;
    result.quantumIndex = generated.quantumIndex;

    % 3. Restrict linear-filter arguments to permitted estimator settings.
    settings = hybrid_accelSettings(cfg.wang);
    result.estimatorSettings.accelerometer = settings;
    result.estimatorSettings.gyroInverse = cfg.zhang.inverse;
    result.estimatorSettings.gyroFilter = cfg.zhang.filter;

    % 4. Run three scalar Wang chains with independent observations.
    for axisIndex = 1:3
        axis = generated.accelerometer(axisIndex);
        processed = hybrid_processAccel(axis.classical,axis.quantum,result.quantumIndex,settings);
        axis.resolved = processed.resolved;
        axis.estimate = processed.estimate;
        result.accelerometer(axisIndex) = axis;
    end

    % 5. Aggregate body-frame forces at the 200 Hz classical epochs.
    index = result.mapping.classicalTruthIndex;
    result.linear.timeSec = result.motion.timeSec(index);
    result.linear.specificForceTruthA = result.motion.specificForceA(index,:);
    result.linear.specificForceClassicalA = ...
        [result.accelerometer(1).classical.accelerationMps2, ...
        result.accelerometer(2).classical.accelerationMps2, ...
        result.accelerometer(3).classical.accelerationMps2];
    result.linear.specificForceFusionA = ...
        [result.accelerometer(1).estimate.fusedAccelerationMps2, ...
        result.accelerometer(2).estimate.fusedAccelerationMps2, ...
        result.accelerometer(3).estimate.fusedAccelerationMps2];

    % 6. Explicit truth aid: both navigation solutions use the same known attitude.
    attitude = result.motion.C_N_from_A(:,:,index);
    initial.velocityN = cfg.platform.initialVelocityN;
    initial.positionN = cfg.platform.initialPositionN;
    result.navigation.classical = hybrid_navigation(result.linear.timeSec, ...
        result.linear.specificForceClassicalA,attitude,cfg.platform.gravityN,initial);
    result.navigation.fusion = hybrid_navigation(result.linear.timeSec, ...
        result.linear.specificForceFusionA,attitude,cfg.platform.gravityN,initial);
    % Numerical benchmark isolates integration error from sensor/calibration error.
    result.navigation.idealSpecificForceBenchmark = hybrid_navigation(result.linear.timeSec, ...
        result.linear.specificForceTruthA,attitude,cfg.platform.gravityN,initial);
end
