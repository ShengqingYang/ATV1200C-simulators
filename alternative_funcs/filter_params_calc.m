function [inductance, capacitance] = filter_params_calc(ratedVoltage, loadingCurrent, ratedFreq, maxVoltDropinPercentage, cornerFreq)
actualVoltDrop     = ratedVoltage * maxVoltDropinPercentage * 1e-2;
inductiveImpedance = actualVoltDrop / loadingCurrent / sqrt(3);
inductance         = inductiveImpedance / (2 * pi * ratedFreq);
capacitance        = 1 / ((2 * pi * cornerFreq) ^ 2 * inductance);
end