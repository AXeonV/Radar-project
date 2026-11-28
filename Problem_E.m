clear; clc;

%% 基本参数
c = 3e8;
fc = 2.253e9;
B = 178e6;
Tchirp = 1/65;
fs = 50e3;
K = B / Tchirp;
Nr = floor(fs * Tchirp); Nd = 128;
% 一发两收，发射天线 TX 在原点，接收天线 RX 在 x 轴上
d = c / (2 * fc); % 半波长间距
xRX = [-d/2, d/2];

%% 模拟合成
% 三个目标沿各自的视线匀速运动
M = 3; % 仿真的目标数
R0 = [60.3, 60.9, 75.0]; % 第一个 chirp 开始时的距离（m）
v0 = [0.30, -0.30, -0.40]; % 径向速度（m/s），远离为正
theta0 = [135, 45, 90]; % 方位角（度）

% 模拟发射和回波，混频生成两路 IF 样本
tInC = (1:Nr)' / fs; % 每条 chirp 内的采样时刻，列向量
tCSt = (0:Nd-1) * Tchirp; % 每条 chirp 的起始时刻，行向量
phi = @(s) 2*pi * (fc*s + K*s.^2/2); % phi(s): f(s) = fc + Ks 的相位
X = complex(zeros(Nr, Nd, 2)); % 三个维度：chirp 内采样点 * chirp 编号 * 天线
for target = 1:M
    Rt = R0(target) + v0(target) * (tInC + tCSt);
    xt = Rt * cosd(theta0(target));
    yt = Rt * sind(theta0(target));
    for rx = 1:2
        Rrx = hypot(xt - xRX(rx), yt); % 目标到当前接收天线的距离
        tau = (Rt + Rrx) / c; % 发射到目标，再到当前接收天线的总时延
        X(:, :, rx) = X(:, :, rx) + 0.5 * exp(1j * (phi(tInC) - phi(tInC - tau)));
    end
end

%% 测距离、速度和角度
Y = fft(X, [], 1); % 对每条 chirp 分别做 DTFS，找到拍频
                   % 三个维度：拍频格 * chirp 编号 * 天线
D = fft(Y, [], 2); % 相邻 chirp 的同一相对时刻构成的速度信号做 DTFS，找到速频
                   % Problem_C 中只有一个速度，直接邻 chirp 相减求相位即可
                   % Problem_E 中对应 M 个目标的速度，相位变化导出的速度被混合
                   % 三个维度：拍频格 * 速频格 * 天线
P = abs(D(:, :, 1)).^2 + abs(D(:, :, 2)).^2; % 拍频和速频功率相加，用来找峰
                                             % 天线维度暂时不用，直接相加缩并
                                             % 两个维度：拍频格 * 速频格
dphiTab = [0:ceil(Nd/2)-1, -floor(Nd/2):-1] * 2*pi / Nd; % DTFS 对应的速频格点
                                                         % FFT 后先是非负相位差，再是负相位差
vTab = (c / fc) * dphiTab / (4*pi * Tchirp); % 由相位差表计算径向速度表

fb = zeros(1, M);
fd = zeros(1, M);
R = zeros(1, M);
v = zeros(1, M);
theta = zeros(1, M);

% 每次找一个峰，行：拍频，列：速频
tP = P; % P 的一个备份，用于下面带标记的查找
for target = 1:M
    maxA = -Inf;
    maxRow = 1;
    maxCol = 1;
    for col = 1:Nd
        for row = 1:ceil(Nr/2) % 后半段是对称的，幅值相同
            A = tP(row, col);
            if (A > maxA)
                maxA = A;
                maxRow = row;
                maxCol = col;
            end
        end
    end

    % 计算速度
    fb(target) = (maxRow - 1) * fs / Nr; % IF 拍频
    v(target) = vTab(maxCol); % 查表找到对应速度

    % 计算距离
    fd(target) = fc - fc * (c - v(target)) / (c + v(target)); % 多普勒频移
    R(target) = c * (fb(target) - fd(target)) / (2 * K); % 扣除频移计算距离

    % 计算角度
    % 在同一个距离-速度格中，通过两根天线收到信号的相位差计算目标与雷达平面夹角
    dphi = angle(D(maxRow, maxCol, 2) * conj(D(maxRow, maxCol, 1)));
    theta(target) = acosd(-dphi / pi); % (-dphi/2pi)*(c/fc)= l*cos(theta)

    tP(maxRow, maxCol) = -Inf; % 已经选中了这个目标，屏蔽掉
end

x = R .* cosd(theta);
y = R .* sind(theta);

%% 输出 & 作图
for target = 1:M
    fprintf("目标 %d：距离 %.2f m；位置 (%.2f, %.2f) m；方位角 %+.2f°；径向速度 %+.3f m/s\n", target, R(target), x(target), y(target), theta(target), v(target));
end

subplot(2, 1, 1);
numChirp = floor(Nd/2) + 1; % 取正中间的 chirp 画拍频（对应距离）图
nx = (-floor(Nr/2):ceil(Nr/2)-1) * fs / Nr * c / (2 * K);
plot(nx, abs(fftshift(Y(:, numChirp, 1))));
xlabel("距离（m）");
ylabel("DTFS 幅值");
grid on;

subplot(2, 1, 2);
Av = sqrt(sum(P, 1)); % 沿距离维合并成总功率，再转成幅值
plot(fftshift(vTab), fftshift(Av));
xlabel("径向速度（m/s）");
ylabel("DTFS 幅值");
grid on;

figure("Units", "pixels", "Position", [100, 100, 620, 620]);
pax = polaraxes;
hold(pax, "on");
labelOffset = 0.025 * max(R);
for target = 1:M
    a = deg2rad(theta(target));
    point = polarplot(pax, a, R(target), 'o');
    point.MarkerFaceColor = point.Color;
    text(pax, a, R(target) + labelOffset, sprintf("(%.2f, %.2f) m\n%+.3f m/s", x(target), y(target), v(target)), "HorizontalAlignment", "center", "VerticalAlignment", "bottom");
end
hold(pax, "off");
pax.ThetaZeroLocation = "right";
pax.ThetaDir = "counterclockwise";
thetalim(pax, [0, 180]);
pax.RLim = [0, 1.2 * max(R)];
grid(pax, "on");
pax.RTickLabel = string(pax.RTick) + " m";
