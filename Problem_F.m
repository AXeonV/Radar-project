clc;
clear;
close all;

%% Prepare
% Load Signals:
load("fmcw_bonus_f.csv");
xIf = fmcw_bonus_f(:, 1);
sync = fmcw_bonus_f(:, 2);
syncLogic = logical(sync >= mean(sync));

% Define Constants:
c = 3e8;
fc = 2.253e9; % Hz
B = 178e6; % Hz
Tt = 1/65; % Triangle wave period, s
K = 2 * B / Tt; % Triangle wave slope, Hz/s
fs = 50e3; % Hz
lambda = c / fc;

%% Separate IF Signal
syncPosedge = ~syncLogic(1:end - 1) & syncLogic(2:end);
syncNegedge = syncLogic(1:end - 1) & ~syncLogic(2:end);
syncChange = syncPosedge + syncNegedge;

syncPosedgeIdx = find(syncPosedge) + 1;
syncNegedgeIdx = find(syncNegedge) + 1;
syncChangeIdx = find(syncChange) + 1;
clear("syncPosedge","syncNegedge","syncChange");

halfPeriodSampleCounts = syncChangeIdx(2:end) - syncChangeIdx(1:end - 1);
halfPeriodSampleCount = min(halfPeriodSampleCounts);
periodCount = length(syncPosedgeIdx) - 1;
clear("halfPeriodSampleCounts","syncChangeIdx");

xIfUp = zeros(halfPeriodSampleCount, periodCount); % Rise side of each period
xIfDo = zeros(halfPeriodSampleCount, periodCount); % Decline side of each period

for periodIdx = 1:periodCount
    xIfUpBuf = xIf(syncPosedgeIdx(periodIdx):syncNegedgeIdx(periodIdx) - 1);
    xIfDoBuf = xIf(syncNegedgeIdx(periodIdx):syncPosedgeIdx(min(periodIdx + 1, end)) - 1);

    xIfUp(:, periodIdx) = xIfUpBuf(1:halfPeriodSampleCount);
    xIfDo(:, periodIdx) = xIfDoBuf(1:halfPeriodSampleCount);
end

clear("periodIdx","syncPosedgeIdx","syncNegedgeIdx","xIfUpBuf","xIfDoBuf");

%% Estimate Distant Index
% Add Window
window = hann(halfPeriodSampleCount);

% FFT:
XUp = fft(xIfUp .* window, [], 1);
XUp = XUp(1:floor(end / 2) + 1, :);
XDo = fft(xIfDo .* window, [], 1);
XDo = XDo(1:floor(end / 2) + 1, :);
XPositiveSampleCount = size(XUp, 1);

clear("window")

% Remove DC:
% Parameters:
dcFreqIdxLim = 4;
XUp(1:dcFreqIdxLim, :) = 0;
XDo(1:dcFreqIdxLim, :) = 0;

% Index Gate:
% Parameters:
loLimIdx = 27; % 27
upLimIdx = 57; % 57

loLimIdx = max(loLimIdx, 2);
upLimIdx = min(upLimIdx, XPositiveSampleCount - 1);

XUpFilted = abs(XUp);
XDoFilted = abs(XDo);
XUpFilted([1:loLimIdx - 1, upLimIdx + 1:end], :) = 0;
XDoFilted([1:loLimIdx - 1, upLimIdx + 1:end], :) = 0;

% CFAR:
% Parameters:
Pfa = 1e-1; % 1e-1
guardRadius = 8; % 8
serachRadius = 1; % 1

PUpFilted = XUpFilted.^2;
PDoFilted = XDoFilted.^2;

fbIdxUp = nan(1, periodCount);
[~, fbIdxUp(1)] = max(PUpFilted(:, 1));
fbIdxDo = nan(1, periodCount);
[~, fbIdxDo(1)] = max(PDoFilted(:, 1));

fbIdxUpMap = logical(false(XPositiveSampleCount, periodCount));
fbIdxDoMap = logical(false(XPositiveSampleCount, periodCount));

for periodIdx = 2:periodCount

    searchRangeUp = max(fbIdxUp(periodIdx - 1) - serachRadius, loLimIdx):min(fbIdxUp(periodIdx - 1) + serachRadius, upLimIdx);
    searchRangeDo = max(fbIdxDo(periodIdx - 1) - serachRadius, loLimIdx):min(fbIdxDo(periodIdx - 1) + serachRadius, upLimIdx);

    for idxIdx = searchRangeUp
        refRange = [loLimIdx:max(idxIdx - guardRadius, loLimIdx), min(idxIdx + guardRadius, upLimIdx):upLimIdx];
        refCount = length(refRange);
        threshFactor = refCount * (Pfa^(-1 / refCount) - 1);

        refPowerUp = PUpFilted(refRange, periodIdx);
        threshUp = threshFactor * mean(refPowerUp);
        fbIdxUpMap(idxIdx, periodIdx) = PUpFilted(idxIdx, periodIdx) > threshUp;
    end

    for idxIdx = searchRangeDo
        refRange = [loLimIdx:max(idxIdx - guardRadius, loLimIdx), min(idxIdx + guardRadius, upLimIdx):upLimIdx];
        refCount = length(refRange);
        threshFactor = refCount * (Pfa^(-1 / refCount) - 1);

        refPowerDo = PDoFilted(refRange, periodIdx);
        threshDo = threshFactor * mean(refPowerDo);
        fbIdxDoMap(idxIdx, periodIdx) = PDoFilted(idxIdx, periodIdx) > threshDo;
    end

    fbIdxUps = find(fbIdxUpMap(:, periodIdx));

    if isempty(fbIdxUps)
        fbIdxUp(periodIdx) = fbIdxUp(periodIdx - 1);
    else
        fbIdxUp(periodIdx) = round(mean(fbIdxUps));
    end

    fbIdxDos = find(fbIdxDoMap(:, periodIdx));

    if isempty(fbIdxDos)
        fbIdxDo(periodIdx) = fbIdxDo(periodIdx - 1);
    else
        fbIdxDo(periodIdx) = round(mean(fbIdxDos));
    end

end

clear("searchRangeUp","searchRangeDo","periodIdx","idxIdx","refRange","refCount","refPowerUp","refPowerDo","threshFactor","threshDo","threshUp","fbIdxUps","fbIdxDos");
clear("loLimIdx","upLimIdx","XUpFilted","XDoFilted");
clear("Pfa","guardRadius","serachRadius","PUpFilted","PDoFilted");

% Smooth:
fbIdxUp = round(movmedian(fbIdxUp, 64));
fbIdxDo = round(movmedian(fbIdxDo, 64));

%% Calculate Velocity
% Calculate Phase Differencial:
XUpInFb = nan(1, periodCount);
XDoInFb = nan(1, periodCount);

for periodIdx = 1:periodCount
    XUpInFb(periodIdx) = XUp(fbIdxUp(periodIdx), periodIdx);
    XDoInFb(periodIdx) = XDo(fbIdxDo(periodIdx), periodIdx);
end

phaseUp = unwrap(angle(XUpInFb));
phaseDo = unwrap(angle(XDoInFb));

clear("XUpInFb","XDoInFb","periodIdx");

phaseDiffUp = [0, diff(phaseUp)];
phaseDiffDo = [0, diff(phaseDo)];

clear("phaseUp","phaseDo");

phaseDiffUp = phaseDiffUp(~isnan(phaseDiffUp));
phaseDiffDo = phaseDiffDo(~isnan(phaseDiffDo));

% Calculate Velocity:
velocityUp = lambda * phaseDiffUp / (4 * pi * Tt);
velocityDo = lambda * phaseDiffDo / (4 * pi * Tt);
velocity = mean([velocityUp; -velocityDo], 1);

%Denoise:
velocity = movmedian(velocity, 32);
velocity = movmean(velocity, 32);

%% Calculate Distant
% Doppler Frequency:
fd = 2 * velocity / lambda;
% Beat Frequency:
fbUp = (fbIdxUp - 1) * fs / halfPeriodSampleCount - fd;
fbDo = (fbIdxDo - 1) * fs / halfPeriodSampleCount + fd;

distance = c * (fbUp + fbDo) / (4 * K);

clear("fd","fdUp","fbDo");

% Smooth:
distance = smoothdata(distance, "gaussian", 128);

%% Plot and Print
timeAxis = (1:periodCount) * Tt;
freqAxis = @(Idx) (Idx - 1) * fs / (2 * XPositiveSampleCount);

% Spectrum:
figure(1);
hold off;
imagesc([timeAxis(1), timeAxis(end)], [freqAxis(dcFreqIdxLim), freqAxis(XPositiveSampleCount)], abs(XUp));
axis xy;
resStr = colorbar;
colormap("gray");
hold on;
[y, x] = find(fbIdxUpMap);
plot(x * Tt, freqAxis(y), "wo", "MarkerFaceColor", "k", "MarkerEdgeColor", "w", "MarkerSize", 3);

title("Figure F.1: Frequency Spectrum of IF Signal");
xlabel("Time (s)");
ylabel("Frequency (Hz)");
ylabel(resStr, "Frequency Strength", "Interpreter", "latex");
legend("Target Beat Frequency");

print(".\output\Figure_Problem_F_01_FreqSpec", "-dsvg", "-vector");

% Distant Analyze:
figure(2);
hold off;
plot(timeAxis, freqAxis(fbIdxUp), "o", "MarkerSize", 3);
hold on;
plot(timeAxis, freqAxis(fbIdxDo), "x", "MarkerSize", 3);

title("Figure F.2: Distant Analyze");
xlabel("Time (s)");
ylabel("Frequency (Hz)");
legend("Rising Sweep Beat Frequency", "Descending Sweep Beat Frequency", "Location", "northwest");

print(".\output\Figure_Problem_F_02_DistAnaly", "-dsvg", "-vector");

% Velocity Analyze:
figure(3);
hold off
plot(timeAxis, velocityUp, "o", "MarkerSize", 3);
hold on;
plot(timeAxis, -velocityDo, "x", "MarkerSize", 3);
plot(timeAxis, velocity);

title("Figure D.3: Velocity Analyze");
xlabel("Time (s)");
ylabel("Velocity (m/s)");
legend("Rising Sweep Velocity", "Descending Sweep Velocity", "Velocity", "Location", "southwest");

print(".\output\Figure_Problem_F_03_VectAnaly", "-dsvg", "-vector");

% Result:
figure(4);
subplot1 = subplot(2, 1, 1);
plot(timeAxis, distance);

title("Figure F.4.1: Distant");
xlabel("Time (s)");
ylabel("Distant (m)");

subplot2 = subplot(2, 1, 2);
plot(timeAxis, velocity);

title("Figure F.4.2: Velocity");
xlabel("Time (s)");
ylabel("Velocity (m/s)");
linkaxes([subplot1, subplot2], "x");

clear("timeAxis","freqAxis","resStr","x","y","subplot1","subplot2");

print(".\output\Figure_Problem_F_04_Result", "-dsvg", "-vector");
