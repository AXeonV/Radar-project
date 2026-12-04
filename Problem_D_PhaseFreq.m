clc;
clear;
% close all;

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
dTars = [60.3, 70.2];
vTars = [0.3, 0.5];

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

%% Estimate Distance Index
% FFT:
XInChirp = fft(sIf, [], 1);
XInChirp = XInChirp(1:floor(end / 2) + 1, :);

avgXInChirp = mean(abs(XInChirp), 2);

% plot(1:length(avgXInChirp), avgXInChirp);

% Find Peaks:
[peakHeight, peakIdx] = findpeaks(avgXInChirp);
[~, sortedIdx] = sort(peakHeight, "descend");
tarDisIdx = peakIdx(sortedIdx(1:tarCount));

clear("chirpIdx","peakHeight","peakIdx","sortedIdx","tarDisIdxs");

%% Calculate Velocity
% Calculate Phase Difference
phaseDiffs = nan(tarCount, chirpCount - 1);

for tarIdx = 1:length(tarDisIdx)
    curtTarDisIdx = tarDisIdx(tarIdx);
    phaseDiffs(tarIdx, :) = angle(XInChirp(curtTarDisIdx, 2:end) .* conj(XInChirp(curtTarDisIdx, 1:end - 1)));
end

phaseDiff = mean(phaseDiffs, 2); % Averange In All Chirps

%Calculate Velocity:
velocity = phaseDiff * c / (fc * Tchirp * 4 * pi);

%% Calculate Distance
fd = 2 * fc / (c ./ velocity + 1);
fb = (tarDisIdx - 1) * fs / (2 * chirpSampleCount);

distant = c * (fb' - fd) / K;

%% Display Result
fprintf("Target\tDistant\tVelocity\n-\t-\t-\n");

for tarIdx = 1:tarCount
    fprintf("%d\t%.2f m\t%.2f m/s\n", tarIdx, distant(tarIdx), velocity(tarIdx));
end
