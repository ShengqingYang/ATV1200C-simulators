function [sysParamsStruct, simConditionStruct, simParamsStruct] = read_sim_params(fileName)
%%
[num, ~, ~]   = xlsread(fileName, "ratedParameters"); %#ok<*XLSRD> 

sysParamsStruct = struct();

sysParamsStruct.("outputVoltage")    = num(:, 1) * 1e3;
sysParamsStruct.("outputCurrent")    = num(:, 2);
sysParamsStruct.("capacity")         = num(:, 3) * 1e3;
sysParamsStruct.("distrRes")         = num(:, 4);
sysParamsStruct.("distrCap")         = num(:, 5) * 1e-6;
sysParamsStruct.("distrInd")         = num(:, 6) * 1e-3;
sysParamsStruct.("busCap")           = num(:, 7) * 1e-6;
sysParamsStruct.("igbtPeakVal")      = num(:, 8);
sysParamsStruct.("numLevels")        = num(:, 9);
sysParamsStruct.("secondaryVoltage") = num(:, 10);
sysParamsStruct.("modulationDegree") = num(:, 11);

sysParamsStruct.("dataLen")          = length(sysParamsStruct.capacity);
%%
[num, ~, ~]   = xlsread(fileName, "workingConditions");

simConditionStruct = struct();
simConditionStruct.("outputFreq")       = num(:, 1);
simConditionStruct.("modulationDegree") = num(:, 2);
simConditionStruct.("loadingRate")      = num(:, 3) * 1e-2;
%%
[num, ~, ~]   = xlsread(fileName, "simParams");
simParamsStruct = struct();
simParamsStruct.("sampleFreq")          = num(:, 1);
simParamsStruct.("deltaT")              = num(:, 2);

end