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
dTars = [60.3, 70, 55];
vTars = [0.3, 0.5, -1];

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
[peakHeigh, peakBeatIdx, peakDoppIdx] = findpeaks2(X2D, 10000);

[~, sortedPeakIdx] = sort(peakHeigh, "descend");

tarBeatIdx = peakBeatIdx(sortedPeakIdx(1:tarCount));
tarDoppIdx = peakDoppIdx(sortedPeakIdx(1:tarCount));

clear("peakHeigh","peakDisIdx","peakVecIdx","sortedPeakIdx");

%% Calculate Velocity
doppIdxCount = size(X2D, 2);
fd = (tarDoppIdx - floor(doppIdxCount / 2) - 1) / (doppIdxCount * Tchirp);
velocity = fd * c / (2 * fc);

%% Calculate Distant
beatIdxCount = size(X2D, 1);
fb = (tarBeatIdx - 1) * fs / (2 * beatIdxCount);
distant = c * (fb - fd) / (2 * K);
distantIni = distant - velocity .* (tChirpStart(tarDoppIdx) + tInChirp(tarBeatIdx)');

%% Display Result and Plot
% Display:
fprintf("Target\tR\tR_0\tv\n-\t-\t-\t-\n");

for tarIdx = 1:tarCount
    fprintf("%d\t%.2f m\t%.2f m\t%.2f m/s\n", tarIdx, distant(tarIdx), distantIni(tarIdx), velocity(tarIdx));
end

%Plot:
beatFreqRange = (1:beatIdxCount) * fs / (2 * beatIdxCount);
doppFreqRange = (((1:doppIdxCount) - floor(doppIdxCount / 2) - 1) / (doppIdxCount * Tchirp));
[beatFreqAxis, doppFreqAxis] = meshgrid(beatFreqRange, doppFreqRange);

hold on;
plot3(beatFreqAxis, doppFreqAxis, X2D);
title("Figure D.1: Frequency Analyze of IF Signal");
xlabel("$f_{beat}$ (Hz)");
ylabel("$f_{doppler}$ (Hz)");
zlabel("2D-FFT Response of IF Signal");
xlim([0, 1e4]);
ylim([-30, 30]);

for tarIdx = 1:tarCount
    curtbeatFreqIdx = beatFreqRange(tarBeatIdx(tarIdx));
    curtDoppFreqIdx = doppFreqRange(tarDoppIdx(tarIdx));
    note = sprintf("Target %d\n$f_{beat}=%.2f\\,\\mathrm{Hz}$\n$f_{doppler}=%.2f\\,\\mathrm{Hz}$", tarIdx, fb(tarIdx), fd(tarIdx));
    text(curtbeatFreqIdx + 100, curtDoppFreqIdx + 1, X2D(tarBeatIdx(tarIdx), tarDoppIdx(tarIdx)), note);
    plot3(curtbeatFreqIdx, curtDoppFreqIdx, X2D(tarBeatIdx(tarIdx), tarDoppIdx(tarIdx)), "x");
end

grid on;

view(30, 15)
hold off;

%Print:
print(".\output\Figure_Problem_D", "-dsvg", "-vector");
