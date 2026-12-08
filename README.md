# Radar-project

- [`Problem_A.m`](Problem_A.m)：A 题的代码，测试数据来源于 [`fmcw_basic_a.mat`](fmcw_basic_a.mat)，测静止物体的**距离**；
- [`Problem_A.png`](Problem_A.png)：A 题的频谱图（距离）；
- [`Problem_B.m`](Problem_B.m)：B 题代码，测试数据来源于[`fmcw_basic_b.mat`](fmcw_basic_b.mat)，测运动物体的**距离**和**速度**；
- [`Problem_C.m`](Problem_C.m)：C 题的代码，测试数据来源于自定义 1 个目标运动状态与模拟，测移动物体的**距离**和**径向速度**；
- [`Problem_C.png`](Problem_C.png)：C 题的频谱图（距离与径向速度）；
- [`Problem_C.md`](Problem_C.md)：C 题的理论分析与方法比较，详细阐释了**拍频测距离**和**相位差测速度**的原理，并具体对比 C/D 与 A/B 不同的 configuration 下的*距离*和*速度*的*测量范围*和*分辨率*，做出分析；
- [`Problem_D_2DFFT.m`](Problem_D_2DFFT.m)：D 题代码，2D-FFT 后进行二维寻峰，分别由 Chirp 内索引与跨 Chirp 索引计算得到位置（包含多普勒频移矫正）与速度，测试数据来源于自定义多个目标运动状态与模拟，测移动物体的**距离**和**径向速度**；
- [`Problem_D_PhaseFreq.m`](Problem_D_PhaseFreq.m)：D 题代码，由 Chirp 内进行 FFT 并寻峰，由索引确定大致位置，并通过 Chirp 间相位差求得速度，由速度对位置进行矫正，测试数据来源于自定义多个目标运动状态与模拟，测移动物体的**距离**和**径向速度**；
  > 经测试，对于 D 题，采用 2D-FFT 算法产生的误差较小，并且易于修正测量过程中目标位移造成的距离变化
- [`Problem_E.m`](Problem_E.m)：E 题的代码，测试数据来源于自定义 3 个目标运动状态与模拟，测移动物体的**距离**、**径向速度**和**方向角**（与雷达平面的夹角）；
- [`Problem_E_1.png`](Problem_E_1.png)：E 题的频谱图（距离与径向速度）；
- [`Problem_E_2.png`](Problem_E_2.png)：E 题的雷达图（目标位置和速度）；
- [`Problem_E.md`](Problem_E.md)：E 题的理论分析与精度讨论，详细阐释了多个目标时**相位差测角度**的原理，并分析了这种测量方法的范围、分辨率和局限性；
- [`Problem_F.m`](Problem_F.m)：F 题代码，分析实际雷达测试数据，测量单个目标的**径向距离**与**径向速度**；
