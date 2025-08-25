function display_curr_tendency(currTendencyStruct, workingFolder, ifsave, ifplot)
names   = fieldnames(currTendencyStruct);
nameLen = length(names);
cableLens = currTendencyStruct.cableLens;
for nameNum = 1 : nameLen
  name = names{nameNum};
  if name == "cableLens"
    continue;
  end
  
  voltCurrParams = str2double(regexp(names{nameNum}, "\d*\.?\d*", "match"));
  currents       = currTendencyStruct.(name) / voltCurrParams(2);
  if ifplot == true
    curr_tendency_ploter(cableLens, currents, voltCurrParams);
  end
end

if ifplot == true
  figure;
  legends = [];
  for nameNum = 1 : nameLen
    name = names{nameNum};
    if name == "cableLens"
      continue;
    end
    voltCurrParams = str2double(regexp(names{nameNum}, "\d*\.?\d*", "match"));
    legends        = [legends, sprintf("Rated voltage %dV, dated current %dA", voltCurrParams(1), voltCurrParams(2))]; %#ok<*AGROW>
    currents       = currTendencyStruct.(name) / voltCurrParams(2);
    plot(cableLens, currents);
    hold on;
  end
  legend(legends);
  xlabel("Cable length [m]");
  ylabel("Amplitude [A]");
end

if ifsave == 1
  if ispc == 1
    save(workingFolder + "\device_params\currentCompensation.mat", "currTendencyStruct");
  else
    save(workingFolder + "/device_params/currentCompensation.mat", "currTendencyStruct");
  end
end
end

function curr_tendency_ploter(cableLens, currents, voltCurrParams)
figure;
plot(cableLens, currents);
title(sprintf("Current range with rated voltage %dV and current %dA", voltCurrParams(1), voltCurrParams(2)), "FontWeight", "bold");
grid on;
xlabel("Cable length [m]");
ylabel("Amplitude [A]");
end