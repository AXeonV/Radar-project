# Problem E

## 0x00 理论说明

### 测角度 $\theta$

发射天线在原点，两根接收天线沿 x 轴排列，间距为 $d$。方位角 $\theta$ 从 $+x$ 轴逆时针计。目标到两根接收天线的距离分别为 $R_1$、$R_2$，在目标距离远大于天线间距时，两路回波的路程差为 $R_2-R_1 = -d\cos\theta$。发射天线到目标的那段路程在两路中相同。

设 $\Delta\psi$ 为两根接收天线收到两路信号的相位差，按混频时发射相位减回波相位的写法（参照 [`Problem_C.md`](Problem_C.md) 中的“测速度”），有：

$$
\frac{\Delta\psi}{2\pi}\lambda = R_2-R_1 = -d\cos\theta
$$

$$
\boxed{
\theta=\arccos\left(-\frac{c\Delta\psi}{2\pi f_c d}\right)
}
$$

先在每条 chirp 内做拍频 FFT，再在每个拍频格沿 chirp 编号做速频 FFT。这样得到的矩阵**行对应拍频格，列对应速频格**，第三维是接收天线。

> **速频**是同一个拍频格的复数信号沿 chirp 编号旋转的频率。程序中用相邻 chirp 的相位增量 $\Delta\phi_{\rm chirp}$ 表示，单位为 rad/chirp。第 $k$ 个速频格对应 $\Delta\phi_{\rm chirp}=2\pi k/N_d$。

把两根接收天线在同一距离–速度格的功率相加，在功率矩阵里每次找一个峰，记下行、列，再把该格设为 $-\infty$ 后继续找下一个。由行号得到拍频 $f_b$，由列号对应的 $\Delta\phi_{\rm chirp}$ 按 Problem C 的公式算出速度 $v_r$。再用 $v_r$ 求多普勒频移 $f_d$，从 $f_b$ 中扣除 $f_d$ 后计算 $R$。

在同一行、同一列取两根接收天线的复数值 $D_1$、$D_2$，由 $\Delta\psi=\arg(D_2D_1^*)$ 得到方位角，再用 $x=R\cos\theta$、$y=R\sin\theta$ 得到目标位置。

## 0x01 测量范围和分辨率

### 角度范围

在 x 轴上方，绕回前的两路相位差绝对值小于 $\pi$ 时，可以由相位差反解角度。取扫频的最高频率 $f_c+B$，得到整个 chirp 内的无模糊范围。

$$
|\cos\theta|<\frac{c}{2d(f_c+B)}=\frac{f_c}{f_c+B}
\quad\Longrightarrow\quad
22.1^\circ<\theta<157.9^\circ
$$

### 角度分辨率

设两路相位差的最小可分辨变化为 $(\delta\psi)_{\min}$，用测角公式在 $\theta$ 附近换算得

$$
(\Delta\theta)_{\min}\approx
\frac{c}{2\pi f_c d\,|\sin\theta|}(\delta\psi)_{\min}
=\frac{(\delta\psi)_{\min}}{\pi|\sin\theta|}
$$

上式的角度变化以弧度计。当前算法由相位差连续反解角度，分辨率取决于相位测量精度。**靠近 $90^\circ$ 时分辨率最细，接近 x 轴时变粗。**

## 0x02 局限性

1. **x 轴下方**：发射天线和两根接收天线都在 x 轴上，$(x,y)$ 和 $(x,-y)$ 到它们的距离完全相同。x 轴下方的目标会被识别成上方的镜像点。
2. **同一距离、同一速度**：两个目标落到同一个距离–速度格时，两根接收天线上的复数值各自都是两个回波的叠加。两路相位差对应混合后的信号，算出的角度可能偏离两个目标各自的角度。当前程序会把这一格作为一个峰处理。
