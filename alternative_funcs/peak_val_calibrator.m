function [realPeakVal, needFilter, filterStateStruct] = peak_val_calibrator(filterStateStruct, ctsKeyContent, peakVals, outputCurr, baseWaveEffVal, igbtPeakVal, cableLen)
baseWaveEffVal = sqrt(mean(baseWaveEffVal .^ 2));
realPeakVal    = max(peakVals) * outputCurr / baseWaveEffVal;
if igbtPeakVal <= realPeakVal
  needFilter = 1;
else
  needFilter = 0;
end

if igbtPeakVal <= realPeakVal + 0.2 * outputCurr * sqrt(2)
  need1d2OverloadFilter = 1;
else
  need1d2OverloadFilter = 0;
end

if ~isfield(filterStateStruct, "simulationNames")
  filterStateStruct.("simulationNames") = [];
end

if ~isfield(filterStateStruct, "needFilter")
  filterStateStruct.("needFilter")      = [];
end

if ~isfield(filterStateStruct, "realPeakVal")
  filterStateStruct.("realPeakVal")     = [];
end

if ~isfield(filterStateStruct, "actualPeakVal")
  filterStateStruct.("actualPeakVal")   = [];
end

if ~isfield(filterStateStruct, "baseWaveEffVal")
  filterStateStruct.("baseWaveEffVal")  = [];
end

if ~isfield(filterStateStruct, "cableLen")
  filterStateStruct.("cableLen")        = [];
end

if ~isfield(filterStateStruct, "outputCurrent")
  filterStateStruct.("outputCurrent")        = [];
end

if ~isfield(filterStateStruct, "onePointTwoOverloadNeedFilter")
  filterStateStruct.("onePointTwoOverloadNeedFilter")        = [];
end

if ~isfield(filterStateStruct, "igbtRatedCurr")
  filterStateStruct.("igbtRatedCurr")        = [];
end

filterStateStruct.("simulationNames")               = [filterStateStruct.("simulationNames"); ctsKeyContent];
filterStateStruct.("needFilter")                    = [filterStateStruct.("needFilter"); needFilter];
filterStateStruct.("onePointTwoOverloadNeedFilter") = [filterStateStruct.("onePointTwoOverloadNeedFilter"); need1d2OverloadFilter];
filterStateStruct.("realPeakVal")                   = [filterStateStruct.("realPeakVal"); realPeakVal];
filterStateStruct.("baseWaveEffVal")                = [filterStateStruct.("baseWaveEffVal"); baseWaveEffVal];
filterStateStruct.("cableLen")                      = [filterStateStruct.("cableLen"); cableLen];
filterStateStruct.("actualPeakVal")                 = [filterStateStruct.("actualPeakVal"); peakVals];
filterStateStruct.("outputCurrent")                 = [filterStateStruct.("outputCurrent"); outputCurr];
filterStateStruct.("igbtRatedCurr")                 = [filterStateStruct.("igbtRatedCurr"); igbtPeakVal];
end