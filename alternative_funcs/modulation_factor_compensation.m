function modulationDegree = modulation_factor_compensation(filepath, ratedVoltage, ratedCurr, cableLen, modulationDegree)
if ispc == 1
  currTendencyStr = load(filepath + "\device_params\currentCompensation.mat");
else
  currTendencyStr = load(filepath + "/device_params/currentCompensation.mat");
end
currTendencyStruct = currTendencyStr.currTendencyStruct;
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
  
  if voltCurrParams(1) == ratedVoltage && voltCurrParams(2) == ratedCurr
    for i = 2 : length(cableLens)
      if cableLen >= cableLens(i - 1) && cableLen < cableLens(i)
        modulationCompensation = 1 / interpolator(cableLen, cableLens(i - 1), currents(i - 1), cableLens(i), currents(i));
        if modulationCompensation * modulationDegree >= 1.15
          modulationDegree = 1.15;
        else
          modulationDegree = modulationCompensation * modulationDegree;
        end
        break;
      end
    end
  end
end

end

function curr = interpolator(cableLen, cableLen1, curr1, cableLen2, curr2)
slope = (curr2 - curr1) / (cableLen2 - cableLen1);
bias  = curr2 - slope * cableLen2;
curr  = slope * cableLen + bias;
end