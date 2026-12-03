clc;
clear;
close all;

%% Define Prarmeters
c = 3e8;
fc = 2.253e9;
B = 178e6;
Tchirp = 1/65;
fs = 50e3;
K = B / Tchirp;

chirpCount = 128;
chirpSampleCount = floor(Tchirp * fs);

%% Define Targets and Simulate

%Define targets:
dTars = [60.3, 70.2, 82.7, 55.3];
vTars = [0.1, 0.2, 0, 0.2];

tarCount = length(dTars);

% Simulate:
tChirpStart = (0:chirpCount - 1) * Tchirp; % Start time of each chirp
tInChirp = (0:chirpSampleCount - 1)' / fs; % Duration from current chirp

sIf = zeros(chirpSampleCount, chirpCount);

phi = @(t)2 * pi * (fc .* t + K .* t.^2/2);

for tarIdx = 1:tarCount
    d0 = dTars(tarIdx);
    v = vTars(tarIdx);

    t = tChirpStart + tInChirp;
    tau = 2 * (d0 + v * t) / c;

    % Use formular IF = Acos(2pi * fc * tau + 2pi * K * tau * t + pi * K * tau^2)
    % Ignore item pi * K * tau^2
    sIf = sIf + cos(2 * pi * tau .* (fc + K .* tInChirp));
end

clear("d0","v","t","tau");
