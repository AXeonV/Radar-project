clc;
clear;
% close all;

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
XSampleCount = size(XUp, 1);

clear("window")

% Remove DC:
XUp(1:4, :) = 0;
XDo(1:4, :) = 0;

% Index Gate:
% Parameters:
loLimIdx = 27; % 27
upLimIdx = 57; % 57

loLimIdx = max(loLimIdx, 2);
upLimIdx = min(upLimIdx, XSampleCount - 1);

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
[~, fbIdxDo(1)] = max(PUpFilted(:, 1));

fbIdxUpMap = logical(false(XSampleCount, periodCount));
fbIdxDoMap = logical(false(XSampleCount, periodCount));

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
clear("halfPeriodSampleCount");

% Smooth:
fbIdxUp = round(movmedian(fbIdxUp, 64));
fbIdxDo = round(movmedian(fbIdxDo, 64));

% Plot:
figure(1);
hold off;
plot(1:length(fbIdxUp), fbIdxUp, "r.");
hold on;
plot(1:length(fbIdxDo), fbIdxDo, "b.");

figure(2);
hold off;
imagesc(abs(XUp));
colorbar;
hold on;
[y, x] = find(fbIdxUpMap);
plot(x, y, 'r.');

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

phaseDiffUp = [0, diff(phaseUp)];
phaseDiffDo = [0, diff(phaseDo)];

clear("periodIdx","curtXUp","curtXDo","prevXUp","prevXDo");

phaseDiffUp = phaseDiffUp(~isnan(phaseDiffUp));
phaseDiffDo = phaseDiffDo(~isnan(phaseDiffDo));

% Calculate Velocity:
velocityUp = lambda * phaseDiffUp / (4 * pi * Tt);
velocityDo = lambda * phaseDiffDo / (4 * pi * Tt);
velocity = mean([velocityUp; -velocityDo], 1);

%Denoise:
velocity = movmedian(velocity, 64);
velocity = movmean(velocity, 64);

% Plot:
figure(3);
hold off
plot(1:length(velocityUp), velocityUp, "r.");
hold on;
plot(1:length(velocityDo), -velocityDo, "b.");
plot(1:length(velocity), velocity);

%% Calculate Distant
% Doppler Frequency:
fd = 2 * fc ./ (c ./ velocity + 1);
% Beat Frequency:
fbUp = (fbIdxUp - 1) * fs / (2 * XSampleCount) - fd;
fbDo = (fbIdxDo - 1) * fs / (2 * XSampleCount) - fd;

distance = c * (fbUp + fbDo) / (4 * K);

% Smooth:
distance = smoothdata(distance, "gaussian", 128);

%Plot:
figure(4);
subplot(2, 1, 1);
plot(1:length(distance), distance);
subplot(2, 1, 2);
plot(1:length(velocity), velocity);
