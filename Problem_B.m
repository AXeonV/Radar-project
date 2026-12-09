clc;
clear;
close all;

%% Load Signal
load("fmcw_basic_b.mat");
x = x2;
clear x2;

%% Define Parameters
c = 3e8;
B = 150e6;
Tchirp = 8e-6;
K = B / Tchirp;
fc = 77e9;

chirpSampleCount = 1024;
chirpCount = length(x) / chirpSampleCount;

% Separate signal:
xSeq = reshape(x, chirpSampleCount, chirpCount);

%% Calculate Distant
% DTFT:
XSeq = fft(xSeq, [], 1);

[~, fmIdx] = max(mean(abs(XSeq(1:ceil(end / 2 + 1), :)), 2));
fm = (fmIdx - 1) / Tchirp;

distance = c * fm / (2 * K); % Use formula R_0 = c * f_m / (2 * K)

%% Calculate Velocity
targetXSeq = XSeq(fmIdx, :);
phis = unwrap(angle(targetXSeq));
deltaPhi = mean(phis(2:end) - phis(1:end - 1));

velocity = deltaPhi * c / (4 * pi * fc * Tchirp); % Use fomula v_r = c * deltaPhi / (4 * pi * f_c * Tchirp)

%% Display Result and Plot
fprintf("The distance is: %.2f m\nThe beat frequency is: %.2f Hz\n\n", distance, fm);
fprintf("The velocity is: %.2fm/s\nThe phase difference is: %.2f rad", velocity, deltaPhi);

% Distant:
freqAxis = (-ceil(size(XSeq, 1) / 2):ceil(size(XSeq, 1) / 2) - 1) / Tchirp;
disAxis = freqAxis * c / (2 * K);
ampAxis = mean(abs(XSeq), 2);
figure(1);
hold on;
plot(freqAxis, fftshift(ampAxis));
plot(fm, ampAxis(fmIdx), "x");
text(fm +0.25e7, ampAxis(fmIdx), sprintf("Frequency\n$f_{\\mathrm{beat}}=%.2f\\,\\mathrm{Hz}$", fm));
title("Figure B.1: Beat Frequency Analyze");
xlabel("Frequency $f_{\mathrm{beat}}$ (Hz)");
ylabel("Averange Amplitude $\overline{|X_2|}$");
print("./output/Figure_Problem_B_01", "-dsvg", "-vector");
hold off;

% Velocity:
figure(2);
stem(1:chirpCount, phis);
text(chirpCount / 2, mean(phis) + 10, sprintf("Averange Phase Difference\n$\\overline{\\Delta\\Phi}=%.2f\\,\\mathrm{rad}$", deltaPhi), "HorizontalAlignment", "right");
title("Figure B.2: Phase Analyze");
xlabel("Chirp Index");
ylabel("Phase $\Phi$ (rad)");
print("./output/Figure_Problem_B_02", "-dsvg", "-vector");
