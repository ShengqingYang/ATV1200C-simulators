function save_need_filter_list(filepath, filterStateStruct)
if ispc == 1
  dirName = filepath + "\simulation_results\need_filter_list";
else
  dirName = filepath + "/simulation_results/need_filter_list";
end

if ~exist(dirName, 'dir')
  mkdir(dirName);
end

if ispc == 1
  fileName = dirName + "\need_filter_list.xlsx";
else
  fileName = dirName + "/need_filter_list.xlsx";
end

dataTable = struct2table(filterStateStruct);

writetable(dataTable, fileName);

end