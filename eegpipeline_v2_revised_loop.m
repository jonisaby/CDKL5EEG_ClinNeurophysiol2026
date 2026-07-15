
myFolder = [''];

filePattern = fullfile(myFolder, '*.edf');
theFiles = dir(filePattern);
for k = 1 : length(theFiles)
 baseFileName = theFiles(k).name;
 fullFileName = fullfile(theFiles(k).folder, baseFileName);
  fprintf(1, 'Now reading %s\n', fullFileName);
  

% Import data and extract sampling frequency
[info,eeg] = edfread(fullFileName); % import data
Fs = info.frequency(1,1); % extract sampling frequency
ecg = []; % extract the ECG trace

% Cutting some data

% Rereference the data
[bipolar_montage,bipolar_labels,laplacian_montage,laplacian_labels] = rereference_scheme2(eeg);

% Filter the data
[filted_bipolar,filted_laplacian,filted_ecg] = filtermyeeg2(bipolar_montage,laplacian_montage,ecg,Fs);

% Extract good segments of data for calculations
rejection_bin_ins = 0.5; % size of rejection bin in s
calculation_bin_ins = 4; % size of calculation bin in s
amplitude_rejection = 200; % threshold of amplitude-based rejection
z_set = 5; % standard deviation set for RMS/LL
features = 2; % number of features we are using (2, RMS and LL)

[bipolar_segments_for_calcs,bipolar_storage] = rejection(filted_bipolar,...
      rejection_bin_ins,calculation_bin_ins,Fs,z_set,features,amplitude_rejection);
[laplacian_segments_for_calcs,laplacian_storage] = rejection(filted_laplacian,...
    rejection_bin_ins,calculation_bin_ins,Fs,z_set,features,amplitude_rejection);

% Quantitative EEG
% Amplitude-based calculations
[bipolar_amp_calcs] = amplitude_params_v2(bipolar_segments_for_calcs);
[laplacian_amp_calcs] = amplitude_params_v2(laplacian_segments_for_calcs);

% Power spectral-based calculations
[bipolar_power_calcs] = power_params2_loglog1f(bipolar_segments_for_calcs,Fs);
[laplacian_power_calcs] = power_params2_loglog1f(laplacian_segments_for_calcs,Fs);

total_min_in_record = size(filted_bipolar,2)/(60*Fs);

total_min_kept_bipolar = size(bipolar_storage,1)*calculation_bin_ins/60;
total_min_reject_bipolar =  total_min_in_record - total_min_kept_bipolar;

total_min_kept_laplacian =  size(laplacian_storage,1)*calculation_bin_ins/60;
total_min_reject_laplacian =  total_min_in_record - total_min_kept_laplacian;

% Assembling all Quantitative EEG calculations into a saveable object
patient.bipolar_amp = bipolar_amp_calcs;
patient.bipolar_power = bipolar_power_calcs;
patient.laplacian_amp = laplacian_amp_calcs;
patient.laplacian_power = laplacian_power_calcs;
patient.storage_bipolar = bipolar_storage;
patient.storage_laplacian = laplacian_storage;
patient.bipolar_channels = bipolar_labels;
patient.laplacian_channels = laplacian_labels;
patient.Fs = Fs;
patient.total_min = total_min_in_record;
patient.total_min_bp = total_min_kept_bipolar;
patient.total_min_lap = total_min_kept_laplacian;

filename = baseFileName;
filename2 = strrep(filename, '.edf', '.mat');
save(['' filename2],'patient');

end



