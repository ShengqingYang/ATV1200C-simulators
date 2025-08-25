function [databankPath, saveFilePath] = get_loss_path(basePath, inputVoltage, outputCurr, powerControl, numLevels, cableLen)
%% Current level regulating
if outputCurr <= 80
  outputCurr = 80;
elseif outputCurr <= 560
  outputCurr = 560;
% elseif outputCurr <= 1250
%   outputCurr = 1250;
else
  outputCurr = 1250;
end
%% get path
ostype         = evalin("base", "osType");
if ostype == "windows"
  databankPath = sprintf('%s\\powerDevices\\%dA\\%dV\\', basePath, outputCurr, inputVoltage);
else
  databankPath = sprintf('%s/powerDevices/%dA/%dV/', basePath, outputCurr, inputVoltage);
end

switch powerControl
  case 1
    pcMethod = "QChange";
  case 2
    pcMethod = "CurrChange";
end
if ostype == "windows"
  saveFilePath = sprintf("%s\\simulation_results\\LossFiles\\%dA\\%s%dLevels\\%.2fm\\", basePath, outputCurr, pcMethod, numLevels, cableLen);
else
  saveFilePath = sprintf("%s/simulation_results/LossFiles/%dA/%s%dLevels/%.2fm/", basePath, outputCurr, pcMethod, numLevels, cableLen);
end
end