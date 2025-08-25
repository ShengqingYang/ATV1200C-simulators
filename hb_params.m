clc;
clear;
close all;
warning('off');
% bdclose('all');
restoredefaultpath;
savepath;
info = rendererinfo;
if ~contains(info.Vendor, "NVIDIA")
  set(0, 'DefaultFigureRenderer', 'painters');
end
%% loading path
addpath("h_bridge");
addpath("power_cell");
addpath("params_of_load");
addpath("loss_calculation");
addpath("transformer");
addpath("simulink_models");
addpath("spectral_analysis");
addpath("device_params");
addpath("alternative_funcs");
%%
set_temp_dir();
osType                                                 = operating_system_type_curier();
[sysParamsStruct, simConditionStruct, simParamsStruct] = read_sim_params("device_params.xlsx");
%% Parametereinstellung fuer das ganze Geraet
seriesResistancePowerCell        = 3.75e-5;
seriesInductancePowerCell        = 4.28e-8;
parallelResistancePowerCell      = 0.1e-9;
parallelInductancePowerCell      = 4.7e-10;

seriesResistanceMachineInput     = 1e-9;
seriesInductanceMachineInput     = 1e-9;
parallelResistanceMachineInput   = 1e-9;
parallelCapacitanceMachineInput  = 0;

seriesResistanceMachineOutput    = 1e-9;
seriesInductanceMachineOutput    = 1e-9;
parallelResistanceMachineOutput  = 1e-9;
parallelCapacitanceMachineOutput = 0;

snubberResistanceIGBT            = 1e4;
snubberCapacitanceIGBT           = inf;
snubberResistanceFWD             = 1e4;
snubberCapacitanceFWD            = inf;
snubberResistanceRect            = 1e4;
snubberCapacitanceRect           = inf;
%% Parameters for power devices
forwardingVoltageIGBT            = 0.01;
forwardingVoltageFWD             = 0.01;
forwardingVoltageRect            = 0.01;

slopeResistanceIGBT              = 1e-4;
slopeResistanceFWD               = 1e-4;
slopeResistanceRect              = 1.75e-4;
busVoltageInit                   = 740 * sqrt(2);
%% configuration
enableTransPhasesCalc         = 4;     % 1: generate new unbalanced transformer phases    2: load existing transformer phases 3: use parameters from manufacturers 4: ideal parameters
enableTransParamsCalc         = 4;     % 1: generate new unbalanced transformer impedance 2: load existing impedance          3. use parameters from manufacturers 4: ideal parameters
transformerImpedanceSelection = 2;
powerControl                  = 1;
shortVolRatioCalc             = false;

secondaryVoltageGenMeothod    = 4;
secondaryVoltageTolerance     = 10e-2;
transformerCalcM              = 2;
pickTimeParamsters            = 1;
%% Temporal parameters:
switch pickTimeParamsters
  case 1 % Current analysis
    T_start                = 0;
    T_end                  = 0.6; % For special working condition, This shall be 0.13
    plotRetard             = 0.52;
    plotPreact             = 0;
  case 2 % General parameter analysis
    T_start                = 0;
    T_end                  = 0.2; % For special working condition, This shall be 0.13
    plotRetard             = 0.16;
    plotPreact             = 0;

  case 3 % Output voltage analysis, used for severe operating condition
    T_start                = 0;
    T_end                  = 0.12; % For special working condition, This shall be 0.13
    plotRetard             = 0.04;
    plotPreact             = 0;
end

deadTime               = 2; % us
T_step                 = 0.001;
% T_step                 = 100;
%% Power source parameters
ovc                    = 1;
tapping                = 0; % Percentage
gridFreq               = 50;                        % [Hz]  frequency of grid electicity
igbtParallelNum        = 1;
fwdParallelNum         = igbtParallelNum;
voltCalibratingRef     = 2800;   % This refers to voltage sustainability of IGBT of 4500V.
%% Modulation parameters
harmonicWaveInjection                = 1;
% modulationDegree                     = 1.03;   % power factor = 0.88 1.08

triangleWaveFreq                     = 610;
deltaPhaseBaseWave                   = 0;
deltaPhaseTriangleWave               = 0;
%% Conduction loss parameters

% All parameters above are set for simulation model
%% Switch loss parameters
% minimum value for switch loss
switchOnLossThreshold  = 0;
switchOffLossThreshold = 0;
recoveryLossThreshold  = 0;
%% Load parameters
L            = 6.4e-3;
ifplot       = false;

simLength    = sysParamsStruct.dataLen;

powerFactors = zeros(simLength, 1);

for powerfactorId = 1 : simLength
  powerFactors(powerfactorId) = (powerfactorId - 1) * 1 / (simLength - 1);
end

maxVoltCap           = zeros(size(powerFactors));
minVoltCap           = zeros(size(powerFactors));
avrVoltCap           = zeros(size(powerFactors));
percOver2800         = zeros(size(powerFactors));
percOver3000         = zeros(size(powerFactors));

totalEffectiveValues = [];
simNames             = [];
%% Data recording initializing
currTendencyStruct   = struct();
filterStateStruct    = struct();
%% Alternative parameter and functions
maxCableLen              = 5e2;
cableSimLen              = 1;

distrResZeroSeq          = 0.001;
distrIndZeroSeq          = 4.1e-3;
distrCapZeroSeq          = 0.01e-6;
%% Filter parameter calc
maxVoltDropinPercentage  = 1.63;
seriesResistanceFilter   = 1e-6;
filterBypass             = 1;
%%
simStartLength           = 1;
simEndLength             = simLength;
cableStartLen            = 1;
cableEndLen              = cableSimLen;
%% Running!
for numSim = simStartLength : simEndLength
  effCurrVals = zeros(cableSimLen, 1);
  cableLens   = zeros(cableSimLen, 1);
  for cableSim = 1 : cableSimLen
    if cableSimLen ~= 1
      cableSimSlope = (maxCableLen - 10) / (cableSimLen - 1);
      cableSimBias  = 1 - cableSimSlope;
      cableLen      = cableSimSlope * cableSim + cableSimBias;
    else
      cableLen      = maxCableLen;
    end
    
    close all;
    
    numLevels              = sysParamsStruct.numLevels(numSim);
    ratedVoltage           = sysParamsStruct.outputVoltage(numSim);
    ratedGridVoltage       = sysParamsStruct.outputVoltage(numSim) * (1 + tapping * 1e-2);
    gridVoltageEffect      = sysParamsStruct.outputVoltage(numSim);
    inputEffectiveVoltage  = sysParamsStruct.secondaryVoltage(numSim);
    outputCurrent          = sysParamsStruct.outputCurrent(numSim);

    modulationDegree       = simConditionStruct.modulationDegree(numSim);
    outputFreq             = simConditionStruct.outputFreq(numSim);
    loadingPercentage      = simConditionStruct.loadingRate(numSim);

    dt                     = simParamsStruct.deltaT(numSim);

    modulationDegree = modulation_factor_compensation(pwd, ratedGridVoltage, outputCurrent, cableLen, modulationDegree);
    simName  = sprintf("hb_simulink_%d_level.slx", numLevels);
    simNames = [simNames, simName]; %#ok<AGROW>
    gridVoltageAmplitude   = gridVoltageEffect * sqrt(2) / sqrt(3);

    U = inputEffectiveVoltage * sqrt(2) * numLevels;    % [V]   Amplitude of U-phase from grid
    V = inputEffectiveVoltage * sqrt(2) * numLevels;    % [V]   Amplitude of V-phase from grid
    W = inputEffectiveVoltage * sqrt(2) * numLevels;    % [V]   Amplitude of W-phase from grid
    [baseWavePhases, triangleWavePhases] = get_modulation_phases(deltaPhaseBaseWave, deltaPhaseTriangleWave, numLevels);

    gridAmplitudes         = [gridVoltageAmplitude, gridVoltageAmplitude, gridVoltageAmplitude];
    gridPhases             = [0, 120, 240] + 99;

    primaryVoltage         = gridVoltageAmplitude / sqrt(2) * sqrt(3);
    ratedSecondaryVoltage  = inputEffectiveVoltage * gridVoltageEffect / ratedGridVoltage;

    equiResistanceBusCap   = 1e-4;
    dischargeResistance    = 18e3;
    capacitanceBusCap      = sysParamsStruct.busCap(numSim);
    cornerFreq             = sysParamsStruct.numLevels(numSim) * triangleWaveFreq * 1e3;
    
    capacitanceAmpereRatio = capacitanceBusCap / outputCurrent;

    distrRes               = sysParamsStruct.distrRes(numSim);
    distrInd               = sysParamsStruct.distrInd(numSim);
    distrCap               = sysParamsStruct.distrCap(numSim);

    [seriesInductanceFilter, seriesCapacitanceFilter] = filter_params_calc(ratedVoltage, outputCurrent, outputFreq, maxVoltDropinPercentage, cornerFreq);

    [T_start, T_end, lengthHeader, lengthEnd]         = sim_temporal_params_calc(T_start, T_end, plotRetard, plotPreact, gridFreq, outputFreq);
  
    loadVoltage                    = ratedVoltage;

    transformerDeltaPhase          = 0;
    switch transformerImpedanceSelection
      case 1
        [equiTransImpedance, equiTransOpenCircuitImpedance, imagRealRatio] = manufacturer_imag_real_ratio(numLevels);
      case 2
        equiTransImpedance              = 6;
        equiTransOpenCircuitImpedance   = 0.7;
        imagRealRatio                   = [2.32, 3.41];
    end

    equiTransImpedances                 = [equiTransImpedance * 1e-2, equiTransOpenCircuitImpedance * 1e-2];

    [loadResistance, loadInductance, performanceVector] = load_params_calc(loadVoltage, outputCurrent, loadingPercentage, outputFreq);
    powerFactor                         = performanceVector(3);
%% Transformer parameters
  
    transName                         = "BD20000";
    [databankPath, saveFilePath]      = get_loss_path(pwd, inputEffectiveVoltage, outputCurrent, powerControl, numLevels, cableLen);

    secondaryVoltage                  = get_secondary_voltage(secondaryVoltageGenMeothod, savepath, secondaryVoltageTolerance, ratedSecondaryVoltage, numLevels);

    switch enableTransPhasesCalc
      case 1 % generate new parameters
        trPhaseStochastikProzent      = 40e-2;
        transformerPhaseShifts        = get_transformer_phases(transformerDeltaPhase, numLevels, true, trPhaseStochastikProzent);
        % save(databankPath + "transformerPhaseShifts.mat", "transformerPhaseShifts");
        save_trans_params(transformerPhaseShifts, databankPath, transName, numLevels, 2);
      case 2 % load existing parameters
        transformerPhaseShifts        = get_existing_trans_phases(osType, saveFilePath, databankPath, transName);
      case 3 % use manufacturer's parameters
        useRealVals                   = true;
        pickWhich                     = 2;
        plusOrMinus                   = 1;
        transformerPhaseShifts        = manufacturer_transformer_phases(numLevels, useRealVals, pickWhich, plusOrMinus);
      case 4 % use ideal configuration
        trPhaseStochastikProzent      = 0;
        transformerPhaseShifts        = get_transformer_phases(transformerDeltaPhase, numLevels, true, trPhaseStochastikProzent);
    end

    transformerNominalPower         = sysParamsStruct.capacity(numSim);
    impedanzStochastikProzent       = 0;
    [L_trans_Dayu, R_trans_Dayu]    = transformer_params_calc(primaryVoltage, ratedSecondaryVoltage, outputCurrent, gridFreq, imagRealRatio, ...
                                                          equiTransImpedances, numLevels, impedanzStochastikProzent);
 
    save_trans_params([L_trans_Dayu, R_trans_Dayu], databankPath, transName, numLevels, 1);
%% Simulation and calibration for data processing
    tic;
    sim(simName, [T_start, T_end]);
    clc;
    toc;
%% Gather data and parameters
    projectName                    = "GenVII";
    workspaceName                  = "base";
    structSimData                  = gather_data_from_workspace(workspaceName, numLevels, transformerCalcM);

    condLossParams                 = [forwardingVoltageIGBT, forwardingVoltageFWD, forwardingVoltageRect, ...
                                    0, 0, 0];
    thresholds                     = [-1, 10];
    systemParams                   = [dt, powerFactor];
    switchLossParams               = [switchOnLossThreshold, switchOffLossThreshold, recoveryLossThreshold, inputEffectiveVoltage * sqrt(2) / voltCalibratingRef];
    startCurrThreshold             = 0;
    % Calculating
  
    dissipation_calc(tout, numLevels, numSim, databankPath, saveFilePath, systemParams, condLossParams, switchLossParams, thresholds, structSimData, lengthHeader, lengthEnd, [igbtParallelNum, fwdParallelNum]);
  
    % Capacitor analysis
    timeSeriesForCapCalc           = tout(floor(length(tout) * lengthHeader(2)) : end);
    cap_volt_ser                   = CAP_VOLT_11_A(floor(length(CAP_VOLT_11_A) * lengthHeader(2)) : end);

    % thdMainsCapacitor    = single_phase_spectral(timeSeriesForCapCalc, cap_volt_ser_dayu, 'w', 1e4, 0);
    [maxVoltageCap, minVoltageCap, averageVoltageCap, percentageOver2800, percentageOver3000] = plot_mains_capacitor_voltage(structSimData,          ...
                                                                                                                           timeSeriesForCapCalc,   ...
                                                                                                                           cap_volt_ser,           ...
                                                                                                                           powerFactor,            ...
                                                                                                                           capacitanceAmpereRatio, ...
                                                                                                                           ovc,                    ...
                                                                                                                           ifplot,                 ...
                                                                                                                           [1200, 1700],           ...
                                                                                                                           pwd,                    ...
                                                                                                                           lengthHeader(2));
    % clear structSimData structPolynoms;
    maxVoltCap(numSim)   = maxVoltageCap;
    minVoltCap(numSim)   = minVoltageCap;
    avrVoltCap(numSim)   = averageVoltageCap;
    percOver2800(numSim) = percentageOver2800;
    percOver3000(numSim) = percentageOver3000;
%%
    % fprintf(".\n", numPowerFactor);

    plotFreqGrenz         = 5e4;
    hammingFreqGrenz      = 0;
    if shortVolRatioCalc == true
      shortVolRatio       = get_short_volume_ratio(gridVoltageEffect, outputCurrent, equiTransImpedance);
    else
      shortVolRatio       = sqrt(2);
    end
    outputStruct          = spectral_calc(structSimData, tout, numSim, plotFreqGrenz, hammingFreqGrenz, ...
                                          'd', outputFreq, gridFreq, pwd, numLevels, shortVolRatio, lengthHeader, ...
                                          lengthEnd, [powerControl, outputCurrent, ifplot, cableLen]);
    
  %%
    get_cap_harmonic_distr(numLevels, ...
                           structSimData, ...
                           tout, ...
                           outputFreq, ...
                           outputStruct.effectiveValues(3), ...
                           osType, ...
                           pwd, ...
                           [outputCurrent, inputEffectiveVoltage, cableLen], ...
                           [powerControl, ifplot, 1], ...
                           lengthHeader, ...
                           lengthEnd, ...
                           0);
    get_cap_harmonic_distr(numLevels, ...
                           structSimData, ...
                           tout, ...
                           outputFreq, ...
                           outputStruct.effectiveValues(1), ...
                           osType, ...
                           pwd, ...
                           [outputCurrent, inputEffectiveVoltage, cableLen], ...
                           [powerControl, ifplot, 2], ...
                           lengthHeader, ...
                           lengthEnd, ...
                           0);
    fprintf(">> Simulation No. %d: Input current = %.2fA, output current = %.2fA, output voltage = %.2fV.\n", ...
            (numSim - simStartLength) * (cableEndLen - cableStartLen + 1) + cableSim, outputStruct.effectiveValues(2), outputStruct.effectiveValues(3), outputStruct.effectiveValues(1));
    totalEffectiveValues  = [totalEffectiveValues; outputStruct.effectiveValues]; %#ok<AGROW>
  %%
    effCurrVals(cableSim) = outputStruct.effectiveValues(3);
    cableLens(cableSim)   = cableLen;
    ctsKeyContent = sprintf("volt%dVCurr%dA", ratedVoltage, outputCurrent);
    % currTendencyStruct.(ctsKeyContent) = effCurrVals;
    % currTendencyStruct.("cableLens")   = cableLens;
    [realPeakVal, needFilter, filterStateStruct] = peak_val_calibrator(filterStateStruct, ctsKeyContent, outputStruct.outputCurrPeakVals, outputCurrent, outputStruct.baseWaveEffValOutCurr, sysParamsStruct.igbtPeakVal(numSim), cableLen);
  end
  % ctsKeyContent = sprintf("volt%dVCurr%dA", ratedVoltage, outputCurrent);
  currTendencyStruct.(ctsKeyContent) = effCurrVals;
  currTendencyStruct.("cableLens")   = cableLens;
  % [realPeakVal, needFilter, filterStateStruct] = peak_val_calibrator(filterStateStruct, ctsKeyContent, outputStruct.outputCurrPeakVals, outputCurrent, outputStruct.baseWaveEffValOutCurr, sysParamsStruct.igbtPeakVal);
  
end
%% Pack all data
[filePathCap, filePathLoss, filePathTrans] = get_cap_saving_path(enableTransParamsCalc, osType);
%%
display_curr_tendency(currTendencyStruct, pwd, 0, ifplot);
%%
save_need_filter_list(pwd, filterStateStruct);
%% Data saver
save_mains_capacitor_info(powerFactors, maxVoltCap, minVoltCap, avrVoltCap, percOver2800, percOver3000, filePathCap);
save_effective_values(totalEffectiveValues, pwd, numLevels, [powerControl, outputCurrent]);
for i = 1 : length(simNames)
  delete(strcat(simNames(i), "c"));
end
%% plotters  

readWaveFileOnly = false;

if readWaveFileOnly == true
  numLevels     = 5;
  outputCurrent = 560;
end