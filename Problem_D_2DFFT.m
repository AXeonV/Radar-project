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

%% 2D FFT
% Distant dimention frequency range: 0 ~ pi
% Velocity dimention frequency range: -pi ~ pi
X2D = abs(fft2(sIf));
X2D = fftshift(X2D(1:floor(end / 2) + 1, :), 2);

% [n, m] = meshgrid(1:size(X2D, 1), 1:size(X2D, 2));
% plot3(n, m, X2D);

% Find Peaks:
[peakHeigh, peakDisIdx, peakVecIdx] = findpeaks2(X2D, 10000);

[~, sortedPeakIdx] = sort(peakHeigh, "descend");

tarDisIdx = peakDisIdx(sortedPeakIdx(1:tarCount));
tarVecIdx = peakVecIdx(sortedPeakIdx(1:tarCount));

clear("peakHeigh","peakDisIdx","peakVecIdx","sortedPeakIdx");

%% Calculate Velocity
vecIdxCount = size(X2D, 2);
fd = (tarVecIdx - floor(vecIdxCount / 2) - 1) / (vecIdxCount * Tchirp);
velocity = fd * c / (2 * fc);

%% Calculate Distant
disIdxCount = size(X2D, 1);
fb = (tarDisIdx - 1) * fs / (2 * disIdxCount);
distant = c * (fb - fd) / (2 * K);

%% Display Result
fprintf("Target\tDistant\tVelocity\n-\t-\t-\n");

for tarIdx = 1:tarCount
    fprintf("%d\t%.2f m\t%.2f m/s\n", tarIdx, distant(tarIdx), velocity(tarIdx));
end
